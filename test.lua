-- Run against the packaged grids and navigation code, including map projection.
local driver
local worker,lines,frames=nil,{},{}
local function noop() end
local function frame()
 local f={scripts={}}
 function f:SetScript(k,v) self.scripts[k]=v end
 function f:Show() self.visible=true end
 function f:Hide()
  local shown=self.visible
  self.visible=false
  if shown and self.scripts.OnHide then self.scripts.OnHide(self) end
 end
 function f:IsShown() return self.visible end
 function f:SetShown(v) self.visible=v end
 function f:IsVisible() return self.visible end
 function f:GetWidth() return 200 end
 function f:GetHeight() return 200 end
 function f:SetStartPoint(_,_,x,y) self.x,self.y=x,y end
 function f:SetEndPoint(_,_,x,y) self.u,self.v=x,y end
 function f:SetAlpha(v) self.alpha=v end
 function f:SetPoint(anchor,parent,relative,x,y)
  if anchor=="CENTER" and relative=="TOPLEFT" then self.pinX,self.pinY=x,y end
 end
 function f:SetText(t) self.text=t end
 function f:CreateLine()
  local l=frame()
  if self==Minimap then lines[#lines+1]=l end
  return l
 end
 f.CreateTexture=frame
 f.CreateFontString=frame
 frames[#frames+1]=f
 return setmetatable(f,{__index=function(_,key) if key:match('^[A-Z]') then return noop end end})
end
CreateFrame=frame
Minimap=frame()
Minimap:Show()
UIParent=frame()
local combat,rotate,view,world=false,false,1200,1
function InCombatLockdown() return combat end
function GetPlayerFacing() return math.pi/2 end
function CreateVector2D(x,y) return {x=x,y=y} end
C_CVar={GetCVarBool=function() return rotate end}
C_Minimap={GetViewRadius=function() return view end}
C_QuestLog={}
local px,py=.6,.1
C_Map={
 GetBestMapForUnit=function() return 1413 end,
 GetMapInfo=function() return {name="Test"} end,
 GetPlayerMapPosition=function() return {GetXY=function() return px,py end} end,
 GetMapWorldSize=function() return 5000,5000 end,
 GetWorldPosFromMapPos=function(_,v)
  return world,{x=1629-(v.y-.1)*5000,y=-4373-(v.x-.6)*5000}
 end
}
local id,n,w,z,instance,secret=nil,nil,nil,nil,nil,{}
function IsInInstance() return id~=nil,id==2981 and "raid" or "party" end
function GetInstanceInfo() return "Test",nil,nil,nil,nil,nil,nil,id end
function UnitPosition() return n,w,z,instance end
function issecretvalue(x) return x==secret end
function UnitExists() return false end
function IsInRaid() return false end
SlashCmdList={OTHER=noop}
SLASH_OTHER1="/tb"
local a={}
for line in io.lines("TrailBlazer/TrailBlazer.toc") do
 if line:find("%.lua$") then
  assert(loadfile("TrailBlazer/"..line:gsub("\\","/")))("TrailBlazer",a)
  if line:find("Planner") then worker=frames[#frames] end
  if line:find("DungeonLocator") then driver=frames[#frames-1] end
 end
end
local f=frames[#frames]
f.scripts.OnEvent(f,"PLAYER_LOGIN")
assert(a.alias=="/trailblazer" and SLASH_OTHER1=="/tb")
local cmd=SlashCmdList.TRAILBLAZERFOREVER
cmd("go 25.58 51.7")
cmd("add 70 25")
assert(#a.db.queue==2)
local steps=0
while worker.scripts.OnUpdate do steps=steps+1 assert(steps<1000) worker.scripts.OnUpdate() end
a.tick()
assert(steps>1 and a.guide.visible and #lines>0,a.message.text)
cmd("line") assert(not lines[1].visible)
cmd("line")
cmd("next") assert(#a.db.queue==1)
cmd("stop") assert(not a.hud.visible)
local count,segments=0,0
for _,name in ipairs(a.names) do
 local d=a.DUNGEON_MAPS[name]
 assert(d.bounds[3]>d.bounds[1] and d.bounds[4]>d.bounds[2])
 a.select(name)
 if #d.routes>0 then count=count+1 else assert(#d.bosses>0) end
 for i=1,#d.routes do
  a.select(name,i)
  assert(#a.points>=2)
  segments=segments+1
  for j,p in ipairs(a.points) do
   local k,r=a.follow(a.points,51200/3-p.y,51200/3-p.x,j)
   assert(k>=j and k<=#a.points)
   assert(not r or (r.yards>0 and math.abs(r.east^2+r.north^2-1)<.00001))
  end
 end
end
print("Atlas",#a.names,"walks",count,"segments",segments)
cmd("rfc")
id=389
a.tick()
assert(a.win.visible and a.following and a.selected=="Ragefire Chasm" and #a.points==57)
assert(a.status.text:find("unavailable"))
cmd("next") assert(a.index==2)
cmd("back")
n,w,z,instance=a.points[1].x,a.points[1].y,0,389
a.tick()
assert(a.guide.visible and a.index==2 and a.status.text:find("Live"))
n,w=a.points[16].x,a.points[16].y
a.tick()
assert(a.index==2 and not a.guide.visible)
n=secret
a.tick()
assert(not a.guide.visible and a.status.text:find("unavailable"))
cmd("probe")
local outdoor=C_Map.GetWorldPosFromMapPos
C_Map.GetWorldPosFromMapPos=function() return 389,a.points[1] end
local _,_,_,source=a.unit("player",389)
assert(source=="Map")
C_Map.GetWorldPosFromMapPos=function() return 389,{x=5000,y=5000} end
assert(not a.unit("player",389))
C_Map.GetWorldPosFromMapPos=outdoor
cmd("boss 1")
assert(not a.following and a.index>10)
cmd("exit")
assert(a.reversed)
combat=true
a.tick()
assert(not a.guide.visible and a.status.text:find("combat"))
combat=false
id=2981
a.tick()
assert(a.selected=="Hyjal Summit" and a.points and #a.data.pages==4 and not a.guide.visible)
cmd("next")
assert(a.index==2)
assert(not a.detect(189))
cmd("atlas ragefire")
assert(a.selected=="Ragefire Chasm" and not a.reported)
print("Passed terrain, queue, minimap, instance transition, manual, live, stale, restricted, combat, raid and shared wings")

-- Exercise the actual locator with projected flight nodes in a simulated RFC.
local dl=a.DungeonLocator
local now,pin,quest,waypoint=10,nil,15,false
function wipe(t) for k in pairs(t) do t[k]=nil end end
function GetTime() return now end
function GetCameraZoom() return 0 end
function GetUnitSpeed() return 7 end
SuperTrackedFrame={alpha=.7,GetAlpha=function(self) return self.alpha end,SetAlpha=function(self,v) self.alpha=v end}
WorldFrame=frame()
function WorldFrame:GetWidth() return 1920 end
function WorldFrame:GetHeight() return 1080 end
function WorldFrame:GetCenter() return 960,540 end
C_SuperTrack={
 GetSuperTrackedMapPin=function() return 2,pin end,
 GetSuperTrackedQuestID=function() return quest end,
 IsSuperTrackingUserWaypoint=function() return waypoint end,
 SetSuperTrackedMapPin=function(kind,v) assert(kind==2) pin=v end,
 ClearSuperTrackedMapPin=function() pin=nil end
}
local camera={a.points[1].x,a.points[1].y,0,0,.05}
local viewport={w=1920,h=1080,f=dl.Focal(1920,1080,90)}
local marker=frame()
function marker:GetWidth() return 16 end
function marker:GetCenter()
 local node=a.DUNGEON_ANCHORS.nodes[pin]
 local x,y=dl.Project(viewport,camera,unpack(node))
 if x and x>15 and x<1905 and y>15 and y<1065 then return x,y end
end
C_Navigation={GetFrame=function() return marker end}
id=389
a.tick()
cmd("rfc")
assert(#a.rooms[389]==13 and not pin)
cmd("locate") assert(not pin)
quest,waypoint=0,true
cmd("locate") assert(not pin)
waypoint=false
cmd("locate") assert(pin and driver.visible and SuperTrackedFrame.alpha==0)
local function cycle()
 now=now+.02
 driver.scripts.OnUpdate()
end
for i=1,350 do cycle() end
local x,y,src,gu,gv,sigma=a.position(389)
print("Simulated fix",x,y,src,gu,gv,sigma,dl._stats().why)
assert(src=="Estimated" and gu and math.abs(gu+camera[2]-dl.C)<1 and math.abs(gv+camera[1]-dl.C)<1)
a.tick()
assert(a.index==2)
local originalFacing=GetPlayerFacing
GetPlayerFacing=function() return secret end
a.tick()
assert(a.guide.visible and a.arrowMode=="Camera" and a.message.text:find("Camera"))
assert(a.playerMarker.visible and a.playerMarker.north>.99)
GetPlayerFacing=function() error("restricted") end
a.tick()
assert(not a.reported and a.arrowMode=="Camera")
now=now+.8
a.tick()
assert(a.index==2 and a.guide.visible and a.arrowMode=="Last • Camera" and not lines[1].visible)
assert(a.playerMarker.visible and a.playerMarker.alpha<1 and a.playerMarker.north>.99)
assert((a.status.text:find("Last estimate") or a.status.text:find("Predicting")) and not select(4,a.position(389)))
now=now+1.3
a.tick()
assert(a.position(389) and not a.guide.visible and a.index==2)
now=now+3.1
a.tick()
assert(not a.position(389) and not a.guide.visible and not a.playerMarker.visible)
for i=1,350 do cycle() end
a.tick()
assert(a.guide.visible and a.arrowMode=="Camera" and a.index==2)
GetPlayerFacing=originalFacing
print("Passed restricted facing, held arrow, marker expiry and reacquisition")
pin=99999
cycle()
assert(pin==99999 and not dl.IsRunning() and SuperTrackedFrame.alpha==.7)
pin=nil
cmd("locate")
combat=true
a.tick()
assert(not pin and not dl.IsRunning())
combat=false
cmd("locate")
a.closeButton.scripts.OnClick()
cycle()
assert(a.arrowOnly and not a.win.visible and dl.IsRunning() and pin)
a.hud.scripts.OnMouseUp(a.hud,"RightButton")
assert(not a.arrowOnly and a.win.visible and dl.IsRunning())
cmd("atlas")
a.win:Hide()
assert(not pin and not dl.IsRunning())
cmd("map")
assert(a.compact) cmd("overlay") assert(not a.compact) cmd("overlay") assert(a.compact) cmd("atlas") assert(not a.compact)
cmd("scale 85") cmd("opacity 70")
assert(a.db.scale==.85 and a.db.opacity==.7 and not a.reported)
print("Passed simulated camera, progression, expiry, tracking ownership and overlay settings")

-- Reproduce zero-reading startup failures and verify individual diagnoses.
local st=C_SuperTrack
local active=false
st.IsSuperTrackingAnything=function() return active or pin~=nil end
st.GetHighestPrioritySuperTrackingType=function()
 if pin then return 6 end
 if quest~=0 then return 0 end
end
local setPin=st.SetSuperTrackedMapPin
st.SetSuperTrackedQuestID=function(q) quest=q active=true end
st.SetSuperTrackedMapPin=function(k,v) setPin(k,v) quest=0 active=false end
quest,active=25,true
cmd("locate")
assert(not pin and dl.Report():find("Quest 25"))
cmd("locate borrow")
cycle()
assert(pin and quest==0 and dl.IsRunning())
cmd("locate")
assert(not pin and quest==25)
cmd("locate borrow")
pin=888
cycle()
assert(not dl.IsRunning() and pin==888 and quest==0)
pin=nil
st.SetSuperTrackedMapPin=setPin
quest,active=99,false
cmd("locate")
cycle()
assert(pin and dl.IsRunning())
cmd("locate")
assert(not pin and quest==99)
quest=0
st.IsSuperTrackingUserWaypoint=nil
cmd("locate")
assert(pin)
cmd("locate")
st.GetSuperTrackedMapPin=nil
cmd("locate")
assert(not pin and dl.Report():find("Missing C_SuperTrack.GetSuperTrackedMapPin"))
st.GetSuperTrackedMapPin=function() error("restricted") end
cmd("locate")
assert(not pin and dl.Report():find("Blocked at GetSuperTrackedMapPin"))
assert(not a.reported)
print("Passed idle, quest borrowing, handoff, missing API and blocked API tests")

-- A retained reference and an actively tracked pin are different cases.
local kind,stale,user=4,false,false
st.GetSuperTrackedMapPin=function() return kind,pin end
st.SetSuperTrackedMapPin=function(k,v) kind,pin,stale=k,v,false end
st.IsSuperTrackingUserWaypoint=function() return user end
st.IsSuperTrackingAnything=function() return not stale and pin~=nil end
st.IsSuperTrackingMapPin=st.IsSuperTrackingAnything
st.GetHighestPrioritySuperTrackingType=function() if not stale and pin then return 6 end end
pin=477
cmd("locate")
assert(not dl.IsRunning() and pin==477 and dl.Report():find("Pin 4/477"))
cmd("locate borrow")
assert(not dl.IsRunning() and pin==477)
user=true
cmd("locate pin")
assert(not dl.IsRunning() and pin==477)
user=false
cmd("locate pin")
for i=1,350 do cycle() end
assert(dl.IsRunning() and kind==2 and pin~=477 and dl.Report():find("borrowed pin 4/477"))
assert(a.position(389))
cmd("locate")
assert(kind==4 and pin==477 and not dl.IsRunning())
cmd("locate pin")
combat=true
a.tick()
assert(kind==4 and pin==477 and not dl.IsRunning())
combat=false
cmd("locate pin")
kind,pin=3,655
cycle()
assert(not dl.IsRunning() and kind==3 and pin==655)
stale=true
cmd("locate")
cycle()
assert(dl.IsRunning() and kind==2 and pin~=655)
cmd("locate")
assert(not pin and not a.reported)
print("Passed active pin consent, camera, restoration, combat, external handoff and inactive pin tests")

-- Field report: a stable camera estimate away from RFC's recorded path.
local C=51200/3
local function atRFC(u,v)
 n,w,z,instance=C-v,C-u,0,389
end
atRFC(16854,17360)
cmd("rfc")
local leg=a.nearestLeg(a.points,16854,17360)
assert(leg.index==43 and math.abs(leg.dist-42.664)<.01)
assert(a.joining and a.joinHint:find("42–43") and not a.guide.visible)
assert(a.joinRoute(16854,17360,1.3):find("43 yd"))
atRFC(16811,17360)
a.tick()
assert(not a.joining and a.index==44 and a.guide.visible)
cmd("back")
assert(not a.joining)
cmd("rejoin")
assert(a.index==44 and not a.joining)
atRFC(16854,17360)
cmd("rejoin")
cmd("next")
assert(not a.joining and not a.joinHint)
local sample={{x=-20,y=-20},{x=20,y=20},{x=-20,y=20},{x=20,y=-20}}
assert(a.nearestLeg(sample,C,C).gap==0)
assert(not a.reported)
print("Passed RFC field coordinates, route rejoin, manual controls and crossings")

local savedFacing=GetPlayerFacing
GetPlayerFacing=nil
rotate=true
atRFC(16811,17360)
cmd("rejoin")
assert(a.guide.visible and a.arrowMode=="North up" and not lines[1].visible)
GetPlayerFacing=savedFacing
a.tick()
assert(a.arrowMode=="Player" and not a.reported)
print("Passed north-up fallback and restoration of player facing")

-- A fight at checkpoint 39 with the borrowed pin in the user's screenshot.
n,w,z=nil,nil,nil
kind,pin=2,84
a.index=39
a.endJoin()
cmd("locate pin")
cmd("locate pin")
cmd("rfc")
assert(dl.IsRunning() and a.index==39)
cmd("arrow")
assert(a.arrowOnly and not a.details.visible and not a.win.visible)
combat=true
cycle()
f.scripts.OnEvent(f,"PLAYER_REGEN_DISABLED")
a.tick()
assert(dl.Paused() and not dl.IsRunning() and pin==84 and not a.guide.visible)
combat=false
f.scripts.OnEvent(f,"PLAYER_REGEN_ENABLED")
assert(dl.IsRunning() and not dl.Paused() and a.index==39 and not a.position(389))
cycle()
assert(a.arrowOnly and dl.IsRunning() and not a.win.visible)
cmd("atlas")
combat=true
a.tick()
assert(pin==84)
pin=87
combat=false
a.tick()
assert(pin==87 and not dl.IsRunning() and not dl.Paused() and dl.Report():find("Tracking changed"))
cmd("locate pin")
combat=true
a.tick()
cmd("locate off")
combat=false
a.tick()
assert(pin==87 and not dl.IsRunning() and not dl.Paused())
pin=nil
cmd("locate")
combat=true
a.tick()
combat=false
a.tick()
assert(dl.IsRunning() and a.index==39)
combat=true
a.tick()
a.win:Hide()
combat=false
a.tick()
assert(not dl.IsRunning() and not pin and not a.reported)
print("Passed combat recovery at 39/57, changed pin, cancel, idle tracker and atlas close")

-- Contextual launcher and automatic entry without an outdoor queue.
local function zone(value)
 id=value
 f.scripts.OnEvent(f,"ZONE_CHANGED_NEW_AREA")
end
cmd("atlas")
local launcher=a.launcher
assert(launcher and launcher.visible)
zone(nil)
assert(a.win.visible and not a.compact and not a.following)
a.win:Hide()
launcher.scripts.OnClick(launcher,"LeftButton")
assert(a.win.visible and not a.compact)
a.win:Hide()
zone(36)
assert(a.win.visible and a.compact and a.selected=="The Deadmines" and a.following)
launcher.scripts.OnClick(launcher,"RightButton")
assert(not a.compact)
launcher.scripts.OnClick(launcher,"LeftButton")
assert(a.compact and a.selected=="The Deadmines")
zone(189)
assert(not a.compact and not a.following)
function GetSubZoneText() return "The Library" end
f.scripts.OnEvent(f,"ZONE_CHANGED_INDOORS")
assert(a.compact and a.selected=="Scarlet Monastery: Library")
zone(389)
assert(a.joining and a.following and a.compact and not dl.IsRunning())
pin,kind=84,2
a.clickLocate()
assert(dl.IsRunning() and dl.Report():find("borrowed pin 2/84"))
a.clickLocate()
assert(not dl.IsRunning() and pin==84)
atRFC(17065,17062)
a.tick()
assert(a.index==2 and not a.joining)
atRFC(16854,17360)
a.tick()
assert(a.joining and a.joinHint:find("42–43") and not a.guide.visible)
atRFC(16811,17360)
a.tick()
assert(a.index==44 and not a.joining and a.guide.visible)
a.win:Hide()
a.tick()
assert(not a.win.visible and a.arrowOnly and a.guide.visible and not a.details.visible)
assert(not lines[1].visible)
launcher.scripts.OnClick(launcher,"LeftButton")
assert(a.win.visible and a.compact and a.index==44)
function Minimap:GetCenter() return 100,100 end
function Minimap:GetEffectiveScale() return 1 end
function GetCursorPosition() return 100,200 end
launcher.scripts.OnDragStart()
launcher.scripts.OnUpdate()
launcher.scripts.OnDragStop()
assert(math.abs(a.db.buttonAngle-math.pi/2)<.001 and not launcher.scripts.OnUpdate)
assert(not a.reported)
print("Passed minimap clicks and drag, automatic entry, wing resolution, Locate and automatic rejoin")

local player,target=a.playerMarker,a.checkpointMarker
local saved=GetPlayerFacing
for i,expected in ipairs({{0,1},{-1,0},{0,-1},{1,0}}) do
 GetPlayerFacing=function() return (i-1)*math.pi/2 end
 a.tick()
 assert(player.visible and player.alpha==1)
 assert(math.abs(player.east-expected[1])<.001 and math.abs(player.north-expected[2])<.001)
end
GetPlayerFacing=nil
a.tick()
assert(player.visible and not player.north and not player.east)
GetPlayerFacing=saved
a.index=1
a.refresh()
assert(target.visible and target.east>.95 and target.north<0)
a.index=#a.points
a.refresh()
assert(target.east<0 and target.north>0)
combat=true
a.tick()
assert(not player.visible and not a.reported)
print("Passed player headings, camera fallback, stale marker, expiry, checkpoint direction and combat cleanup")

-- Deterministic filter replay with known truth. Check the effect of render
-- frequency independently of the measurement frequency and solver.
local motion=a.motion
local function replay(fps)
 local state={}
 local total,worst,count=0,0,0
 for i=0,6*fps do
  local t=i/fps
  if i%(fps/10)==0 then
   local j=t*10
   motion.sample(state,7*t+.22*math.sin(j*1.9),.18*math.cos(j*2.7),t,.4,7,0)
  end
  local u,v=motion.predict(state,t,7)
  if t>=1 then
   local err=math.sqrt((u-t*7)^2+v*v)
   total,worst,count=total+err,math.max(worst,err),count+1
  end
 end
 print(("Synthetic straight %d fps mean %.3f peak %.3f yd"):format(fps,total/count,worst))
 assert(worst<.5)
 return state
end
local slow,fast=replay(30),replay(120)
assert(slow.x==fast.x and slow.dx==fast.dx)
assert(not motion.sample(fast,200,200,6.1,.3,7,0))
assert(fast.t==6 and fast.outliers==1)
assert(motion.sample(fast,200.1,200,6.2,.3,7,0) and fast.x==200.1 and not fast.stable)
local testmap=-1
a.rooms[testmap]={{0,0,0,10,10,0}}
local clipped={map=testmap}
for i=0,6 do motion.sample(clipped,i*.7,0,i*.1,.3,7,0) end
assert(motion.predict(clipped,1.5,7)<=5)
a.rooms[testmap]=nil
print("Passed frame independence, spike rejection, calibration reset and room limits")

-- Replay actual camera bearings while walking east toward the first RFC turn.
combat=false
n,w,z=nil,nil,nil
kind,pin=2,nil
local movement
for _,frame in ipairs(frames) do
 if frame.scripts.OnEvent and frame~=f and frame~=worker and frame~=a.outside then movement=frame end
end
assert(movement)
cmd("locate pin")
movement.scripts.OnEvent(movement,"PLAYER_STARTED_MOVING")
local initial,first,errors=now,nil,{}
local origin=a.points[1].y
for i=1,300 do
 camera[2]=origin-7*(i*.02)
 cycle()
 f.scripts.OnUpdate(f,.02)
 local u,v=a.position(389)
 if u then
  first=first or now-initial
  if i>50 then errors[#errors+1]=math.sqrt((u+camera[2]-C)^2+(v+camera[1]-C)^2) end
 end
end
print("Moving replay",first,#errors,a.motionReport(),dl._stats().why)
if #errors>0 then
 table.sort(errors)
 print("Moving camera median / peak",errors[math.ceil(#errors/2)],errors[#errors])
end
assert(dl.IsRunning() and not a.reported)
assert(first and first<1.5 and #errors>=230 and errors[math.ceil(#errors/2)]<.5)
local before=dl._stats().solves
function IsMouselooking() return true end
local center=marker.GetCenter
local seq=0
function marker:GetCenter()
 local x,y=center(self)
 if x then
  seq=seq+1
  return x+.1*math.sin(seq),y+.1*math.cos(seq)
 end
end
local turnErrors={}
local prior=camera[1]
for i=1,250 do
 camera[1]=prior-7*(i*.02)
 camera[4]=math.min(.18,i*.001)
 cycle()
 f.scripts.OnUpdate(f,.02)
 local u,v=a.position(389)
 if u then turnErrors[#turnErrors+1]=math.sqrt((u+camera[2]-C)^2+(v+camera[1]-C)^2) end
end
table.sort(turnErrors)
print("Corner replay",#turnErrors,dl._stats().solves-before,turnErrors[math.ceil(#turnErrors/2)],turnErrors[#turnErrors],a.motionReport())
assert(dl._stats().solves>before and dl.IsRunning() and not a.reported)
assert(#turnErrors>=230 and turnErrors[math.ceil(#turnErrors/2)]<1 and turnErrors[#turnErrors]<6)
local checkpoint=a.index
local unseen=marker.GetCenter
marker.GetCenter=noop
for i=1,75 do cycle() f.scripts.OnUpdate(f,.02) end
assert(a.index==checkpoint and not select(4,a.position(389)))
marker.GetCenter=unseen
IsMouselooking=nil
marker.GetCenter=center
movement.scripts.OnEvent(movement,"PLAYER_STOPPED_MOVING")
function GetUnitSpeed() return 0 end
for i=1,250 do cycle() end
local ux,vy=a.position(389)
print("Stop replay",ux and ux+camera[2]-C,vy and vy+camera[1]-C)
assert(ux and math.abs(ux+camera[2]-C)<.5 and math.abs(vy+camera[1]-C)<.5)
cmd("locate off")

-- Alpha 11. Generate perspective observations at different camera times.
do
 local obs={}
 for i=1,12 do
  local t=(i-6.5)*.025
  local x,y,h=100+i*13,40*math.cos(i),20*math.sin(i)
  local px,py=dl.Project(viewport,{t*5,t*2,0,t*.25,.05+t*.02},x,y,h)
  obs[i]={x,y,h,reading={x=px,y=py,t=t}}
 end
 local fit,rms=dl.MotionFit(obs,{.1,.1,0,0,.05},viewport,0,5,2)
 assert(fit and math.abs(fit[8]-.25)<.01 and rms<.2)
 dl.Calibrate(10,5,.2)
 assert(dl.Zoom(10)==10)
 dl.Calibrate(10,9,.2)
 assert(math.abs(dl.Zoom(10)-9.8)<.001)
end
for i=1,3 do pin=80+i now=now+.15 dl.Observe() end
cmd("locate pin")
assert(pin==83 and not dl.IsRunning() and dl.Report():find("busy"))
now=now+3
cmd("locate pin")
assert(dl.IsRunning())
local p1=a.points[1]
local uu,vv=C-p1.y,C-p1.x
a.lastFix={u=uu+2,v=vv-1,t=now,sigma=1,z=10}
local result
CheckThat={ActiveRun=function() return "Precision" end,Report=function(_,key,value)
 if key=="landmark" then result=value end
end}
assert(a.benchmark("1"):find("offsetYd=2.24") and result:find("point=1"))
assert(a.lastFix and a.correct(uu+2,vv-1,10)==uu+2)
now=now+1
assert(a.benchmark("1"):find("Stand still"))
a.lastFix.t=now
CheckThat=nil
assert(a.learn("1"):find("saved"))
local cu,cv=a.correct(uu+2,vv-1,10)
assert(cu==uu and cv==vv and a.correct(uu+2,vv-1,40)==uu+2)
cmd("segment 1")
assert(dl.IsRunning())
cmd("route next")
assert(a.goal==1 and #a.points<57 and dl.IsRunning())
local boss=a.data.bosses[1][1]
combat=true
f.scripts.OnEvent(f,"ENCOUNTER_END",1,boss,1,5,0)
assert(not a.kills[boss])
f.scripts.OnEvent(f,"BOSS_KILL",1,boss)
assert(a.kills[boss] and a.goal==1)
combat=false
f.scripts.OnEvent(f,"PLAYER_REGEN_ENABLED")
assert(a.goal==2 and not a.pendingBoss and not a.recordBoss(boss))
cmd("done reset")
cmd("route reset")
assert(not next(a.kills) and not a.goal and #a.points==57)
cmd("locate off")
assert(pin==83)
cmd("learn reset")
assert(a.correct(uu+2,vv-1,10)==uu+2)
a.endJoin()
a.index=1
C_Map.GetMapGroupID=function() return 17 end
C_Map.GetMapGroupMembersInfo=function() return {{mapID=11},{mapID=1413}} end
for i=1,3 do now=now+.6 a.level(uu,vv,10) end
assert(a.floorLabel=="Floor 2" and not a.wrongLevel(1))
C_Map.GetMapGroupID=nil
now=now+.6
a.level(uu,vv,31)
assert(a.wrongLevel(1))
local step,arrow,reason=a.follow(a.points,uu,vv,1)
assert(step==1 and not arrow and reason:find("floor"))
for i=1,3 do
 zone(nil)
 n,w,z,instance=100,200,0,0
 a.rememberDoor()
 n,w=nil,nil
 GetSubZoneText=i<3 and function() return "Gallery of Treasures" end or noop
 zone(189)
 assert(a.selected=="Scarlet Monastery: Library" and a.compact)
end
zone(nil)
n,w,z,instance=200,300,0,0
a.rememberDoor()
n,w=nil,nil
zone(189)
assert(not a.compact)
zone(389)
local snapshots,reports=0,0
CheckThat={ActiveRun=noop,Snapshot=function(name,key,data)
 if key=="outdoor" then assert(not next(data)) return end
 assert(name=="TrailBlazer" and key=="nav" and data.instance==389 and data.locator==0)
 snapshots=snapshots+1
end,Report=function() reports=reports+1 end}
a.checkThat()
assert(snapshots==0 and reports==0)
CheckThat.ActiveRun=function(name) return name=="TrailBlazer" and "Test" end
a.checkThat()
a.checkThat()
assert(snapshots==2 and reports==4 and not a.checkError and not a.reported)
CheckThat=nil
print("Passed motion fitting, zoom, competing pins, corrections, objectives, floors, doors and optional reporting")
pin=nil
marker.GetCenter=noop
cmd("locate pin")
assert(dl.IsRunning())
for i=1,350 do cycle() end
assert(dl._stats().extraNodes>0 and not a.position(389))
cmd("locate off")
assert(not pin and not a.reported)
print("Passed extended reference search without a false fix")

-- Resize in physical cursor pixels with a scaled UI, then close and
-- reopen without losing progress, forcing the user's minimap line or
-- changing the full atlas scale.
do
 function UIParent:GetWidth() return 1920 end
 function UIParent:GetHeight() return 1080 end
 function UIParent:GetEffectiveScale() return .8 end
 function a.win:GetLeft() return 20 end
 function a.win:GetTop() return 800 end
 function a.win:GetScale() return self.scale or 1 end
 function a.win:SetScale(v) self.scale=v end
 local x,y=500,500
 function GetCursorPosition() return x,y end
 atRFC(17065,17062)
 cmd("map")
 cmd("scale 100")
 local grip=a.resizeGrip
 assert(grip.visible and a.compact and a.win.scale==1 and a.guide.visible)
 grip.scripts.OnDragStart()
 x,y=x+538*.8*.25,y-398*.8*.25
 grip.scripts.OnUpdate()
 assert(math.abs(a.win.scale-1.25)<.0001)
 x,y=3000,-3000
 grip.scripts.OnUpdate()
 assert(a.db.overlayScale==1.6)
 x,y=-3000,3000
 grip.scripts.OnUpdate()
 assert(a.db.overlayScale==.4)
 grip.scripts.OnDragStop()
 assert(not grip.scripts.OnUpdate)
 local idx,line=a.index,a.db.line
 a.closeButton.scripts.OnClick()
 assert(a.arrowOnly and not a.win.visible and a.guide.visible and not a.details.visible)
 assert(a.index==idx and not lines[1].visible and a.db.line==line)
 a.hud.scripts.OnMouseUp(a.hud,"RightButton")
 assert(a.details.visible and not a.arrowOnly and a.win.visible and a.win.scale==.4)
 cmd("atlas")
 assert(not grip.visible and a.win.scale==.85)
 cmd("overlay")
 grip.scripts.OnClick()
 assert(a.db.overlayScale==1 and a.win.scale==1)
 cmd("arrow")
 cmd("stop")
 assert(not a.arrowOnly and not a.hud.visible and not a.reported)
end
print("Passed overlay resizing, limits, reset, arrow-only guidance, restoration and stop")

-- Automatic sampling waits through contention, respects user choices
-- and keeps tracking through a compact-map close and combat.
do
 local function advance(ticks)
  for j=1,ticks do
   now=now+.16
   f.scripts.OnUpdate(f,.16)
  end
 end
 zone(nil)
 n,w,z=nil,nil,nil
 kind,pin,stale,user=2,84,false,false
 zone(389)
 advance(3)
 assert(not dl.IsRunning() and pin==84)
 advance(4)
 assert(dl.IsRunning() and dl.Report():find("borrowed pin 2/84"))
 a.closeButton.scripts.OnClick()
 cycle()
 assert(a.arrowOnly and dl.IsRunning())
 combat=true
 advance(2)
 assert(dl.Paused() and pin==84)
 combat=false
 advance(2)
 assert(dl.IsRunning() and not a.win.visible)
 pin=121
 cycle()
 advance(20)
 assert(not dl.IsRunning() and pin==121)
 pin=nil
 advance(20)
 assert(dl.IsRunning())
 cmd("locate off")
 advance(25)
 assert(not dl.IsRunning() and not pin)
 zone(nil)
 zone(389)
 user=true
 advance(12)
 assert(not dl.IsRunning() and not pin)
 user=false
 advance(15)
 assert(dl.IsRunning())
 atRFC(17065,17062)
 advance(10)
 assert(not dl.IsRunning() and a.nativePosition)
 n,w,z=nil,nil,nil
 advance(10)
 assert(dl.IsRunning())
 cmd("auto off")
 zone(nil)
 zone(389)
 advance(12)
 assert(not dl.IsRunning() and not pin)
 cmd("auto on")
 advance(10)
 assert(dl.IsRunning())
 cmd("stop")
 advance(20)
 assert(not dl.IsRunning() and not a.reported)
 zone(nil)
 zone(189)
 advance(12)
 assert(not dl.IsRunning())
 zone(nil)
 zone(389)
 for j=1,20 do pin=100+j advance(1) end
 assert(pin==120 and not dl.IsRunning())
 zone(nil)
 assert(pin==120)
end
print("Passed automatic location, stable pins, combat, handoff, native fallback, opt-out and ambiguous wings")

-- Check the same terrain and route transformations in both window sizes.
do
 local floorCount,tiles,bosses,portraits,paperCount=0,0,0,0,0
 local instances={}
 function IsAddOnLoaded(name) return name=="MapWise" end
 for _,name in ipairs(a.names) do
  a.select(name)
  local d=a.data
  instances[d.map]=true
  for i,page in ipairs(d.pages) do
   floorCount=floorCount+1
   assert(#page.tiles>0 or (page.id==1029592 and #page.boxes==11))
   if a.paperFile(page) then paperCount=paperCount+1 end
   if a.paperFile(page,true) then paperCount=paperCount+1 end
   for _,t in ipairs(page.tiles) do
    assert(#t==14 and t[1]>0 and t[4]>0 and t[5]>0)
    for j=6,13 do assert(t[j]>=-8 and t[j]<=8) end
    tiles=tiles+1
   end
   local l,t,r,b=unpack(page.bounds)
   assert(l<r and t<b)
   a.setFloor(i)
   assert(a.pageIndex==i)
   local function check(x,y)
    assert(x>=l-2 and x<=r+2 and y>=t-2 and y<=b+2,name.." coordinate mismatch")
    local u,v=a.xy(x,y)
    assert(math.abs(u)<=253 and math.abs(v)<=164)
   end
   for _,path in ipairs(d.routes) do
    assert(d.pages[path.page])
    if path.page==i then for k=2,#path-1,2 do check(path[k],path[k+1]) end end
   end
   for _,boss in ipairs(d.bosses) do
    if boss.page==i then
     bosses=bosses+1
     if boss.portrait then portraits=portraits+1 end
     check(boss[2],boss[3])
    end
   end
   for _,compact in ipairs({true,false}) do
    a.compact=compact
    a.showAtlas()
    local x,y=a.xy((l+r)/2,(t+b)/2)
    assert(math.abs(x)+math.abs(y)<.001)
    a.zoomAt(1,80,40)
    local u,v=a.xy((l+r)/2,(t+b)/2)
    assert(math.abs(u+20)+math.abs(v+10)<.001)
    a.pan(999,999)
    assert(a.panX<68 and a.panY<46)
    a.zoomAt(-10,0,0)
    assert(a.zoom==1 and a.panX==0 and a.panY==0)
   end
  end
 end
 local n=0 for _ in pairs(instances) do n=n+1 end
 assert(n==31 and #a.names==38 and floorCount==77 and paperCount==18)
 print("Verified maps, pages, terrain pieces, bosses, portraits, paper references",n,floorCount,tiles,bosses,portraits,paperCount)
 a.select("Shaper's Terrace")
 a.artButton.scripts.OnClick()
 assert(a.paper=="paper" and not a.livePage() and not a.checkpointMarker.visible)
 a.artButton.scripts.OnClick()
 assert(a.paper=="talus")
 a.artButton.scripts.OnClick()
 assert(not a.paper)
 IsAddOnLoaded=nil
 a.refresh()
 assert(not a.artButton.visible)
 zone(2974)
 assert(a.selected=="Blackmaw Hold" and #a.data.pages==6 and #a.points>2)
 local prior=C_Map.GetBestMapForUnit
 zone(48)
 C_Map.GetBestMapForUnit=function() return 222 end
 now=now+1
 a.sampleFloor(48)
 assert(a.pageIndex==2 and a.branch==1)
 a.setFloor(3)
 assert(not a.livePage() and a.pageIndex==3)
 a.setFloor(nil)
 assert(a.pageIndex==2)
 a.index=#a.points
 a.endJoin()
 now=now+1
 a.sampleFloor(48)
 assert(a.branch==2 and a.pageIndex==2 and a.following)
 C_Map.GetBestMapForUnit=prior
 zone(2981)
 GetSubZoneText=function() return "Dreambound Pinnacle" end
 now=now+1
 a.tick()
 assert(a.pageIndex==4 and not a.guide.visible and not a.reported)
 zone(nil)
end
print("Passed floor locks, adjacent transitions, raid rooms and optional reference maps")

do
 local count,total,maps=0,0,{}
 for key,row in pairs(a.npcData) do
  count=count+1
  local seen={}
  for rec in row[4]:gmatch("[^;]+") do
   local m,x,y,phase=rec:match("^(%d+),([%d.]+),([%d.]+),(%d+)$")
   assert(m and tonumber(x)>0 and tonumber(x)<100 and tonumber(y)>0 and tonumber(y)<100)
   assert(not seen[rec])
   seen[rec],maps[m]=true,true
   total=total+1
  end
  assert(next(seen))
 end
 local nm=0
 for _ in pairs(maps) do nm=nm+1 end
 assert(count==9284 and total==105594 and nm==55)
 local prev=C_Map.GetBestMapForUnit
 C_Map.GetBestMapForUnit=function() return 1456 end
 cmd("npc Tal")
 local t=a.db.queue[1]
 assert(t and t.name=="Tal" and t.map==1456 and t.x==.47 and math.abs(t.y-.4983)<1e-8)
 cmd("find wind rider master #2")
 cmd("npc banker")
 cmd("npc 99999999")
 assert(a.db.queue[1]==t)
 cmd("npc 2995")
 assert(a.db.queue[1].name=="Tal" and a.db.queue[1]~=t)
 local result
 a.npcData[999999]={ "Test", "",false,"1456,95,95,0;1456,25,25,0;1413,24,23,0" }
 px,py=.24,.23
 a.npcCommand("npc","999999",noop,function(m,x,y) result=m==1456 and x==25 and y==25 end)
 assert(result)
 a.npcData[999999]=nil
 C_Map.GetBestMapForUnit=prev
 print("Passed NPC catalog, search, routing, map preference and queue protection",count,total,nm)
end

-- Exercise the zone viewport, with actual snapshot data and synthetic art.
do
 local events,view={},nil
 CheckThat={ActiveRun=function() return "Outdoor" end,
  Snapshot=function(_,key,v) if key=="outdoor" then view=v end end,
  Report=function(_,key,v) events[key]=v end}
 local panel=a.outside
 local board=panel.board
 local zoneID,complete=1456,false
 C_Map.GetBestMapForUnit=function() return zoneID end
 C_Map.GetMapArtLayers=function() return {{layerWidth=1002,layerHeight=668,tileWidth=256,tileHeight=256}} end
 C_Map.GetMapArtLayerTextures=function() return {1,2,3,4,5,6,7,8,9,10,11,12} end
 C_MapExplorationInfo={GetExploredMapTextures=function()
  return {{textureWidth=128,textureHeight=64,offsetX=10,offsetY=20,fileDataIDs={77}}}
 end}
 function board:GetLeft() return 0 end
 function board:GetTop() return 200 end
 function board:GetEffectiveScale() return 1 end
 local mx,my=100,100
 function GetCursorPosition() return mx,my end
 cmd("stop")
 cmd("find Tal")
 assert(panel.visible and panel.tileCount==13 and not a.win.visible)
 a.checkThat()
 assert(view and view.open==1 and view.search>0 and events.searchNPC and events.viewport)
 local p=panel.pins[1]
 assert(p.data.id==2995 and p.data.kind=="Search")
 local function capture(_,_,_,_,x,y) p.x,p.y=x,y end
 p.SetPoint=capture
 board.scripts.OnSizeChanged()
 assert(math.abs(p.x-94)<.01 and math.abs(p.y+99.77)<.1)
 board.scripts.OnMouseWheel(board,1)
 assert(panel.zoom==1.25 and math.abs(p.x-92.5)<.01)
 board.scripts.OnDragStart()
 mx=110
 panel.scripts.OnUpdate(panel,.02)
 board.scripts.OnDragStop()
 assert(math.abs(p.x-102.5)<.01)
 panel.expand.scripts.OnClick(panel.expand)
 a.checkThat()
 assert(events.wheelZoom and events.panZone and events.expandZone and view.zoomPct==125 and view.full==1)
 assert(panel.full and not panel.grip.visible and panel.expand.caption.text=="Exit fullscreen")
 panel.expand.scripts.OnClick(panel.expand)
 assert(not panel.full and panel.grip.visible and panel.zoom==1.25)
 p.scripts.OnClick(p)
 assert(a.db.queue[1].name=="Tal" and a.db.queue[1].map==1456)
 panel.scripts.OnUpdate(panel,.2)
 assert(panel.pins[1].data.kind=="Destination")
 a.checkThat()
 assert(events.restoreZone and events.clickNPC and view.goal==1 and view.queued==1)
 cmd("stop")
 a.searchNPC=nil
 zoneID=1429
 C_QuestLog.GetNumQuestLogEntries=function() return 1 end
 C_QuestLog.GetInfo=function() return {questID=7} end
 C_QuestLog.IsComplete=function() return complete end
 panel.scripts.OnUpdate(panel,.2)
 assert(panel.count>0 and panel.pins[1].data.id==6 and panel.pins[1].data.kind=="Objective")
 a.checkThat()
 assert(view.targets>0 and view.returns==0)
 complete=true
 panel.scripts.OnEvent(panel,"QUEST_LOG_UPDATE")
 panel.scripts.OnUpdate(panel,.2)
 assert(panel.count>1 and panel.pins[1].data.id==197 and panel.pins[1].data.kind=="Turn-in")
 a.checkThat()
 assert(view.returns==1 and view.targets==0)
 cmd("")
 a.checkThat()
 assert(view.open==0 and view.pins==0 and not a.checkError)
 CheckThat=nil
 assert(not panel.visible)
 a.db.paperZone=true
 C_Map.GetMapArtLayerTextures=function() return {1} end
 cmd("map")
 assert(not panel.visible and a.win.visible)
 print("Passed outdoor art, marker placement, pan, zoom, fullscreen, exact pin, quest handoff and fallback")
end

do
 local keys,active,native={"M","SHIFT-M"},{},0
 function GetBindingKey(action)
  assert(action=="TOGGLEWORLDMAP")
  return unpack(keys)
 end
 function GetBindingAction(key,check)
  assert(check)
  return key=="ALT-B" and "CLICK OtherButton:LeftButton" or "TOGGLEWORLDMAP"
 end
 function SetOverrideBindingClick(owner,priority,key,name,click)
  assert(not combat and not priority and owner==a.mapButton)
  assert(name=="TrailBlazerForeverMapShortcut" and click=="LeftButton")
  active[key]=owner.scripts.OnClick
 end
 function ClearOverrideBindings(owner)
  assert(not combat and owner==a.mapButton)
  active={}
  f.scripts.OnEvent(f,"UPDATE_BINDINGS")
 end
 function ToggleWorldMap() native=native+1 end
 f.scripts.OnEvent(f,"UPDATE_BINDINGS")
 assert(active.M and active["SHIFT-M"])
 a.win:Hide()
 active.M()
 assert(native==1)
 C_Map.GetMapArtLayerTextures=function() return {1,2,3,4,5,6,7,8,9,10,11,12} end
 active.M()
 assert(a.outside.visible)
 active["SHIFT-M"]()
 assert(not a.outside.visible)
 keys={"B","ALT-B"}
 f.scripts.OnEvent(f,"UPDATE_BINDINGS")
 assert(active.B and not active.M and not active["ALT-B"])
 zone(389)
 assert(a.win.visible and a.following)
 active.B()
 assert(not a.win.visible and a.arrowOnly and a.following)
 active.B()
 assert(a.win.visible and a.following and not a.arrowOnly)
 active.B()
 combat=true
 active.B()
 assert(native==2)
 keys={"CTRL-M"}
 f.scripts.OnEvent(f,"UPDATE_BINDINGS")
 assert(active.B and not active["CTRL-M"])
 combat=false
 f.scripts.OnEvent(f,"PLAYER_REGEN_ENABLED")
 assert(active["CTRL-M"] and not active.B)
 cmd("mapkey off")
 assert(not next(active))
 cmd("mapkey on")
 assert(active["CTRL-M"])
 keys={}
 f.scripts.OnEvent(f,"UPDATE_BINDINGS")
 assert(not next(active))
 print("Passed map shortcut, fallback, two keys, remapping, conflicts, combat, opt-out and dungeon navigation")
end

do
 local panel=a.outside
 zone(nil)
 a.db.paperZone=nil
 a.db.hideServices=nil
 a.searchNPC=nil
 C_Map.GetBestMapForUnit=function() return 1412 end
 C_QuestLog.GetInfo=function() return {questID=747,title="The Hunt Begins"} end
 C_QuestLog.IsComplete=function() return false end
 C_Map.GetMapArtLayerTextures=function() return {1,2,3,4,5,6,7,8,9,10,11,12} end
 function panel:GetWidth() return 1080 end
 function panel.board:GetWidth() return 790 end
 function panel.board:GetHeight() return 500 end
 function panel.sidebar:GetHeight() return 500 end
 QuestieLoader={ImportModule=function() return {__availableQuestsByNpc={[3059]={[1]=true}}} end}
 cmd("map")
 assert(panel.surfaceCount>0 and panel.sidebar.visible and panel.quests[1].first.id==2955)
 local kinds={}
 for i=1,panel.count do kinds[panel.pins[i].data.kind]=true end
 assert(panel.filterButton.symbol and panel.filterButton.caption.text=="" and panel.filterButton.tip=="Filters")
 for i=1,panel.count do
  local b=panel.pins[i]
  for j=1,i-1 do
   local other=panel.pins[j]
   assert(math.abs(other.pinX-b.pinX)>=33 or math.abs(other.pinY-b.pinY)>=33)
  end
 end
 assert(kinds.Loot and kinds.Available and (kinds.Vendor or kinds.Trainer))
 panel.view.scripts.OnClick()
 assert(panel.surfaceCount==0 and a.db.paperZone)
 panel.view.scripts.OnClick()
 assert(panel.surfaceCount>0 and not a.db.paperZone)
 cmd("find 2995")
 local pin=panel.pins[1].data
 assert(pin.id==2995 and pin.kind=="Search")
 local z=a.zoneRects[1412]
 for _,p in ipairs({{.3164,.6597,186.4,-1309.1},{.3065,.3937,196.8,-1123.9}}) do
  local x,y=a.projectCity(1412,1456,p[1],p[2])
  assert(math.abs(z[2]+x*(z[3]-z[2])-p[3])<.15 and math.abs(z[4]+y*(z[5]-z[4])-p[4])<.15)
 end
 local zones=0
 for m in pairs(a.zoneRects) do
  local total=a.surface(panel.board,m,0,0,750,500)
  assert(total>0,m)
  zones=zones+1
 end
 print("Verified terrain coverage, service and Questie pins, item drops, city projection and paper toggle",zones)
end

do
 local panel=a.outside
 local function click(b,key) b.scripts.OnClick(b,key or "LeftButton") end
 assert(panel.theme=="tribal" and panel.themeChoices.tribal.active)
 local queue,filters=a.db.queue,a.db.filters
 local zoom,x,y,tab,pins=panel.zoom,panel.cx,panel.cy,panel.tab,panel.count
 for _,id in ipairs({"minimalist","tribal","fantasy"}) do
  click(panel.themeButton)
  assert(panel.themeButton.active)
  click(panel.themeChoices[id])
  assert(panel.theme==id and a.db.mapTheme==id and not panel.themeButton.active)
  for key,b in pairs(panel.themeChoices) do assert(b.check.visible==(key==id)) end
  assert(zoom==panel.zoom and x==panel.cx and y==panel.cy and tab==panel.tab and pins==panel.count)
  assert(a.db.queue==queue and a.db.filters==filters)
 end
 panel:Hide()
 cmd("map")
 assert(panel.theme=="fantasy")
 a.db.mapTheme="unknown"
 a.worldMap(false)
 assert(panel.theme=="tribal")
 click(panel.themeButton)
 click(panel.themeChoices.tribal)
 print("Passed outdoor themes, saved preference, fallback and viewport preservation")
 click(panel.world)
 assert(panel.zoom<.2 and panel.surfaceCount>1600)
 for j=1,50 do a.fillSurface() end
 local matches={}
 for i=1,panel.count do
  local p=panel.pins[i].data
  matches[a.zoneRects[p.map][1]]=true
 end
 assert(matches.Kalimdor and matches.Azeroth)
 click(panel.filterButton)
 assert(panel.filters.visible)
 click(panel.filters.choices.Search)
 assert(a.db.filters.Search)
 for i=1,panel.count do assert(panel.pins[i].data.kind~="Search") end
 click(panel.filters.choices.Search)
 cmd("find 2995")
 local hidden=panel.pins[1].data.spawn
 click(panel.pins[1],"RightButton")
 assert(a.db.hiddenSpawns[hidden] and not a.db.queue[1])
 click(panel.filters.restore)
 assert(panel.pins[1].data.spawn==hidden)
 click(panel.filters.choices.Trainer)
 cmd("") cmd("map")
 assert(a.db.filters.Trainer)
 for i=1,panel.count do assert(panel.pins[i].data.kind~="Trainer") end
 local owner={}
 function owner:HandleUserActionOpenQuestLog() self.called=true end
 WorldMapFrame=owner
 click(panel.tabs.Quests)
 click(panel.nativeLog)
 assert(owner.called and not panel.visible)
 WorldMapFrame=nil
 cmd("map")
 local b=panel.board
 local mx,my=395,250
 function GetCursorPosition() return mx,my end
 b.scripts.OnDragStart()
 mx=-530
 panel.scripts.OnUpdate(panel,.05)
 b.scripts.OnDragStop()
 assert(panel.cx>1 and panel.surfaceCount>0)
 local x,y=a.projectCity(1412,1429,.25,.65,true)
 local u,v=a.projectCity(1429,1412,x,y,true)
 assert(math.abs(u-.25)<.0001 and math.abs(v-.65)<.0001)
 print("Passed world overview, continent pins, remote projection, border pan, native quest log and marker filters")
end
