local _,a=...
local f=CreateFrame("Frame")
local previous,elapsed=nil,0
local function say(s) print("|cff57e6d5TrailBlazer|r • "..s) end
local function stop()
 a.autoHeld=true
 a.arrowLayout(false)
 a.release()
 a.db.queue={}
 a.following=false
 a.showJoin(nil)
 a.refresh()
 a.hideNavigation()
 a.hud:Hide()
end
local function progress(delta)
 a.endJoin()
 a.manual=true
 local n=a.points and #a.points or #a.data.bosses
 a.index=math.max(1,math.min(n,a.index+delta))
 a.refresh()
end
local unresolved
local function showContext(name)
 if name then
  a.confirmedMap=name
  if a.selected~=name then a.select(name) end
  a.compact=true
  a.following=a.points~=nil
 else
  a.compact=false
 end
 a.showAtlas()
end
local function tick()
 if not a.db then return end
 local db=a.db
 if InCombatLockdown() then
  a.DungeonLocator.Pause()
  a.hideNavigation()
  a.updatePins(nil)
  local msg=a.DungeonLocator.Paused() and "Combat • will retry after combat" or "Paused during combat"
  a.arrowStatus("Combat")
  a.compactStatus(msg)
  a.status:SetText(msg)
  a.message:SetText(msg)
  return
 end
 local id=a.instance()
 if id~=previous then
  local wasOpen=a.win:IsShown()
  a.arrowLayout(false)
  a.release()
  previous=id
  a.autoHeld,a.yieldTarget,a.confirmedMap=nil,nil,nil
  a.resetAuto()
  a.changeRun(id)
  a.testEvent("zone",id or 0)
  a.hideNavigation()
  a.following=false
  local name=a.detect(id)
  unresolved=id and not name
  if name then
   a.select(name)
   if id==389 and db.queue[1] and db.queue[1].rfc then table.remove(db.queue,1) end
   showContext(name)
  elseif id then
   showContext(nil)
   say("Choose your wing in the atlas if listed.")
  elseif wasOpen then
   showContext(nil)
  end
 elseif unresolved and id then
  local name=a.detect(id)
  if name then
   unresolved=false
   if a.win:IsShown() and not a.following then showContext(name) end
  end
 end
 a.progressBoss()
 local u,v,source,gu,gv,sigma,age=a.position(id)
 a.hasPosition=gu~=nil
 a.sampleFloor(id)
 a.updatePins(id,u,v,sigma,age)
 local status
 if not id then status="Preview • "..a.alias.." go 45 62 starts a local waypoint"
 elseif id~=a.data.map then status="Preview • select the current instance or wing"
 elseif source=="Predicting" then status=("|cffffdc62Predicting • %.1f s gap • uncertainty %.1f yd|r"):format(age,sigma)
 elseif age then status=("|cffffdc62Last estimate • %.1f s gap • reacquiring|r"):format(age)
 elseif sigma then status=("|cffffdc62Estimated • %.0f, %.0f • uncertainty %.1f yd|r"):format(u,v,sigma)
 elseif u then status=("|cff89ff60Live • %s • %.0f, %.0f|r"):format(source,u,v)
 elseif a.DungeonLocator.IsRunning() then
  status="|cffff9977Finding position • hold still and tilt toward the horizon|r"
 elseif a.DungeonLocator.reason and a.DungeonLocator.reason~="Stopped" then status="|cffff8176"..a.DungeonLocator.reason.."|r"
 else status="|cffff8176Position unavailable|r • try Locate or use Back / Next" end
 if a.floorLabel and u then status=status.." • "..a.floorLabel end
 a.status:SetText(status)
 a.compactStatus(status)
 if not (a.following or db.queue[1]) then
  if a.hud:IsShown() then a.hideNavigation() a.hud:Hide() end
  return
 end
 a.hud:Show()
 local route,mode,held
 if a.following then
  a.target:SetText(a.goal and a.data.bosses[a.goal][1] or a.selected)
  if a.detectedFloor and a.detectedFloor~=a.routeFloor() then
   a.lastBearing=nil
   mode="On floor "..a.detectedFloor.." • route on floor "..a.routeFloor()
  elseif gu and a.points then
   local index,off
   if not a.joining then
    index,route,mode,off=a.follow(a.points,gu,gv,a.index)
    if off and not a.manual then a.testEvent("offRoute") a.startJoin()
    elseif off then mode="Manual • approach checkpoint"
    elseif index~=a.index or route then a.manual=false end
   end
   if a.joining then
    mode=a.joinRoute(gu,gv,sigma)
    if mode then
     index=a.index
     a.compactStatus(mode)
    else a.testEvent("joined") index,route,mode=a.follow(a.points,gu,gv,a.index) end
   end
   a.joinHint=a.joining and mode or nil
   if sigma then mode=mode:gsub("Live","Estimated") end
   if index~=a.index then a.index=index a.refresh() end
   a.lastBearing=route and sigma and {route=route,index=a.index,time=GetTime()} or nil
  elseif age and age<2 and a.lastBearing and a.lastBearing.index==a.index
    and not a.joining and GetTime()-a.lastBearing.time<2 then
   route,held,mode=a.lastBearing.route,a.lastBearing,"Last"
  else
   a.lastBearing=nil
   a.showJoin(nil)
   mode=status
  end
  if a.points and not a.joining then mode=mode.." • "..a.index.."/"..#a.points end
 elseif id or IsInInstance() then
  a.target:SetText("Outdoor navigation")
  mode="Paused in instance"
 else
  local goal=db.queue[1]
  a.target:SetText(goal.name)
  route,mode=a.outdoor(goal)
  if mode=="Arrived" then
   if goal.rfc then mode="Enter Ragefire Chasm"
   else
    table.remove(db.queue,1)
    say("Arrived • "..goal.name)
   end
  end
 end
 if route then
  local reference,heading=a.point(route.east,route.north,route.yards,route.points and route or nil,held)
  if a.following then
   if a.lastBearing and not held then a.lastBearing.heading,a.lastBearing.reference=heading,reference end
   local label=held and reference or ((sigma and "Est." or "Live").." • "..reference)
   mode=label.." • "..a.index.."/"..#a.points
  end
 elseif mode~="Planning" then a.hideNavigation()
 else a.guide:Hide() a.hideLine() end
 a.message:SetText(mode)
 a.arrowStatus(mode)
