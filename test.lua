-- Run against the packaged grids and navigation code, including map projection.
local worker,lines,frames=nil,{},{}
local function noop() end
local function frame()
 local f={scripts={}}
 function f:SetScript(k,v) self.scripts[k]=v end
 function f:Show() self.visible=true end
 function f:Hide() self.visible=false end
 function f:IsShown() return self.visible end
 function f:SetShown(v) self.visible=v end
 function f:IsVisible() return self.visible end
 function f:GetWidth() return 200 end
 function f:GetHeight() return 200 end
 function f:SetStartPoint(_,_,x,y) self.x,self.y=x,y end
 function f:SetEndPoint(_,_,x,y) self.u,self.v=x,y end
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
assert(a.selected=="Hyjal Summit" and not a.points and not a.guide.visible)
cmd("next")
assert(a.index==2)
assert(not a.detect(189))
cmd("atlas ragefire")
assert(a.selected=="Ragefire Chasm" and not a.reported)
print("Passed terrain, queue, minimap, instance transition, manual, live, stale, restricted, combat, raid and shared wings")
