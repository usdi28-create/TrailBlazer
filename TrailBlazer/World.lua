-- Standalone viewport. All map art and POIs share one normalized transform.
local _,a=...
local c={ink={.055,.075,.08},cedar={.115,.15,.16},sand={1,.9,.69},teal=a.colors.teal,turquoise=a.colors.turquoise}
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
local function trim(parent,point)
 local line=parent:CreateTexture(nil,"BORDER")
 line:SetPoint(point.."LEFT",parent,point.."LEFT")
 line:SetPoint(point.."RIGHT",parent,point.."RIGHT")
 line:SetHeight(1)
 a.paint(line,{.67,.48,.24})
end
trim(f,"TOP") trim(f,"BOTTOM")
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
 trim(b,"BOTTOM")
 b.caption=text(b,c.sand)
 b.caption:SetPoint("CENTER")
 b.caption:SetText(s)
 b:SetScript("OnEnter",function() a.paint(bg,c.teal) end)
 b:SetScript("OnLeave",function() a.paint(bg,c.cedar) end)
 b:SetScript("OnClick",fn)
 return b
end
local title=text(f,c.turquoise)
local brand=f:CreateFontString(nil,"OVERLAY","GameFontNormalLarge")
brand:SetPoint("TOPLEFT",13,-10)
brand:SetText("TrailBlazer")
brand:SetTextColor(1,.79,.39)
title:SetPoint("TOPLEFT",13,-48)
title:SetPoint("TOPRIGHT",f,"TOPRIGHT",-353,-48)
title:SetHeight(16)
local footer=text(f,c.sand)
footer:SetPoint("BOTTOMLEFT",10,8)
local board=CreateFrame("Frame",nil,f)
f.board=board
board:SetPoint("TOPLEFT",7,-77)
board:SetPoint("BOTTOMRIGHT",-7,35)
board:SetClipsChildren(true)
board:EnableMouse(true)
board:EnableMouseWheel(true)
fill(board,{.05,.07,.075})
local tiles,pins,items={},{},{}
local map,layer,zoom,cx,cy=nil,nil,1,.5,.5
local w,h,ox,oy=1,1,0,0
local function paperArt(id)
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
local function art(id)
 local l,files=paperArt(id)
 if l then return l,files end
 local z=a.zoneRects[id]
 if z and C_Map.GetMapArtLayers and not a.db.paperZone then
  return {layerWidth=z[2]-z[3],layerHeight=z[4]-z[5],tileWidth=256,tileHeight=256,terrainOnly=true},{}
 end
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
 local explored=not l.terrainOnly and a.read(C_MapExplorationInfo and C_MapExplorationInfo.GetExploredMapTextures,id)
 for _,e in ipairs(explored or {}) do
  if e.fileDataIDs and e.textureWidth and e.textureHeight and e.offsetX and e.offsetY then
   sheet(e.fileDataIDs,e.offsetX,e.offsetY,e.textureWidth,e.textureHeight,true)
  end
 end
 for i=n+1,#tiles do tiles[i]:Hide() end
 f.tileCount=n
end

local icons={Loot="INV_Misc_Bag_09",Flight="Ability_Mount_Wyvern_01",Inn="INV_Misc_Rune_01",Bank="INV_Misc_Bag_10",
 Auction="INV_Misc_Coin_01",Stable="Ability_Hunter_BeastCall",Repair="Trade_BlackSmithing",
 Trainer="INV_Misc_Book_09",Vendor="INV_Misc_Bag_07",Destination="INV_Misc_Map_01",
 Objective="Ability_Hunter_SniperShot",Search="INV_Misc_Spyglass_03"}
