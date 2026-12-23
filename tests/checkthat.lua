local path=os.getenv('CHECK')..'/'
local ns={L=setmetatable({},{__index=function(_,x)return x end})}
ns.LibDeflate=assert(loadfile(path.."Libs/LibDeflate/LibDeflate.lua"))()
for _,key in ipairs({'Json','Codec','Plan','Pattern','Entries','RunEvents','Facts','Evidence','Run','App'}) do
 assert(loadfile(path.."Model/"..key..".lua"))('CheckThat',ns)
end
local plan={kind="plan",ct=1,needs=5,addon="TrailBlazer",title="TrailBlazer Alpha 22 field suite",
 preamble="Choose one section. Use your regular UI. Pause competing locators. Wait for checks before Pass. Skip unavailable or unsafe actions.",
 logs={facts={global="CheckThatDB",path="global.facts",format="strings",cap=300}},sections={}}
local section,st
local function group(id,title)
 section={id=id,title=title,steps={}}
 table.insert(plan.sections,section)
end
local function add(check) table.insert(st.assertions,check) end
local function snap(key,value,op)
 add({kind="snapshot",addon="TrailBlazer",key="nav",path=key,op=op or "eq",value=value,label=key.." "..(op or "eq").." "..value})
end
local function step(id,title,action,expected)
 st={id=id,title=title,action={kind="manual",text=action},expect=expected,verify={"player","assertions"},clients={"forever-camelot"},assertions={}}
 table.insert(section.steps,st)
end
local function visible(state)
 add({kind="state",probe="frame-shown",name="TrailBlazerAtlas",op="eq",value=state})
end
local function event(key,value)
 add({kind="log",source="facts",equals="[TrailBlazer] "..key.."="..(value or 1),label=key})
end
local function capture(...)
 for _,key in ipairs({...}) do
  add({kind="log",source="facts",pattern="^%[TrailBlazer%] "..key.."=(.+)$",capture=st.id.."_"..key,label="Record "..key})
 end
end
local function exit(id)
 step(id,"Return to outdoor atlas","Keep the map open. Leave through the portal. Wait for loading to finish without clicking the launcher.","The full atlas opens outdoors and the locator stops.")
 event("zone",0) snap("instance",0) snap("locator",0) snap("compact",0) visible(true)
end
group("rfc","Ragefire Chasm • core")
step("launcher","Launcher or collector","Outside Ragefire, right-click TrailBlazer on your minimap or inside its collector.","The full atlas opens. Other minimap buttons still work.")
event("launcherClick") snap("launcher",1) visible(true) snap("compact",0)
step("close","Close atlas","Click X.","The atlas disappears.")
visible(false)
step("entry","Automatic entry","Enter Ragefire Chasm without opening the atlas manually.","The compact map opens on Ragefire Chasm.")
event("zone",389) snap("instance",389) snap("compact",1) snap("following",1) visible(true)
step("locate","Acquire position","Do not click Locate. Stand still near the entrance until the checks turn green. Skip locator checks if native coordinates are live.","The marker appears near the entrance.")
snap("automatic",1) snap("fresh",1) snap("fixes",2,"ge") capture("timing","quality")
step("turn","First turn","Follow the route around the first bend. Keep walking for 15 seconds.","The marker follows you. Check the labeled heading mode and arrow.")
snap("arrow","off","ne") snap("point",1,"gt") snap("fresh",1) capture("timing","solver","load")
step("combat","Combat recovery","Finish a normal fight with Locate running. Keep the map and target unchanged.","Tracking pauses and resumes with fresh readings and correct progress.")
event("paused") event("resumed") snap("fresh",1)
step("release","Release tracking","Click Release. Leave the map open.","The borrowed pin returns if still owned.")
snap("locator",0) snap("paused",0) visible(true)
exit("exit")

group("overlay","Resizable map and arrow only")
step("resize","Resize compact map","Inside a supported dungeon with guidance active, drag the lower-right grip.","The map and markers resize together without changing the route.")
event("resized") snap("compact",1) visible(true)
step("arrowonly","Close overlay","With the arrow pointing along your route, click the compact X. Walk a short distance.","Only the direction and distance remain. Check that the arrow responds to turns.")
visible(false) snap("arrowOnly",1) snap("arrow","off","ne") snap("position",1)
step("restore","Restore overlay","Right-click the arrow.","The map opens at your chosen size with route progress intact.")
visible(true) snap("arrowOnly",0) snap("compact",1) snap("following",1)

