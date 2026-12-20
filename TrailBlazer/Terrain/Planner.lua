local _,a=...
local terrain=a.RouteTerrain
local grids={}
local state
local worker=CreateFrame("Frame")
local slice,checks
-- The solver calls this every 128 grid reads, including connectivity checks.
-- Limit work even on clients without the profiler clock.
a.RoutePlanner={}
function a.RoutePlanner:Checkpoint()
 if not state or state.job~=coroutine.running() then return end
 checks=checks+1
 if checks>=16 or (slice and debugprofilestop()-slice>=1.5) then coroutine.yield() end
end

function a.cancelRoute()
 if state then worker:SetScript("OnUpdate",nil) state=nil end
end

local function solve(s)
 local c=s.origin.c
 if not grids[c] then grids[c]=a.RouteTerrainLoaders[c]() end
 local points,_,water,estimate=terrain.Path(grids,s.origin,s.goal,50000,256)
 return points,water,estimate
end

local function advance()
 if InCombatLockdown() then a.cancelRoute() return end
 local s=state
 checks=0
 slice=debugprofilestop and debugprofilestop()
 local ok,points,water,estimate=coroutine.resume(s.job,s)
 if ok and coroutine.status(s.job)~="dead" then return end
 worker:SetScript("OnUpdate",nil)
 s.job=nil
 if ok and points and #points>=2 then
  s.points,s.water,s.estimate=points,water,estimate
 else
  -- Cache a failed search too. Never restart it every tracker tick.
  s.failed=true
 end
end

local function valid(n)
 return not (issecretvalue and issecretvalue(n)) and type(n)=="number" and math.abs(n)<20000
end
local function world(map,x,y)
 if not (C_Map.GetWorldPosFromMapPos and CreateVector2D and x>=0 and x<=1 and y>=0 and y<=1) then return end
 local ok,c,p=pcall(C_Map.GetWorldPosFromMapPos,map,CreateVector2D(x,y))
 if not ok or not valid(c)  or (issecretvalue and issecretvalue(p)) or not p then return end
 local north,west
 if p.GetXY then north,west=p:GetXY() else north,west=p.x,p.y end
 if valid(north) and valid(west) then return {c=c,x=north,y=west} end
end
local function distance(p,q)
 return math.sqrt((p.x-q.x)^2+(p.y-q.y)^2)
end
local function start(map,pos,goal)
 state={map=map,origin=pos,goal=goal,job=coroutine.create(solve)}
 worker:SetScript("OnUpdate",advance)
 return nil,"Planning"
end

-- Input is normalized map coordinates. Output is in north/west world yards.
a.world=world
function a.walkRoute(map,px,py,x,y,targetMap)
 local pos=world(map,px,py)
 local goal=pos and world(targetMap or map,x,y)
 if not goal or not a.RouteTerrainLoaders[goal.c] or pos.c~=goal.c or not coroutine or not coroutine.create then
  a.cancelRoute()
  return nil,"Direct"
 end
 local s=state
 if not s or s.map~=map or s.goal.c~=goal.c or distance(s.goal,goal)>2 then
  return start(map,pos,goal)
 end
 if s.job then return nil,"Planning" end
 if s.failed then
  if distance(s.origin,pos)>80 then return start(map,pos,goal) end
  return nil,"Direct"
 end
 local nx,ny,remaining,offset,nextIndex=terrain.Ahead(s.points,pos,12)
 if offset>32 then return start(map,pos,goal) end
 -- Rejoin at the nearest point before guiding around the next bend.
 local rx,ry=terrain.Ahead(s.points,pos,0)
 if offset>8 then nx,ny=rx,ry end
 local east,north=pos.y-ny,nx-pos.x
 local length=math.sqrt(east*east+north*north)
 if length<.01 then return nil,"Direct" end
 return {east=east/length,north=north/length,yards=remaining+offset,
         pos=pos,rejoin={x=rx,y=ry},points=s.points,nextIndex=nextIndex},
        s.estimate and "Estimated" or (s.water>0 and "Swim" or "Terrain")
end
