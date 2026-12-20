local _,a=...
local win,hud=a.win,a.hud
function a.arrowLayout(on)
 on=on and true or false
 if a.arrowOnly==on then return end
 a.arrowOnly=on
 hud:SetSize(on and 112 or 345,100)
 a.details:SetShown(not on)
 if on then a.hideLine() end
 a.idle:SetShown(on and not a.guide:IsShown() or false)
end
function a.arrowStatus(text)
 if not a.arrowOnly then return end
 a.idle:SetShown(not a.guide:IsShown())
 a.idle:SetText(text)
end
hud:SetScript("OnMouseUp",function(_,key)
 if a.arrowOnly and key=="RightButton" then a.command("map") end
end)
hud:SetScript("OnEnter",function()
 if not a.arrowOnly then return end
 GameTooltip:SetOwner(hud,"ANCHOR_RIGHT")
 GameTooltip:AddLine("TrailBlazer • "..(a.arrowMode or "Waiting"))
 GameTooltip:AddLine("Right-click for map • "..a.alias.." stop to end")
 GameTooltip:Show()
end)
hud:SetScript("OnLeave",function()
 if GameTooltip and GameTooltip:IsOwned(hud) then GameTooltip:Hide() end
end)
function a.trackingView()
 return win:IsShown() or (a.arrowOnly and a.following)
end
win:SetScript("OnHide",function()
 if a.compact and a.following then
  a.arrowLayout(true)
 elseif not a.arrowOnly then a.release() end
end)
function a.closeOverlay()
 if a.following or (not a.instance() and a.db.queue[1]) then a.arrowLayout(true) end
 win:Hide()
 a.tick()
end

-- Keep all terrain, hit testing and markers in the same logical coordinates.
function a.fit(scale,w,h)
 return math.min(scale,(UIParent:GetWidth()-20)/w,(UIParent:GetHeight()-20)/h)
end
-- Keep the upper left fixed across zoom changes, including switching
-- between a resized overlay and the independently scaled full atlas.
local function applyScale(scale,left,top)
 win:SetScale(scale)
 if left and top then
  win:ClearAllPoints()
  win:SetPoint("TOPLEFT",UIParent,"BOTTOMLEFT",left/scale,top/scale)
 end
end
function a.sizeMap(w,h)
 local left,top=win:GetLeft(),win:GetTop()
 local old=win:GetScale()
 local scale=a.fit(a.compact and a.db.overlayScale or a.db.scale or 1,w,h)
 win:SetSize(w,h)
 if a.sizedByGrip and left and top then applyScale(scale,left*old,top*old)
 else applyScale(scale) end
end
local grip=CreateFrame("Button",nil,win)
a.resizeGrip=grip
grip:SetPoint("BOTTOMRIGHT",win,"BOTTOMRIGHT",-1,1)
grip:SetSize(26,26)
grip:SetFrameLevel((win:GetFrameLevel() or 1)+3)
grip:RegisterForDrag("LeftButton")
for i=1,3 do
 local line=grip:CreateLine(nil,"OVERLAY")
 line:SetStartPoint("BOTTOMRIGHT",grip,-3,3+6*i)
 line:SetEndPoint("BOTTOMRIGHT",grip,-3-6*i,3)
 line:SetThickness(2)
 a.paint(line,a.colors.turquoise)
end
local function finishResize()
 grip:SetScript("OnUpdate",nil)
 if a.resizing then
  a.resizing=nil
  a.testEvent("resized")
 end
end
grip:SetScript("OnDragStop",finishResize)
grip:SetScript("OnHide",finishResize)
grip:SetScript("OnDragStart",function()
 if not a.compact then return end
 local startX,startY=GetCursorPosition()
 local scale=win:GetScale()
 local unit=UIParent:GetEffectiveScale()
 local left,top=win:GetLeft()*scale,win:GetTop()*scale
 grip:SetScript("OnUpdate",function()
  local x,y=GetCursorPosition()
  local delta=((x-startX)*538+(startY-y)*398)/(unit*(538^2+398^2))
  local size=a.fit(math.max(.4,math.min(1.6,scale+delta)),538,398)
  if math.abs(size-scale)>.01 then a.resizing=true end
  a.db.overlayScale=size
  a.sizedByGrip=true
  applyScale(size,left,top)
 end)
end)
grip:SetScript("OnEnter",function()
 GameTooltip:SetOwner(grip,"ANCHOR_LEFT")
 GameTooltip:AddLine("Drag to resize • Right-click to reset")
 GameTooltip:Show()
end)
grip:SetScript("OnLeave",function() GameTooltip:Hide() end)
grip:RegisterForClicks("RightButtonUp")
grip:SetScript("OnClick",function()
 a.db.overlayScale=1
 a.showAtlas()
end)
