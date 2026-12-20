local _,a=...
local dl=a.DungeonLocator
local last
function a.resetFix()
 last=nil
 a.lastBearing=nil
 a.lastFix=nil
end
function a.release()
 a.automatic=nil
 dl.Stop()
 a.resetFix()
end
local function accept(u,v,z,sigma,lag)
 local b=a.data.bounds
 if not dl.IsRunning() or not a.number(u) or not a.number(v) or not a.number(sigma)
  or sigma<0 or sigma>20 or u<b[1] or u>b[3] or v<b[2] or v>b[4] then return end
 last=last or {map=a.data.map,bounds=b}
 local rawU,rawV=u,v
 u,v=a.correct(u,v,z)
 if a.motion.sample(last,u,v,GetTime(),sigma,a.read(GetUnitSpeed,"player"),lag) then
  a.lastFix={u=rawU,v=rawV,t=last.t,z=z,sigma=sigma}
 end
end
function a.velocity()
 if last and last.consistent and GetTime()-last.t<.6 then return -last.dy,-last.dx end
 return 0,0
end
function a.metrics()
 if not last then return {firstMs=-1,ageMs=-1,rate=0,spikes=0,fixes=0} end
 local t=GetTime()
 return {firstMs=math.floor((last.first-dl.startedAt)*1000+.5),ageMs=math.floor((t-last.t)*1000),
  rate=math.floor(10*(last.count-1)/math.max(.001,t-last.first)+.5)/10,spikes=last.outliers or 0,fixes=last.count}
end
function a.motionReport()
 if not last then return "Waiting for position" end
 local t=GetTime()
 local _,_,uncertainty=a.motion.predict(last,t)
 return ("First %.2fs • %.1f fixes/s • age %.2fs • uncertainty %.2f yd • spikes %d"):format(
  last.first-dl.startedAt,(last.count-1)/math.max(.001,t-last.first),t-last.t,uncertainty,last.outliers or 0)
end
function a.locate(mode)
 if mode=="off" then a.autoHeld=true a.release() return "Locator off" end
 if dl.IsRunning() then
  if mode=="pin" or mode=="borrow" then return "Locator already running" end
  a.autoHeld=true a.release() return "Locator off"
 end
 if a.instance()~=a.data.map then return "Open your current instance first." end
 a.autoHeld,a.yieldTarget,a.automatic=nil,nil,nil
 if a.unit("player",a.data.map) then return "Live coordinates available." end
 if not a.arrowOnly then a.showAtlas() end
 local b=a.data.bounds
 local started,reason=dl.Start(a.data.map,accept,(b[1]+b[3])/2,(b[2]+b[4])/2,mode)
 if not started then
  a.release()
  return reason
 end
 if mode=="pin" then return "Locating • use Release to stop tracking" end
 return "Estimating position • use Release to stop tracking."
end
-- Only measured positions control checkpoints. Prediction is for the dot alone.
function a.position(id)
 a.nativePosition=false
 if id~=a.data.map then a.release() return end
 local u,v,z,src=a.unit("player",id)
 if u then
  a.nativePosition=true
  if dl.IsRunning() or dl.Paused() then a.release() end
  a.level(u,v,z)
  return u,v,src,u,v
 end
 if dl.Paused() then
  local b=a.data.bounds
  local resumed=dl.Resume(id,accept,(b[1]+b[3])/2,(b[2]+b[4])/2)
  if not resumed then a.yieldTarget=true end
 end
 local x,y,source,gu,gv,sigma,age=a.estimate()
 a.level(gu,gv,gu and a.lastFix and a.lastFix.z,sigma)
 return x,y,source,gu,gv,sigma,age
end
function a.estimate()
 if not dl.IsRunning() or not last then return end
 local now=GetTime()
 local age=now-last.t
 if age>5 then a.resetFix() return end
 local x,y,sigma=a.motion.predict(last,now,a.read(GetUnitSpeed,"player"))
 if age>=.6 then
  if age+last.lag<last.horizon then return x,y,"Predicting",nil,nil,sigma,age end
  return x,y,"Last known",nil,nil,sigma,age
 end
 if last.stable and sigma<=8 then return x,y,"Estimated",last.u,last.v,sigma end
 return x,y,"Estimated",nil,nil,sigma
end

-- Observe the shared target before using it. A new selection during
-- navigation belongs to the user until the tracker is idle again.
local observedKind,observedPin,since,count,retry
function a.resetAuto()
 observedKind,observedPin,since,count,retry=nil,nil,nil,0,0
end
a.resetAuto()
function a.autoLocate(id)
 if dl.IsRunning() or dl.Paused() or InCombatLockdown() or a.autoHeld or a.db.autoLocate==false
  or not id or id~=a.data.map or not a.trackingView() or not (a.following or a.confirmedMap==a.selected)
  or not a.DUNGEON_ANCHORS.maps[id] or a.nativePosition or a.read(UnitIsDeadOrGhost,"player") then
  a.resetAuto()
  return
 end
 dl.Observe()
 local now=GetTime()
 local kind,pin=a.read(C_SuperTrack and C_SuperTrack.GetSuperTrackedMapPin)
 if not a.number(pin) or pin<=0 then kind,pin=0,0
 elseif not a.number(kind) then return end
 if kind~=observedKind or pin~=observedPin then
  observedKind,observedPin,since,count=kind,pin,now,1
  return
 end
 count=count+1
 if count<4 or now-since<.5 or now<retry then return end
 retry=now+2
 local b=a.data.bounds
 local mode=pin>0 and not a.yieldTarget and "pin" or nil
 local started=dl.Start(id,accept,(b[1]+b[3])/2,(b[2]+b[4])/2,mode)
 if started then
  a.yieldTarget=nil
  a.automatic=true
  a.resetAuto()
  a.testEvent("automatic")
 end
end
