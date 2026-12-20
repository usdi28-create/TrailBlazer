local path=os.getenv('CHECK')..'/'
local ns={L=setmetatable({},{__index=function(_,x)return x end})}
ns.LibDeflate=assert(loadfile(path.."Libs/LibDeflate/LibDeflate.lua"))()
for _,key in ipairs({'Json','Codec','Plan','Pattern','Entries','RunEvents','Facts','Evidence','App'}) do
 assert(loadfile(path.."Model/"..key..".lua"))('CheckThat',ns)
end
local steps={}
local function step(id,title,action,expect,frame,visible)
 local s={id=id,title=title,action={kind="manual",text=action},expect=expect,verify={"player"},clients={"forever-camelot"}}
 if frame then
  s.assertions={{kind="state",probe="frame-shown",name=frame,op="eq",value=visible}}
  s.verify[2]="assertions"
 end
 steps[#steps+1]=s
end
local atlas='TrailBlazerAtlas'
step('launcher','Minimap button','Start in Orgrimmar near the Ragefire portal with a visible minimap.','The TrailBlazer button is visible and other minimap controls still work.','TrailBlazerMinimapButton',true)
step('atlas','Outdoor atlas','Right-click the TrailBlazer button.','The full atlas opens with readable controls.',atlas,true)
step('close','Close atlas','Close the atlas using its X.','The atlas disappears.',atlas,false)
step('entry','Automatic instance selection','Enter Ragefire Chasm without typing a TrailBlazer command.','The compact Ragefire Chasm map opens automatically.',atlas,true)
step('locate','Acquire position','Click Locate on the overlay while standing still near the entrance.','A position marker appears and the button changes to Release.')
step('turn','First turn','Walk to the first bend and rotate the camera without moving your character.','The marker stays near your landmark and the arrow follows its labeled heading mode.')
step('probe','Record performance','Run /tb probe after walking and record the version and readings in a note.','The locator reports accepted readings and an arrow mode.')
step('combat','Combat recovery','Finish a normal encounter without closing the map or changing targets.','Tracking pauses during combat and resumes without resetting progress.')
step('release','Release tracking','Click Release with the same navigation target still selected.','Tracking stops and any borrowed pin is restored.')
step('exit','Return to atlas','Leave through the entrance with the map open.','The full outdoor atlas returns.',atlas,true)
local function snap(i,key,op,value)
 local step=steps[i]
 step.verify[2]='assertions'
 step.assertions=step.assertions or {}
 table.insert(step.assertions,{kind='snapshot',addon='TrailBlazer',key='nav',path=key,op=op,value=value})
end
snap(4,'instance','eq',389)
snap(5,'fixes','gt',0)
snap(6,'arrow','ne','off')
snap(7,'rate','gt',0)
snap(8,'locator','eq',1)
snap(9,'locator','eq',0)
snap(10,'instance','eq',0)
local plan={kind='plan',ct=1,needs=5,addon='TrailBlazer',title='TrailBlazer • Ragefire field test',preamble='Start outside Ragefire Chasm with competing position trackers disabled. Skip any unsafe or unavailable step.',sections={{id='rfc',title='Ragefire Chasm',steps=steps}}}
local errs=ns.Plan.Validate(plan)
assert(#errs==0,table.concat(errs,'\n'))
local data=assert(ns.Codec.Encode(plan))
ns.App.db={plans={},planStore={},runs={},ui={}}
ns.App.commands={}
local p=assert(ns.App.ImportPlan(data))
assert(#ns.Plan.Steps(p,'forever-camelot')==10)
local checks=0
for _,st in ipairs(p.sections[1].steps) do
 for _,check in ipairs(st.assertions or {}) do
 if check.kind=='snapshot' then
  local pass=check.op=='gt' and 1 or check.op=='ne' and 'Camera' or check.value
  local fail=check.op=='eq' and -1 or check.value
  for state,value in pairs({pass=pass,fail=fail}) do
   ns.Entries.SetSnapshot('TrailBlazer','nav',{[check.path]=value})
   local result=ns.Evidence.Check(check,{},p,{})
   assert(result==state,check.path..' '..tostring(result))
   checks=checks+1
  end
 else
 for _,on in ipairs({true,false}) do
  local env={[check.name]={IsVisible=function()return on end}}
  local result=ns.Evidence.Check(check,{},p,env)
  assert(result==(on==check.value and 'pass' or 'fail'),tostring(result))
  checks=checks+1
 end end end
end
print('Imported',p.title,#steps,checks,#data)
-- Exercise the installed API and TrailBlazer's publisher together.
local active
ns.RunEvents.Bind(function() return active end)
ns.Facts.Bind({},function() return 1 end,function() return active~=nil end)
CheckThat=ns.Facts.API()
GetTime=function() return 1 end
local a={currentInstance=389,branch=1,index=4,kills={},following=true,arrowMode='Camera',
 DungeonLocator={_stats=function() return {} end,IsRunning=function() return true end,Paused=function() return false end},
 metrics=function() return {rate=8,firstMs=840,spikes=0,fixes=12} end}
assert(loadfile('TrailBlazer/Reports.lua'))('TrailBlazer',a)
active={addon='AnotherAddon',planTitle='Other'}
a.checkThat()
assert(ns.Facts.Count()==0)
active={addon='TrailBlazer',planTitle=plan.title}
a.checkThat()
assert(not a.checkError and ns.Facts.Count()==8)
for i=4,8 do
 local list=steps[i].assertions
 assert(ns.Evidence.Check(list[#list],{},p,{})=='pass')
end
print('Verified CheckThat reporting and snapshots')
local f=assert(io.open('tests/TrailBlazer-Ragefire-CheckThat.txt','w'))
f:write(data);f:close()
