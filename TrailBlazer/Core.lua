local _,a=...
a.colors={ink={.105,.066,.058},cedar={.245,.125,.09},teal={.035,.295,.28},
 ochre={1,.755,.36},turquoise={.34,.90,.84},sand={1,.928,.80},rust={.72,.34,.19}}
function a.paint(t,c,alpha) t:SetColorTexture(c[1],c[2],c[3],alpha or 1) end
function a.read(f,...)
 if type(f)~="function" then return end
 local ok,x,y,z,w=pcall(f,...)
 if ok then return x,y,z,w end
end
function a.number(x)
 return not (issecretvalue and issecretvalue(x)) and type(x)=="number" and x==x and math.abs(x)<10000000
end
local maps=a.DUNGEON_MAPS
for name,pages in pairs(a.pages) do
 local d=maps[name] or {map=pages.map}
 maps[name]=d
 d.pages,d.bosses=pages,pages.bosses
 d.entrance=d.entrance or pages.start
 if name~="Ragefire Chasm" then
  pages.paths.approx=pages.approx
  a.DUNGEON_ROUTES[name]=pages.paths
 else a.DUNGEON_ROUTES[name][1].page=1 end
end
a.names={}
local matches={}
local C=51200/3
for name,d in pairs(maps) do
 d.name=name
 d.routes=a.DUNGEON_ROUTES[name] or {}
 d.raid=d.map==2981 or d.map==3052 or d.map==249
 local x,y,u,v=math.huge,math.huge,-math.huge,-math.huge
 local function include(i,j)
  x,y=math.min(i,x),math.min(j,y)
  u,v=math.max(i,u),math.max(j,v)
 end
 if #d.pages>1 or not d.bounds then
  for _,page in ipairs(d.pages) do
   local l,t,r,b=unpack(page.bounds)
   include(l,t) include(r,b)
  end
 end
 if d.bounds then include(d.bounds[1],d.bounds[2]) include(d.bounds[3],d.bounds[4]) end
 for _,p in ipairs(d.routes) do
  for i=2,#p-1,2 do include(p[i],p[i+1]) end
 end
 for _,b in ipairs(d.bosses) do include(b[2],b[3]) end
 d.bounds={x-8,y-8,u+8,v+8}
 matches[d.map]=matches[d.map] or {}
 table.insert(matches[d.map],name)
 table.insert(a.names,name)
end
table.sort(a.names)
function a.instance()
 local inside,kind=IsInInstance()
 if not inside or (kind~="party" and kind~="raid") then return end
 local _,_,_,_,_,_,_,id=GetInstanceInfo()
 if a.number(id) then return id end
end
function a.detect(id)
 local list=matches[id]
 if not list then return end
 if #list==1 then return list[1] end
 -- Shared map IDs need an explicit wing name or a unique position match.
 for _,api in ipairs({"GetSubZoneText","GetRealZoneText","GetInstanceInfo"}) do
  local zone=a.read(_G[api])
  if not (issecretvalue and issecretvalue(zone)) and type(zone)=="string" and zone~="" then
   for _,name in ipairs(list) do
    local wing=name:match(": (.+)$")
    if zone==name or (wing and (zone==wing or zone=="The "..wing)) then a.confirmDoor(name) return name end
   end
  end
 end
 local n,w,_,world=a.read(UnitPosition,"player")
 if not (a.number(n) and a.number(w) and a.number(world) and world==id) then return a.wing(id,list) end
 local found
 for _,name in ipairs(list) do
  local b=maps[name].bounds
  if C-w>=b[1] and C-w<=b[3] and C-n>=b[2] and C-n<=b[4] then
   if found then return a.wing(id,list) end
   found=name
  end
 end
 if found then a.confirmDoor(found) return found end
 return a.wing(id,list)
end
local function inAtlas(u,v)
 local b=a.data and a.data.bounds
 return b and u>=b[1] and u<=b[3] and v>=b[2] and v<=b[4]
