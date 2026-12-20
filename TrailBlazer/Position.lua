local _,a=...
local dl=a.DungeonLocator
local last,x,y
function a.resetFix()
 last,x,y=nil,nil,nil
 a.lastBearing=nil
end
function a.release()
 dl.Stop()
 a.resetFix()
end
local function accept(u,v,z,sigma)
 local b=a.data.bounds
 if not dl.IsRunning() or not a.number(u) or not a.number(v) or not a.number(sigma)
  or sigma<0 or sigma>20 or u<b[1] or u>b[3] or v<b[2] or v>b[4] then return end
 local t=GetTime()
 local p={u=u,v=v,t=t,sigma=sigma,dx=0,dy=0}
 if last then
  local dt=t-last.t
  local dx,dy=u-last.u,v-last.v
  if dt>.1 and dt<1.5 and dx*dx+dy*dy<144*dt*dt and last.sigma<=8 and sigma<=8 then
   p.dx,p.dy=dx/dt,dy/dt
   p.stable=true
  end
 end
 last=p
end
function a.locate(mode)
 if mode=="off" then a.release() return "Locator off" end
 if dl.IsRunning() then
  if mode=="pin" or mode=="borrow" then return "Locator already running" end
  a.release() return "Locator off"
 end
 if a.instance()~=a.data.map then return "Open your current instance first." end
 if a.unit("player",a.data.map) then return "Live coordinates available." end
 a.showAtlas()
 local b=a.data.bounds
 local started,reason=dl.Start(a.data.map,accept,(b[1]+b[3])/2,(b[2]+b[4])/2,mode)
 if not started then
  a.release()
  return reason
 end
 if mode=="pin" then return "Locating • close atlas to release tracking" end
 return "Estimating position • close atlas to release tracking."
end
-- Only measured positions control checkpoints. Prediction is for the dot alone.
function a.position(id)
 if id~=a.data.map then a.release() return end
 local u,v,_,src=a.unit("player",id)
 if u then
  if dl.IsRunning() or dl.Paused() then a.release() end
  x,y=u,v
  return x,y,src,u,v
 end
 if dl.Paused() then
  local b=a.data.bounds
  dl.Resume(id,accept,(b[1]+b[3])/2,(b[2]+b[4])/2)
 end
 if not dl.IsRunning() or not last then return end
 local age=GetTime()-last.t
 if age>5 then a.resetFix() return end
 if age>=.6 then
  -- Keep the last measured point separate from prediction and progress.
  x,y=last.u,last.v
  return x,y,"Last known",nil,nil,last.sigma,age
 end
 local speed=a.read(GetUnitSpeed,"player")
 local dt=a.number(speed) and speed>0 and math.min(age,.5) or 0
 local tx,ty=last.u+dt*last.dx,last.v+dt*last.dy
 if x and (tx-x)^2+(ty-y)^2<625 then
  x,y=x+.55*(tx-x),y+.55*(ty-y)
 else x,y=tx,ty end
 if last.stable then return x,y,"Estimated",last.u,last.v,last.sigma end
 return x,y,"Estimated",nil,nil,last.sigma
end
