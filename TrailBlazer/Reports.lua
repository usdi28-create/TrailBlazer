local _,a=...
-- All recording is opt-in through a CheckThat run for this addon.
local session,lastReport,lastSample,zone,station,lowFPS,startKB,elapsed,gaps,stale
local function active()
 local ct=_G.CheckThat
 if type(ct)=="table" and type(ct.ActiveRun)=="function" then
  return ct.ActiveRun("TrailBlazer"),ct
 end
end
local function send(ct,key,value)
 if ct.Report and ct.Report("TrailBlazer",key,value)==false then a.checkError=true end
end
local function event(key,value)
 local run,ct=active()
 if run then send(ct,key,value or 1) end
end
function a.testEvent(key,value)
 if _G.CheckThat and not pcall(event,key,value) then a.checkError=true end
end
local function reset(run,id,t)
 session,zone,lastSample=run,id,t
 lastReport,station,lowFPS,startKB=nil,nil,nil,nil
 elapsed,gaps,stale=0,0,false
end
local function distance(x,y) return math.sqrt(x*x+y*y) end
-- Compare an uncorrected estimate with a manually identified route point.
-- This never writes calibration data or changes the current route.
function a.benchmark(arg)
 local i=tonumber(arg)
 local p=a.points and a.points[i]
 local fix=a.lastFix
 local speed=a.read(GetUnitSpeed,"player")
 if not (p and a.following and a.instance()==a.data.map and a.DungeonLocator.IsRunning()
   and fix and GetTime()-fix.t<.6 and a.number(speed) and speed==0) then
  return "Stand still with a fresh estimate at a numbered point on your active walk."
 end
 local c=51200/3
 local d=distance(c-p.y-fix.u,c-p.x-fix.v)
 local result=("point=%d offsetYd=%.2f sigmaYd=%.2f"):format(i,d,fix.sigma)
 a.testEvent("landmark",result)
 return result.." • route reference only"
end
-- Separate the outdoor snapshot so neither table reaches CheckThat’s key limit.
local function outdoor()
 local f=a.outside
 local shown=f:IsShown()
 local db=a.db
 local loaded=(C_AddOns and C_AddOns.IsAddOnLoaded) or IsAddOnLoaded
 local d={terrain=shown and (f.surfaceCount or 0)>0 and 1 or 0,services=0,open=shown and 1 or 0,full=shown and f.full and 1 or 0,
  zoomPct=shown and math.floor(100*(f.zoom or 1)+.5) or 0,
  tiles=shown and ((f.surfaceCount or 0)>0 and f.surfaceCount or f.tileCount) or 0,pins=shown and f.count or 0,
  search=0,targets=0,returns=0,goal=0,queued=#db.queue,
  quests=db.filters and db.filters.Objective and 0 or 1,key=db.mapKey==false and 0 or 1,
  questie=a.read(loaded,"Questie") and 1 or 0,eui=a.read(loaded,"EllesmereUI") and 1 or 0,
  width=shown and math.floor(f:GetWidth()) or 0,height=shown and math.floor(f:GetHeight()) or 0}
 for i=1,d.pins do
  local kind=f.pins[i].data.kind
  if kind=="Search" then d.search=d.search+1
  elseif kind=="Objective" or kind=="Loot" then d.targets=d.targets+1
  elseif kind=="Turn-in" then d.returns=d.returns+1
  elseif kind=="Destination" then d.goal=1
  elseif kind~="Available" then d.services=d.services+1 end
 end
 return d