end
function a.unit(unit,id)
 local n,w,z,world=a.read(UnitPosition,unit)
 if a.number(n) and a.number(w) and a.number(world) and world==id and
    (n~=0 or w~=0) and inAtlas(C-w,C-n) then
  return C-w,C-n,a.number(z) and z or nil,"World"
 end
 -- Only accept native map coordinates converted by the client into this
 -- instance's engine space. A floor's texture need not match atlas bounds.
 local m=a.read(C_Map.GetBestMapForUnit,unit)
 if not a.number(m) then return end
 local p=a.read(C_Map.GetPlayerMapPosition,m,unit)
 if (issecretvalue and issecretvalue(p)) or not p then return end
 local x,y=a.read(p.GetXY,p)
 if not a.number(x) or not a.number(y) or (x==0 and y==0) then return end
 local pos=a.world(m,x,y)
 if pos and pos.c==id and (pos.x~=0 or pos.y~=0) and inAtlas(C-pos.y,C-pos.x) then
  return C-pos.y,C-pos.x,nil,"Map"
 end
end
function a.probe()
 local id=a.instance()
 local map=a.read(C_Map.GetBestMapForUnit,"player")
 local n,w,z,m=a.read(UnitPosition,"player")
 local function value(v) return a.number(v) and ("%.1f"):format(v) or "n/a" end
 local p=a.number(map) and a.read(C_Map.GetPlayerMapPosition,map,"player")
 local x,y
 if not (issecretvalue and issecretvalue(p)) and p then x,y=a.read(p.GetXY,p) end
 local source=id and a.data.map==id and select(4,a.unit("player",id))
 print("TrailBlazer • native coordinates: "..(source or "none"))
 print("TrailBlazer • "..(a.floorLabel or "Floor unknown").." • tracker conflicts "..(a.DungeonLocator.conflicts or 0))
 if a.joinHint then print("TrailBlazer • "..a.joinHint) end
 if a.DungeonLocator.IsRunning() then print("TrailBlazer • "..a.motionReport()) end
 local stats=a.DungeonLocator._stats()
 print(("TrailBlazer • motion fits %d • zoom samples %d • extra nodes %d • CheckThat %s"):format(
  stats.motionFits or 0,stats.calibrations or 0,stats.extraNodes or 0,a.checkError and "error" or a.testing and "active" or "idle"))
 print(("TrailBlazer • locator %s • readings %d • solves %d • rejects %d"):format(
  a.DungeonLocator.IsRunning() and "on" or a.DungeonLocator.Paused() and "combat pause" or "off",stats.reads,stats.solves,stats.rejected))
 print("TrailBlazer • "..a.DungeonLocator.Report().." • arrow "..(a.arrowMode or "off"))
 local build=GetBuildInfo and select(2,GetBuildInfo())
 print("TrailBlazer • build "..tostring(build or "?").." • instance "..value(id).." • UI map "..value(map))
 print("North "..value(n).."  West "..value(w).."  Z "..value(z).."  World "..value(m).."  Map XY "..(a.number(x) and a.number(y) and ("%.2f %.2f"):format(100*x,100*y) or "n/a"))
