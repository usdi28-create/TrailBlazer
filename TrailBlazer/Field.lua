local _,a=...
local C=51200/3
local function dist(x,y) return math.sqrt(x*x+y*y) end
local function clock() return GetTime and GetTime() or 0 end
local function clean(s)
 if not (issecretvalue and issecretvalue(s)) and type(s)=="string" then
  return (s:lower():gsub("[%s%p]",""))
 end
end
local function store()
 a.db.field=a.db.field or {doors={},levels={},offsets={}}
 return a.db.field
end
local outside,arrival
local wings={[189]=true,[229]=true,[329]=true,[429]=true}
function a.rememberDoor()
 if IsInInstance() then return end
 local x,y,_,world=a.read(UnitPosition,"player")
 if a.number(x) and a.number(y) and a.number(world) and (world==0 or world==1) and (x~=0 or y~=0) then
  outside={x=x,y=y,world=world,t=clock()}
 else outside=nil end
end
function a.changeRun(id)
 arrival=nil
 if wings[id] and outside and clock()-outside.t<45 then arrival=outside end
 outside=nil
 a.kills={}
 a.pendingBoss,a.learnTime=nil,nil
 a.goal=nil
 a.floorLabel,a.height,a.floorID=nil,nil,nil
 a.floorClock=nil
 a.lastFix=nil
 a.currentInstance=id
end
a.kills={}
function a.confirmDoor(name)
 local d=a.DUNGEON_MAPS[name]
 if not arrival or not d or d.map~=a.currentInstance or clock()-arrival.t>90 then return end
 local doors=store().doors
 local old=doors[name]
 if not old or old.world~=arrival.world or dist(old.x-arrival.x,old.y-arrival.y)>16 then
  doors[name]={x=arrival.x,y=arrival.y,world=arrival.world,n=1}
 else
  old.n=math.min(10,old.n+1)
  old.x=old.x+(arrival.x-old.x)/old.n
  old.y=old.y+(arrival.y-old.y)/old.n
 end
 arrival=nil
end
local rooms={
 ["Scarlet Monastery: Library"]={"Gallery of Treasures","Huntsman's Cloister"},
 ["Scarlet Monastery: Cathedral"]={"Chapel Gardens","Crusader's Chapel"},
 ["Scarlet Monastery: Armory"]={"Hall of Champions","Training Grounds"},
 ["Scarlet Monastery: Graveyard"]={"Forlorn Cloister","Honor's Tomb"},
 ["Upper Blackrock Spire"]={"The Beast's Lair","Draconic Pinnacle"},
 ["Lower Blackrock Spire"]={"Hordemar City","Tazz'Alaor"},
 ["Stratholme: Undead"]={"Slaughter Square"},
 ["Stratholme: Living"]={"Crusaders' Square"},
}
function a.wing(id,list)
 local room=clean(a.read(GetSubZoneText))
 local best,near,second=nil,math.huge,math.huge
 for _,name in ipairs(list) do
  for _,text in ipairs(rooms[name] or {}) do
   if room==clean(text) then a.confirmDoor(name) return name end
  end
  local p=a.db and store().doors[name]
  if arrival and p and p.world==arrival.world and p.n>=2 then
   local d=dist(p.x-arrival.x,p.y-arrival.y)
   if d<near then second,near,best=near,d,name elseif d<second then second=d end
  end
 end
 if near<=12 and second-near>=8 then return best end
end

-- Learn height at established checkpoints, never from a predicted dot.
local function key(i)
 return "14/"..a.selected.."/"..a.branch.."/"..(a.points[i] and a.points[i].seq or i)
