-- Adapted for TrailBlazer from OneForAll 6.19.1 by Smoergi, GPL-3.0-or-later. See Credits.
local _, FLT = ...

-- Player position inside a dungeon - by BEARINGS (6.17.0-beta2, user 14.12.2026: "so und nun bauen wir wieder die dungeon positionen").
--
-- Since the client build 1.60.1.71309 (05.12.2026) the game no longer tells addons the DISTANCE to the navigation target inside
-- instances (C_Navigation.GetDistance needs player position access) - the old locator (6.4.0 - 6.9.0) measured distances and broke.
-- What the game still tells is WHERE the navigation marker of the tracked target sits on the screen (C_Navigation.GetFrame,
-- HasValidScreenPosition, WasClampedToScreen). Flight masters of any continent can be tracked inside an instance and lie in the
-- instance's own coordinates (Data/DungeonAnchors.lua). We track several in turn, note where each marker appears on the screen, and
-- solve one camera that sees all of them there: its place (x, y, z), its turn (yaw) and its tilt (pitch); Levenberg-Marquardt on the
-- screen positions. The player stands in front of the camera by the camera distance. The camera has to stay still while a round is
-- read: moving, turning with the mouse or a marker that moved between two readings starts afresh.
-- With the usual zoomed-out camera every flight master lies at the horizon above the screen, so its marker is CLAMPED to the edge
-- (6.17.0-beta3 recordings). Only markers ON the screen are used (a plain pinhole projection, DL.Project). 6.17.0-beta11: the edge rule
-- of beta5-10 is gone (it came from another addon). Recording 4 (15.12.2026): what counts is the camera's tilt, not its zoom - up to
-- about 20 degrees down enough flight masters stay on the screen, from about 27 degrees all sit above the top edge (they lie on the
-- horizon). Then DL.Steep() is true and the map asks to tilt the camera a little flatter (6.17.0-beta14). All of this file is
-- OneForAll's own.
local DL = {}
FLT.DungeonLocator = DL
DL.C = 32 * 1600 / 3

local SETTLE = 0.035    -- s after a switch before the marker is read, and at least SETTLE_FRAMES frames (6.17.0-beta23, measured
local SETTLE_FRAMES = 2 -- 15.12.2026 in Ragefire Chasm, 201 switches: the marker sits at its new place from the 2nd frame on, at
                        -- 0.01 s; was 0.09 s guessed. The time limit keeps the switches at about 25 per second (other addons may
                        -- listen to the super-tracking changes)
local KEEP_STILL = 8    -- s readings stay usable while nothing moved
local MIN_READ = 4      -- markers ON the screen since the camera stood still before a solve (2 values each, 5 unknowns)
local MAX_RMS = 8       -- worst mean miss of the solved camera, in the marker frame's units (about screen pixels)
local MAX_SIGMA = 20    -- yards: a solve whose place is less sure is not shown (6.17.0-beta15: 14 -> 20; recording 4 with 24 flight
                        -- masters: only 4 in front, 32 yd unsure - now 48 of them and a looser limit; views from several sides narrow it)
local MOVED = 4         -- a marker that moved more than this between two readings of the same flight master: the camera moved
local SOLVE_EVERY = 0.4 -- s between two solves
-- 6.17.0-beta6 (user 14.12.2026 "okay so machen wir es": the arrow walks along, a steadier arrow, rooms and floors): while walking only
-- the readings of the last MOVE_WINDOW count (about 5 yards behind at running speed) and the miss may be larger
local MOVE_WINDOW = 0.7
local MAX_RMS_MOVING = 12
local SOLVE_EVERY_MOVING = 0.095
local turning,searchAt,pendingView=false,0,nil
-- 6.17.0-beta18 (user 15.12.2026 "klar"): markers at the screen's edge count too, through OUR OWN edge rule (Data/DungeonEdge.lua, fitted
-- by tools/dungeon-maps/edge_rule.py only from our measurement in Orgrimmar; DESIGN.md "Dungeon position: our own edge rule").
-- EDGE_MIN edge readings (with fewer than MIN_READ on the screen) are enough for a solve; such solves run every SOLVE_EVERY_EDGE s
-- (the rule costs more) and lean on the map's room height (EDGE_HEIGHT yards). EDGE_W: radians of the edge angle -> marker frame
-- units (the rule hits about 0.5 deg, the screen about 2 units)
local EDGE_MIN = 10
local SOLVE_EVERY_EDGE = 1.0
local EDGE_HEIGHT = 10
local EDGE_W = 230
local EDGE_INSET = 12.5 -- the game keeps a marker this far inside the edge (marker frame units)

local running, mapId, onFix
local anchors      -- anchors[i] = { id, x, y, z, r = last reading { x, y, t, clamped } }
local current, switchedAt, solvedAt
local switchedFrames = 0
local still = 0    -- GetTime() since when nothing moved (readings older than this are not used)
local moveEpoch = 0 -- counts the times the camera / player really moved (6.17.0-beta19: no repeated edge solves while nothing moves)
local moving = false
local fix          -- { x, y, z, t, rms, sigma } of the PLAYER (world yards)
local avg = {}     -- the fixes since the player stood still, averaged (a steadier arrow): sums weighted by 1 / sigma^2
-- 6.17.0-beta8 (user 14.12.2026, standing on a boss: "unterschiedliche blickrichtungen beeinflussen die messung extrem"): the camera
-- itself is found well, but the player in front of it is not - in caves the camera is pushed closer than GetCameraZoom says. So every
-- camera since the player stood still is kept as a RAY (place + view); once they look from different sides (23 deg and more) the
-- player is where they cross, whatever the real camera distance was
local rays = {}
local RAYS_MAX = 40
local cam          -- last solved camera { x, y, z, yaw, pitch }
local saved, markerAlpha, markerFrame
local paused -- one-shot resume permission for the current atlas session
local stats = { reads = 0, on = 0, clamped = 0, invalid = 0, solves = 0, rejected = 0, why = "-" }

local driver = CreateFrame("Frame")
driver:Hide()

local function pinType()
  return (Enum and Enum.SuperTrackingMapPinType and Enum.SuperTrackingMapPinType.TaxiNode) or 2
end