end
function a.tick()
 local ok,err=pcall(tick)
 if not ok then
  a.release()
  a.hideNavigation()
  a.status:SetText("Navigation paused • "..a.alias.." probe for diagnostics")
  if not a.reported then say("Navigation error: "..tostring(err)) a.reported=true end
 end
end
local function waypoint(map,x,y,name,add,rfc)
 if not add then stop() end
 table.insert(a.db.queue,{map=map,x=x/100,y=y/100,name=name,rfc=rfc})
 a.following=false
 a.win:Hide()
 say(("Queued %s • %d stop(s)"):format(name,#a.db.queue))
end
a.pinWaypoint=waypoint
function a.command(msg)
 if not a.db then return end
 local cmd,arg=msg:lower():match("^%s*(%S*)%s*(.-)%s*$")
 if cmd=="locate" and arg=="off" then say(a.locate("off")) a.tick() return end
 if cmd=="mapkey" then
  if arg=="on" or arg=="off" then
   a.db.mapKey=arg=="on"
   a.syncMapKey()
   say("Map shortcut "..arg..(InCombatLockdown() and " after combat" or ""))
  else say(a.alias.." mapkey on / off • currently "..(a.db.mapKey==false and "off" or "on")) end
  return
 end
 if cmd=="probe" then a.probe() return end
 if cmd=="stop" then stop() say("Navigation stopped.") return end
 if InCombatLockdown() then say("Wait until combat ends.") return end
 if cmd=="npc" or cmd=="find" then return a.npcCommand(cmd,arg,say,waypoint) end
 if cmd=="auto" then
  if arg=="off" then
   a.db.autoLocate=false
   a.release()
  elseif arg=="on" then
   a.db.autoLocate=true
   a.autoHeld=nil
   a.resetAuto()
  elseif arg~="" then say(a.alias.." auto on / off") return end
  say(a.db.autoLocate==false and "Auto Locate off" or a.autoHeld and "Auto Locate paused for this visit" or "Auto Locate on")
  a.tick()
  return
 end
 if cmd=="floor" then
  local n=tonumber(arg)
  if arg~="auto" and not a.data.pages[n] then say("Choose floor 1–"..#a.data.pages.." or auto") return end
  a.setFloor(n)
  a.open()
  return
 end
 if cmd=="measure" then say(a.benchmark(arg)) return end
 if cmd=="learn" then say(a.learn(arg)) return
 elseif cmd=="route" then say(a.routeTo(arg)) return
 elseif cmd=="done" then
  if arg=="reset" then a.kills={} a.pendingBoss=nil a.refresh() return end
  local b=a.data.bosses[tonumber(arg)]
  if not b or not a.recordBoss(b[1]) then say("Select an undefeated boss number in this instance.") end
 elseif cmd=="locate" then
  if arg=="pin" and a.points and a.instance()==a.data.map then
   a.following=true
   if not a.manual and not a.DungeonLocator.IsRunning() then a.startJoin() end
  end
  say(a.locate(arg))
 elseif cmd=="map" or cmd=="" then
  if a.worldMap(cmd=="") then return end
  local id=a.instance()
  local name=a.detect(id)
  if not name and id and a.data.map==id and a.following then name=a.selected end
  if cmd=="" and a.win:IsShown() and a.compact==(name~=nil) and (not name or a.selected==name) then
   a.win:Hide()
  else
   showContext(name)
   a.tick()
  end
  return
 elseif cmd=="arrow" then
  a.outside:Hide()
  if not a.following and (a.instance() or not a.db.queue[1]) then say("Start a route first.") return end
  a.closeOverlay()
  return
 elseif cmd=="overlay" then a.compact=not a.win:IsShown() or not a.compact a.open() return
 elseif cmd=="scale" or cmd=="opacity" then
  local n=tonumber(arg)
  local lo,hi=40,cmd=="scale" and 160 or 100
  if not n or n<lo or n>hi then say(cmd.." • "..lo.." to "..hi) return end
  a.db[cmd=="scale" and a.compact and "overlayScale" or cmd]=n/100
  a.showAtlas()
 elseif cmd=="rfc" then
  if a.instance()~=previous then a.tick() end
  if a.instance()==389 then
   if a.selected~="Ragefire Chasm" or not (a.DungeonLocator.IsRunning() or a.DungeonLocator.Paused()) then a.select("Ragefire Chasm") end
   a.following=true a.open() return
  end
  waypoint(1454,53,48.9,"Ragefire • Orgrimmar",false,true)
 elseif cmd=="go" or cmd=="add" then
  local x,y=arg:match("^([%d.]+)[,%s]+([%d.]+)$")
  x,y=tonumber(x),tonumber(y)
  local id=a.read(C_Map.GetBestMapForUnit,"player")
  if not x or not y or x>100 or y>100 or not a.number(id) or IsInInstance() then
   say("Outside an instance, use "..a.alias.." go 45 62") return
  end
  waypoint(id,x,y,("%.1f, %.1f"):format(x,y),cmd=="add")
 elseif cmd=="line" then a.db.line=not a.db.line a.refresh()
 elseif cmd=="next" or cmd=="back" then
  if not a.win:IsShown() and not a.following and cmd=="next" and a.db.queue[1] then
   table.remove(a.db.queue,1) a.hideNavigation()
  else progress(cmd=="next" and 1 or -1) end
 elseif cmd=="rejoin" then
  if not a.points or a.instance()~=a.data.map then say("Select a route in this instance first.") return end
  a.startJoin()
  a.following=true
  a.open()
  return
 elseif cmd=="reverse" or cmd=="exit" then
  if not a.points then say("Select a route segment first.") return end
  if cmd=="reverse" or not a.reversed then
   local points={}
   for i=#a.points,1,-1 do points[#points+1]=a.points[i] end
   a.endJoin()
   a.index=#points-a.index+1
   a.points=points
   a.reversed=not a.reversed
   a.goal=nil
  end
  a.following=a.instance()==a.data.map
  a.open()
  say("Following the selected segment in reverse only leads to an exit if it started there.")
  return
 elseif cmd=="boss" then
  local i=tonumber(arg)
  local b=i and a.data.bosses[i]
  if not b then say("Use a boss number shown on the atlas.") return end
  a.manualFloor=b.page
  if a.points and b.page~=a.routeFloor() then a.following=false a.open() say(b[1].." • floor "..b.page) return end
  if a.points then
   a.endJoin()
   a.manual=true
   local best=math.huge
   for j,p in ipairs(a.points) do
    local dist=(51200/3-p.y-b[2])^2+(51200/3-p.x-b[3])^2
    if dist<best then best=dist a.index=j end
   end
   say(("%s • nearest point on selected segment is %.0f yd away"):format(b[1],math.sqrt(best)))
  else a.index=i end
  a.following=false
  a.open()
  return
 elseif cmd=="segment" then
  if #a.data.routes>0 then
   local branch=arg=="" and a.branch%#a.data.routes+1 or tonumber(arg)
   if not a.data.routes[branch] then say("Choose a listed segment number.") return end
   a.select(a.selected,branch,true)
  end
 elseif cmd=="follow" then
  if not a.points then say("Boss locations only. Use Back and Next.") return end
  if a.instance()~=a.data.map then say("Enter the selected instance to follow this route.") return end
  a.lastBearing=nil
  a.following=not a.following
  if not a.following then a.showJoin(nil) a.refresh() end
  say(a.following and "Following segment" or "Segment paused")
 elseif cmd=="atlas" or cmd=="dungeon" or cmd=="raid" then
  a.compact=false
  if arg~="" then
   local found
   for _,name in ipairs(a.names) do
    if name:lower():find(arg,1,true) then found=name break end
   end
   if not found then say("No matching map.") return end
   a.select(found)
  end
  a.open() return
 else say(a.alias.." • route N / done N / floor N / auto / arrow / locate / rejoin / atlas / find NAME / npc ID / go X Y / stop / probe") return end
 a.tick()
end
f:RegisterEvent("PLAYER_LOGIN")
f:RegisterEvent("UPDATE_BINDINGS")
f:RegisterEvent("PLAYER_DEAD")
f:RegisterEvent("PLAYER_ALIVE")
pcall(f.RegisterEvent,f,"PLAYER_UNGHOST")
f:RegisterEvent("ZONE_CHANGED")
pcall(f.RegisterEvent,f,"BOSS_KILL")
pcall(f.RegisterEvent,f,"ENCOUNTER_END")
f:RegisterEvent("PLAYER_ENTERING_WORLD")
f:RegisterEvent("ZONE_CHANGED_NEW_AREA")
f:RegisterEvent("ZONE_CHANGED_INDOORS")
f:RegisterEvent("PLAYER_REGEN_DISABLED")
f:RegisterEvent("PLAYER_REGEN_ENABLED")
f:SetScript("OnEvent",function(_,event,...)
 a.mapKeyEvent(event)
 if event=="UPDATE_BINDINGS" then return end
 if event=="PLAYER_DEAD" or event=="PLAYER_ALIVE" or event=="PLAYER_UNGHOST" then
  a.testEvent(event=="PLAYER_DEAD" and "died" or "returned")
  return
 end
 if a.db and (event=="BOSS_KILL" or event=="ENCOUNTER_END") then
  local _,name,_,_,success=...
  if event=="BOSS_KILL" or (a.number(success) and success==1) then a.recordBoss(name) end
 end
 if event=="PLAYER_LOGIN" then
  TrailBlazerDB=TrailBlazerDB or {queue={},line=true}
  a.db=TrailBlazerDB
  a.db.queue=a.db.queue or {}
  a.setupLauncher()
  a.syncMapKey()
  a.testEvent("login")
  a.select("Ragefire Chasm")
  say(a.alias.." opens the current map • right-click the minimap button for the atlas")
 end
 a.tick()
end)
local renderElapsed,reportElapsed=0,0
local function render()
 local x,y,_,_,_,sigma,age=a.estimate()
 a.renderPlayer(x,y,sigma,age)
end
f:SetScript("OnUpdate",function(_,dt)
 if not a.db then return end
 reportElapsed=reportElapsed+dt
 if reportElapsed>=.5 then
  reportElapsed=0
  if not previous then a.rememberDoor() end
  a.checkThat()
 end
 elapsed=elapsed+dt
 local tracking=a.DungeonLocator.IsRunning()
 if tracking and a.win:IsShown() and not InCombatLockdown() then
  renderElapsed=renderElapsed+dt
  if renderElapsed>=1/60 then
   renderElapsed=renderElapsed%(1/60)
   if not pcall(render) then
    a.release()
    a.DungeonLocator.reason="Marker rendering failed"
   end
  end
 end
 if elapsed<(tracking and .1 or .15) then return end
 elapsed=0

 if a.win:IsShown() or a.hud:IsShown() or a.following or a.db.queue[1] then
  a.tick()
  if previous and not tracking and not a.reported then a.autoLocate(previous) end
 end
end)
local taken={}
for key,v in pairs(_G) do
 if type(key)=="string" and key:match("^SLASH_.+%d+$") and type(v)=="string" and not (issecretvalue and issecretvalue(v)) then taken[v:lower()]=true end
end
local n=0
for _,alias in ipairs({"/tb","/trailblazer","/tbnav"}) do
 if not taken[alias] and not (hash_SlashCmdList and hash_SlashCmdList[alias:upper()]) then
  n=n+1
  _G["SLASH_TRAILBLAZERFOREVER"..n]=alias
  a.alias=a.alias or alias
 end
end
a.alias=a.alias or "/trailblazer"
if n>0 then SlashCmdList.TRAILBLAZERFOREVER=a.command end
