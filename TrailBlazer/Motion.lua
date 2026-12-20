local _,a=...
local min,max,sqrt,abs=math.min,math.max,math.sqrt,math.abs
local M={}
a.motion=M

-- Tile rectangles describe imagery, not walkable polygons. Only constrain
-- extrapolation when the measured start lies on a known tile.
local function covered(s,u,v)
 local tiles=a.rooms[s.map]
 if not tiles then return false end
 for _,r in ipairs(tiles) do
  local dx,dy=u-r[2],v-r[3]
  if abs(dx)+abs(dy)<=r[4]+r[5] then
   local c,t=math.cos(r[6]),math.sin(r[6])
   if abs(dx*c-dy*t)<=r[4]/2 and abs(dx*t+dy*c)<=r[5]/2 then return true end
  end
 end
 return false
end

-- Independent constant-velocity Kalman filters for east and south share
-- their covariance (p, cross, velocity variance). All units are yards and seconds.
local function distance(x,y) return sqrt(x*x+y*y) end
local function limit(s,speed)
 local cap=a.number(speed) and max(0,min(16,speed)) or 10
 local v=distance(s.dx,s.dy)
 if v>cap then s.dx,s.dy=s.dx*cap/v,s.dy*cap/v end
end
local function start(s,u,v,t,r)
 s.x,s.y,s.dx,s.dy=u,v,0,0
 s.p,s.cross,s.vv=r,0,64
 s.stable,s.candidate,s.consistent=false,nil,false
 s.ox,s.oy=0,0
end

function M.sample(s,u,v,t,sigma,speed,lag)
 if not a.number(speed) then speed=nil end
 local age=s.t and t-s.t
 if age and age<=0 then return false end
 -- Screen geometry can add a large systematic error. Filter changes in
 -- position separately, retaining the full reported error for navigation.
 local r=max(.25,min(1.25,sigma))^2
 lag=min(lag or 0,.35)
 if not age or age>1.5 then
  start(s,u,v,t,r)
 else
  local dt=max(.03,age+s.lag-lag)
  local du,dv=u-s.u,v-s.v
  local jump=distance(du,dv)
  local bound=max(2.5,2*min(4,sigma+s.sigma))+16*age
  if jump>bound then
   -- A lone spike must not teleport the player. Two agreeing measurements
   -- at the new location allow a reset after a port or a camera correction.
   local c=s.candidate
   if not c or distance(u-c.u,v-c.v)>2+16*(t-c.t) then
    s.candidate={u=u,v=v,t=t}
    s.outliers=(s.outliers or 0)+1
    return false
   end
   start(s,u,v,t,r)
  else
   s.candidate=nil
   s.consistent=jump<=16*age+1
   s.stable=sigma<=8 and s.sigma<=8 and jump<=16*age+1
   local oldX,oldY=M.predict(s,t,speed)
   local ex,ey=u-s.x-dt*s.dx,v-s.y-dt*s.dy
   local turn=distance(ex,ey)>max(.8,2*sigma)
   local q=(speed==0 and 1 or turn and 36 or 10)^2
   local d2=dt*dt
   local p=s.p+2*dt*s.cross+d2*s.vv+q*d2*d2*.25
   local b=s.cross+dt*s.vv+q*d2*dt*.5
   local vv=s.vv+q*d2
   local k,h=p/(p+r),b/(p+r)
   s.x,s.y=s.x+dt*s.dx+k*ex,s.y+dt*s.dy+k*ey
   s.dx,s.dy=s.dx+h*ex,s.dy+h*ey
   s.p,s.cross,s.vv=(1-k)*p,(1-k)*b,max(0,vv-h*b)
   limit(s,speed)
   -- Smooth small measurement corrections in time, independent of FPS.
   s.ox,s.oy=oldX-s.x-lag*s.dx,oldY-s.y-lag*s.dy
   if distance(s.ox,s.oy)>3 then s.ox,s.oy=0,0 end
  end
 end
 s.u,s.v,s.t,s.sigma,s.lag=u,v,t,sigma,lag
 s.horizon=0
 if s.consistent and speed~=0 then
  local horizon=min(1.2,1.4/(1+sigma*.2))
  local check=covered(s,u,v)
  local bounds=s.bounds
  for i=1,12 do
   local dt=horizon*i/12
   local x,y=s.x+s.dx*dt,s.y+s.dy*dt
   if bounds and (x<bounds[1] or y<bounds[2] or x>bounds[3] or y>bounds[4]) then break end
   if check and not covered(s,x,y) then break end
   s.horizon=dt
  end
 end
 s.count=(s.count or 0)+1
 s.first=s.first or t
 return true
end

function M.predict(s,t,speed)
 local age=max(0,t-s.t)
 local dt=min(s.horizon,age+s.lag)
 if a.number(speed) and speed==0 then dt=0 end
 local decay=math.exp(-age/.06)
 local uncertainty=sqrt(max(s.sigma^2,s.p+2*dt*s.cross+dt*dt*s.vv)+16*age^4)
 return s.x+s.dx*dt+s.ox*decay,s.y+s.dy*dt+s.oy*decay,uncertainty
end
