-- Temporary, non-priority overrides only. Never change saved bindings or
-- replace ToggleWorldMap, which other addons call independently.
local _,a=...
local name="TrailBlazerForeverMapShortcut"
local button=CreateFrame("Button",name,UIParent)
button:Hide()
button:RegisterForClicks("AnyUp")
a.mapButton=button
local action="TOGGLEWORLDMAP"
local installed,pending,busy

function a.syncMapKey()
 if not a.db or busy then return end
 if InCombatLockdown() then pending=true return end
 pending=false
 if not (GetBindingKey and ClearOverrideBindings and SetOverrideBindingClick) then return end
 local keys={}
 if a.db.mapKey~=false then keys={GetBindingKey(action)} end
 local signature=table.concat(keys," ")
 if installed==signature then return end
 busy=true
 ClearOverrideBindings(button)
 for _,key in ipairs(keys) do
  local binding=a.read(GetBindingAction,key,true)
  if not binding or binding==action then
   SetOverrideBindingClick(button,false,key,name,"LeftButton")
  end
 end
 if installed and signature~=installed then a.testEvent("bindingChanged") end
 installed=signature
 busy=false
end

function a.mapKeyEvent(event)
 if event=="UPDATE_BINDINGS" or (pending and event=="PLAYER_REGEN_ENABLED") then
  a.syncMapKey()
 end
end

local function native()
 if ToggleWorldMap then ToggleWorldMap() end
end

button:SetScript("OnClick",function()
 a.testEvent("mapPress")
 if not a.db or a.db.mapKey==false or (WorldMapFrame and WorldMapFrame:IsShown()) then
  native()
 elseif a.outside:IsShown() then
  a.outside:Hide()
 elseif a.win:IsShown() then
  a.closeOverlay()
 elseif InCombatLockdown() then
  native()
 elseif a.instance() then
  a.command("map")
 elseif not a.worldMap(false) then
  native()
 end
end)
