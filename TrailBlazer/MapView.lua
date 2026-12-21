local _,a=...
local paper={
 [1030651]="hallofthanes",[1029991]="ruinsoflordaeron",[1029981]="excavationsite",
 [1029591]="dalaran",[1029592]="dalaran_underbelly",[1029701]="drownedcity",
 [1029702]="drownedcity_atalbyzal",[1030391]="kroldok",[1029941]="alcazprison",
 [1029942]="alcazprison_maximumsecurity",[1030011]="shapersterrace",
 [1029741]="blackmawhold",[1029742]="blackmawhold_festeringgrotto",
 [1029743]="blackmawhold_fallengrove",[1029744]="blackmawhold_elders",
 [1029745]="blackmawhold_burrow",[1029746]="blackmawhold_forbiddenmagic",
}
function a.paperFile(page,talus)
 if not paper[page.id] or talus and page.id~=1030011 then return end
 local loaded=a.read(C_AddOns and C_AddOns.IsAddOnLoaded or IsAddOnLoaded,"MapWise")
 if loaded then
  return "Interface\\AddOns\\MapWise\\Textures\\PaperInstances\\"..(talus and "shapersterrace_talus" or paper[page.id])
 end
end
function a.resetView()
 a.zoom,a.panX,a.panY=1,0,0
 a.paper=nil
end
function a.resetPages()
 a.manualFloor,a.detectedFloor,a.pageIndex,a.floorSample=nil,nil,nil,nil
 a.resetView()
end
function a.routeFloor()
 local p=a.data.routes[a.branch]
 local boss=a.data.bosses[a.index]
 return p and p.page or boss and boss.page or 1
end
function a.usePageRoute(branch)
 local path=a.data.routes[branch]
 if not path then return end
 a.branch,a.index,a.goal,a.reversed=branch,1,nil,false
 a.points=a.walk(a.data,branch)
 a.following=a.instance()==a.data.map
 a.manualFloor=nil
 a.startJoin()
 a.refresh()
end
function a.viewFloor()
 return a.manualFloor or a.detectedFloor or a.routeFloor()
end
function a.setFloor(n)
 if n and not a.data.pages[n] then return end
 a.manualFloor=n
 a.resetView()
 a.refresh()
end
-- Prefer exact map IDs, then unique room names. Do not guess by height
-- alone or by nearest path where two stacked rooms share a footprint.
function a.sampleFloor(id)
 local pages=a.data.pages
 if id~=a.data.map or #pages<2 then return end
 local now=GetTime and GetTime() or 0
 if a.floorSample and now-a.floorSample<.5 then return end
 a.floorSample=now
 local map=a.read(C_Map.GetBestMapForUnit,"player")
 local found
 if a.number(map) then
  for i,p in ipairs(pages) do if p.id<1000000 and p.id==map then found=i break end end
 end
 local room=a.read(GetSubZoneText)
 if not found and not (issecretvalue and issecretvalue(room)) and type(room)=="string" then
  local n=pages.rooms[room]
  if n and n>0 then found=n end
 end
 -- Only advance onto the adjacent main walk after reaching a transition.
 -- An explicit boss, side walk, reversal or manual choice takes precedence.
 local path=a.data.routes[a.branch]
 local nextPath=a.data.routes[a.branch+1]
 if found and a.following and a.points and not a.manualFloor and not a.goal and not a.reversed
  and not a.manual and not a.joining and path and path[1]==1 and nextPath and nextPath[1]==1
  and found~=path.page and found==nextPath.page and a.index==#a.points then
  a.detectedFloor=found
  a.usePageRoute(a.branch+1)
  return
 end
 if found~=a.detectedFloor then
  a.detectedFloor=found
  if not a.manualFloor then a.refresh() end
 end
end
function a.planView()
 local page=a.viewFloor()
 if page~=a.pageIndex then a.resetView() a.pageIndex=page end
 local p=a.data.pages[page]
 local x,y,r,b=unpack(p.bounds)
 a.viewScale=math.min(500/(r-x),321/(b-y))*a.zoom
 a.centerX,a.centerY=(x+r)/2,(y+b)/2
 return p
end
function a.xy(u,v)
 return (u-a.centerX)*a.viewScale+a.panX,(a.centerY-v)*a.viewScale+a.panY
end
function a.pan(x,y)
 local dx,dy=269*(a.zoom-1),181*(a.zoom-1)
 a.panX=math.max(-dx,math.min(dx,x))
 a.panY=math.max(-dy,math.min(dy,y))
end
function a.zoomAt(delta,x,y)
 if a.paper then return end
 local old=a.zoom
 a.zoom=math.min(5,math.max(1,old*1.25^delta))
 a.pan(x+(a.panX-x)*a.zoom/old,y+(a.panY-y)*a.zoom/old)
 a.refresh()
end
function a.onPage(i) return not a.paper and i==a.pageIndex end
function a.livePage()
 return not a.paper and a.pageIndex==(a.detectedFloor or a.routeFloor())
end
a.resetPages()