local function collect()
 items={}
 f.quests={}
 local seen={}
 local function include(key,kind,quest)
  local row=a.npcData[key]
  if not row then return end
  for m,x,y in row[4]:gmatch("(%d+),([%d.]+),([%d.]+),%d+") do
   local u,v=a.projectCity(map,tonumber(m),x/100,y/100)
   if u then
    local entry={id=key,x=u,y=v,kind=kind,quest=quest and quest.title}
    if quest and not quest.first then quest.first=entry end
    if not seen[key] then items[#items+1]=entry end
   end
  end
  seen[key]=true
 end
 for _,id in ipairs(a.searchNPC or {}) do include(id,"Search") end
 local q=C_QuestLog or {}
 local count=a.read(q.GetNumQuestLogEntries or GetNumQuestLogEntries)
 for i=1,a.number(count) and count or 0 do
  local id,done,name
  local info=a.read(q.GetInfo,i)
  if info and not info.isHeader then id,name=info.questID,info.title
  elseif GetQuestLogTitle then
   local ok,label,_,_,header,_,complete,_,key=pcall(GetQuestLogTitle,i)
   if ok and not header then id,done,name=key,complete==1 or complete==true,label end
  end
  if a.number(id) and id>0 then
   local ready=a.read(q.IsComplete,id)
   if ready~=nil then done=ready==true or ready==1 end
   local quest={title=name or ("Quest "..id),done=done,details={}}
   f.quests[#f.quests+1]=quest
   for _,obj in ipairs(a.read(q.GetQuestObjectives,id) or {}) do
    if obj.text and not obj.finished then table.insert(quest.details,obj.text) end
   end
   local link=a.questNPC[id]
   if link and not a.db.hideQuestNPC then
    for _,key in ipairs(link[done and 2 or 1]) do include(key,done and "Turn-in" or "Objective",quest) end
    if not done then for _,key in ipairs(link[3] or {}) do include(key,"Loot",quest) end end
   end
  end
 end
 -- Questie's optional availability cache is read only. Never infer eligibility from a static quest list.
 if not a.db.hideQuestNPC and QuestieLoader and QuestieLoader.ImportModule then
  local api=a.read(QuestieLoader.ImportModule,QuestieLoader,"AvailableQuests")
  local byNPC=api and api.__availableQuestsByNpc
  if type(byNPC)=="table" then
   for id,qs in pairs(byNPC) do
    if type(qs)=="table" and next(qs) then include(id,"Available") end
   end
  end
 end
 if not a.db.hideServices then
  for _,zone in ipairs({map,a.childCity[map]}) do
   local keys={}
   for id in pairs(a.services[zone] or {}) do keys[#keys+1]=id end
   table.sort(keys)
   for _,id in ipairs(keys) do include(id,a.services[zone][id]) end
  end
 end
 -- Avoid letting a single dense creature spawn group consume the whole pin budget.
 local buckets,order={},{}
 for _,p in ipairs(items) do
  if not buckets[p.id] then buckets[p.id]={} order[#order+1]=p.id end
  local b=buckets[p.id]
  b[#b+1]=p
 end
 items={}
 local i=1
 while #order>0 do
  local more={}
  for _,key in ipairs(order) do
   local b=buckets[key]
   items[#items+1]=b[i]
   if b[i+1] then more[#more+1]=key end
  end
  order=more
  i=i+1
 end
 if f.refreshList then f.refreshList(items) end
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
  if p.quest then GameTooltip:AddLine(p.quest,.4,1,.8) end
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
local follow
local function draw()
 if not layer then return end
 local bw,bh=board:GetWidth(),board:GetHeight()
 if bw<=0 or bh<=0 then return end
 local scale=math.min(bw/layer.layerWidth,bh/layer.layerHeight)*zoom
 w,h=layer.layerWidth*scale,layer.layerHeight*scale
 local function bound(v,r) return r>=.5 and .5 or math.max(r,math.min(1-r,v)) end
 cx,cy=bound(cx,bw/(2*w)),bound(cy,bh/(2*h))
 ox,oy=bw/2-cx*w,bh/2-cy*h
 f.surfaceCount=a.surface(board,not a.db.paperZone and map or 0,ox,oy,w,h)
 if f.view then f.view.caption:SetText(f.surfaceCount>0 and "Terrain" or "Paper") end
 for i=1,f.tileCount do
  local t=tiles[i]
  t:SetShown(f.surfaceCount==0)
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
  if p.kind=="Available" or p.kind=="Turn-in" then
   b.icon:SetTexture(p.kind=="Available" and "Interface\\GossipFrame\\AvailableQuestIcon" or "Interface\\GossipFrame\\ActiveQuestIcon")
  else b.icon:SetTexture("Interface\\Icons\\"..icons[p.kind]) end
  place(b,p.x,p.y)
 end
 local goal=a.db.queue[1]
 if goal then
  local x,y=a.projectCity(map,goal.map,goal.x,goal.y)
  if x then pin({x=x,y=y,name=goal.name,kind="Destination"}) end
 end
 for _,p in ipairs(items) do if n>=140 then break end pin(p) end
 for i=n+1,#pins do pins[i]:Hide() end
 f.pins,f.count,f.zoom=pins,n,zoom
 footer:SetText(("%d%%   •   %d pins   •   %s"):format(zoom*100,n,f.surfaceCount>0 and "Terrain" or "Paper"))
 updatePlayer()
end
local function cursor()
 local x,y=GetCursorPosition()
 local scale=board:GetEffectiveScale()
 return x/scale-board:GetLeft(),board:GetTop()-y/scale
end
board:SetScript("OnMouseWheel",function(_,delta)
 local x,y=cursor()
 local z=math.max(1,math.min(16,zoom*1.25^delta))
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
 f:SetSize(math.min(a.db.worldW or 1080,UIParent:GetWidth()),math.min(a.db.worldH or 680,UIParent:GetHeight()))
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
button(-153,46,"Reset",function() f.follow=false follow.caption:SetText("Follow") a.testEvent("resetZone") zoom,cx,cy=1,.5,.5 draw() end)
button(-204,55,"Clear",function() a.testEvent("clearSearch") a.searchNPC=nil collect() draw() end)
local questButton=button(-264,62,"Quests",function(self)
 a.db.hideQuestNPC=not a.db.hideQuestNPC
 a.testEvent(a.db.hideQuestNPC and "questsOff" or "questsOn")
 self.caption:SetText(a.db.hideQuestNPC and "Q off" or "Quests")
 collect()
 draw()
end)
local function tool(x,width,label,fn)
 local b=button(x,width,label,fn)
 b:ClearAllPoints()
 b:SetPoint("TOPRIGHT",f,"TOPRIGHT",x,-41)
 return b
end
local function centerPlayer()
 local p=a.read(C_Map.GetPlayerMapPosition,map,"player")
 if not p or (issecretvalue and issecretvalue(p)) then return end
 local x,y=a.read(p.GetXY,p)
 if a.number(x) and a.number(y) and (cx~=x or cy~=y) then cx,cy=x,y return true end
end
f.view=tool(-7,76,"Terrain",function()
 if layer.terrainOnly then return end
 a.db.paperZone=not a.db.paperZone
 draw()
end)
follow=tool(-88,74,"Follow",function(self)
 f.follow=not f.follow
 self.caption:SetText(f.follow and "Following" or "Follow")
 if f.follow then zoom=math.max(zoom,3) centerPlayer() draw() end
end)
tool(-167,86,"My position",function() zoom=math.max(zoom,3) centerPlayer() draw() end)
local service=tool(-258,90,"Services",function(self)
 a.db.hideServices=not a.db.hideServices
 self.caption:SetText(a.db.hideServices and "Services off" or "Services")
 collect() draw()
end)
local search=CreateFrame("EditBox",nil,f,"InputBoxTemplate")
search:SetAutoFocus(false)
search:SetPoint("TOPLEFT",f,"TOPLEFT",151,-7)
search:SetPoint("TOPRIGHT",f,"TOPRIGHT",-342,-7)
search:SetHeight(24)
search:SetMaxLetters(64)
local hint=text(search,{.65,.72,.73})
hint:SetPoint("LEFT",5,0)
hint:SetText("Search NPC or service    /    Enter")
search:SetScript("OnTextChanged",function(self) hint:SetShown(self:GetText()=="") end)
search:SetScript("OnEscapePressed",function(self) self:ClearFocus() end)
search:SetScript("OnEnterPressed",function(self)
 local q=self:GetText()
 self:ClearFocus()
 if q~="" then a.command("find "..q) end
end)
local dock=CreateFrame("Frame",nil,f)
dock:SetPoint("TOPRIGHT",-7,-77)
dock:SetPoint("BOTTOMRIGHT",-7,35)
dock:SetWidth(270)
fill(dock,{.092,.105,.107})
trim(dock,"TOP")
local heading=text(dock,c.sand)
heading:SetPoint("TOPLEFT",10,-44)
local rows,entries,offset,tab={},{},0,"Quests"
local function refresh()
 for _,b in ipairs(rows) do b:Hide() end
 if not dock:IsShown() then return end
 local count=math.max(1,math.floor((dock:GetHeight()-68)/48))
 offset=math.max(0,math.min(offset,#entries-count))
 heading:SetText(tab.."  •  "..#entries..(#entries>count and "    Scroll for more" or ""))
 for i=1,math.min(count,#entries-offset) do
  local b=rows[i]
  if not b then
   b=CreateFrame("Button",nil,dock)
   rows[i]=b
   b:SetSize(256,46)
   b:SetPoint("TOPLEFT",7,-62-(i-1)*48)
   fill(b,i%2==1 and {.125,.142,.14} or {.11,.12,.12})
   b:SetHighlightTexture("Interface\\QuestFrame\\UI-QuestTitleHighlight")
   b.nameLine=text(b,c.turquoise)
   b.sub=text(b,c.sand)
   for j,v in ipairs({b.nameLine,b.sub}) do
    v:SetPoint("TOPLEFT",8,-5-(j-1)*19)
    v:SetSize(238,17)
    v:SetWordWrap(false)
   end
   b:SetScript("OnClick",function(self)
    local p=self.entry.first
    if p then
     f.follow=false follow.caption:SetText("Follow")
     cx,cy,zoom=p.x,p.y,math.max(zoom,5)
     draw()
    end
   end)
   b:SetScript("OnEnter",function(self)
    local e=self.entry
    GameTooltip:SetOwner(self,"ANCHOR_LEFT")
    GameTooltip:AddLine(e.title,1,.82,.4)
    for _,line in ipairs(e.details) do GameTooltip:AddLine(line,1,1,1,true) end
    if e.first then GameTooltip:AddLine("Click to center on this location",.3,.9,.8) end
    GameTooltip:Show()
   end)
   b:SetScript("OnLeave",function(self) if GameTooltip:IsOwned(self) then GameTooltip:Hide() end end)
  end
  local e=entries[i+offset]
  b.entry=e
  b.nameLine:SetText(e.title)
  b.sub:SetText(e.details[1] or (e.done and "Ready to turn in" or e.first and "Show on map" or "No local NPC link"))
  b:Show()
 end
end
local tabs={}
function f.refreshList(list)
 if a.searchNPC and f.lastSearch~=a.searchNPC then tab,offset="Search",0 end
 f.lastSearch=a.searchNPC
 for k,v in pairs(tabs) do v.caption:SetTextColor(unpack(k==tab and c.turquoise or c.sand)) end
 entries={}
 if tab=="Quests" then entries=f.quests or {}
 elseif tab=="Route" then
  for i,p in ipairs(a.db.queue) do
   local x,y=a.projectCity(map,p.map,p.x,p.y)
   entries[i]={title=i.."  "..p.name,details={x and ("%.1f, %.1f"):format(x*100,y*100) or "Other zone"},first=x and {x=x,y=y}}
  end
 else
  local used={}
  for _,p in ipairs(list) do
   if not used[p.id] and (tab=="Local" or p.kind=="Search") then
    used[p.id]=true
    entries[#entries+1]={title=a.npcData[p.id][1],first=p,details={("%s    %.1f, %.1f"):format(p.kind,p.x*100,p.y*100)}}
   end
  end
 end
 refresh()
end
for i,value in ipairs({"Quests","Local","Search","Route"}) do
 local b=button(0,62,value,function()
  tab,offset=value,0
  f.refreshList(items)
 end)
 tabs[value]=b
 b:SetParent(dock)
 b:ClearAllPoints()
 b:SetPoint("TOPLEFT",dock,"TOPLEFT",6+(i-1)*65,-6)
end
dock:EnableMouseWheel(true)
dock:SetScript("OnMouseWheel",function(_,d) offset=offset-d refresh() end)
local function layout()
 if not a.db then return end
 local width=f:GetWidth()
 local show=width>=820 and not a.db.collapseList
 dock:SetShown(show)
 search:SetShown(width>=660)
 board:ClearAllPoints()
 board:SetPoint("TOPLEFT",7,-77)
 board:SetPoint("BOTTOMRIGHT",show and -283 or -7,35)
 service.caption:SetText(a.db.hideServices and "Services off" or "Services")
 refresh()
end
f:SetScript("OnSizeChanged",layout)
local function bottom(x,width,label,fn)
 local b=button(0,width,label,fn)
 b:ClearAllPoints()
 b:SetPoint("BOTTOMRIGHT",f,"BOTTOMRIGHT",x,4)
end
bottom(-28,62,"Panel",function()
 if f:GetWidth()<820 then f:SetWidth(math.min(950,UIParent:GetWidth())) a.db.collapseList=false
 else a.db.collapseList=not a.db.collapseList end
 layout()
end)
bottom(-95,32,"+",function() zoom=math.min(16,zoom*1.25) draw() end)
bottom(-132,32,"-",function() zoom=math.max(1,zoom/1.25) draw() end)

f.sidebar=dock
local dirty,elapsed=true,0
f:SetScript("OnHide",function() search:ClearFocus() dx=nil f:StopMovingOrSizing() end)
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
  f.follow=false follow.caption:SetText("Follow")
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
 if f.follow and centerPlayer() then draw() end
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
 layout()
 collect()
 draw()
 return true
end