-- A selected quest can remain in the log when navigation is inactive.
-- Borrow active quest navigation only on an explicit per-session request.
local borrowed,stage,inactiveQuest,priorPin
local function checkAPI()
  if not WorldFrame then return "WorldFrame unavailable" end
  if not FLT.DUNGEON_ANCHORS then return "Missing flight node data" end
  if not C_Navigation or type(C_Navigation.GetFrame)~="function" then return "Missing C_Navigation.GetFrame" end
  for _,key in ipairs({"SetSuperTrackedMapPin","GetSuperTrackedMapPin","ClearSuperTrackedMapPin"}) do
    if not C_SuperTrack or type(C_SuperTrack[key])~="function" then return "Missing C_SuperTrack."..key end
  end
end
local function query(key,...)
  stage=key
  local x,y=C_SuperTrack[key](...)
  if issecretvalue and (issecretvalue(x) or issecretvalue(y)) then error("restricted") end
  return x,y
end
local function owns(id)
  local kind,n=query("GetSuperTrackedMapPin")
  return id and kind==pinType() and n==id
end
-- Watch only while idle. Never overwrite a pin being cycled by another tracker.
local observed,changed,busyUntil
function DL.Observe()
  if running or InCombatLockdown() then observed,changed=nil,nil return end
  local _,id=FLT.read(C_SuperTrack and C_SuperTrack.GetSuperTrackedMapPin)
  if not FLT.number(id) or id<=0 then observed,changed=nil,nil return end
  local now=GetTime()
  if observed and observed~=id then
    if changed and now-changed<.7 then busyUntil=now+2 end
    changed=now
  end
  observed=id
end
local function inspect(expected,mode)
  local st=C_SuperTrack
  local kind,id=query("GetSuperTrackedMapPin")
  if expected then
    if kind~=pinType() or id~=expected then return "Navigation pin changed or rejected" end
  end
  local active
  if st.IsSuperTrackingAnything then active=query("IsSuperTrackingAnything") end
  if st.IsSuperTrackingUserWaypoint and query("IsSuperTrackingUserWaypoint") then return "User waypoint active" end
  if st.IsSuperTrackingCorpse and query("IsSuperTrackingCorpse") then return "Corpse navigation active" end
  local priority=st.GetHighestPrioritySuperTrackingType and query("GetHighestPrioritySuperTrackingType")
  local types=Enum and Enum.SuperTrackingType or {}
  local quest=st.GetSuperTrackedQuestID and query("GetSuperTrackedQuestID")
  if not expected and id and id~=0 then
    local selected
    if st.IsSuperTrackingMapPin then selected=query("IsSuperTrackingMapPin") end
    local detail=("Pin %s/%s • active %s • selected %s • priority %s"):format(
      tostring(kind),tostring(id),tostring(active),tostring(selected),tostring(priority))
    -- Some clients retain a pin ID even when both activity flags are off.
    if active==false and selected==false and not priority then return nil,nil,quest end
    if not FLT.number(kind) or not FLT.number(id) or kind<0 or id<1 then
      return detail.." • cannot restore pin"
    end
    if (priority and priority~=(types.MapPin or 6)) or (quest and quest~=0) then
      return detail.." • another target also selected"
    end
    if mode~="pin" then return detail.." • "..FLT.alias.." locate pin to borrow" end
    return nil,nil,nil,{kind=kind,id=id}
  end
  if not expected and active==false then return nil,nil,quest end
  if priority~=nil and priority~=false and priority~=(types.Quest or 0)
      and not (expected and priority==(types.MapPin or 6)) then
    return "Other navigation active • type "..tostring(priority)
  end
  if quest and quest~=0 and quest~=borrowed and not (expected and quest==inactiveQuest) then
    if not expected and mode=="borrow" and st.SetSuperTrackedQuestID and (priority==nil or priority==(types.Quest or 0)) then
      return nil,quest
    end
    return "Quest "..quest.." active • "..FLT.alias.." locate borrow to pause it temporarily"
  end
  if expected then
    if priority==(types.Quest or 0) then return "Quest navigation took priority" end
  elseif active or priority or (active==nil and not st.GetHighestPrioritySuperTrackingType
      and not (st.GetSuperTrackedQuestID and st.IsSuperTrackingUserWaypoint)) then
    return "Cannot confirm idle navigation"
  end
end
function DL.Report()
  if running then
    local note=priorPin and (" • borrowed pin "..priorPin.kind.."/"..priorPin.id) or ""
    return stats.why..note
  end
  local ok,reason=pcall(function() return checkAPI() or inspect(nil) end)
  if ok and reason and reason==DL.reason then return reason end
  return (DL.reason or "Off").." • now "..(ok and (reason or "idle") or ("blocked at "..tostring(stage)))
end
function DL.IsRunning() return running end
-- the instance map ID we are in (nil outside instances)
function DL.InstanceMap()
  if not (IsInInstance and IsInInstance()) then return nil end
  local id = GetInstanceInfo and select(8, GetInstanceInfo())
  return tonumber(id)
end
local function wrap(a)
  while a > math.pi do a = a - 2 * math.pi end
  while a < -math.pi do a = a + 2 * math.pi end
  return a
end
local atan2 = math.atan2 or math.atan -- (math.atan(y, x) in the tests' Lua 5.4)

-- the screen as the marker frame sees it: width, height and the edge inset m of a clamped marker (all in the marker frame's units,
-- origin bottom left) and the projection constants of the field of view; cached until the size, scale or field of view changes
local view = {}
-- the screen as the marker frame sees it (width, height in its units, origin bottom left) and the focal length f: the horizontal half
-- view's tangent K = 0.91 x tan(cameraFov / 2) on a 16:9 screen, measured from our own recording 3 (6.17.0-beta4: markers on the screen
-- in Ragefire Chasm, fitted below 1 px); cached until the size, scale or field of view changes
local function screenView(nav)
  local s, ws = nav:GetEffectiveScale() or 1, WorldFrame:GetEffectiveScale() or 1
  local ww, wh = WorldFrame:GetWidth() or 0, WorldFrame:GetHeight() or 0
  local fov = tonumber(GetCVar and GetCVar("cameraFov")) or 90
  if view.s == s and view.ws == ws and view.ww == ww and view.wh == wh and view.fov == fov then return view end
  view.s, view.ws, view.ww, view.wh, view.fov = s, ws, ww, wh, fov
  view.w, view.h = ww * ws / s, wh * ws / s
  view.f = DL.Focal(view.w, view.h, fov)
  view.edge = (nav:GetWidth() or 16) * 0.5 + 2 -- a marker this near to the edge counts as clamped
  return view