end
-- A branch is a separate recorded walk. Never connect nearby lines across floors.
function a.walk(d,branch)
 local l=d.routes[branch]
 if not l then return end
 local points={}
 for i=2,#l-1,2 do
  points[#points+1]={x=C-l[i+1],y=C-l[i],c=d.map,seq=i/2}
 end
 if #points>1 then return points end
end
-- Compare projected distances along the selected walk. Adjacent edges
-- share a corner, but a second pass through a crossing can be much later.
function a.nearestLeg(points,u,v,levels)
 local x,y=C-v,C-u
 local best,distances=nil,{}
 for i=2,#points do
  local p,q=points[i-1],points[i]
  local dx,dy=q.x-p.x,q.y-p.y
  local len=dx*dx+dy*dy
  if len>0 and not (levels and a.wrongLevel(i) and a.wrongLevel(i-1)) then
   local t=math.max(0,math.min(1,((x-p.x)*dx+(y-p.y)*dy)/len))
   local rx,ry=p.x+t*dx,p.y+t*dy
   local dist=math.sqrt((x-rx)^2+(y-ry)^2)
   distances[i]=dist
   if not best or dist<best.dist then
    best={index=i,dist=dist,u=C-ry,v=C-rx,gap=math.huge}
   end
  end
 end
 if best then
  for i,d in pairs(distances) do
   if math.abs(i-best.index)>1 then best.gap=math.min(best.gap,d-best.dist) end
  end
 end
 return best
end
function a.joinRoute(u,v,sigma)
 local first=a.points[1]
 if not a.wrongLevel(1) and (C-v-first.x)^2+(C-u-first.y)^2<81 then
  a.index=1
  a.endJoin()
  return
 end
 local leg=a.nearestLeg(a.points,u,v,true)
 if not leg then return "Select a checkpoint" end
 local i=leg.index
 if leg.dist+(sigma or 0)>14 then
  a.showJoin(leg)
  return ("Path %d–%d • %.0f yd away"):format(i-1,i,leg.dist)
 end
 if leg.gap<math.max(4,2*(sigma or 0)) then
  a.showJoin(nil)
  return "Paths overlap • click a checkpoint"
 end
 a.index=i
 a.endJoin()
 a.refresh()
end
function a.follow(points,u,v,index)
 local p={x=C-v,y=C-u}
 local function distance(i)
  local q=points[i]
  return math.sqrt((p.x-q.x)^2+(p.y-q.y)^2)
 end
 -- Limit forward progress at crossings and out-and-back loops.
 while index<#points and not a.wrongLevel(index) and distance(index)<9 do index=index+1 end
 if a.wrongLevel(index) and distance(index)<12 then return index,nil,"Check floor • height mismatch" end
 local dist=distance(index)
 if dist<9 then return index,nil,"End of segment" end
 local q=points[index]
 local prev=points[index-1] or q
 local dx,dy=q.x-prev.x,q.y-prev.y
 local t=math.max(0,math.min(1,((p.x-prev.x)*dx+(p.y-prev.y)*dy)/math.max(1,dx*dx+dy*dy)))
 local rx,ry=prev.x+t*dx,prev.y+t*dy
 local off=math.sqrt((p.x-rx)^2+(p.y-ry)^2)
 if off>35 then return index,nil,"Finding route",true end
 local yards=dist
 for i=index+1,#points do
  local b,c=points[i-1],points[i]
  yards=yards+math.sqrt((b.x-c.x)^2+(b.y-c.y)^2)
 end
 return index,{east=(p.y-q.y)/dist,north=(q.x-p.x)/dist,yards=yards,pos=p,
   points=points,rejoin=p,nextIndex=index},"Live • 2D"
end
function a.outdoor(goal)
 local m=a.read(C_Map.GetBestMapForUnit,"player")
 if not a.number(m) then return nil,"Map unavailable" end
 local p=a.read(C_Map.GetPlayerMapPosition,m,"player")
 if (issecretvalue and issecretvalue(p)) or not p then return nil,"Position unavailable" end
 local x,y=a.read(p.GetXY,p)
 if not a.number(x) or not a.number(y) then return nil,"Position unavailable" end
 local from,to=a.world(m,x,y),a.world(goal.map,goal.x,goal.y)
 local east,north
 if from and to and from.c==to.c then
  east,north=from.y-to.y,to.x-from.x
 elseif m==goal.map then
  local w,h=a.read(C_Map.GetMapWorldSize,m)
  if not(a.number(w) and a.number(h)) or w<=0 or h<=0 then return nil,"Map scale unavailable" end
  east,north=(goal.x-x)*w,(y-goal.y)*h
 else return nil,"Travel to the destination continent" end
 local yards=math.sqrt(east^2+north^2)
 if yards<7 then return nil,"Arrived" end
 local route,mode=a.walkRoute(m,x,y,goal.x,goal.y,goal.map)
 if mode=="Direct" then
  return {east=east/yards,north=north/yards,yards=yards},"Bearing only"
 end
 return route,mode
end
