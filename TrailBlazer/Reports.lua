local _,a=...
local lastReport,session
local function publish()
 local ct=_G.CheckThat
 if type(ct)~="table" or type(ct.ActiveRun)~="function" then return end
 local run=ct.ActiveRun("TrailBlazer")
 a.testing=run and true or false
 if not run then session=nil return end
 local clockNow=GetTime()
 local dl=a.DungeonLocator
 local stats=dl._stats()
 local info=a.metrics()
 local data={instance=a.currentInstance or 0,branch=a.branch,point=a.index,
  following=a.following and 1 or 0,locator=dl.IsRunning() and 1 or 0,
  paused=dl.Paused() and 1 or 0,arrow=a.arrowMode or "off",
  readings=stats.reads,rejects=stats.rejected,solves=stats.solves,
  firstMs=info.firstMs,rate=info.rate,ageMs=info.ageMs,spikes=info.spikes,
  conflicts=dl.conflicts or 0,fixes=info.fixes,
  floor=a.floorID or 0,bosses=0}
 for _ in pairs(a.kills) do data.bosses=data.bosses+1 end
 if ct.Snapshot then ct.Snapshot("TrailBlazer","nav",data) end
 if ct.Report and (session~=run or clockNow-lastReport>=5) then
  session,lastReport=run,clockNow
  for _,key in ipairs({"instance","point","locator","rate","firstMs","spikes","conflicts","bosses"}) do
   ct.Report("TrailBlazer",key,data[key])
  end
 end
end
function a.checkThat()
 if not _G.CheckThat then return end
 local ok=pcall(publish)
 if not ok then a.checkError=true end
end
