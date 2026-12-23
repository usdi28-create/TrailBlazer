-- Standalone viewport. All map art and POIs share one normalized transform.
local _,a=...
local c=a.colors
local f=CreateFrame("Frame",nil,UIParent)
a.outside=f
f:Hide()
f:SetFrameStrata("HIGH")
f:SetClampedToScreen(true)
f:SetMovable(true)
f:EnableMouse(true)
f:SetResizable(true)
if f.SetResizeBounds then f:SetResizeBounds(510,330) end
local function fill(p,color,layer)
 local t=p:CreateTexture(nil,layer or "BACKGROUND")
 t:SetAllPoints()
 a.paint(t,color)
 return t
end
fill(f,c.ink)
local function text(p,color)
 local t=p:CreateFontString(nil,"OVERLAY","GameFontHighlightSmall")
 t:SetTextColor(unpack(color))
 t:SetJustifyH("LEFT")
 return t
end
local function button(x,w,s,fn)
 local b=CreateFrame("Button",nil,f)
 b:SetPoint("TOPRIGHT",x,-5)
 b:SetSize(w,28)
 local bg=fill(b,c.cedar)
 b.caption=text(b,c.sand)
 b.caption:SetPoint("CENTER")
 b.caption:SetText(s)
 b:SetScript("OnEnter",function() a.paint(bg,c.teal) end)
 b:SetScript("OnLeave",function() a.paint(bg,c.cedar) end)
 b:SetScript("OnClick",fn)
 return b
end
local title=text(f,c.turquoise)
title:SetPoint("TOPLEFT",12,-12)
title:SetPoint("TOPRIGHT",f,"TOPRIGHT",-330,-12)
title:SetHeight(16)
local footer=text(f,c.sand)
footer:SetPoint("BOTTOMLEFT",10,8)
local board=CreateFrame("Frame",nil,f)
f.board=board
board:SetPoint("TOPLEFT",5,-38)
board:SetPoint("BOTTOMRIGHT",-5,29)
board:SetClipsChildren(true)
board:EnableMouse(true)
board:EnableMouseWheel(true)
fill(board,{.05,.07,.075})
local tiles,pins,items={},{},{}
local map,layer,zoom,cx,cy=nil,nil,1,.5,.5
local w,h,ox,oy=1,1,0,0
local function art(id)
 local layers=a.read(C_Map.GetMapArtLayers,id)
 local l=layers and layers[1]
 if not l then return end
 for _,k in ipairs({"layerWidth","layerHeight","tileWidth","tileHeight"}) do
  if not a.number(l[k]) or l[k]<=0 then return end
 end
 local files=a.read(C_Map.GetMapArtLayerTextures,id,1)
 local count=math.ceil(l.layerWidth/l.tileWidth)*math.ceil(l.layerHeight/l.tileHeight)
 if count>128 or not files then return end
 for i=1,count do if not files[i] or files[i]==0 then return end end
 return l,files
end
local function power(n)
 local v=16
 while v<n do v=v*2 end
 return v
end
local function load(id,l,files)
 map,layer,zoom,cx,cy=id,l,1,.5,.5
 local info=a.read(C_Map.GetMapInfo,map)
 title:SetText(info and info.name or "TrailBlazer")
 local n=0
 local function sheet(list,x,y,width,height,overlay)
  local tw,th=l.tileWidth,l.tileHeight
  local cols=math.ceil(width/tw)
  for i,file in ipairs(list) do
   local dx,dy=(i-1)%cols*tw,math.floor((i-1)/cols)*th
   local u,v=math.min(tw,width-dx),math.min(th,height-dy)
   if file and u>0 and v>0 then
    n=n+1
    local t=tiles[n] or board:CreateTexture(nil,"BORDER")
    tiles[n]=t
    t:SetDrawLayer(overlay and "ARTWORK" or "BORDER")
    t:SetTexture(file)
    t:SetTexCoord(0,u/(overlay and power(u) or tw),0,v/(overlay and power(v) or th))
    t.u,t.v,t.w,t.h=(x+dx)/l.layerWidth,(y+dy)/l.layerHeight,u/l.layerWidth,v/l.layerHeight
    t:Show()
   end
  end
 end
 sheet(files,0,0,l.layerWidth,l.layerHeight)
 local explored=a.read(C_MapExplorationInfo and C_MapExplorationInfo.GetExploredMapTextures,id)
 for _,e in ipairs(explored or {}) do
  if e.fileDataIDs and e.textureWidth and e.textureHeight and e.offsetX and e.offsetY then
   sheet(e.fileDataIDs,e.offsetX,e.offsetY,e.textureWidth,e.textureHeight,true)
  end
 end
 for i=n+1,#tiles do tiles[i]:Hide() end
 f.tileCount=n
