local _,a=...
-- Private launcher. Never replace scripts or textures on Minimap itself.
function a.setupLauncher()
 if not Minimap or a.launcher then return end
 local b=CreateFrame("Button","TrailBlazerMinimapButton",Minimap)
 a.launcher=b
 b:SetSize(32,32)
 b:SetFrameStrata("MEDIUM")
 b:SetFrameLevel((Minimap:GetFrameLevel() or 1)+8)
 b:RegisterForClicks("LeftButtonUp","RightButtonUp")
 b:RegisterForDrag("LeftButton")
 local icon=b:CreateTexture(nil,"ARTWORK")
 icon:SetSize(20,20)
 icon:SetPoint("CENTER")
 icon:SetTexture("Interface\\Icons\\INV_Misc_Map_01")
 local rim=b:CreateTexture(nil,"OVERLAY")
 rim:SetTexture("Interface\\Minimap\\MiniMap-TrackingBorder")
 rim:SetSize(54,54)
 rim:SetPoint("TOPLEFT",0,0)
 b:SetHighlightTexture("Interface\\Minimap\\UI-Minimap-ZoomButton-Highlight")
 local function place()
  local angle=a.db.buttonAngle or math.rad(145)
  local x,y=math.cos(angle),math.sin(angle)
  if a.read(GetMinimapShape)=="SQUARE" then
   local m=math.max(math.abs(x),math.abs(y))
   x,y=x/m,y/m
  end
  b:ClearAllPoints()
  b:SetPoint("CENTER",Minimap,"CENTER",x*Minimap:GetWidth()/2,y*Minimap:GetHeight()/2)
 end
 local function drag()
  local x,y=GetCursorPosition()
  local cx,cy=Minimap:GetCenter()
  if not cx then return end
  local scale=Minimap:GetEffectiveScale()
  a.db.buttonAngle=math.atan2(y/scale-cy,x/scale-cx)
  place()
 end
 b:SetScript("OnDragStart",function() b:SetScript("OnUpdate",drag) end)
 local function finish() b:SetScript("OnUpdate",nil) end
 b:SetScript("OnDragStop",finish)
 b:SetScript("OnHide",finish)
 b:SetScript("OnShow",place)
 b:SetScript("OnClick",function(_,key)
  a.testEvent("launcherClick")
  if key=="RightButton" then a.command("atlas") else a.command("map") end
 end)
 b:SetScript("OnEnter",function()
  GameTooltip:SetOwner(b,"ANCHOR_LEFT")
  GameTooltip:AddLine("TrailBlazer",.34,.9,.84)
  GameTooltip:AddLine("Left click • Zone or instance map",1,1,1)
  GameTooltip:AddLine("Right click • Full atlas",1,1,1)
  GameTooltip:AddLine("Drag to move",1,.8,.45)
  GameTooltip:Show()
 end)
 b:SetScript("OnLeave",function() GameTooltip:Hide() end)
 place()
 b:Show()
end