end
function DL.Focal(w, h, fov)
  local k = 0.91 * math.tan(math.rad(math.max(30, math.min(150, fov or 90))) / 2) * (w / h) / (16 / 9)
  return (w / 2) / k
end

-- where the marker of the tracked target is: x, y in the marker frame's units from the screen's bottom left, clamped, and the view;
-- nil when the game gives no position
local function readScreen()
  local N = C_Navigation
  if N.HasValidScreenPosition and not N.HasValidScreenPosition() then return nil end
  local nav = N.GetFrame()
  if not (nav and nav.GetCenter) then return nil end
  local x, y = nav:GetCenter()
  local wx, wy = WorldFrame:GetCenter()
  if issecretvalue and (issecretvalue(x) or issecretvalue(y) or issecretvalue(wx)) then return nil end
  if type(x) ~= "number" or type(y) ~= "number" or type(wx) ~= "number" or type(wy) ~= "number" then return nil end
  local v = screenView(nav)
  if v.w < 1 or v.h < 1 then return nil end
  local k = v.ws / v.s -- WorldFrame units -> marker frame units
  x, y = x - (wx - v.ww / 2) * k, y - (wy - v.wh / 2) * k
  if x ~= x or y ~= y then return nil end
  local e = v.edge
  local clamped = (N.WasClampedToScreen and N.WasClampedToScreen()) or x < e or y < e or x > v.w - e or y > v.h - e
  return x, y, clamped and true or false, v
end
DL.ReadScreen = readScreen

-- the camera model: where point (ax, ay, az) shows for camera q = { x, y, z, yaw, pitch } (yaw 0 = north, turning left; pitch > 0 =
-- looking down) on screen v, or nil behind the camera
function DL.Project(v, q, ax, ay, az)
  local cy, sy, cp, sp = math.cos(q[4]), math.sin(q[4]), math.cos(q[5]), math.sin(q[5])
  local dx, dy, dz = ax - q[1], ay - q[2], az - q[3]
  local fwd = (dx * cy + dy * sy) * cp - dz * sp
  if fwd <= 1 then return nil end
  local side = dx * sy - dy * cy
  local rise = (dx * cy + dy * sy) * sp + dz * cp
  return v.w / 2 + side * v.f / fwd, v.h / 2 + rise * v.f / fwd
end

-- OUR OWN edge rule (6.17.0-beta18): the angle, around the screen's middle in the square normalised by the half width / height, at which
-- the game puts the marker of a target beside or behind the camera. bc = the target's azimuth in the camera (atan2(right, forward)),
-- ec = its elevation in the camera (asin(up)), tilt = the camera's tilt. The terms are built in the order of tools/dungeon-maps/
-- edge_rule.py feats(): k = 0 .. nf (cos only for 0, then cos and sin of k x bc) x ec^0..2 x tilt^0..2 (tilt only up to nfTilt)
function DL.EdgeAngle(bc, ec, tilt)
  local E = FLT.DUNGEON_EDGE
  if tilt < E.tiltMin then tilt = E.tiltMin elseif tilt > E.tiltMax then tilt = E.tiltMax end
  local e1, t1 = ec * 5, (tilt - 0.45) * 3
  local e2, t2 = e1 * e1, t1 * t1
  local cx, cy = E.cx, E.cy
  local c1, s1 = math.cos(bc), math.sin(bc)
  local ck, sk = 1, 0
  local sx, sy, i = 0, 0, 0
  local nfT = E.nfTilt
  for k = 0, E.nf do
    local base = ck
    for b = 1, k == 0 and 1 or 2 do
      if b == 2 then base = sk end
      local b1, b2 = base * e1, base * e2
      if k <= nfT then -- 9 terms: ec^0..2 x tilt^0..2
        local x0, x1, x2 = base, base * t1, base * t2
        local y0, y1, y2 = b1, b1 * t1, b1 * t2
        local z0, z1, z2 = b2, b2 * t1, b2 * t2
        sx = sx + cx[i + 1] * x0 + cx[i + 2] * x1 + cx[i + 3] * x2 + cx[i + 4] * y0 + cx[i + 5] * y1 + cx[i + 6] * y2
          + cx[i + 7] * z0 + cx[i + 8] * z1 + cx[i + 9] * z2
        sy = sy + cy[i + 1] * x0 + cy[i + 2] * x1 + cy[i + 3] * x2 + cy[i + 4] * y0 + cy[i + 5] * y1 + cy[i + 6] * y2
          + cy[i + 7] * z0 + cy[i + 8] * z1 + cy[i + 9] * z2
        i = i + 9
      else -- 3 terms: ec^0..2
        sx = sx + cx[i + 1] * base + cx[i + 2] * b1 + cx[i + 3] * b2
        sy = sy + cy[i + 1] * base + cy[i + 2] * b1 + cy[i + 3] * b2
        i = i + 3
      end
    end
    ck, sk = ck * c1 - sk * s1, sk * c1 + ck * s1
  end
  return atan2(sy, sx)
end
-- how exact our rule is at azimuth bc (degrees of the normalised angle; measured on left-out poses, Data/DungeonEdge.lua sig)
local function edgeSig(bc)
  local E = FLT.DUNGEON_EDGE
  local a = math.deg(math.abs(bc))
  if a < E.front then return E.frontSig or 0.15 end
  for _, b in ipairs(E.sig or {}) do if a < b[1] then return b[2] end end
  return 0.5
end
-- where the marker of point (ax, ay, az) sits for camera q on screen v when it is NOT on the screen: its edge angle (normalised square,
-- see DL.EdgeAngle) - ahead the line from the middle through the projected point, beside / behind our edge rule; nil while on the
-- screen. Second value: how exact that is (degrees; 6.17.0-beta22 weights each reading by it)
function DL.EdgeOf(v, q, ax, ay, az)
  local cy, sy, cp, sp = math.cos(q[4]), math.sin(q[4]), math.cos(q[5]), math.sin(q[5])
  local dx, dy, dz = ax - q[1], ay - q[2], az - q[3]
  local h = dx * cy + dy * sy
  local fwd, side, rise = h * cp - dz * sp, dx * sy - dy * cy, h * sp + dz * cp
  local hw, hh = v.w / 2 - EDGE_INSET, v.h / 2 - EDGE_INSET
  local bc = atan2(side, fwd)
  if math.abs(bc) < math.rad(FLT.DUNGEON_EDGE.front) then
    local px, py = side * v.f / fwd, rise * v.f / fwd
    if math.abs(px) < hw and math.abs(py) < hh then return nil end
    return atan2(py / hh, px / hw), edgeSig(bc)
  end
  local n = math.sqrt(fwd * fwd + side * side + rise * rise)
  return DL.EdgeAngle(bc, math.asin(math.max(-1, math.min(1, rise / n))), q[5]), edgeSig(bc)