end

local function collect()
 items={}
 local seen={}
 local function include(key,kind)
  local row=a.npcData[key]
  if not row or seen[key] then return end
  seen[key]=true
  for m,x,y in row[4]:gmatch("(%d+),([%d.]+),([%d.]+),%d+") do
   if tonumber(m)==map then
    items[#items+1]={id=key,x=x/100,y=y/100,kind=kind}
   end
  end
 end
 for _,id in ipairs(a.searchNPC or {}) do include(id,"Search") end
 if a.db.hideQuestNPC then return end
 local q=C_QuestLog or {}
 local count=a.read(q.GetNumQuestLogEntries or GetNumQuestLogEntries)
 if not a.number(count) then return end
 for i=1,count do
  local id,done
  local info=a.read(q.GetInfo,i)
  if info and not info.isHeader then id=info.questID
  elseif GetQuestLogTitle then
   local ok,_,_,_,header,_,complete,_,key=pcall(GetQuestLogTitle,i)
   if ok and not header then id,done=key,complete==1 or complete==true end
  end
  local link=a.number(id) and a.questNPC[id]
  if link then
   local ready=a.read(q.IsComplete,id)
   if ready~=nil then done=ready==true or ready==1 end
   for _,key in ipairs(link[done and 2 or 1]) do include(key,done and "Turn-in" or "Objective") end
  end
 end
end
local function makePin()
 local b=CreateFrame("Button",nil,board)
 b:SetSize(19,19)
 local icon=b:CreateTexture(nil,"ARTWORK")
 icon:SetAllPoints()
 b.icon=icon
 b:SetScript("OnEnter",function(self)
  local p=self.data
  GameTooltip:SetOwner(self,"ANCHOR_RIGHT")
  GameTooltip:AddLine(p.name,1,.8,.4)
  GameTooltip:AddLine(("%s  %.2f, %.2f"):format(p.kind,p.x*100,p.y*100))
  if p.id then GameTooltip:AddLine("Click to navigate to this spawn") end
  GameTooltip:Show()
 end)
 local function leave(self) if GameTooltip and GameTooltip:IsOwned(self) then GameTooltip:Hide() end end
 b:SetScript("OnLeave",leave)
 b:SetScript("OnHide",leave)
 b:SetScript("OnClick",function(self)
  local p=self.data
  if p.id and not InCombatLockdown() and not IsInInstance() and map==a.read(C_Map.GetBestMapForUnit,"player") then
   a.testEvent("clickNPC")
   a.pinWaypoint(map,p.x*100,p.y*100,a.npcData[p.id][1])
   a.tick()
  end
 end)
 return b
end
local player=CreateFrame("Frame",nil,board)
player:SetSize(28,28)
player:SetFrameLevel((board:GetFrameLevel() or 0)+5)
local arrow=player:CreateTexture(nil,"OVERLAY")
arrow:SetAllPoints()
arrow:SetTexture("Interface\\Minimap\\MinimapArrow")
local function place(obj,x,y)
 obj:ClearAllPoints()
 obj:SetPoint("CENTER",board,"TOPLEFT",ox+x*w,-oy-y*h)
 obj:Show()
end
local function updatePlayer()
 local p=a.read(C_Map.GetPlayerMapPosition,map,"player")
 if p and not (issecretvalue and issecretvalue(p)) then
  local x,y=a.read(p.GetXY,p)
  if a.number(x) and a.number(y) then
   place(player,x,y)
   local angle=a.read(GetPlayerFacing)
   arrow:SetRotation(a.number(angle) and angle or 0)
   return
  end
 end
 player:Hide()
end
local function draw()
 if not layer then return end
 local bw,bh=board:GetWidth(),board:GetHeight()
 if bw<=0 or bh<=0 then return end
 local scale=math.min(bw/layer.layerWidth,bh/layer.layerHeight)*zoom
 w,h=layer.layerWidth*scale,layer.layerHeight*scale
 local function bound(v,r) return r>=.5 and .5 or math.max(r,math.min(1-r,v)) end
 cx,cy=bound(cx,bw/(2*w)),bound(cy,bh/(2*h))
 ox,oy=bw/2-cx*w,bh/2-cy*h
 for i=1,f.tileCount do
  local t=tiles[i]
  t:ClearAllPoints()
  t:SetPoint("TOPLEFT",board,"TOPLEFT",ox+t.u*w,-oy-t.v*h)
  t:SetSize(t.w*w,t.h*h)
 end
 local cells,n={},0
 local function pin(p)
  local x,y=ox+p.x*w,oy+p.y*h
  if x<0 or x>bw or y<0 or y>bh then return end
  local cell=math.floor(x/18)*10000+math.floor(y/18)
  if cells[cell] then return end
  cells[cell]=true
  n=n+1
  local b=pins[n] or makePin()
  pins[n],b.data=b,p
  if p.id then
   local row=a.npcData[p.id]
   p.name=row[1]..(row[2]~="" and " • "..row[2] or "")..(row[3] and " • patrol" or "")
  end
  b.icon:SetTexture("Interface\\Icons\\"..(p.kind=="Destination" and "INV_Misc_Map_01" or
    p.kind=="Turn-in" and "INV_Letter_15" or p.kind=="Objective" and "Ability_Hunter_SniperShot" or "INV_Misc_Spyglass_03"))
  place(b,p.x,p.y)
 end
 local goal=a.db.queue[1]
 if goal and goal.map==map then pin({x=goal.x,y=goal.y,name=goal.name,kind="Destination"}) end
 for _,p in ipairs(items) do if n>=80 then break end pin(p) end
 for i=n+1,#pins do pins[i]:Hide() end
 f.pins,f.count,f.zoom=pins,n,zoom
 footer:SetText(("%d%%   •   Wheel to zoom   •   Drag to pan   •   %d markers   •   /tb find name"):format(zoom*100,n))
 updatePlayer()
end
local function cursor()
 local x,y=GetCursorPosition()
 local scale=board:GetEffectiveScale()
 return x/scale-board:GetLeft(),board:GetTop()-y/scale
end
board:SetScript("OnMouseWheel",function(_,delta)
 local x,y=cursor()
 local z=math.max(1,math.min(8,zoom*1.25^delta))
 cx=cx+(x-board:GetWidth()/2)/w*(1-zoom/z)
 cy=cy+(y-board:GetHeight()/2)/h*(1-zoom/z)
 if zoom~=z then a.testEvent("wheelZoom") end
 zoom=z
 draw()
end)
local dx,dy,startX,startY
board:RegisterForDrag("LeftButton")
board:SetScript("OnDragStart",function() dx,dy=cursor() startX,startY=cx,cy end)
board:SetScript("OnDragStop",function()
 if dx and (math.abs(cx-startX)+math.abs(cy-startY)>.001) then a.testEvent("panZone") end
 dx=nil
end)
f:RegisterForDrag("LeftButton")
f:SetScript("OnDragStart",function() if not f.full then f:StartMoving() end end)
f:SetScript("OnDragStop",function() f:StopMovingOrSizing() end)
local grip=CreateFrame("Button",nil,f)
grip:SetSize(24,24)
grip:SetPoint("BOTTOMRIGHT")
grip:SetNormalTexture("Interface\\ChatFrame\\UI-ChatIM-SizeGrabber-Up")
grip:SetScript("OnMouseDown",function(_,key)
 if key=="LeftButton" then f.oldW,f.oldH=f:GetWidth(),f:GetHeight() f:StartSizing("BOTTOMRIGHT") end
end)
grip:SetScript("OnMouseUp",function()
 f:StopMovingOrSizing()
 a.db.worldW,a.db.worldH=f:GetWidth(),f:GetHeight()
 if f.oldW and (f.oldW~=a.db.worldW or f.oldH~=a.db.worldH) then a.testEvent("resizeZone") end
 f.oldW=nil
end)
f.grip=grip
board:SetScript("OnSizeChanged",draw)
local function window()
 f:ClearAllPoints()
 f:SetSize(math.min(a.db.worldW or 820,UIParent:GetWidth()),math.min(a.db.worldH or 575,UIParent:GetHeight()))
 if f.left and f.top then f:SetPoint("TOPLEFT",UIParent,"BOTTOMLEFT",f.left,f.top)
 else f:SetPoint("CENTER") end
end
f.expand=button(-40,108,"Fullscreen",function(self)
 if f.full then
  f.full=false
  window()
  self.caption:SetText("Fullscreen")
 else
  f.left,f.top=f:GetLeft(),f:GetTop()
  a.db.worldW,a.db.worldH=f:GetWidth(),f:GetHeight()
  f.full=true
  f:ClearAllPoints()
  f:SetAllPoints(UIParent)
  self.caption:SetText("Exit fullscreen")
 end
 a.testEvent(f.full and "expandZone" or "restoreZone")
 grip:SetShown(not f.full)
 draw()
end)
button(-5,30,"X",function() f:Hide() end)
button(-153,46,"Reset",function() a.testEvent("resetZone") zoom,cx,cy=1,.5,.5 draw() end)
button(-204,55,"Clear",function() a.testEvent("clearSearch") a.searchNPC=nil collect() draw() end)
local questButton=button(-264,62,"Quests",function(self)
 a.db.hideQuestNPC=not a.db.hideQuestNPC
 a.testEvent(a.db.hideQuestNPC and "questsOff" or "questsOn")
 self.caption:SetText(a.db.hideQuestNPC and "Q off" or "Quests")
 collect()
 draw()
end)
local dirty,elapsed=true,0
f:SetScript("OnHide",function() dx=nil f:StopMovingOrSizing() end)
f:RegisterEvent("QUEST_LOG_UPDATE")
f:RegisterEvent("MAP_EXPLORATION_UPDATED")
f:SetScript("OnEvent",function(_,event)
 dirty=true
 if event=="MAP_EXPLORATION_UPDATED" then f.reload=true end
end)
f:SetScript("OnUpdate",function(_,dt)
 elapsed=elapsed+dt
 if dx then
  local x,y=cursor()
  cx,cy=cx+(dx-x)/w,cy+(dy-y)/h
  dx,dy=x,y
  draw()
 end
 if elapsed<.1 then return end
 elapsed=0
 if IsInInstance() then f:Hide() return end
 local id=a.read(C_Map.GetBestMapForUnit,"player")
 if id and (id~=map or f.reload) then
  local l,files=art(id)
  if not l then f:Hide() return end
  if id~=map then a.testEvent("zoneChange") end
  load(id,l,files)
  f.reload,dirty=false,true
 end
 if dirty or f.goal~=a.db.queue[1] then
  f.goal=a.db.queue[1]
  collect()
  draw()
  dirty=false
 else updatePlayer() end
end)
function a.worldMap(toggle)
 if toggle and f:IsShown() then f:Hide() return true end
 if IsInInstance() then return false end
 local id=a.read(C_Map.GetBestMapForUnit,"player")
 if not a.number(id) then return false end
 if not f:IsShown() or id~=map then
  local l,files=art(id)
  if not l then return false end
  load(id,l,files)
  if not f.full then window() end
 end
 a.win:Hide()
 questButton.caption:SetText(a.db.hideQuestNPC and "Q off" or "Quests")
 f:Show()
 collect()
 draw()
 return true
end