group("maps","Floor maps • outdoor preview")
step("blackmaw","Blackmaw Hold","Outdoors, use /tb atlas blackmaw. Click the floor selector to review all six maps. End on floor 6.","Each floor shows terrain with no green or blank tiles. The selected floor stays visible.")
snap("selected","Blackmaw Hold") snap("viewFloor",6) snap("locked",1) visible(true)
step("mapzoom","Zoom and pan","Switch to the compact overlay. Zoom in with the wheel and drag the map.","Markers align with terrain while panning. Zoom stays separate from window size.")
snap("compact",1) snap("zoom",1,"gt") snap("panned",1)
step("mapauto","Restore automatic floors","Right-click the floor selector. Switch to the full atlas.","Automatic view returns to the first route in Blackmaw Hold.")
snap("viewFloor",1) snap("locked",0) snap("compact",0)
step("raidmap","Hyjal Summit","Use /tb atlas hyjal and then /tb floor 4.","Dreambound Pinnacle displays a boss marker and terrain.")
snap("selected","Hyjal Summit") snap("viewFloor",4) visible(true)

group("precision","Position and camera • Ragefire")
step("stationary","Stationary camera pan","Inside Ragefire, wait for automatic location. Stand still and pan slowly for 15 seconds.","The marker stays near your landmark. Wait for a fresh reading.")
snap("instance",389) snap("still",10,"ge") capture("quality","timing","solver")
for _,mode in ipairs({"minimum","maximum"}) do
 step(mode,mode.." camera zoom","Change zoom to the "..mode..". Stay still for 10 seconds.","Watch for jumps or a lost marker. Restore normal zoom after both checks.")
 snap("fresh",1) capture("quality","solver")
end
step("motion","Walk, run and jump","Walk, run, jump safely, then turn back along a clear path. Continue moving until checks pass.","The estimate follows without jumping through walls or switching floors.")
snap("moving",1) snap("fresh",1) capture("timing","quality","solver")
step("reference","Entrance reference","Return to the original entrance point on the full forward walk. Stand still and use /tb measure 1. Skip if you cannot identify it.","Chat shows the raw offset to the route point. This does not calibrate the marker.")
snap("instance",389) capture("landmark")

group("routing","Route recovery and bosses • Ragefire")
step("rejoin","Automatic rejoin","With active guidance, safely move over 35 yards off the current leg. Return near a clear section. Do not type rejoin.","The arrow pauses off route and resumes on the correct path.")
event("offRoute") event("joined") snap("joining",0) snap("arrow","off","ne")
step("reverse","Backtrack","Use /tb reverse and backtrack along the path.","The next direction changes to match the return walk.")
snap("reversed",1) snap("arrow","off","ne")
step("objective","Boss destination","Use /tb route reset then /tb route 1 in a fresh Ragefire run.","Oggleflint becomes the destination.")
snap("instance",389) snap("goal",1) snap("following",1)
step("bosskill","Automatic advancement","Defeat Oggleflint. Wait until combat ends without manually marking the kill.","The first portrait dims and Taragaman becomes the objective.")
event("kill",1) event("advanced",2) snap("goal",2) snap("bosses",1,"ge")

group("recovery","Recovery and addon compatibility")
step("handoff","Change navigation target","While Locate runs, select a different tracked quest or a new map pin. Wait before clicking anything else.","TrailBlazer releases tracking and leaves the new target alone.")
event("handoff") snap("locator",0)
step("death","Natural death and return","Only if a death occurs during this step, resurrect normally. Otherwise skip.","No stale guidance remains and you can reopen TrailBlazer.")
event("died") event("returned") snap("errors",0)
step("reentry","Re-enter the dungeon","Leave and enter the same supported dungeon. If already outside, enter again.","The correct compact map reopens.")
snap("instance",0,"gt") snap("compact",1) visible(true)
step("reload","Reload or reconnect","In a safe spot in a recognized dungeon, use /reload or log out and back in. Reopen CheckThat as needed.","The correct map loads and other addons remain usable.")
event("login") snap("instance",0,"gt") visible(true) snap("errors",0)
group("performance","Performance • five minutes")
step("baseline","Baseline","Start inside a dungeon. Click Release if tracking is active. Keep Locate off and your usual addons enabled. Wait 10 seconds.","The baseline performance sample is captured.")
snap("locator",0) snap("instance",0,"gt") capture("load")
step("sustain","Sustained navigation","Start Locate, keep the map open and play normally for five active minutes in one instance. Combat pauses the timer.","Check for stutter, UI conflicts and unexplained marker loss. Missing memory values are allowed.")
snap("seconds",300,"ge") snap("fresh",1) snap("errors",0) capture("load","timing","solver","quality")