end
-- the screen point (marker frame units) of an edge angle a (normalised square) on screen v
function DL.EdgePoint(v, a)
  local hw, hh = v.w / 2 - EDGE_INSET, v.h / 2 - EDGE_INSET
  local c, s = math.cos(a), math.sin(a)
  local m = math.max(math.abs(c), math.abs(s))
  return v.w / 2 + hw * c / m, v.h / 2 + hh * s / m
end

-- Levenberg-Marquardt (OneForAll's own): obs = { { ax, ay, az, x, y, edge }, ... } on screen v; q0 = start camera. A reading on the
-- screen counts by its place, one at the edge (edge = its edge angle) by its angle through our edge rule. edgeZ (set by solve while
-- edge readings carry the solve): the camera's height the map's rooms suggest. Returns q, rms (marker frame units), sigma (yards, the
-- place's uncertainty from the fit), or nil.
local edgeZ
local function residuals(obs, q, v, out)
  local n = 0
  local pose=q[6] and {}
  for _, o in ipairs(obs) do
    if o[6] then
      local a, sg = DL.EdgeOf(v, q, o[1], o[2], o[3])
      local d = a and (a - o[6]) or math.pi
      d = (d + math.pi) % (2 * math.pi) - math.pi
      -- 6.17.0-beta22: weighted by how exact the rule is there (one "sigma" = 2 units, like a marker on the screen)
      out[n + 1], out[n + 2] = d * (sg and 2 / math.rad(sg) or EDGE_W), 0
    else
      if pose then
        -- Project each observation from the camera pose at its timestamp.
        local t=o.time
        pose[1],pose[2],pose[3]=q[1]+t*q[6],q[2]+t*q[7],q[3]
        pose[4],pose[5]=q[4]+t*q[8],q[5]+t*q[9]
      end
      local px, py = DL.Project(v, pose or q, o[1], o[2], o[3])
      if not px then px, py = o[4] + 500, o[5] + 500 end -- behind the camera: far off
      out[n + 1], out[n + 2] = px - o[4], py - o[5]
    end
    n = n + 2
  end
  if pose then
    -- Velocity priors keep sparse observations from fitting arbitrary motion.
    for i=6,9 do
      n=n+1
      out[n]=(q[i]-obs.prior[i])*(i<8 and .12 or 2)
    end
  end
  if edgeZ then
    -- the player's height (2 yards under the camera's pivot) inside the room's height band lo .. hi: nothing; outside: pulled back
    local pz = q[3] - math.sin(q[5]) * edgeZ.d - 2
    local o = pz < edgeZ.lo and pz - edgeZ.lo or pz > edgeZ.hi and pz - edgeZ.hi or 0
    out[n + 1], out[n + 2] = o * 2 / EDGE_HEIGHT, 0; n = n + 2
  end
  return n
end
local function sumsq(r, n) local s = 0 for i = 1, n do s = s + r[i] * r[i] end return s end
-- solves A d = b for a small dense system (Gauss-Jordan with pivots); returns d and A's inverse diagonal or nil
local function solveLin(A, b, m)
  local M = {}
  for i = 1, m do
    M[i] = {}
    for j = 1, m do M[i][j] = A[i][j] end
    for j = 1, m do M[i][m + j] = (i == j) and 1 or 0 end
    M[i][2 * m + 1] = b[i]
  end
  for c = 1, m do
    local p, best = c, math.abs(M[c][c])
    for r = c + 1, m do if math.abs(M[r][c]) > best then p, best = r, math.abs(M[r][c]) end end
    if best < 1e-15 then return nil end
    M[c], M[p] = M[p], M[c]
    local piv = M[c][c]
    for j = c, 2 * m + 1 do M[c][j] = M[c][j] / piv end
    for r = 1, m do
      if r ~= c then
        local f = M[r][c]
        if f ~= 0 then for j = c, 2 * m + 1 do M[r][j] = M[r][j] - f * M[c][j] end end
      end
    end
  end
  local d, inv = {}, {}
  for i = 1, m do d[i] = M[i][2 * m + 1]; inv[i] = M[i][m + i] end
  return d, inv
end
local H = { 0.5, 0.5, 0.5, 1e-4, 1e-4, .05,.05,1e-5,1e-5 } -- finite difference steps: yards, radians
function DL.Solve(obs, q0, v, iters)
  local m = #q0
  local q = {unpack(q0)}
  local r, rt = {}, {}
  local n = residuals(obs, q, v, r)
  if n < m + 1 then return nil end
  local err = sumsq(r, n)
  local lambda = 1e-3
  local J = {}
  local A, b = {}, {}
  for _ = 1, iters or 60 do
    for j = 1, m do
      local qq = {unpack(q)}
      qq[j] = qq[j] + H[j]
      residuals(obs, qq, v, rt)
      local col = J[j] or {}
      for i = 1, n do col[i] = (rt[i] - r[i]) / H[j] end
      J[j] = col
    end
    for a = 1, m do
      A[a] = A[a] or {}
      for c = 1, m do
        local s = 0
        for i = 1, n do s = s + J[a][i] * J[c][i] end
        A[a][c] = s
      end
      local s = 0
      for i = 1, n do s = s + J[a][i] * r[i] end
      b[a] = s
    end
    local done = false
    while true do
      local Ad = {}
      for a = 1, m do Ad[a] = {} for c = 1, m do Ad[a][c] = A[a][c] end Ad[a][a] = A[a][a] * (1 + lambda) + 1e-9 end
      local d = solveLin(Ad, b, m)
      if not d then return nil end
      local nq = { q[1] - d[1], q[2] - d[2], q[3] - d[3], wrap(q[4] - d[4]), q[5] - d[5] }
      for i=6,m do nq[i]=q[i]-d[i] end
      local nerr = nq[5] > -1.5 and nq[5] < 1.5 and sumsq(rt, residuals(obs, nq, v, rt))
      if nerr and nerr < err then
        q, r, rt = nq, rt, r
        lambda = math.max(lambda / 4, 1e-9)
        done = math.abs(d[1]) + math.abs(d[2]) + math.abs(d[3]) < 0.01 and math.abs(d[4]) + math.abs(d[5]) < 1e-5
          or err - nerr < err * 1e-7
        err = nerr
        break
      end
      lambda = lambda * 4
      if lambda > 1e8 then done = true; break end
    end
    if done then break end
  end
  local zeros={} for i=1,m do zeros[i]=0 end
  local _, inv = solveLin(A, zeros, m)
  local dof = math.max(1, n - m)
  local s2 = math.max(err / dof, 2 ^ 2) -- at least the screen's own precision (about 2 units)
  local sigma = inv and math.sqrt(math.max(0, inv[1] + inv[2]) * s2) or 999
  return q, math.sqrt(err / (n / 2)), sigma
end

-- how far the camera stands behind the player (yards); the game's camera distance when it gives one
local function camDistance()
  local z = GetCameraZoom and GetCameraZoom()
  if type(z) ~= "number" or (issecretvalue and issecretvalue(z)) then return 8 end
  return math.max(0, math.min(z, 50))
end

local obs, try, cbuf, gobs = {}, {}, {}, {}
local edgeAt = { lo = 0, hi = 0, d = 0 }
-- 6.17.0-beta22 (user 15.12.2026): the height band of the room under the last place (the map's tiles: u, v and their minZ / maxZ);
-- before the first place the middle of all rooms (DL.center). Picks among stacked rooms the one nearest to the place's height.
local room = { lo = nil, hi = nil }
local function roomAt(x, y, z)
  local md = FLT.DUNGEON_MAP_DATA and FLT.DUNGEON_MAP_DATA[mapId]
  local best, bestD
  for _, t in ipairs(md and md.tiles or {}) do
    local lo, hi = t[8], t[9]
    if lo and hi then
      local du, dv = (DL.C - y) - t[2], (DL.C - x) - t[3]
      if du * du + dv * dv < 20 * 20 then
        local dz = z < lo and lo - z or z > hi and z - hi or 0
        if not bestD or dz < bestD then best, bestD = t, dz end
      end
    end
  end
  if best then room.lo, room.hi = best[8], best[9] end
end
-- 6.17.0-beta19 (user 15.12.2026: the profiler showed 5-10 ms spikes every second): the start search only scores up to 16 readings
local function cost(q, v) return sumsq(cbuf, residuals(gobs, q, v, cbuf)) end
local lastEdge = { epoch = -1, n = 0 }
local distanceScale={}
function DL.Calibrate(zoom,measured,spread)
  if zoom<3 or spread>1.5 or measured<.7*zoom or measured>1.1*zoom then return end
  local bin=math.floor(zoom/4)
  local ratio=measured/zoom
  distanceScale[bin]=.8*(distanceScale[bin] or 1)+.2*ratio
  stats.calibrations=(stats.calibrations or 0)+1
end
function DL.Zoom(zoom)
  return zoom*(distanceScale[math.floor(zoom/4)] or 1)
end

function DL.MotionFit(list,pose,v,ref,dx,dy)
  local inputs={prior={0,0,0,0,0,dx,dy,0,0}}
  for _,o in ipairs(list) do
    local r=o.reading
    if r then inputs[#inputs+1]={o[1],o[2],o[3],r.x,r.y,time=r.t-ref} end
  end
  if #inputs<7 then return end
  local seed={pose[1],pose[2],pose[3],pose[4],pose[5],dx,dy,0,0}
  local baseline=sumsq(cbuf,residuals(inputs,seed,v,cbuf))
  if baseline<.05 then return end
  local q,rms,sigma=DL.Solve(inputs,seed,v,7)
  if not q or q[6]^2+q[7]^2>18^2 or math.abs(q[8])>2 or math.abs(q[9])>1 then return end
  if rms*rms*(#inputs+2)<baseline*.75 and (pose[1]-q[1])^2+(pose[2]-q[2])^2<36 then
    return q,rms,sigma
  end
end

local function solve(now, v)
  wipe(obs)
  local nOn, nEdge, totalAge = 0, 0, 0
  local hw, hh = v.w / 2 - EDGE_INSET, v.h / 2 - EDGE_INSET
  for _, a in ipairs(anchors) do
    local r = a.r
    if r and r.t >= still then
      if not r.clamped then
        totalAge=totalAge+now-r.t
        obs[#obs + 1] = { a.x, a.y, a.z, r.x, r.y, reading=r }; nOn = nOn + 1
      elseif FLT.DUNGEON_EDGE and not moving then -- at the edge: its angle in the normalised square (DL.EdgeAngle); not while walking
        obs[#obs + 1] = { a.x, a.y, a.z, r.x, r.y, atan2((r.y - v.h / 2) / hh, (r.x - v.w / 2) / hw) }; nEdge = nEdge + 1
      end
    end
  end
  -- Keep the newest well-constrained set while moving. Retain the full
  -- window when visible nodes are scarce, and never prune edge-only solves.
  if (moving or turning) and nOn>8 then
    table.sort(obs,function(x,y)
      return (x.reading and x.reading.t or -1)>(y.reading and y.reading.t or -1)
    end)
    local keep=turning and 7 or 8
    for i=#obs,keep+1,-1 do obs[i]=nil end
    nOn,nEdge,totalAge=keep,0,0
    for _,o in ipairs(obs) do totalAge=totalAge+now-o.reading.t end
  end
  -- Flight nodes are observed sequentially. Align readings to their mean
  -- time using each marker's recent screen velocity before fitting the camera.
  if (moving or turning) and nOn>=MIN_READ then
    local reference=now-totalAge/nOn
    local rates={}
    for _,o in ipairs(obs) do
      local r=o.reading
      if r and r.prev and r.prev>=still and now-r.prev<.65 and r.t>r.prev then
        local ratio=(reference-r.t)/(r.t-r.prev)
        local x,y=(r.x-r.px)*ratio,(r.y-r.py)*ratio
        local rate=(math.atan((r.x-v.w/2)/v.f)-math.atan((r.px-v.w/2)/v.f))/(r.t-r.prev)
        if math.abs(rate)<1 then rates[#rates+1]=rate end
        if math.abs(ratio)<=1 and x*x+y*y<=900 then
          o[4],o[5],o.aligned=r.x+x,r.y+y,true
        end
      end
    end
    -- Newly visible markers lack a previous reading. Use the median
    -- angular drift of repeated markers only during a coherent pan.
    if #rates>=3 then
      table.sort(rates)
      local rate=rates[math.ceil(#rates/2)]
      if math.abs(rate)>.012 then
        for _,o in ipairs(obs) do
          if not o.aligned and o.reading then
            local angle=math.atan((o[4]-v.w/2)/v.f)+rate*(reference-o.reading.t)
            o[4]=v.w/2+v.f*math.tan(angle)
          end
        end
      end
    end
  end
  edgeZ = nil
  if nOn < MIN_READ and nEdge < EDGE_MIN then stats.why = ("%d markers on the screen, %d at the edge"):format(nOn, nEdge); return end
  if nOn >= MIN_READ and nEdge > 0 then
    -- enough markers on the screen: they alone (exact and cheap), as before 6.17.0-beta18
    local k = 0
    for i = 1, #obs do if not obs[i][6] then k = k + 1; obs[k] = obs[i] end end
    for i = #obs, k + 1, -1 do obs[i] = nil end
    nEdge = 0
  end
  if nEdge > 0 then
    -- only edge readings (a steep camera): slower (the rule costs more). 6.17.0-beta19 (user 15.12.2026, the profiler: 5-10 ms spikes every second):
    -- nothing new since the last such solve (the camera did not move, no further marker read) - the same readings give the same
    -- answer, so no solve at all
    if now - (DL.edgeSolvedAt or 0) < SOLVE_EVERY_EDGE then return end
    if lastEdge.epoch == moveEpoch and nOn + nEdge <= lastEdge.n + 2 and now-(DL.edgeSolvedAt or 0)<1.2 then
      -- Avoid refreshing a timestamp without a new solve.
      stats.why = "steady"; return
    end
    lastEdge.epoch, lastEdge.n, lastEdge.ok = moveEpoch, nOn + nEdge, false
    DL.edgeSolvedAt = now
    -- the height leans on the room under the last place, else on the map's rooms in the middle
    if room.lo then edgeAt.lo, edgeAt.hi = room.lo - 1, room.hi + 1 else edgeAt.lo, edgeAt.hi = DL.center[3] - 5, DL.center[3] + 5 end
    edgeAt.d = camDistance()
    edgeZ = edgeAt
  end
  local maxRms = moving and MAX_RMS_MOVING or MAX_RMS
  stats.solves = stats.solves + 1
  local best
  local function refine(q0, iters)
    local q, rms, sigma = DL.Solve(obs, q0, v, iters)
    if q and (not best or rms < best[2]) then best = { q, rms, sigma } end
  end
  if cam then refine({ cam.x, cam.y, cam.z, cam.yaw, cam.pitch }, moving and 25 or nil) end
  -- no camera yet, or it turned / moved so far that the last one does not fit: the turn and tilt that fit best from the map's
  -- middle (36 x 4 tries of the cost alone), then the best three refined
  if not best or best[2] > maxRms then
    -- Bound the expensive full yaw/pitch search even in fast sampling mode.
    if now<searchAt then stats.why="reacquiring"; return end
    searchAt=now+.32
    wipe(gobs)
    local step = math.max(1, math.floor(#obs / 16 + 0.99))
    for i = 1, #obs, step do gobs[#gobs + 1] = obs[i] end
    local c = DL.center
    local x0, y0, z0 = c[1], c[2], c[3] + 8
    wipe(try)
    for i = 0, 35 do
      for _, p in ipairs({ 0.05, 0.3, 0.55, 0.8 }) do
        local q = { x0, y0, z0, i * math.pi / 18, p }
        try[#try + 1] = { cost(q, v), q }
      end
    end
    table.sort(try, function(a, b) return a[1] < b[1] end)
    for i = 1, 3 do
      if best and best[2] <= maxRms then break end
      refine(try[i][2])
    end
  end
  if not best then stats.why = "no solution"; stats.rejected = stats.rejected + 1; return end
  local q, rms, sigma = best[1], best[2], best[3]
  if (moving or turning) and nOn>=7 and nEdge==0 and cam and rms<maxRms*2 then
    local dx,dy=FLT.velocity()
    local refined,miss,uncertainty=DL.MotionFit(obs,q,v,now-totalAge/nOn,dx,dy)
    if refined and uncertainty<=MAX_SIGMA and miss<=maxRms then
      q,rms,sigma=refined,miss,math.max(sigma,uncertainty)
      stats.motionFits=(stats.motionFits or 0)+1
    end
  end
  stats.rms, stats.sigma = rms, sigma
  if rms > maxRms then stats.why = ("miss %.1f"):format(rms); stats.rejected = stats.rejected + 1; return end
  if sigma > MAX_SIGMA then stats.why = ("unsure %.0f yd"):format(sigma); stats.rejected = stats.rejected + 1; return end
  cam = { x = q[1], y = q[2], z = q[3], yaw = q[4], pitch = q[5] }
  -- the player: the camera distance ahead of the camera along its view
  local zoom=camDistance()
  local D = DL.Zoom(zoom)
  local cp = math.cos(q[5])
  local x, y, z = q[1] + D * cp * math.cos(q[4]), q[2] + D * cp * math.sin(q[4]), q[3] - D * math.sin(q[5]) - 2
  -- standing: where the cameras' views cross, else the mean of all fixes since the player stood still (weighted by how sure each
  -- was); walking: each fix as it comes
  if moving then
    wipe(avg); wipe(rays)
  else
    local wt = 1 / math.max(sigma, 0.5) ^ 2
    if not avg.w then avg.w, avg.x, avg.y, avg.z = 0, 0, 0, 0 end
    avg.w, avg.x, avg.y, avg.z = avg.w + wt, avg.x + x * wt, avg.y + y * wt, avg.z + z * wt
    x, y, z, sigma = avg.x / avg.w, avg.y / avg.w, avg.z / avg.w, math.sqrt(1 / avg.w)
    if #rays >= RAYS_MAX then table.remove(rays, 1) end
    rays[#rays + 1] = { q[1], q[2], q[3], q[4], q[5], wt }
    local rx, ry, rz, rs = DL.Cross(rays)
    if rx then
      if math.abs(cp)>.5 and #rays>=4 then
        DL.Calibrate(zoom,math.sqrt((rx-q[1])^2+(ry-q[2])^2)/cp,rs)
      end
      x,y,z,sigma=rx,ry,rz,rs
    end
  end
  fix = fix or {}
  fix.x, fix.y, fix.z, fix.t, fix.rms, fix.sigma = x, y, z, now, rms, sigma
  roomAt(x, y, z)
  lastEdge.ok = true
  stats.why = "ok"
  local lag=moving and totalAge/math.max(1,nOn) or 0
  if onFix then onFix(DL.C-y,DL.C-x,z,sigma,lag) end
end

-- which marker next: one seen ON the screen lately (oldest reading first), every PROBE_EVERY-th one not read for the longest time
-- (a turned camera finds the ones now in front)
local PROBE_EVERY = 4
local nSwitch = 0
local reserve
local function nextIndex(now)
  nSwitch = nSwitch + 1
  -- too few seen on the screen since the camera stood still: look for more first (6.17.0-beta15, 48 flight masters per map)
  local seen = 0
  for _, a in ipairs(anchors) do local r = a.r; if r and not r.clamped and r.t >= still then seen = seen + 1 end end
  if reserve and seen<MIN_READ and nSwitch>=#anchors and now-(fix and fix.t or DL.startedAt)>4 then
    for _,item in ipairs(reserve) do anchors[#anchors+1]=item end
    stats.extraNodes=#reserve
    reserve=nil
  end
  local probe = (seen < MIN_READ and (not cam or now-fix.t>1.5)) or nSwitch % PROBE_EVERY == 0
  local pick, pickT
  for i, a in ipairs(anchors) do
    if i ~= current then
      local r = a.r
      local t = a.attempt or -1
      if (probe or (r and not r.clamped and r.t>=now-1.5)) and (not pickT or t < pickT) then pick, pickT = i, t end
    end
  end
  return pick or (current % #anchors) + 1
end

local function switchTo(i, now)
  current, switchedAt, switchedFrames = i, now, 0

  local id=anchors[i].id
  stage="SetSuperTrackedMapPin"
  C_SuperTrack.SetSuperTrackedMapPin(pinType(),id)
  saved=id
end
local clampRun = 0
-- the camera looks down so steeply that every marker is at the edge AND no place came for a while (6.17.0-beta18: edge readings give
-- one too, so the note only shows when they do not)
-- seconds since the place was last confirmed: a new solve, or (6.17.0-beta24) nothing moved since the last one - nil without a place
function DL.CameraYaw()
  if running and cam and fix and GetTime()-fix.t<.6 and FLT.number(cam.yaw) then return cam.yaw end
end
function DL.FixAge() if running and fix then return GetTime() - fix.t end end
function DL.Paused() return paused~=nil end
function DL.Pause()
  if not running then return end
  local session={map=mapId,pin=priorPin,quest=borrowed}
  local ok,owned=pcall(owns,saved)
  DL.Stop("Paused for combat")
  if ok and owned and DL.reason=="Paused for combat" then
    paused=session
    FLT.testEvent("paused")
  elseif not owned then
    FLT.yieldTarget=true
    DL.reason="Tracking changed before combat"
  end
end
function DL._stats() return stats end -- tests
function DL.Steep() return running and clampRun > #(anchors or {}) and (not fix or GetTime() - fix.t > 5) end

local function step(now)
  local look=IsMouselooking and IsMouselooking() or false
  if look~=turning then
    turning=look
    still=now
    moveEpoch=moveEpoch+1
  end
  -- Retain enough recent bearings for a solve while the mouse is held.
  if turning then still=math.max(still,now-.45) end
  if moving and still < now - MOVE_WINDOW then still = now - MOVE_WINDOW end -- walking: only the last readings
  switchedFrames = switchedFrames + 1
  if now - switchedAt < SETTLE or switchedFrames < SETTLE_FRAMES then
    return
  end
  local a = anchors[current]
  a.attempt=now
  local x, y, clamped, v = readScreen()
  stats.reads = stats.reads + 1
  local what = not x and "invalid" or clamped and "clamped" or "on"
  stats[what] = (stats[what] or 0) + 1
  -- every flight master read in a row was at the edge: the camera looks down too steeply (none can be on the screen)
  if x then clampRun = clamped and clampRun + 1 or 0 end
  if x then
    local r = a.r
    -- the same flight master somewhere else on the screen than its last reading: the camera moved since then
    if not moving and r and r.t >= still and (math.abs(r.x - x) > MOVED or math.abs(r.y - y) > MOVED) then still = now; moveEpoch = moveEpoch + 1 end
    if not r then r = {}; a.r = r end
    r.prev,r.px,r.py=not r.clamped and r.t or nil,r.x,r.y
    r.x, r.y, r.t, r.clamped = x, y, now, clamped
    pendingView=v
  end
  local fast=moving or turning or not fix or now-fix.t>.6
  local interval=fast and SOLVE_EVERY_MOVING or SOLVE_EVERY
  if pendingView and now-solvedAt>=interval then
    solvedAt=now
    solve(now,pendingView)
    pendingView=nil
  end
  if now - still > KEEP_STILL then still = now - KEEP_STILL end
  switchTo(nextIndex(now), now)
end


local function update()
  if InCombatLockdown() then DL.Pause(); return end
  if DL.InstanceMap()~=mapId or not FLT.trackingView() then DL.Stop(); return end
  local reason=inspect(saved)
  if reason then
    DL.conflicts=(DL.conflicts or 0)+1
    FLT.yieldTarget=true
    DL.Stop("Tracking changed • "..reason)
    FLT.testEvent("handoff")
    return
  end
  stage="navigation sampling"
  step(GetTime())
end
driver:SetScript("OnUpdate",function()
  if not pcall(update) then DL.Stop("Blocked at "..tostring(stage)) end
end)
local motion = CreateFrame("Frame")
motion:RegisterEvent("PLAYER_STARTED_MOVING")
motion:RegisterEvent("PLAYER_STOPPED_MOVING")
motion:RegisterEvent("PLAYER_LEAVING_WORLD")
motion:SetScript("OnEvent", function(_, event)
  if event == "PLAYER_LEAVING_WORLD" then DL.Stop(); return end
  moving = event == "PLAYER_STARTED_MOVING"
  wipe(avg); wipe(rays)
  still = GetTime(); moveEpoch = moveEpoch + 1
end)

-- start for the instance map id with cb(u, v, z, sigma) on every new position; false when it cannot run

local function start(id,cb,centerU,centerV,mode,resume)
  local missing=checkAPI()
  if missing then return false,missing end
  if InCombatLockdown() then return false,"Combat" end
  if DL.InstanceMap()~=id then return false,"Wrong instance" end
  local ids=FLT.DUNGEON_ANCHORS.maps[id]
  if not ids then return false,"No flight nodes for this map" end
  if resume then
    if resume.map~=id or not FLT.trackingView() then return false,"Atlas changed" end
    mode=resume.pin and "pin" or resume.quest and "borrow" or nil
  end
  if busyUntil and GetTime()<busyUntil then
    DL.conflicts=(DL.conflicts or 0)+1
    return false,"Tracking busy • pause other live locators"
  end
  observed,changed=nil,nil
  local reason,quest,dormant,previousPin=inspect(nil,mode)
  if resume then
    local pin=resume.pin
    if reason or resume.quest~=quest or (pin and (not previousPin or pin.kind~=previousPin.kind or pin.id~=previousPin.id))
        or (not pin and previousPin) then
      return false,"Tracking changed • "..FLT.alias.." probe"
    end
  end
  if reason then return false,reason end
  anchors = {}
  for _, nid in ipairs(ids) do
    local n = FLT.DUNGEON_ANCHORS.nodes[nid]
    if n then anchors[#anchors + 1] = { id = nid, x = n[1], y = n[2], z = n[3] } end
  end
  if #anchors < MIN_READ then return false,"Too few flight nodes" end
  -- Try additional known taxi references only after a prolonged loss.
  local used={}
  for _,node in ipairs(anchors) do used[node.id]=true end
  reserve={}
  for nid,node in pairs(FLT.DUNGEON_ANCHORS.nodes) do
    if not used[nid] then reserve[#reserve+1]={id=nid,x=node[1],y=node[2],z=node[3]} end
  end
  table.sort(reserve,function(x,y) return x.id<y.id end)
  wipe(distanceScale)
  borrowed,inactiveQuest,priorPin=quest,dormant,previousPin
  for k in pairs(stats) do stats[k]=k=="why" and "waiting" or 0 end

  DL.center={DL.C-centerV, DL.C-centerU, 0}
  running, mapId, onFix, fix, cam = true, id, cb, nil, nil
  clampRun = 0
  wipe(avg); wipe(rays)
  local now = GetTime()
  still, solvedAt, current = now, 0, 1
  lastEdge.epoch, DL.edgeSolvedAt = -1, nil
  room.lo, room.hi = nil, nil
  searchAt,turning,pendingView,nSwitch=0,false,nil,0
  DL.startedAt = now
  switchTo(1, now)
  if SuperTrackedFrame and SuperTrackedFrame.GetAlpha and SuperTrackedFrame.SetAlpha and owns(saved) then
    stage="navigation marker"
    markerFrame=SuperTrackedFrame
    markerAlpha=markerFrame:GetAlpha()
    if markerAlpha then markerFrame:SetAlpha(0) end
  end
  driver:Show()
  return true
end

function DL.Resume(id,cb,u,v)
  if not paused or InCombatLockdown() then return end
  local session=paused
  paused=nil
  local ok,reason=DL.Start(id,cb,u,v,nil,session)
  if ok then FLT.testEvent("resumed") end
  return ok,reason
end

function DL.Start(...)
  paused=nil
  if running then return true end
  DL.reason=nil
  stage="startup"
  local ok,started,reason=pcall(start,...)
  if ok and started then return true end
  DL.reason=reason or ("Blocked at "..tostring(stage))
  DL.Stop(DL.reason)
  return false,DL.reason
end

function DL.Stop(reason)
  if paused then DL.reason=reason or "Stopped" end
  paused=nil
  if not running then return end
  DL.reason=reason or "Stopped"
  running,onFix=false,nil
  driver:Hide()
  local last,quest,restorePin=saved,borrowed,priorPin
  saved,borrowed,inactiveQuest,priorPin=nil,nil,nil,nil
  local ok=pcall(function()
    if last and owns(last) then
      C_SuperTrack.ClearSuperTrackedMapPin()
      if quest or restorePin then
        local busy,_,existing=inspect(nil)
        if not busy and (not existing or existing==0) then
          if restorePin then
            C_SuperTrack.SetSuperTrackedMapPin(restorePin.kind,restorePin.id)
          else C_SuperTrack.SetSuperTrackedQuestID(quest) end
        end
      end
    end
  end)
  if not ok then DL.reason="Could not release tracking • check selection" end
  pcall(function()
    if markerFrame and markerAlpha and markerFrame:GetAlpha()==0 then markerFrame:SetAlpha(markerAlpha) end
  end)
  markerFrame,markerAlpha=nil,nil
  FLT.resetFix()
end
-- where the views of the cameras rays = { { x, y, z, yaw, pitch, weight }, ... } cross (least squares on the ground); nil while they
-- look from (nearly) the same side. Returns x, y, z (2 yards below the views at that distance) and the spread of the views (yards).
function DL.Cross(rs)
  local a11, a12, a22, b1, b2, W = 0, 0, 0, 0, 0, 0
  for _, r in ipairs(rs) do
    local dx, dy, w = math.cos(r[4]), math.sin(r[4]), r[6]
    local m11, m12, m22 = 1 - dx * dx, -dx * dy, 1 - dy * dy
    a11, a12, a22 = a11 + w * m11, a12 + w * m12, a22 + w * m22
    b1, b2 = b1 + w * (m11 * r[1] + m12 * r[2]), b2 + w * (m12 * r[1] + m22 * r[2])
    W = W + w
  end
  local det, tr = a11 * a22 - a12 * a12, a11 + a22
  if tr <= 0 or det < 0.04 * tr * tr then return nil end -- (two views 23 degrees apart and more)
  local px, py = (a22 * b1 - a12 * b2) / det, (a11 * b2 - a12 * b1) / det
  local zs, ds = 0, 0
  for _, r in ipairs(rs) do
    local dx, dy, w = math.cos(r[4]), math.sin(r[4]), r[6]
    local t = (px - r[1]) * dx + (py - r[2]) * dy
    if t < -3 then return nil end -- behind a camera: not a crossing of these views
    local ox, oy = r[1] + t * dx - px, r[2] + t * dy - py
    ds = ds + w * (ox * ox + oy * oy)
    zs = zs + w * (r[3] - math.max(t, 0) * math.tan(r[5]) - 2)
  end
  return px, py, zs / W, math.max(0.5, math.sqrt(ds / W))
end