end
local function publish()
 local run,ct=active()
 a.testing=run and true or false
 if not run then session=nil station=nil return end
 local t=GetTime()
 local id=a.currentInstance or 0
 if session~=run or zone~=id then reset(run,id,t) end
 local dl=a.DungeonLocator
 local stats=dl._stats()
 local info=a.metrics()
 local running=dl.IsRunning()
 local fix=a.lastFix
 local speed=a.read(GetUnitSpeed,"player")
 local fps=a.read(GetFramerate)
 if not a.number(fps) or fps<=0 then fps=-1 else
  fps=math.floor(fps+.5)
  lowFPS=math.min(lowFPS or fps,fps)
 end
 local dt=t-lastSample
 lastSample=t
 local fresh=running and fix and t-fix.t<.6
 if running and dt>0 and dt<=2 then elapsed=elapsed+dt end
 if running and not fresh and not stale and info.fixes>0 then gaps=gaps+1 end
 stale=running and not fresh
 if fresh and a.number(speed) and speed==0 then
  if not station or station.start~=dl.startedAt or dt>2 then
   station={start=dl.startedAt,t=t,u=fix.u,v=fix.v,peak=0}
  end
  station.peak=math.max(station.peak,distance(fix.u-station.u,fix.v-station.v))
 else station=nil end
 local data={instance=id,branch=a.branch,point=a.index,selected=a.selected,
  following=a.following and 1 or 0,locator=running and 1 or 0,
  paused=dl.Paused() and 1 or 0,arrow=a.arrowMode or "off",
  readings=stats.reads,rejects=stats.rejected,solves=stats.solves,
  firstMs=info.firstMs,rate=info.rate,ageMs=info.ageMs,spikes=info.spikes,
  conflicts=dl.conflicts or 0,fixes=info.fixes,
  floor=a.floorID or 0,viewFloor=a.pageIndex or 0,locked=a.manualFloor and 1 or 0,
  zoom=a.zoom or 1,panned=(a.panX or 0)~=0 and 1 or (a.panY or 0)~=0 and 1 or 0,bosses=0,goal=a.goal or 0,joining=a.joining and 1 or 0,
  reversed=a.reversed and 1 or 0,position=a.hasPosition and not InCombatLockdown() and 1 or 0,
  arrowOnly=a.arrowOnly and 1 or 0,automatic=a.automatic and 1 or 0,
  compact=a.compact and 1 or 0,launcher=a.launcher and 1 or 0,
  fresh=fresh and 1 or 0,still=station and math.floor(t-station.t) or 0,
  moving=a.number(speed) and speed>0 and 1 or 0,seconds=math.floor(elapsed),
  fps=fps,gaps=gaps,errors=a.reported and 1 or 0}
 for _ in pairs(a.kills) do data.bosses=data.bosses+1 end
 if ct.Snapshot and ct.Snapshot("TrailBlazer","nav",data)==false then a.checkError=true end
 local out=id==0 and a.outside and outdoor()
 if a.outside and ct.Snapshot and ct.Snapshot("TrailBlazer","outdoor",out or {})==false then a.checkError=true end
 if not lastReport or t-lastReport>=5 then
  if out then
   send(ct,"viewport",("a20 %dx%d zoom=%d full=%d tiles=%d pins=%d key=%d terrain=%d"):format(
    out.width,out.height,out.zoomPct,out.full,out.tiles,out.pins,out.key,out.terrain))
   send(ct,"markers",("search=%d targets=%d turns=%d goal=%d Questie=%d EUI=%d"):format(
    out.search,out.targets,out.returns,out.goal,out.questie,out.eui))
  end
  lastReport=t
  -- Use the client's cached value only. Never force a global memory scan.
  local kb=a.read(GetAddOnMemoryUsage or (C_AddOns and C_AddOns.GetAddOnMemoryUsage),"TrailBlazer")
  if not a.number(kb) or kb<=0 then kb=-1 else kb=math.floor(kb) startKB=startKB or kb end
  local zoom=a.read(GetCameraZoom)
  send(ct,"timing",("t=%d firstMs=%d hz=%.1f ageMs=%d gaps=%d spikes=%d"):format(math.floor(t),info.firstMs,info.rate,info.ageMs,gaps,info.spikes))
  send(ct,"quality",("sigmaYd=%.2f driftYd=%.2f stillSec=%d zoom=%.1f"):format(
   fresh and fix.sigma or -1,station and station.peak or -1,data.still,a.number(zoom) and zoom or -1))
  send(ct,"load",("sec=%d fps=%d minFPS=%d KB=%d deltaKB=%d conflicts=%d"):format(
   data.seconds,fps,lowFPS or -1,kb,startKB and kb-startKB or -1,data.conflicts))
  send(ct,"solver",("fits=%d zoomSamples=%d solves=%d rejects=%d"):format(
   stats.motionFits or 0,stats.calibrations or 0,stats.solves or 0,stats.rejected or 0))
 end
end
function a.checkThat()
 if not _G.CheckThat then return end
 if not pcall(publish) then a.checkError=true end
end