end
function a.level(u,v,z,sigma)
 if not a.data or not a.db then return end
 local now=clock()
 if not a.floorClock or now-a.floorClock>=.5 then
  a.floorClock=now
  local m=a.read(C_Map.GetBestMapForUnit,"player")
  local group=a.number(m) and a.read(C_Map.GetMapGroupID,m)
  local pages=a.number(group) and a.read(C_Map.GetMapGroupMembersInfo,group)
  a.floorLabel,a.floorID=nil,nil
  if type(pages)=="table" and #pages>1 then
   for i,page in ipairs(pages) do
    if page.mapID==m then a.floorID=m a.floorLabel="Floor "..i end
   end
  end
 end
 a.height=a.number(z) and z or nil
 if not a.floorID then a.floorLabel=a.height and ("Z %.0f"):format(z) or nil end
 if not (a.height or a.floorID) or not u or not a.points or (sigma and sigma>2) then return end
 if a.joining or not a.following or (a.detectedFloor and a.detectedFloor~=a.routeFloor()) then return end
 local sample=sigma and a.lastFix and a.lastFix.t or now
 if a.learnTime and sample-a.learnTime<.3 then return end
 a.learnTime=sample
 local levels=store().levels
 for i=math.max(1,a.index-1),a.index do
  local p=a.points[i]
  if p and dist(C-p.y-u,C-p.x-v)<6 then
   local k=key(i)
   local h=levels[k]
   if not h then levels[k]={z=z,n=1,map=a.floorID}
   elseif h.n<30 and (not z or not h.z or math.abs(z-h.z)<5) and (not h.map or h.map==a.floorID) then
    h.n=h.n+1
    if z then h.z=h.z and h.z+(z-h.z)/h.n or z end
    h.map=h.map or a.floorID
   end
  end
 end
end
function a.wrongLevel(i)
 if not a.points or not a.db or not a.db.field then return false end
 local h=a.db.field.levels[key(i)]
 if not h or h.n<3 then return false end
 if h.map and a.floorID then return h.map~=a.floorID end
 return a.height and h.z and math.abs(a.height-h.z)>12
end

-- Explicit landmark calibration stores a bounded local correction per character.
function a.learn(index)
 if index=="reset" then a.db.field=nil a.resetFix() return "Cleared learned doors, heights and offsets." end
 local p=a.points and a.points[tonumber(index) or a.index]
 local fix=a.lastFix
 if (a.detectedFloor and a.detectedFloor~=a.routeFloor()) or not p or not fix or not a.DungeonLocator.IsRunning() or clock()-fix.t>.6 or fix.sigma>3 then
  return "Stand at a checkpoint with a fresh estimate under 3 yd."
 end
 local speed=a.read(GetUnitSpeed,"player")
 if a.number(speed) and speed>0 then return "Stop moving before calibrating." end
 local du,dv=C-p.y-fix.u,C-p.x-fix.v
 if dist(du,dv)>8 then return "Checkpoint more than 8 yd away. No correction saved." end
 local offsets=store().offsets
 local k=key(tonumber(index) or a.index)
 local old=offsets[k]
 local n=math.min(8,(old and old.n or 0)+1)
 offsets[k]={n=n,page=a.routeFloor(),name=a.selected,u=fix.u,v=fix.v,z=fix.z,
  du=du/n+(old and old.du or 0)*(1-1/n),dv=dv/n+(old and old.dv or 0)*(1-1/n)}
 a.resetFix()
 return "Checkpoint correction saved for this character."
end
function a.correct(u,v,z)
 if not a.db.field then return u,v end
 local nearest,range=nil,32
 for _,p in pairs(a.db.field.offsets) do
  if p.name==a.selected and (p.page==a.routeFloor() or (not p.page and a.data.map==389)) and (not p.z or not z or math.abs(p.z-z)<8) then
   local d=dist(p.u-u,p.v-v)
   if d<range then nearest,range=p,d end
  end
 end
 if nearest then
  local w=1-range/32
  return u+w*nearest.du,v+w*nearest.dv
 end
 return u,v