for _,d in ipairs({
 {"wc",43,"Wailing Caverns","Follow a fork and backtrack. Check the selected branch."},
 {"dm",36,"The Deadmines","Descend a ramp. Check the marker against the lower landing."},
 {"sfk",33,"Shadowfang Keep","Move between overlapping floors. Check the selected checkpoint."},
 {"sm",189,"Scarlet Monastery: Library","Use the Library entrance. Check wing detection before choosing manually."},
 {"brd",230,"Blackrock Depths","Try another recorded segment if available. Follow the path through a junction."},
 {"ony",249,"Onyxia's Lair","Enter as a raid. Check the route and any available group markers."}
}) do
 local key,id,name,action=unpack(d)
 group(key,name)
 step(key.."entry","Identify instance","Enter "..name.." from outside. Do not manually select it.","The matching compact map opens.")
 event("zone",id) snap("instance",id) snap("selected",name) snap("compact",1) visible(true)
 step(key.."walk","Check route","Wait for positioning and enable Follow if paused. "..action,"The displayed location and direction agree with the terrain. Skip if no position source is available.")
 snap("instance",id) snap("following",1) snap("position",1) capture("timing","load")
 exit(key.."exit")
end
-- The quick plan is the first section of the extended plan.
local core=plan.sections[1]
local function out(key,value,op)
 snap(key,value,op)
 st.assertions[#st.assertions].key="outdoor"
end
group("quick","Quick • outdoor map")
local quick=section
step("zoneopen","Open the zone map","Outdoors, close both maps. Enable /tb mapkey on and press your World Map key. Exit fullscreen if necessary.","One TrailBlazer map opens with readable terrain and a player arrow. Wait for the measurements.")
event("mapPress") out("open",1) out("tiles",0,"gt") out("full",0) capture("viewport","load")
step("zonezoom","Zoom in","Click Reset and scroll up several notches near the player.","Terrain and nearby markers stay aligned under the cursor.")
event("wheelZoom") out("zoomPct",125,"ge")
step("zonepan","Pan","While zoomed in, drag the terrain toward the middle and release. Try the opposite direction if at an edge.","The view moves with the drag. The player stays at the same location relative to terrain.")
event("panZone") out("open",1)
step("zonefit","Fit the zone","Click Reset.","The entire zone fits again.")
event("resetZone") out("zoomPct",100)
step("zonesize","Resize the window","Drag the lower right grip to change the window size and release.","Terrain keeps its shape and controls remain readable.")
event("resizeZone") out("full",0) out("open",1) capture("viewport")
step("zonefull","Enter fullscreen","Click Fullscreen once. If CheckThat is covered, move its window or skip this check.","The window fills the screen and offers Exit fullscreen.")
event("expandZone") out("full",1)
step("zonerestore","Restore window","Click Exit fullscreen once.","The prior window size and position return.")
event("restoreZone") out("open",1) out("full",0) capture("viewport")
step("zoneclose","Close with the same key","Press your World Map shortcut again.","The TrailBlazer map closes. No second map opens.")
event("mapPress") out("open",0)
table.remove(plan.sections)
table.insert(plan.sections,1,quick)

group("npc","NPC search and navigation")
step("findnpc","Find a local NPC","In Thunder Bluff use /tb find 2995. Elsewhere search for an NPC in your zone with /tb find NAME. Zoom in if pins overlap.","Hover a spyglass. Check the NPC name and coordinates against the search result or the actual NPC.")
event("searchNPC") out("search",1,"ge") capture("markers")
step("pinnpc","Navigate to a spawn","This replaces the current route. Click a search pin well away from you on the same map.","The map icon replaces that pin. Confirm the arrow and selected NPC match.")
event("clickNPC") out("goal",1) out("queued",1) capture("markers")
step("clearnpc","Clear the search","Click Clear before reaching the destination.","Search markers disappear and your destination remains.")
event("clearSearch") out("search",0) out("goal",1)
step("keepnpc","Keep directions","Close the window with X while away from the destination.","The map closes and the arrow keeps guiding you. Use /tb stop after scoring.")
out("open",0) out("queued",1) snap("arrow","off","ne")

group("quest","Quest NPCs and Questie")
step("targetnpc","Compare a creature quest","Open /tb map with an incomplete kill quest in this zone. Enable Objectives in Filters, clear search and reset zoom. Skip if no direct NPC is mapped.","Verify a target icon for the right creature. Compare with Questie if enabled.")
out("targets",1,"ge") capture("markers")
step("hidequest","Hide quest markers","In Filters turn off Objectives, Item drops, Quest starts and Turn-ins.","Only TrailBlazer quest pins disappear. Questie remains unchanged.")
event("filterObjective","0") out("quests",0) out("targets",0) out("returns",0)
step("showquest","Restore quest markers","Turn on all four quest categories in Filters.","The NPC markers return.")
event("filterObjective") out("quests",1) out("targets",1,"ge")
step("turnnpc","Verify the turn-in","Finish a mapped quest. Open /tb map in the turn-in zone before handing it in.","Hover the turn-in icon to verify the correct NPC. Confirm the completed quest no longer shows its own targets.")
out("returns",1,"ge") capture("markers")
step("questcompat","Check Questie","With Questie loaded, check its tracker and options. Open /tb map and compare a shared quest. Skip if Questie is disabled.","Both addons respond normally. Record any mismatched NPCs in a note.")
out("questie",1) out("open",1) capture("markers")

group("bindings","Keybindings and addon compatibility")
step("disablekey","Restore the standard map","Close maps, run /tb mapkey off and press your map key. Close the standard map again.","The normal world map responds without TrailBlazer opening.")
out("key",0) out("open",0)
step("enablekey","Enable the shortcut","Run /tb mapkey on and press your World Map shortcut outdoors.","Only TrailBlazer opens.")
event("mapPress") out("open",1) out("key",1)
step("newkey","Try a secondary key","Optional. Note current bindings, close maps and assign an unused second World Map key in WoW. Apply, close settings and press it.","TrailBlazer opens on that key. Skip if you prefer to leave bindings unchanged.")
event("bindingChanged") event("mapPress") out("open",1)
step("oldkey","Restore bindings","If changed, close maps and restore the original bindings. Apply and try the original key.","The original map shortcut works. Confirm the temporary key is free.")
event("bindingChanged") event("mapPress") out("open",1)
step("euicompat","Check EllesmereUI","With EllesmereUI enabled, open its options and check another minimap button. Then left-click TrailBlazer in the collector or on the minimap.","Options, other buttons and commands still work. TrailBlazer opens the zone map.")
event("launcherClick") out("eui",1) out("open",1) capture("markers")
step("newzone","Cross a zone boundary","Walk to a neighboring outdoor zone with the map open. Do this away from hazards.","Terrain, position and pin set update to the new zone. Check the zone name.")
event("zoneChange") out("open",1) out("tiles",0,"gt") capture("viewport","load")

group("terrain","Terrain • Mulgore and Thunder Bluff")
step("terrainview","Native terrain","In Mulgore open the map, click Reset and select terrain if parchment is displayed. Hover the funnel beside World, confirm the Filters tooltip and enable Vendors and Trainers.","Use Theme to switch all three styles. Verify the map stays in place. Check that the funnel has no label, pins are spaced apart and footer coordinates are clear. Roads and buildings are visible. Zoom into Thunder Bluff and check that bridges match your minimap.")
out("terrain",1) out("services",1,"ge") capture("viewport")
step("citypin","City inside the zone","In Mulgore reset zoom and search for 2995. Click Tal in the Search tab if the panel is open.","Tal appears inside Thunder Bluff on the Mulgore map. Check the tower against the terrain.")
out("terrain",1) out("search",1,"ge")
step("papercheck","Compare parchment","Switch from Terrain to Paper while looking at Tal.","The paper map replaces terrain. The pin stays at the same screen position.")
out("terrain",0) out("search",1,"ge")
step("restoreterrain","Restore terrain","Switch back to Terrain and press My position.","Terrain returns and the player is in view. Check alignment against the minimap.")
out("terrain",1) capture("viewport")
group("explore","World browsing and filters")
step("farview","Both continents","Outside, open the map and click World. Allow the tiles to load.","Both continents appear. Check player position and zoom into another zone.")
event("worldView") out("terrain",1) out("open",1)
step("across","Cross a border","Click Reset in Mulgore. Drag the map left until the view moves into the Barrens.","Terrain continues beyond the zone boundary. Check cursor coordinates and local pins.")
event("panZone") out("terrain",1)
step("hidespawn","Hide one pin","Right-click an NPC marker.","Only that spawn disappears. Check a second marker of the same type.")
event("hideSpawn")
step("restorepins","Restore pins","In Filters click Restore hidden. This restores all individually hidden spawns.","Previously hidden spawns appear again if enabled. Zoom in to separate overlapping markers.")
event("restoreSpawns")
step("gamelog","Default quest log","Open Quests and click Open quest log.","The game quest interface takes over. Check your normal quest addon buttons and formatting.")
event("nativeLog") out("open",0)
local errs=ns.Plan.Validate(plan)
assert(#errs==0,table.concat(errs,'\n'))
local data=assert(ns.Codec.Encode(plan))
ns.App.db={plans={},planStore={},runs={},ui={}}
ns.App.commands={}
local p=assert(ns.App.ImportPlan(data))
print("Imported",#p.sections,#ns.Plan.Steps(p,"forever-camelot"),#data)
local checked=0
for _,sec in ipairs(p.sections) do
 for _,step in ipairs(sec.steps) do
  for _,check in ipairs(step.assertions) do
   if check.kind=="snapshot" then
    local good=check.op=="ne" and "Camera" or check.op=="gt" and check.value+1 or check.value
    local bad=check.op=="eq" and "different" or check.op=="ge" and check.value-1 or check.value
    for expected,value in pairs({pass=good,fail=bad}) do
     ns.Entries.SetSnapshot("TrailBlazer",check.key,{[check.path]=value})
     assert(ns.Evidence.Check(check,{},p,{})==expected,step.id.." "..check.path)
     checked=checked+1
    end
   end
  end
 end
end
print("Snapshot scoring checks",checked)
-- Run CheckThat's real scoring and export code with synthetic game observations.
local lines,active={},nil
local now,speed=100,0
ns.RunEvents.Bind(function() return active end)
ns.Facts.Bind(lines,function() return now end,function() return active~=nil end)
CheckThat=ns.Facts.API()
GetTime=function() return now end
GetUnitSpeed=function() return speed end
GetFramerate=function() return 90 end
GetAddOnMemoryUsage=function() return 2048 end
InCombatLockdown=function() return false end
local showing=true
local env={CheckThatDB={global={facts=lines}},TrailBlazerAtlas={IsVisible=function() return showing end},
 TrailBlazerMinimapButton={IsVisible=function() return false end}}
local running=false
local a={currentInstance=389,branch=1,index=4,kills={},following=true,arrowMode="Camera",launcher={},
 read=function(fn,...) if fn then return fn(...) end end,number=function(x) return type(x)=="number" end,
 DungeonLocator={_stats=function() return {} end,IsRunning=function() return running end,Paused=function() return false end},
 metrics=function() return {rate=8,firstMs=840,ageMs=11,spikes=0,fixes=12} end}
assert(loadfile("TrailBlazer/Reports.lua"))("TrailBlazer",a)
active={addon="Other",planTitle="Other"}
a.checkThat()
a.testEvent("launcherClick")
assert(#lines==0)
local ctx={plan=p,character="Tester",client="forever-camelot",now=now,build="mock",env=env,selected={"rfc","performance"}}
active=assert(ns.Run.New(ctx))
assert(#active.order==10)
local function begin(id) ns.Run.Begin(active,ctx,id) end
local function score(id,expected)
 ctx.now=now
 local attempt=assert(ns.Run.Verdict(active,ctx,id,"pass"))
 assert(attempt.verdict==expected,id.." was "..attempt.verdict)
 return attempt
end
begin("launcher")
a.testEvent("launcherClick")
a.checkThat()
score("launcher","pass")
begin("locate")
running=true
a.automatic=true
now=106
a.lastFix={u=1,v=2,sigma=.9,t=now}
a.checkThat()
assert(not a.checkError)
score("locate","pass")
begin("combat")
score("combat","unverified")
begin("combat")
a.testEvent("paused")
a.testEvent("resumed")
score("combat","pass")
begin("exit")
showing,running,a.currentInstance=false,false,nil
a.testEvent("zone",0)
a.checkThat()
score("exit","fail")
begin("exit")
showing=true
a.testEvent("zone",0)
score("exit","pass")
-- Force ring-buffer rollover before starting the long test.
for i=1,310 do now=now+1 a.testEvent("filler",i) end
running,a.currentInstance=true,389
a.checkThat()
begin("sustain")
for i=1,305 do
 now=now+1
 a.lastFix={u=1+i/100,v=2,sigma=.8,t=now}
 a.checkThat()
end
local sustained=score("sustain","pass")
assert(sustained.captures.sustain_load:find("sec=305") and sustained.captures.sustain_quality:find("driftYd=3.04"))
local result=assert(ns.Codec.Decode(assert(ns.Codec.Encode(ns.Run.Export(active)))))
local captures=result.steps.locate.attempts[1].captures
assert(captures.locate_timing:find("firstMs=840") and captures.locate_quality:find("sigmaYd=0.90"))
assert(not result.steps.locate.attempts[1].snapshots)
print("Verified collector, combat, exit failure and recovery, sustained tracking and exported measurements")
local function save(name,value)
 local f=assert(io.open("tests/TrailBlazer-"..name.."-CheckThat.txt","w"))
 f:write(value)
 f:close()
end
save("Suite",data)
plan.title="TrailBlazer Alpha 22 Ragefire core"
plan.sections={core}
local short=assert(ns.Codec.Encode(plan))
assert(#ns.Plan.Validate(plan)==0 and #ns.Plan.Steps(assert(ns.App.ImportPlan(short)),"forever-camelot")==8)
save("Ragefire",short)

plan.title="TrailBlazer Alpha 22 Quick • outdoor map"
plan.sections={quick}
local quickData=assert(ns.Codec.Encode(plan))
assert(#ns.Plan.Validate(plan)==0)
local qp=assert(ns.App.ImportPlan(quickData))
assert(#ns.Plan.Steps(qp,"forever-camelot")==8)
ctx.plan,ctx.selected,ctx.now=qp,{"quick"},now
active=assert(ns.Run.New(ctx))
a.currentInstance=nil
local width=800
local panel={visible=true,tileCount=12,count=0,zoom=1,
 GetWidth=function() return width end,GetHeight=function() return 550 end,
 IsShown=function(self) return self.visible end}
a.outside,a.db=panel,{queue={}}
local function play(id,key)
 begin(id)
 now=now+6
 a.testEvent(key)
 a.checkThat()
 assert(not a.checkError)
 score(id,"pass")
end
begin("zoneopen")
a.checkThat()
assert(score("zoneopen","unverified"))
play("zoneopen","mapPress")
panel.zoom=2
play("zonezoom","wheelZoom")
play("zonepan","panZone")
panel.zoom=1
play("zonefit","resetZone")
width=760
play("zonesize","resizeZone")
panel.full=true
play("zonefull","expandZone")
panel.full=false
play("zonerestore","restoreZone")
panel.visible=false
play("zoneclose","mapPress")
local export=assert(ns.Codec.Decode(assert(ns.Codec.Encode(ns.Run.Export(active)))))
assert(export.steps.zonerestore.attempts[1].captures.zonerestore_viewport:find("760x550"))
assert(export.steps.zoneopen.attempts[2].captures.zoneopen_load:find("fps=90"))
save("Quick",quickData)
print("Verified eight quick steps, missing key evidence and exported viewport and load")
