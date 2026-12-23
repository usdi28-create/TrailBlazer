-- Standalone viewport. All map art and POIs share one normalized transform.
local _,a=...
-- Outdoor map only. Keep the player's navigation colors and game frames untouched.
local themes={
 tribal={label="Modern Tribal",art=0,ink={.073,.069,.066},cedar={.19,.155,.133},sand={1,.935,.845},
  teal={.31,.206,.14},turquoise={.4,.94,.83},selected={.055,.265,.25},muted={.845,.796,.72},
  line={.46,.30,.195},accent={.98,.685,.43},panel={.096,.092,.086},card={.139,.133,.122}},
 minimalist={label="Modern Minimalist",ink={.045,.068,.105},cedar={.105,.15,.205},sand={.88,.925,.98},
  teal={.12,.30,.34},turquoise={.35,.94,.83},selected={.065,.265,.28},muted={.69,.76,.84},
  line={.17,.225,.295},accent={.88,.925,.98},panel={.056,.083,.125},card={.081,.115,.166}},
 fantasy={label="Modern Fantasy",art=1,ink={.065,.055,.12},cedar={.164,.143,.249},sand={.978,.949,1},
  teal={.32,.237,.35},turquoise={1,.837,.52},selected={.33,.22,.115},muted={.802,.767,.912},
  line={.43,.336,.213},accent={1,.837,.52},panel={.092,.073,.156},card={.125,.11,.2}}
}
local c=themes.tribal
local bindings,controls={},{}
local function colorText(t,rgb) t:SetTextColor(unpack(rgb)) end
local function bind(t,key,apply)
 bindings[#bindings+1]={t,key,apply}
 apply(t,c[key])
end
local media="Interface\\AddOns\\TrailBlazer\\Media\\"
local function glyph(t,i)
 t:SetTexture(media.."Interface")
 local x,y=i%4,math.floor(i/4)
 t:SetTexCoord((x+.01)/4,(x+.99)/4,(y+.01)/8,(y+.99)/8)
end
local function tint(t,color) t:SetVertexColor(unpack(color)) end
local function surface(p,color,square)
 local t=p:CreateTexture(nil,"BACKGROUND")
 t:SetAllPoints()
 if square then glyph(t,30)
 else
  t:SetTexture(media.."Interface")
  t:SetTexCoord(.004,.496,.877,.998)
 end
 tint(t,color)
 return t
end
local f=CreateFrame("Frame",nil,UIParent)
a.outside=f
f:Hide()
f:SetFrameStrata("HIGH")
f:SetClampedToScreen(true)
f:SetMovable(true)
f:EnableMouse(true)
f:SetResizable(true)
if f.SetResizeBounds then f:SetResizeBounds(620,430) end
local function fill(p,color,layer)
 local t=p:CreateTexture(nil,layer or "BACKGROUND")
 t:SetAllPoints()
 if type(color)=="string" then bind(t,color,a.paint) else a.paint(t,color) end
 return t
end
fill(f,"ink")
local function trim(parent,point)
 local line=parent:CreateTexture(nil,"BORDER")
 line:SetPoint(point.."LEFT",parent,point.."LEFT")
 line:SetPoint(point.."RIGHT",parent,point.."RIGHT")
 line:SetHeight(1)
 bind(line,"line",a.paint)
end
trim(f,"TOP") trim(f,"BOTTOM")
local locale=GetLocale and GetLocale() or "enUS"
local function font(t,size,bold)
 local face=t:GetFont()
 if locale~="koKR" and locale~="zhCN" and locale~="zhTW" then
  local ok,loaded=pcall(t.SetFont,t,media..(bold and "Carlito-Bold.ttf" or "Carlito-Regular.ttf"),size,"")
  if ok and loaded then return end
 end
 if face then t:SetFont(face,size-1,"") end
end
local function text(p,color)
 local t=p:CreateFontString(nil,"OVERLAY","GameFontHighlightSmall")
 font(t,14)
 bind(t,color,colorText)
 t:SetJustifyH("LEFT")
 return t
end
local symbols={X=3,Fullscreen=4,Reset=7,Panel=24,["+"]=22,["-"]=23}
local tips={X="Close map",Reset="Reset view",Panel="Toggle sidebar",["+"]="Zoom in",["-"]="Zoom out"}
local function symbol(b,index,tip)
 if not b.symbol then
  b.symbol=b:CreateTexture(nil,"ARTWORK")
  b.symbol:SetPoint("CENTER")
  b.symbol:SetSize(19,19)
 end
 glyph(b.symbol,index)
 b.tip=tip
 b.caption:Hide()
end
local function style(b)
 tint(b.bg,b.hover and c.teal or b.active and c.selected or c.cedar)
 b.caption:SetTextColor(unpack(b.active and c.turquoise or c.sand))
 if b.symbol then tint(b.symbol,(b.active or b.hover) and c.turquoise or c.sand) end
end
local function button(x,w,s,fn)
 local b=CreateFrame("Button",nil,f)
 b:SetPoint("TOPRIGHT",x,-10)
 b:SetSize(w,30)
 controls[#controls+1]=b
 b.bg=surface(b,c.cedar,w<=36)
 b.caption=text(b,"sand")
 b.caption:SetPoint("CENTER")
 b.caption:SetWidth(w-6)
 b.caption:SetJustifyH("CENTER")
 b.caption:SetWordWrap(false)
 b.caption:SetText(s)
 if symbols[s] then symbol(b,symbols[s],tips[s] or s) end
 local function leave()
  b.hover=false
  style(b)
  if b.tip and GameTooltip and GameTooltip:IsOwned(b) then GameTooltip:Hide() end
 end
 b:SetScript("OnEnter",function()
  b.hover=true
  style(b)
  if b.tip then
   GameTooltip:SetOwner(b,"ANCHOR_BOTTOM")
   GameTooltip:SetText(b.tip)
   GameTooltip:Show()
  end
 end)
 b:SetScript("OnLeave",leave)
 b:SetScript("OnHide",leave)
 b:SetScript("OnClick",fn)
 return b
end
local divider=f:CreateTexture(nil,"BORDER")
divider:SetPoint("TOPLEFT",8,-49)
divider:SetPoint("TOPRIGHT",-8,-49)
divider:SetHeight(1)
bind(divider,"line",a.paint)
local title=text(f,"turquoise")
font(title,17,true)
local brand=f:CreateFontString(nil,"OVERLAY","GameFontNormalLarge")
local crest=f:CreateTexture(nil,"ARTWORK")
glyph(crest,0)
crest:SetSize(32,32)
crest:SetPoint("TOPLEFT",12,-9)
brand:SetPoint("TOPLEFT",49,-13)
font(brand,21,true)
brand:SetWidth(134)
brand:SetJustifyH("LEFT")
brand:SetText("TrailBlazer")
bind(brand,"accent",colorText)
title:SetPoint("TOPLEFT",15,-62)
title:SetPoint("TOPRIGHT",f,"TOPRIGHT",-387,-62)
title:SetWordWrap(false)
title:SetHeight(20)
local footer=text(f,"sand")
footer:SetPoint("BOTTOMLEFT",13,11)
footer:SetSize(154,17)
footer:SetWordWrap(false)
local board=CreateFrame("Frame",nil,f)
f.board=board
board:SetPoint("TOPLEFT",7,-94)
board:SetPoint("BOTTOMRIGHT",-7,40)
board:SetClipsChildren(true)
board:EnableMouse(true)
board:EnableMouseWheel(true)
fill(board,{.035,.125,.16})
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

local icons={Available=8,["Turn-in"]=9,Objective=10,Loot=11,Flight=12,Inn=13,Bank=14,
 Auction=15,Vendor=16,Repair=17,Trainer=18,Stable=19,Search=20,Destination=21}
local function wide()
 return not a.db.paperZone and a.zoneRects[map]~=nil
end
local function project(id,x,y)
 return a.projectCity(map,id,x,y,wide())
end
local function hidden(kind)
 return a.db.filters and a.db.filters[kind]
end
local function badge(icon,kind) glyph(icon,icons[kind] or icons.Search) end
local function collect()
 items={}
 f.quests={}
 local seen={}
 local function include(key,kind,quest)
  if hidden(kind) then return end
  local row=a.npcData[key]
  if not row then return end
  for m,x,y in row[4]:gmatch("(%d+),([%d.]+),([%d.]+),%d+") do
   local u,v=project(tonumber(m),x/100,y/100)
   local spawn=key..":"..m..":"..x..":"..y
   if u and not a.db.hiddenSpawns[spawn] then
    local entry={spawn=spawn,id=key,map=tonumber(m),u=x/100,v=y/100,x=u,y=v,kind=kind,quest=quest and quest.title}
    if quest and (not quest.first or (quest.first.map~=map and entry.map==map)) then quest.first=entry end
    if not seen[key] then items[#items+1]=entry end
   end
  end
  seen[key]=true
 end
 for _,id in ipairs(a.searchNPC or {}) do include(id,"Search") end
 local q=C_QuestLog or {}
 local count=a.read(q.GetNumQuestLogEntries or GetNumQuestLogEntries)
 for i=1,a.number(count) and count or 0 do
  local id,done,name,level
  local info=a.read(q.GetInfo,i)
  if info and not info.isHeader then id,name,level=info.questID,info.title,info.level
  elseif GetQuestLogTitle then
   local ok,label,lvl,_,header,_,complete,_,key=pcall(GetQuestLogTitle,i)
   if ok and not header then id,done,name,level=key,complete==1 or complete==true,label,lvl end
  end
  if a.number(id) and id>0 then
   local ready=a.read(q.IsComplete,id)
   if ready~=nil then done=ready==true or ready==1 end
   local quest={title=(a.number(level) and level>0 and ("["..level.."] ") or "")..(name or ""),id=id,done=done,details={}}
   f.quests[#f.quests+1]=quest
   for _,obj in ipairs(a.read(q.GetQuestObjectives,id) or {}) do
    if obj.text then table.insert(quest.details,(obj.finished and "|cff7ac9ad" or "")..obj.text..(obj.finished and "|r" or "")) end
   end
   local link=a.questNPC[id]
   if link then
    for _,key in ipairs(link[done and 2 or 1]) do include(key,done and "Turn-in" or "Objective",quest) end
    if not done then for _,key in ipairs(link[3] or {}) do include(key,"Loot",quest) end end
   end
  end
 end
 -- Questie's optional availability cache is read only. Never infer eligibility from a static quest list.
 if not hidden("Available") and QuestieLoader and QuestieLoader.ImportModule then
  local api=a.read(QuestieLoader.ImportModule,QuestieLoader,"AvailableQuests")
  local byNPC=api and api.__availableQuestsByNpc
  if type(byNPC)=="table" then
   for id,qs in pairs(byNPC) do
    if type(qs)=="table" and next(qs) then include(id,"Available") end
   end
  end
 end
 do
  local zones={map}
  if a.childCity[map] then zones[2]=a.childCity[map] end
  if wide() then
   for z in pairs(a.services) do
    if z~=map and z~=zones[2] and a.zoneRects[z] then zones[#zones+1]=z end
   end
  end
  for _,zone in ipairs(zones) do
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
local function zoneName(id)
 local info=a.read(C_Map.GetMapInfo,id)
 return info and info.name or ("Map "..id)
end
local draw
local function makePin()
 local b=CreateFrame("Button",nil,board)
 b:SetSize(23,23)
 local icon=b:CreateTexture(nil,"ARTWORK")
 icon:SetAllPoints()
 b.icon=icon
 b:SetScript("OnEnter",function(self)
  local p=self.data
  GameTooltip:SetOwner(self,"ANCHOR_RIGHT")
  GameTooltip:AddLine(zoneName(p.map),.4,.88,.8)
  GameTooltip:AddLine(p.name,1,.8,.4)
  GameTooltip:AddLine(("%s  %.2f, %.2f"):format(p.kind,p.u*100,p.v*100))
  if p.quest then GameTooltip:AddLine(p.quest,.4,1,.8) end
  if p.id then GameTooltip:AddLine("Click to navigate  •  Right-click to hide") end
  GameTooltip:Show()
 end)
 local function leave(self) if GameTooltip and GameTooltip:IsOwned(self) then GameTooltip:Hide() end end
 b:SetScript("OnLeave",leave)
 b:SetScript("OnHide",leave)
 b:RegisterForClicks("LeftButtonUp","RightButtonUp")
 b:SetScript("OnClick",function(self,mouse)
  local p=self.data
  if mouse=="RightButton" then
   if p.spawn then
    a.db.hiddenSpawns[p.spawn]=true
    a.testEvent("hideSpawn")
    leave(self)
    collect() draw()
   end
   return
  end
  if p.id and not InCombatLockdown() and not IsInInstance() and map==a.read(C_Map.GetBestMapForUnit,"player") then
   a.testEvent("clickNPC")
   a.pinWaypoint(p.map,p.u*100,p.v*100,a.npcData[p.id][1])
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
local captions={}
for _,pair in ipairs({{1412,"KALIMDOR"},{1429,"EASTERN KINGDOMS"},{2521,"ZEPHRAS ISLE"}}) do
 local t=text(board,"sand")
 t:SetText(pair[2])
 t:SetShadowOffset(1,-2)
 font(t,13)
 captions[pair[1]]=t
end
local coordinates=text(f,"sand")
coordinates:SetPoint("BOTTOMLEFT",f,"BOTTOMLEFT",175,11)
coordinates:SetHeight(17)
coordinates:SetWordWrap(false)
local function zoneCoords(id,x,y)
 local u,v=a.projectCity(id,map,x,y,true)
 if u and u>=0 and u<=1 and v>=0 and v<=1 then return u,v end
end
local function fitWorld()
 if not wide() then return 1 end
 local l,t,r,d=a.worldBounds(map)
 local bw,bh=board:GetWidth(),board:GetHeight()
 local sx,sy=layer.layerWidth,layer.layerHeight
 return math.min(bw/((r-l)*sx),bh/((d-t)*sy))/math.min(bw/sx,bh/sy)
end
draw=function()
 if not layer then return end
 local bw,bh=board:GetWidth(),board:GetHeight()
 if bw<=0 or bh<=0 then return end
 zoom=math.max(zoom,fitWorld())
 local scale=math.min(bw/layer.layerWidth,bh/layer.layerHeight)*zoom
 w,h=layer.layerWidth*scale,layer.layerHeight*scale
 local l,t,r,d=0,0,1,1
 if wide() then l,t,r,d=a.worldBounds(map) end
 local function bound(v,extent,lo,hi)
  if extent*2>=hi-lo then return (lo+hi)/2 end
  return math.max(lo+extent,math.min(hi-extent,v))
 end
 cx,cy=bound(cx,bw/(2*w),l,r),bound(cy,bh/(2*h),t,d)
 f.cx,f.cy=cx,cy
 local center=wide() and a.zoneAt(map,cx,cy) or map
 if f.centerMap~=center then
  f.centerMap=center
  if f.tab=="Local" then f.refreshList(items) end
 end
 if wide() and zoom<=fitWorld()*1.4 then title:SetText("World")
 elseif wide() and not a.zoneAt(map,cx,cy) then title:SetText("Open sea")
 else title:SetText(zoneName(center)) end
 ox,oy=bw/2-cx*w,bh/2-cy*h
 f.surfaceCount=a.surface(board,not a.db.paperZone and map or 0,ox,oy,w,h)
 if f.view then f.view.caption:SetText(wide() and "Terrain" or "Paper") end
 for i=1,f.tileCount do
  local t=tiles[i]
  t:SetShown(not wide() or (f.surfaceCount==0 and cx>=0 and cx<=1 and cy>=0 and cy<=1))
  if t:IsShown() then
   t:ClearAllPoints()
   t:SetPoint("TOPLEFT",board,"TOPLEFT",ox+t.u*w,-oy-t.v*h)
   t:SetSize(t.w*w,t.h*h)
  end
 end
 for id,t in pairs(captions) do
  if wide() and zoom<=fitWorld()*2 then
   local u,v=project(id,.5,.5)
   local x=ox+u*w
   local y=oy+v*h
   if id~=2521 then
    local _,north=project(id==1412 and 1438 or 1420,.5,0)
    y=oy+north*h-12
   else y=y-34 end
   t:ClearAllPoints()
   t:SetPoint("CENTER",board,"TOPLEFT",x,-y)
   t:Show()
  else t:Hide() end
 end
 -- Check adjacent buckets too, so two pins cannot touch across a cell edge.
 local cells,repeats,n={},{},0
 local gap=zoom<.5 and 45 or zoom<=1.5 and 33 or 25
 local function pin(p)
  local x,y=ox+p.x*w,oy+p.y*h
  if x<0 or x>bw or y<0 or y>bh then return end
  if p.id and zoom<=1.5 and (repeats[p.id] or 0)>=2 then return end
  local cell=math.floor(x/gap)*10000+math.floor(y/gap)
  for i=-1,1 do
   for j=-1,1 do
    local q=cells[cell+i*10000+j]
    if q and math.abs(x-q.x)<gap and math.abs(y-q.y)<gap then return end
   end
  end
  cells[cell]={x=x,y=y}
  if p.id then repeats[p.id]=(repeats[p.id] or 0)+1 end
  n=n+1
  local b=pins[n] or makePin()
  pins[n],b.data=b,p
  if p.id then
   local row=a.npcData[p.id]
   p.name=row[1]..(row[2]~="" and " • "..row[2] or "")..(row[3] and " • patrol" or "")
  end
  badge(b.icon,p.kind)
  place(b,p.x,p.y)
 end
 local goal=a.db.queue[1]
 if goal and not hidden("Destination") then
  local x,y=project(goal.map,goal.x,goal.y)
  if x then pin({map=goal.map,u=goal.x,v=goal.y,x=x,y=y,name=goal.name,kind="Destination"}) end
 end
 -- Reserve space for fixed quest givers before drawing creature spawn areas.
 local function priority(kind)
  return kind=="Search" or kind=="Turn-in" or kind=="Available"
 end
 for _,first in ipairs({true,false}) do
  for _,p in ipairs(items) do
   if n>=140 then break end
   if priority(p.kind)==first then pin(p) end
  end
 end
 for i=n+1,#pins do pins[i]:Hide() end
 f.pins,f.count,f.zoom=pins,n,zoom
 footer:SetText(("%d%%   •   %d pins"):format(zoom*100,n))
 updatePlayer()
end
local function cursor()
 local x,y=GetCursorPosition()
 local scale=board:GetEffectiveScale()
 return x/scale-board:GetLeft(),board:GetTop()-y/scale
end
local function readout()
 local width=f:GetWidth()-326
 if width<200 then coordinates:Hide() return end
 coordinates:SetWidth(width)
 local p=a.read(C_Map.GetPlayerMapPosition,map,"player")
 local label=""
 if p and not (issecretvalue and issecretvalue(p)) then
  local x,y=a.read(p.GetXY,p)
  if a.number(x) and a.number(y) then label=("You  %.1f, %.1f"):format(x*100,y*100) end
 end
 if board:IsMouseOver() then
  local x,y=cursor()
  x,y=(x-ox)/w,(y-oy)/h
  local id=wide() and a.zoneAt(map,x,y) or map
  local u,v=zoneCoords(id,x,y)
  if u then label=label..("    |cff67dfcb%s|r  %.1f, %.1f"):format(zoneName(id),u*100,v*100) end
 end
 coordinates:SetText(label)
 coordinates:Show()
end
board:SetScript("OnMouseWheel",function(_,delta)
 local x,y=cursor()
 local z=math.max(fitWorld(),math.min(64,zoom*1.25^delta))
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
 if dx then
  local x,y=cursor()
  if x~=dx or y~=dy then
   cx,cy=cx+(dx-x)/w,cy+(dy-y)/h
   f.follow=false follow.caption:SetText("Follow")
   draw()
  end
 end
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
f.expand=button(-48,32,"Fullscreen",function(self)
 if f.full then
  f.full=false
  window()
  self.caption:SetText("Fullscreen")
  symbol(self,4,"Fullscreen")
 else
  f.left,f.top=f:GetLeft(),f:GetTop()
  a.db.worldW,a.db.worldH=f:GetWidth(),f:GetHeight()
  f.full=true
  f:ClearAllPoints()
  f:SetAllPoints(UIParent)
  self.caption:SetText("Exit fullscreen")
  symbol(self,5,"Exit fullscreen")
 end
 a.testEvent(f.full and "expandZone" or "restoreZone")
 grip:SetShown(not f.full)
 draw()
end)
button(-10,32,"X",function() f:Hide() end)
button(-86,32,"Reset",function() f.follow=false follow.caption:SetText("Follow") a.testEvent("resetZone") zoom,cx,cy=1,.5,.5 draw() end)
button(-124,58,"Clear",function() a.testEvent("clearSearch") a.searchNPC=nil collect() draw() end)
local function tool(x,width,label,fn)
 local b=button(x,width,label,fn)
 b:ClearAllPoints()
 b:SetPoint("TOPRIGHT",f,"TOPRIGHT",x,-56)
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
 collect() draw()
end)
follow=tool(-88,74,"Follow",function(self)
 f.follow=not f.follow
 self.caption:SetText(f.follow and "Following" or "Follow")
 if f.follow then zoom=math.max(zoom,3) centerPlayer() draw() end
end)
tool(-167,93,"My position",function() zoom=math.max(zoom,3) centerPlayer() draw() end)
f.world=tool(-265,64,"World",function()
 if not a.zoneRects[map] then return end
 f.follow=false follow.caption:SetText("Follow")
 a.testEvent("worldView")
 a.db.paperZone=false
 local l,t,r,d=a.worldBounds(map)
 zoom,cx,cy=fitWorld(),(l+r)/2,(t+d)/2
 collect() draw()
end)
local menu=CreateFrame("Frame",nil,f)
menu:SetFrameLevel((f:GetFrameLevel() or 1)+30)
menu:SetPoint("TOPRIGHT",f,"TOPRIGHT",-12,-92)
menu:SetSize(356,311)
menu:EnableMouse(true)
fill(menu,"ink")
trim(menu,"TOP") trim(menu,"BOTTOM")
menu:Hide()
f.filters=menu
local header=text(menu,"accent")
header:SetPoint("TOPLEFT",13,-13)
header:SetText("Map markers")
local specs={{"Available","Quest starts"},{"Turn-in","Turn-ins"},{"Objective","Objectives"},{"Loot","Item drops"},
 {"Flight","Flight masters"},{"Inn","Inns"},{"Bank","Banks"},{"Auction","Auction houses"},
 {"Vendor","Vendors"},{"Repair","Repairs"},{"Trainer","Trainers"},{"Stable","Stables"},
 {"Search","Search results"},{"Destination","Destination"}}
local choices={}
local function repaint()
 for _,pair in ipairs(specs) do
  local b=choices[pair[1]]
  local on=not hidden(pair[1])
  b.active=on
  style(b)
  b.caption:SetText((on and "|cff63e6bc+|r  " or "|cffbbbbbb- |r  ")..pair[2])
 end
end
local function option(x,y,width,label,fn)
 local b=button(0,width,label,fn)
 b:SetParent(menu)
 b:ClearAllPoints()
 b:SetPoint("TOPLEFT",menu,"TOPLEFT",x,-y)
 return b
end
for i,pair in ipairs(specs) do
 local key=pair[1]
 choices[key]=option(10+(i-1)%2*171,37+math.floor((i-1)/2)*33,165,"",function()
  a.db.filters[key]=not hidden(key)
  a.testEvent("filter"..key,hidden(key) and 0 or 1)
  repaint() collect() draw()
 end)
 local b=choices[key]
 local icon=b:CreateTexture(nil,"ARTWORK")
 icon:SetSize(18,18) icon:SetPoint("LEFT",7,0)
 badge(icon,key)
 b.caption:ClearAllPoints()
 b.caption:SetPoint("LEFT",31,0)
 b.caption:SetWidth(129)
 b.caption:SetJustifyH("LEFT")
end
menu.choices=choices
local restore=option(200,4,146,"Restore hidden",function()
 a.db.hiddenSpawns={}
 a.testEvent("restoreSpawns")
 collect() draw()
end)
menu.restore=restore
local function all(off)
 if not off then a.db.hiddenSpawns={} end
 for _,pair in ipairs(specs) do a.db.filters[pair[1]]=off end
 repaint() collect() draw()
end
option(10,273,103,"Show all",function() all(false) end)
option(119,273,103,"Hide all",function() all(true) end)
option(228,273,117,"Done",function() menu:Hide() end)
f.filterButton=tool(-334,36,"",function()
 if menu:IsShown() then menu:Hide() else repaint() menu:Show() end
end)
symbol(f.filterButton,1,"Filters")
local function filterState()
 f.filterButton.active=menu:IsShown()
 style(f.filterButton)
end

menu:SetScript("OnHide",filterState)
local search=CreateFrame("EditBox",nil,f)
search:SetAutoFocus(false)
search:SetPoint("TOPLEFT",f,"TOPLEFT",189,-10)
search:SetPoint("TOPRIGHT",f,"TOPRIGHT",-265,-10)
search:SetHeight(30)
search:SetFontObject("GameFontHighlight")
font(search,15)
search:SetTextInsets(35,9,0,0)
search:SetMaxLetters(64)
fill(search,"card")
local lens=search:CreateTexture(nil,"ARTWORK")
glyph(lens,2)
lens:SetSize(17,17)
lens:SetPoint("LEFT",10,0)
bind(lens,"muted",tint)
local hint=text(search,"muted")
hint:SetPoint("LEFT",35,0)
hint:SetText("Find an NPC or service")
search:SetScript("OnTextChanged",function(self) hint:SetShown(self:GetText()=="") end)
search:SetScript("OnEscapePressed",function(self) self:ClearFocus() end)
search:SetScript("OnEnterPressed",function(self)
 local q=self:GetText()
 self:ClearFocus()
 if q~="" then a.command("find "..q) end
end)
local dock=CreateFrame("Frame",nil,f)
dock:SetPoint("TOPRIGHT",-7,-94)
dock:SetPoint("BOTTOMRIGHT",-7,40)
dock:SetWidth(324)
fill(dock,"panel")
trim(dock,"TOP")
local heading=text(dock,"accent")
heading:SetPoint("TOPLEFT",10,-48)
font(heading,16,true)
local rows,entries,offset,tab={},{},0,"Quests"
local prompts={Search="Enter an NPC or service in the search bar.",Route="Click a marker to navigate or Shift-click an NPC row to add a stop.",Quests="Your quest log is empty.",Local="No local markers. Review Filters."}
local empty=text(dock,"sand")
empty:SetPoint("TOPLEFT",12,-91)
empty:SetWidth(298)
local log=button(0,145,"Open quest log",function()
 if InCombatLockdown() then return end
 -- Dispatch the client's own quest action. Keep the native panel and its
 -- hooks under Blizzard's ownership, including when another addon skins it.
 local owner=WorldMapFrame
 local open=owner and owner.HandleUserActionOpenQuestLog
 if not (open or ToggleQuestLog or ToggleWorldMap) then return end
 f:Hide()
 local ok
 if ToggleQuestLog then ok=pcall(ToggleQuestLog) end
 if not ok and open then ok=pcall(open,owner) end
 if not ok and ToggleWorldMap then ok=pcall(ToggleWorldMap) end
 if not ok then f:Show() draw() else a.testEvent("nativeLog") end
end)
log:SetParent(dock)
log:ClearAllPoints()
log:SetPoint("TOPRIGHT",dock,"TOPRIGHT",-7,-41)
f.nativeLog=log

local nextStop=button(0,76,"Next",function() if a.db.queue[1] then a.command("next") collect() draw() end end)
local endTrip=button(0,76,"Stop",function() a.command("stop") collect() draw() end)
for i,b in ipairs({nextStop,endTrip}) do
 b:SetParent(dock) b:ClearAllPoints()
 b:SetPoint("TOPRIGHT",dock,"TOPRIGHT",-7-(i-1)*81,-41)
end
local suggestions={}
for i,name in ipairs({"Banker","Innkeeper","Auctioneer","Trainer","Vendor","Stable Master"}) do
 local b=button(0,147,name,function() search:SetText(name) a.command("find "..name) end)
 b:SetParent(dock)
 b:ClearAllPoints()
 b:SetPoint("TOPLEFT",dock,"TOPLEFT",10+((i-1)%2)*154,-151-math.floor((i-1)/2)*36)
 suggestions[i]=b
end
local function refresh()
 for _,b in ipairs(rows) do b:Hide() end
 if not dock:IsShown() then return end
 local count=#entries
 offset=math.max(0,math.min(offset,count-1))
 heading:SetText(tab.."  •  "..count)
 log:SetShown(tab=="Quests")
 nextStop:SetShown(tab=="Route" and count>0)
 endTrip:SetShown(tab=="Route" and count>0)
 for _,b in ipairs(suggestions) do b:SetShown(count==0 and (tab=="Route" or tab=="Search")) end
 empty:SetShown(count==0)
 empty:SetText(prompts[tab])
 local top=76
 for i=1,count-offset do
  local e=entries[i+offset]
  local rowHeight=math.min(128,math.max(52,34+17*#e.details))
  if top+rowHeight>dock:GetHeight()-5 then break end
  local b=rows[i]
  if not b then
   b=CreateFrame("Button",nil,dock)
   rows[i]=b
   b:SetWidth(310)

   local card=fill(b,"card")
   b.card=card
   b.glyph=b:CreateTexture(nil,"ARTWORK")
   b.glyph:SetSize(24,24)
   b.glyph:SetPoint("TOPLEFT",8,-11)
   b.nameLine=text(b,"turquoise")
   font(b.nameLine,15,true)
   b.sub=text(b,"muted")
   for j,v in ipairs({b.nameLine,b.sub}) do
    v:SetPoint("TOPLEFT",8,-5-(j-1)*19)
    v:SetSize(290,17)
    v:SetWordWrap(false)
   end
   b:SetScript("OnClick",function(self)
    local p=self.entry.first
    if p and p.id and IsShiftKeyDown and IsShiftKeyDown() and not InCombatLockdown() then
     a.pinWaypoint(p.map,p.u*100,p.v*100,a.npcData[p.id][1],true)
     a.tick()
     return
    end
    if p then
     f.follow=false follow.caption:SetText("Follow")
     cx,cy,zoom=p.x,p.y,math.max(zoom,5)
     draw()
    end
   end)
   b:SetScript("OnEnter",function(self)
    a.paint(self.card,c.cedar)
    local e=self.entry
    GameTooltip:SetOwner(self,"ANCHOR_LEFT")
    GameTooltip:AddLine(e.title,1,.82,.4)
    for _,line in ipairs(e.details) do GameTooltip:AddLine(line,1,1,1,true) end
    if e.first then GameTooltip:AddLine("Click to center on this location",.3,.9,.8) end
    if e.first and e.first.id then GameTooltip:AddLine("Shift-click to add a route stop") end
    GameTooltip:Show()
   end)
   b:SetScript("OnLeave",function(self) a.paint(self.card,c.card) if GameTooltip:IsOwned(self) then GameTooltip:Hide() end end)
  end
  b:ClearAllPoints()
  b:SetPoint("TOPLEFT",7,-top)
  b:SetHeight(rowHeight)
  b.sub:SetHeight(rowHeight-25)
  b.sub:SetJustifyV("TOP")
  b.sub:SetWordWrap(true)
  top=top+rowHeight+3
  b.entry=e
  local kind=tab=="Route" and "Destination" or e.first and e.first.kind
  b.glyph:SetShown(kind~=nil and tab~="Quests")
  if b.glyph:IsShown() then badge(b.glyph,kind) end
  for j,t in ipairs({b.nameLine,b.sub}) do
   t:ClearAllPoints()
   t:SetPoint("TOPLEFT",b.glyph:IsShown() and 41 or 12,-7-19*(j-1))
   t:SetWidth(b.glyph:IsShown() and 259 or 290)
  end
  b.nameLine:SetText(e.title)
  b.nameLine:SetTextColor(unpack(e.done and {1,.8,.37} or c.turquoise))
  b.sub:SetText(table.concat(e.details,"\n"))
  b:Show()
 end
end
local tabs={}
function f.refreshList(list)
 if a.searchNPC and f.lastSearch~=a.searchNPC then tab,offset="Search",0 end
 f.tab=tab
 f.lastSearch=a.searchNPC
 for k,v in pairs(tabs) do
  v.active=k==tab
  style(v)
 end
 entries={}
 if tab=="Quests" then entries=f.quests or {}
 elseif tab=="Route" then
  for i,p in ipairs(a.db.queue) do
   local x,y=project(p.map,p.x,p.y)
   entries[i]={title=i.."  "..p.name,details={x and ("%s   %.1f, %.1f"):format(zoneName(p.map),p.x*100,p.y*100) or "Other zone"},first=x and {x=x,y=y}}
  end
 else
  local used={}
  for _,p in ipairs(list) do
   if not used[p.id] and ((tab=="Local" and (p.map==(f.centerMap or map) or p.map==a.childCity[f.centerMap or map])) or (tab=="Search" and p.kind=="Search")) then
    used[p.id]=true
    entries[#entries+1]={title=a.npcData[p.id][1],first=p,details={("%s  •  %s  %.1f, %.1f"):format(p.kind,zoneName(p.map),p.u*100,p.v*100)}}
   end
  end
 end
 refresh()
end
for i,value in ipairs({"Quests","Local","Search","Route"}) do
 local b=button(0,75,value,function()
  tab,offset=value,0
  f.refreshList(items)
 end)
 tabs[value]=b
 b:SetParent(dock)
 b:ClearAllPoints()
 b:SetPoint("TOPLEFT",dock,"TOPLEFT",6+(i-1)*79,-6)
end
dock:EnableMouseWheel(true)
dock:SetScript("OnMouseWheel",function(_,d) offset=offset-d refresh() end)
-- Create each region once. Changing the skin doesn't reload terrain or the quest list.
local ornament=f:CreateTexture(nil,"ARTWORK")
ornament:SetSize(224,14)
ornament:SetPoint("CENTER",divider,"CENTER")
local picker=CreateFrame("Frame",nil,f)
picker:SetFrameLevel((f:GetFrameLevel() or 1)+32)
picker:SetPoint("TOPRIGHT",f,"TOPRIGHT",-10,-54)
picker:SetSize(251,175)
picker:EnableMouse(true)
picker:Hide()
fill(picker,"ink")
trim(picker,"TOP") trim(picker,"BOTTOM")
local label=text(picker,"accent")
label:SetPoint("TOPLEFT",13,-11)
label:SetText("Map theme   •   This character")
f.themeChoices={}
f.themeButton=button(-188,65,"Theme",function(self)
 menu:Hide()
 picker:SetShown(not picker:IsShown())
 self.active=picker:IsShown()
 style(self)
end)
picker:SetScript("OnHide",function()
 f.themeButton.active=false
 style(f.themeButton)
end)
local function applyTheme(key)
 if not themes[key] then key="tribal" end
 c=themes[key]
 f.theme=key
 if c.art then
  crest:SetTexture(media.."Ornaments")
  crest:SetTexCoord(c.art/8,(c.art+1)/8,.5,1)
  ornament:SetTexture(media.."Ornaments")
  ornament:SetTexCoord(0,1,c.art/4,(c.art+1)/4)
 else glyph(crest,0) end
 ornament:SetShown(c.art~=nil)
 divider:SetShown(c.art==nil)
 for _,v in ipairs(bindings) do v[3](v[1],c[v[2]]) end
 for id,b in pairs(f.themeChoices) do
  b.active=id==key
  b.check:SetShown(b.active)
  tint(b.check,c.turquoise)
 end
 for _,b in ipairs(controls) do style(b) end
 for _,b in ipairs(rows) do
  if b.entry and b.entry.done then colorText(b.nameLine,{1,.8,.37}) end
 end
end
for i,id in ipairs({"tribal","minimalist","fantasy"}) do
 local skin=themes[id]
 local b=button(0,231,skin.label,function()
  a.db.mapTheme=id
  applyTheme(id)
  picker:Hide()
 end)
 f.themeChoices[id]=b
 b:SetParent(picker)
 b:ClearAllPoints()
 b:SetPoint("TOPLEFT",10,-37-(i-1)*44)
 b:SetHeight(39)
 b.caption:ClearAllPoints()
 b.caption:SetPoint("LEFT",45,0)
 b.caption:SetWidth(151)
 b.caption:SetJustifyH("LEFT")
 for j,rgb in ipairs({skin.line,skin.turquoise}) do
  local chip=b:CreateTexture(nil,"ARTWORK")
  glyph(chip,31)
  chip:SetSize(13,13)
  chip:SetPoint("LEFT",9+12*(j-1),0)
  tint(chip,rgb)
 end
 b.check=b:CreateTexture(nil,"OVERLAY")
 glyph(b.check,27)
 b.check:SetSize(18,18)
 b.check:SetPoint("RIGHT",-10,0)
end
menu:SetScript("OnShow",function() picker:Hide() filterState() end)
local function layout()
 if not a.db then return end
 local width=f:GetWidth()
 local show=width>=865 and not a.db.collapseList
 dock:SetShown(show)
 search:SetShown(width>=605)
 board:ClearAllPoints()
 board:SetPoint("TOPLEFT",7,-94)
 board:SetPoint("BOTTOMRIGHT",show and -337 or -7,40)

 refresh()
end
f:SetScript("OnSizeChanged",layout)
local function bottom(x,width,label,fn)
 local b=button(0,width,label,fn)
 b:ClearAllPoints()
 b:SetPoint("BOTTOMRIGHT",f,"BOTTOMRIGHT",x,5)
end
bottom(-28,32,"Panel",function()
 if f:GetWidth()<865 then f:SetWidth(math.min(950,UIParent:GetWidth())) a.db.collapseList=false
 else a.db.collapseList=not a.db.collapseList end
 layout()
end)
bottom(-66,32,"+",function() zoom=math.min(64,zoom*1.25) draw() end)
bottom(-104,32,"-",function() zoom=math.max(fitWorld(),zoom/1.25) draw() end)

f.sidebar=dock
f.tabs=tabs
local dirty,elapsed,dragTime=true,0,0
f:SetScript("OnHide",function() picker:Hide() menu:Hide() search:ClearFocus() a.surface(board,0,0,0,1,1) dx=nil f:StopMovingOrSizing() end)
f:RegisterEvent("QUEST_LOG_UPDATE")
f:RegisterEvent("MAP_EXPLORATION_UPDATED")
f:SetScript("OnEvent",function(_,event)
 dirty=true
 if event=="MAP_EXPLORATION_UPDATED" then f.reload=true end
end)
f:SetScript("OnUpdate",function(_,dt)
 a.fillSurface()
 elapsed=elapsed+dt
 dragTime=dragTime+dt
 if dx and dragTime>=1/30 then
  dragTime=0
  local x,y=cursor()
  cx,cy=cx+(dx-x)/w,cy+(dy-y)/h
  dx,dy=x,y
  f.follow=false follow.caption:SetText("Follow")
  draw()
 end
 if elapsed<.1 then return end
 elapsed=0
 readout()
 if IsInInstance() then f:Hide() return end
 local id=a.read(C_Map.GetBestMapForUnit,"player")
 if id and (id~=map or f.reload) then
  local l,files=art(id)
  if not l then f:Hide() return end
  if id~=map then a.testEvent("zoneChange") end
  local old=map
  local x,y,z=cx,cy,zoom
  local keep=wide() and not f.follow and a.zoneRects[id] and (old==id or z<1 or x<0 or x>1 or y<0 or y>1)
  load(id,l,files)
  if keep then
   cx,cy=a.projectCity(id,old,x,y,true)
   zoom=z*(a.zoneRects[id][2]-a.zoneRects[id][3])/(a.zoneRects[old][2]-a.zoneRects[old][3])
  end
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
 applyTheme(a.db.mapTheme)
 if not a.db.filters then
  a.db.filters={}
  for i,pair in ipairs(specs) do
   if (i<=4 and a.db.hideQuestNPC) or (i>=5 and i<=12 and a.db.hideServices) then a.db.filters[pair[1]]=true end
  end
  a.db.hideQuestNPC,a.db.hideServices=nil,nil
 end
 a.db.hiddenSpawns=a.db.hiddenSpawns or {}
 if not f:IsShown() or id~=map then
  local l,files=art(id)
  if not l then return false end
  load(id,l,files)
  if not f.full then window() end
 end
 a.win:Hide()

 f:Show()
 layout()
 collect()
 draw()
 return true
end