end
function a.corridor(u,v,sigma)
 if not (a.following and a.points and not a.joining and not a.manual and sigma and sigma<=3) then return u,v end
 local fix=a.lastFix
 if not fix then return u,v end
 if fix.walk~=a.points then
  fix.walk=a.points
  fix.leg=a.nearestLeg(a.points,u,v)
 end
 local leg=fix.leg
 if not leg or leg.gap<6 or math.abs(leg.index-a.index)>1 or leg.dist>3 or a.wrongLevel(leg.index) then return u,v end
 if dist(u-leg.u,v-leg.v)>3 then return u,v end
 local w=math.min(.45,.75/math.max(.01,dist(u-leg.u,v-leg.v)),sigma/5)
 return u+(leg.u-u)*w,v+(leg.v-v)*w
end

-- Only follow recorded edges. A boss on a different walk requires rejoining it.
local function goalFor(boss,branch)
 local target=a.data.bosses[boss]
 local walk=a.walk(a.data,branch)
 if not target or not walk or target.page~=a.data.routes[branch].page then return end
 local at,best=nil,math.huge
 for i,p in ipairs(walk) do
  local d=dist(C-p.y-target[2],C-p.x-target[3])
  if d<best then at,best=i,d end
 end
 if best>45 then return end
 return {boss=boss,index=at,branch=branch,miss=best,walk=walk}
end
function a.routeTo(arg,automatic)
 local number=tonumber(arg)
 if arg=="reset" then
  a.goal=nil
  a.manualFloor=nil
  a.points=a.walk(a.data,a.branch)
  a.reversed=false
  a.index=1
  a.startJoin()
  a.following=a.points~=nil and a.instance()==a.data.map
  a.open()
  return "Full walk restored"
 end
 if arg=="next" then
  for i,b in ipairs(a.data.bosses) do
   if not a.kills[b[1]] then
    for j in ipairs(a.data.routes) do if goalFor(i,j) then number=i break end end
    if number then break end
   end
  end
  if not number then return "No remaining boss with a recorded walk" end
 end
 if not number or not a.data.bosses[number] then return "Use "..a.alias.." route <boss number>, next or reset" end
 local best
 for j in ipairs(a.data.routes) do
  local goal=goalFor(number,j)
  if goal and (not best or goal.miss<best.miss) then best=goal end
 end
 if not best then return "No recorded walk near that boss" end
 local idx=best.index
 if idx==1 then
  local reverse={}
  for k=#best.walk,1,-1 do reverse[#reverse+1]=best.walk[k] end
  best.walk=reverse
  best.index=#reverse
 else
  for k=#best.walk,idx+1,-1 do best.walk[k]=nil end
 end
 a.branch,a.points,a.index,a.reversed=best.branch,best.walk,1,idx==1
 a.goal=number
 a.manualFloor=nil
 a.startJoin()
 a.following=a.instance()==a.data.map
 if not automatic then a.open() end
 return ("Segment %d • ends %.0f yd from %s"):format(a.branch,best.miss,a.data.bosses[number][1])
end

function a.recordBoss(name)
 if not a.data or a.instance()~=a.data.map then return end
 local lookup=clean(name)
 if not lookup or lookup=="" then return end
 for i,b in ipairs(a.data.bosses) do
  if clean(b[1])==lookup and not a.kills[b[1]] then
   a.kills[b[1]]=true
   a.testEvent("kill",i)
   local nextBoss
   for offset=1,#a.data.bosses do
    local j=(i-1+offset)%#a.data.bosses+1
    if not a.kills[a.data.bosses[j][1]] then nextBoss=j break end
   end
   a.pendingBoss={name=b[1],nextBoss=nextBoss,selected=a.selected,advance=a.goal==i}
   return true
  end
 end
end
function a.progressBoss()
 local pending=a.pendingBoss
 if not pending or InCombatLockdown() then return end
 a.pendingBoss=nil
 if pending.selected~=a.selected then return end
 local n=pending.nextBoss
 local status=n and ("Next • "..a.data.bosses[n][1]) or "All listed bosses defeated"
 if pending.advance and n and a.following and not a.manual then
  status=a.routeTo(tostring(n),true)
  if a.goal==n then a.testEvent("advanced",n) end
 elseif not a.points and n then a.index=n end
 a.refresh()
 print("|cff57e6d5TrailBlazer|r • "..pending.name.." defeated • "..status)
end
