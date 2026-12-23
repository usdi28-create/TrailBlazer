local _,a=...
local c=a.colors
local function at(v,x,y,w,h)
 v:SetPoint("TOPLEFT",x,-y)
 v:SetSize(w,h)
 return v
end
local function box(parent,x,y,w,h,color,layer)
 local t=at(parent:CreateTexture(nil,layer or "BACKGROUND"),x,y,w,h)
 a.paint(t,color)
 return t
end
local function label(parent,x,y,w,h,text,color,font)
 local f=at(parent:CreateFontString(nil,"OVERLAY",font or "GameFontHighlight"),x,y,w,h)
 local face=f:GetFont()
 if face then f:SetFont(face,font=="GameFontNormalLarge" and 15 or font=="GameFontHighlightSmall" and 11 or 12,"OUTLINE") end
 f:SetJustifyH("LEFT")
 f:SetTextColor(unpack(color))
 f:SetText(text)
 return f
end
local function button(parent,x,y,w,text,fn)
 local b=at(CreateFrame("Button",nil,parent),x,y,w,29)
 local bg=box(b,0,0,w,29,c.cedar)
 local f=label(b,4,0,w-8,29,text,c.sand,"GameFontHighlightSmall")
 f:SetJustifyH("CENTER")
 b:SetScript("OnClick",fn)
 b:SetScript("OnEnter",function() a.paint(bg,c.teal) end)
 b:SetScript("OnLeave",function() a.paint(bg,c.cedar) end)
 b.caption=f
 return b
end
local function movable(f)
 f:SetClampedToScreen(true)
 f:EnableMouse(true)
 f:SetMovable(true)
 f:RegisterForDrag("LeftButton")
 f:SetScript("OnDragStart",function() f:StartMoving() end)
 f:SetScript("OnDragStop",function() f:StopMovingOrSizing() end)
end
local hud=CreateFrame("Frame",nil,UIParent)
a.hud=hud
hud:SetSize(345,100)
hud:SetPoint("TOP",UIParent,"TOP",0,-82)
movable(hud)
local details=at(CreateFrame("Frame",nil,hud),0,0,345,100)
a.details=details
box(details,0,0,345,100,c.ink)
box(details,0,0,345,2,c.turquoise,"BORDER")
a.guide:SetParent(hud)
a.guide:SetPoint("LEFT",hud,"LEFT")
a.target=label(details,118,6,218,28,"",c.ochre)
a.message=label(details,118,32,218,32,"",c.sand,"GameFontHighlightSmall")
button(details,118,65,66,"Atlas",function() a.command("atlas") end)
button(details,190,65,66,"Next",function() a.command("next") end)
button(details,262,65,75,"Stop",function() a.command("stop") end)
a.idle=label(hud,2,0,108,100,"",c.sand,"GameFontHighlightSmall")
a.idle:SetJustifyH("CENTER")
a.idle:Hide()
hud:Hide()
local win=CreateFrame("Frame","TrailBlazerAtlas",UIParent)
a.win=win
win:SetSize(790,556)
win:SetPoint("CENTER")
win:SetFrameStrata("HIGH")
movable(win)
win:Hide()
if UISpecialFrames then table.insert(UISpecialFrames,"TrailBlazerAtlas") end
local chrome=at(CreateFrame("Frame",nil,win),0,0,790,556)
box(chrome,0,0,790,556,c.ink)
box(chrome,0,0,790,3,c.turquoise,"BORDER")
label(chrome,14,12,130,26,"TRAILBLAZER",c.ochre,"GameFontNormalLarge")
local title=label(chrome,234,4,397,45,"",c.sand,"GameFontNormalLarge")
function a.clickLocate()
 if a.DungeonLocator.IsRunning() or a.DungeonLocator.Paused() then
  a.command("locate off")
 else
  a.command("locate pin")
 end
end
local locate=button(chrome,637,11,96,"Locate",a.clickLocate)
button(chrome,741,11,32,"X",function() win:Hide() end)
local board=at(CreateFrame("Frame",nil,win),234,55,538,363)
board:SetClipsChildren(true)
box(board,0,0,538,363,{.065,.085,.084})
for i=1,9 do box(board,i*54,0,1,363,{.095,.12,.118},"BACKGROUND") end
for i=1,6 do box(board,0,i*54,538,1,{.095,.12,.118},"BACKGROUND") end
local note=label(chrome,235,420,538,36,"",c.turquoise,"GameFontHighlightSmall")
a.status=label(chrome,235,457,536,38,"",c.sand)
local rows,paths,markers,pins={},{},{},{}
local offset=0
local function list()
 for i,b in ipairs(rows) do
  local name=a.names[offset+i]
  b.name=name
  b.caption:SetText((name==a.selected and "|cff57e6d5" or "")..(name or "").."|r")
  b:SetShown(name~=nil)
 end
end
local function scroll(d)
 offset=math.max(0,math.min(#a.names-12,offset+d))
 list()
end
for i=1,12 do
 local b=button(chrome,18,55+(i-1)*33,202,"",function(self) a.select(self.name) a.confirmDoor(self.name) a.confirmedMap=self.name a.following=a.data.map==a.instance() and a.points~=nil a.tick() end)
 b:EnableMouseWheel(true)
 b:SetScript("OnMouseWheel",function(_,d) scroll(-3*d) end)
 rows[i]=b
end
button(chrome,18,457,97,"Previous",function() scroll(-12) end)
button(chrome,120,457,100,"More",function() scroll(12) end)
button(chrome,18,508,202,"Ragefire entrance",function() a.command("rfc") end)
local lineButton=button(chrome,235,508,115,"Minimap",function() a.command("line") end)
button(chrome,356,508,97,"Segment",function() a.command("segment") end)
button(chrome,459,508,82,"Back",function() a.command("back") end)
button(chrome,547,508,82,"Next",function() a.command("next") end)
button(chrome,635,508,137,"Follow / Pause",function() a.command("follow") end)
local function pin(color,size)
 local t=box(board,0,0,size,size,color,"OVERLAY")
 t:Hide()
 return t
end
-- North-up markers use board coordinates. The dark stroke separates
-- the turquoise player arrow from the route even at small UI scales.
local function arrow(color,size,player)
 local f=CreateFrame("Frame",nil,board)
 f:SetSize(26,26)
 f:EnableMouse(false)
 f:Hide()
 local strokes={}
 for i=1,4 do
  local edge=f:CreateLine(nil,"BACKGROUND")
  local fill=f:CreateLine(nil,"ARTWORK")
  edge:SetThickness(player and 7 or 6)
  fill:SetThickness(player and 4 or 3)
  a.paint(edge,c.ink)
  a.paint(fill,color)
  strokes[i]={edge,fill}
 end
 local function stroke(i,x,y,u,v)
  for _,line in ipairs(strokes[i]) do
   line:SetStartPoint("CENTER",f,x,y)
   line:SetEndPoint("CENTER",f,u,v)
   line:Show()
  end
 end
 function f:orient(east,north)
  local len=math.sqrt(east*east+north*north)
  if len<.00001 then
   -- Unknown facing or a boss-only map. Do not suggest a false direction.
   local r=size*.62
   stroke(1,0,r,r,0)
   stroke(2,r,0,0,-r)
   stroke(3,0,-r,-r,0)
   stroke(4,-r,0,0,r)
   self.east,self.north=nil,nil
   return
  end
  east,north=east/len,north/len
  self.east,self.north=east,north
  local x,y=size*east,size*north
  local lx,ly=-.65*x-.72*y,-.65*y+.72*x
  local rx,ry=-.65*x+.72*y,-.65*y-.72*x
  stroke(1,lx,ly,x,y)
  stroke(2,rx,ry,x,y)
  if player then
   stroke(3,lx,ly,-.25*x,-.25*y)
   stroke(4,rx,ry,-.25*x,-.25*y)
  else
   for i=3,4 do for _,line in ipairs(strokes[i]) do line:Hide() end end
  end
 end
 if player then
  local core=box(f,11,11,4,4,c.sand,"OVERLAY")
  function f:estimate(estimated) a.paint(core,estimated and c.ochre or c.sand) end
 end
 return f
end
local cursor=arrow(c.ochre,7,false)
local player=arrow(c.turquoise,11,true)
a.playerMarker,a.checkpointMarker=player,cursor
local entry=pin(c.sand,7)
local xy=a.xy
a.board=board
local controls=at(CreateFrame("Frame",nil,board),5,5,222,29)
a.floorControls=controls
controls:SetFrameLevel((board:GetFrameLevel() or 1)+5)
local floorButton=button(controls,0,0,149,"",function(_,key)
 local i=a.manualFloor or a.pageIndex
 if key=="RightButton" or i>=#a.data.pages then a.setFloor(nil) else a.setFloor(i+1) end
end)
floorButton:RegisterForClicks("LeftButtonUp","RightButtonUp")
floorButton:SetScript("OnEnter",function(self)
 GameTooltip:SetOwner(self,"ANCHOR_BOTTOM")
 GameTooltip:AddLine(a.data.pages[a.pageIndex].title)
 GameTooltip:AddLine("Click for next floor • Right-click for Auto")
 GameTooltip:AddLine("Wheel to zoom • Drag to pan")
 GameTooltip:Show()
end)
floorButton:SetScript("OnLeave",function() GameTooltip:Hide() end)
local artButton=button(controls,153,0,69,"Paper",function()
 local page=a.data.pages[a.pageIndex]
 local nextArt=not a.paper and "paper" or a.paper=="paper" and page.id==1030011 and "talus" or nil
 a.resetView()
 a.paper=nextArt
 a.refresh()
end)
a.floorButton,a.artButton=floorButton,artButton
local followFloor=button(controls,226,0,94,"Use route",function(self)
 if not InCombatLockdown() then a.usePageRoute(self.branch) end
end)
local home=button(board,473,5,60,"Reset",function() a.resetView() a.refresh() end)
local credit=label(board,6,334,505,24,"",c.sand,"GameFontHighlightSmall")
local tiles,walls={},{}
local paper=board:CreateTexture(nil,"BORDER")
paper:SetPoint("CENTER",board,"CENTER")
paper:SetSize(530,353)
local function terrain()
 local page=a.planView()
 local file=a.paperFile(page,a.paper=="talus")
 if not file then a.paper=nil end
 floorButton.caption:SetText((a.manualFloor and "" or "Auto ")..a.pageIndex.."/"..#a.data.pages.." "..page.title)
 floorButton:SetShown(#a.data.pages>1 and not a.paper)
 artButton:SetShown(file~=nil)
 artButton.caption:SetText(a.paper and (a.paper=="paper" and page.id==1030011 and "Talus" or "Terrain") or "Paper")
 home:SetShown(a.zoom>1)
 followFloor:Hide()
 if not a.paper and a.pageIndex~=a.routeFloor() then
  for i,path in ipairs(a.data.routes) do
   if path.page==a.pageIndex then
    followFloor.branch=i
    followFloor.caption:SetText("Use route "..i)
    followFloor:Show()
    break
   end
  end
 end
 for _,t in ipairs(tiles) do t:Hide() end
 for _,l in ipairs(walls) do l:Hide() end
 paper:Hide()
 credit:Hide()
 if a.paper then
  if paper:SetTexture(file)~=false then
   paper:SetTexCoord(0,1,0,.66650390625)
   paper:Show()
   credit:SetText("Map by Santiago Reyes • "..(a.paper=="talus" and "Prismatic Talus" or page.title).." • Reference only")
   credit:Show()
   return
  end
  a.paper=nil
 end
 local n,missing=0,0
 for _,p in ipairs(page.tiles) do
  local x,y=xy(p[2],p[3])
  local w,h=p[4]*a.viewScale,p[5]*a.viewScale
  if x<269 and x+w> -269 and y> -182 and y-h<182 then
   n=n+1
   local t=tiles[n] or board:CreateTexture(nil,"BORDER")
   tiles[n]=t
   t:SetDrawLayer("BORDER",math.max(-8,math.min(7,p[14])))
   t:ClearAllPoints()
   t:SetPoint("CENTER",board,"CENTER",x+w/2,y-h/2)
   t:SetSize(w+.35,h+.35)
   if t:SetTexture(p[1],"CLAMPTOBLACKADDITIVE","CLAMPTOBLACKADDITIVE","TRILINEAR")==false then missing=missing+1 end
   t:SetTexCoord(unpack(p,6,13))
   t:SetVertexColor(.87,.87,.87,1)
   t:Show()
  end
 end
 if missing>0 then credit:SetText("Some map textures are missing on this client") credit:Show() end
 if page.boxes then
  credit:SetText("Underbelly • room diagram, approximate boundaries")
  credit:Show()
  local j=0
  for _,q in ipairs(page.boxes) do
   for i=1,7,2 do
    j=j+1
    local l=walls[j] or board:CreateLine(nil,"BORDER")
    walls[j]=l
    local k=(i+1)%8+1
    l:SetStartPoint("CENTER",board,xy(q[i],q[i+1]))
    l:SetEndPoint("CENTER",board,xy(q[k],q[k+1]))
    l:SetThickness(2)
    a.paint(l,c.sand,.60)
    l:Show()
   end
  end
 end
end
local function relative()
 local x,y=GetCursorPosition()
 local cx,cy=board:GetCenter()
 local s=board:GetEffectiveScale()
 return x/s-cx,y/s-cy
end
board:EnableMouseWheel(true)
board:SetScript("OnMouseWheel",function(_,delta) a.zoomAt(delta,relative()) end)
board:RegisterForDrag("LeftButton")
board:SetScript("OnDragStart",function()
 if a.zoom<=1 or a.paper then return end
 local x,y=relative()
 local ox,oy=a.panX,a.panY
 local elapsed=0
 board:SetScript("OnUpdate",function(_,dt)
  elapsed=elapsed+dt
  if elapsed<1/30 then return end
  elapsed=0
  local u,v=relative()
  a.pan(ox+u-x,oy+v-y)
  a.refresh()
 end)
end)
local function endDrag() board:SetScript("OnUpdate",nil) end
board:SetScript("OnDragStop",endDrag)
board:SetScript("OnHide",endDrag)
local function choose(_,button)
 if InCombatLockdown() or a.paper then return end
 if button=="RightButton" then a.command("reverse") return end
 local mx,my=relative()
 local best,index=18^2
 local function consider(i,u,v)
  local x,y=xy(u,v)
  local d=(mx-x)^2+(my-y)^2
  if d<best then best,index=d,i end
 end
 local shift=IsShiftKeyDown and IsShiftKeyDown()
 if shift or not a.points then
  for i,b in ipairs(a.data.bosses) do if a.onPage(b.page) then consider(i,b[2],b[3]) end end
  if shift then if index then a.command("route "..index) end return end
 elseif a.onPage(a.routeFloor()) then
  for i,p in ipairs(a.points) do consider(i,51200/3-p.y,51200/3-p.x) end
 end
 if index then a.endJoin() a.manual=true a.index=index a.refresh() a.tick() end
end
local downX,downY
board:SetScript("OnMouseDown",function() downX,downY=relative() end)
board:SetScript("OnMouseUp",function(self,key)
 local x,y=relative()
 if downX and (x-downX)^2+(y-downY)^2<16 then choose(self,key) end
 downX=nil
end)
local portraits={11611,7970,11429,2007}
local faces,names,marks={},{},{}
local hover=CreateFrame("Frame",nil,board)
local hoverTime,hoverBoss=0,nil
local function clearHover()
 if hoverBoss and GameTooltip:IsOwned(board) then GameTooltip:Hide() end
 hoverBoss=nil
end
hover:SetScript("OnUpdate",function(_,dt)
 hoverTime=hoverTime+dt
 if hoverTime<.1 then return end
 hoverTime=0
 if not board:IsMouseOver() or a.paper then clearHover() return end
 local x,y=relative()
 local near,best=nil,15^2
 for i,b in ipairs(a.data.bosses) do
  if a.onPage(b.page) then
   local bx,by=xy(b[2],b[3])
   local dist=(x-bx)^2+(y-by)^2
   if dist<best then best,near=dist,b end
  end
 end
 if near==hoverBoss then return end
 clearHover()
 if near then
  hoverBoss=near
  GameTooltip:SetOwner(board,"ANCHOR_CURSOR")
  GameTooltip:AddLine(near[1],1,.78,.4)
  GameTooltip:AddLine(a.kills[near[1]] and "Defeated" or #a.data.routes>0 and "Shift-click to find a route" or "Location only")
  GameTooltip:Show()
 end
end)
hover:SetScript("OnHide",clearHover)
local function place(t,u,v)
 if a.paper or not u then t:Hide() return end
 local x,y=xy(u,v)
 if math.abs(x)>265 or math.abs(y)>177 then t:Hide() return end
 t:ClearAllPoints()
 t:SetPoint("CENTER",board,"CENTER",x,y)
 t:Show()
end
local joinPin=pin({1,.48,.14},12)
function a.showJoin(leg)
 place(joinPin,a.onPage(a.routeFloor()) and leg and leg.u,leg and leg.v)
 if leg then cursor:Hide() else a.joinHint=nil end
end
function a.endJoin()
 a.manual=false
 a.lastBearing=nil
 a.joining,a.joinHint=false,nil
 a.showJoin(nil)
end
function a.startJoin()
 a.endJoin()
 a.joining=a.points~=nil
end
function a.updatePins(id,u,v,sigma,age)
 locate.caption:SetText(a.DungeonLocator.IsRunning() and "Release" or a.DungeonLocator.Paused() and "Paused" or "Locate")
 if not win:IsShown() then return end
 player:Hide()
 for _,t in pairs(pins) do t:Hide() end
 if not u then a.showJoin(nil) end
 if not a.livePage() or id~=a.data.map or InCombatLockdown() then return end
 local raid=IsInRaid()
 for i=1,(raid and 40 or 4) do
  local unit=(raid and "raid" or "party")..i
  if UnitExists(unit) and not UnitIsUnit(unit,"player") then
   local px,py=a.unit(unit,id)
   if px then
    pins[i]=pins[i] or pin({.43,.67,1},6)
    place(pins[i],px,py)
   end
  end
 end
 a.renderPlayer(u,v,sigma,age)
end
function a.renderPlayer(u,v,sigma,age)
 if not a.livePage() or not u then player:Hide() player:orient(0,0) return end
 if not age then
  local yaw=a.read(GetPlayerFacing)
  if not a.number(yaw) then yaw=a.DungeonLocator.CameraYaw() end
  if a.number(yaw) then player:orient(-math.sin(yaw),math.cos(yaw))
  else player:orient(0,0) end
 end
 if sigma and not age and a.lastFix then u,v=a.corridor(u,v,sigma) end
 player:SetAlpha(age and math.max(.25,.8-.25*age) or 1)
 player:estimate(sigma~=nil)
 place(player,u,v)
end
function a.refresh()
 local d=a.data
 terrain()
 player:Hide()
 joinPin:Hide()
 for _,t in pairs(pins) do t:Hide() end
 title:SetText(d.name.."   •   "..(d.raid and "Raid" or "Dungeon"))
 lineButton.caption:SetText(a.db.line and "Minimap on" or "Minimap off")
 local j=0
 for _,l in ipairs(paths) do l:Hide() end
 for k,p in ipairs(d.routes) do
  if a.onPage(p.page) then
   for i=2,#p-3,2 do
    j=j+1
    local l=paths[j] or board:CreateLine(nil,"ARTWORK")
    paths[j]=l
    local active=k==a.branch and (not a.goal or i/2<#a.points)
    l:SetThickness(active and 3 or 1.5)
    a.paint(l,active and c.turquoise or c.rust)
    l:SetStartPoint("CENTER",board,xy(p[i],p[i+1]))
    l:SetEndPoint("CENTER",board,xy(p[i+2],p[i+3]))
    l:Show()
   end
  end
 end
 for _,m in pairs(markers) do m:Hide() end
 for _,t in pairs(faces) do t:Hide() end
 for _,t in pairs(names) do t:Hide() end
 for i,b in ipairs(d.bosses) do
  if a.onPage(b.page) then
   local m=markers[i] or label(board,0,0,30,17,"",c.ochre)
   markers[i]=m
   m:SetJustifyH("CENTER")
   m:SetText(a.kills[b[1]] and "X" or tostring(i))
   place(m,b[2],b[3])
   local portrait=b.portrait or (d.map==389 and portraits[i])
   if portrait then
    local t=faces[i] or board:CreateTexture(nil,"ARTWORK",nil,5)
    faces[i]=t
    t:SetAlpha(a.kills[b[1]] and .35 or 1)
    t:SetSize(23,23)
    if SetPortraitTextureFromCreatureDisplayID and pcall(SetPortraitTextureFromCreatureDisplayID,t,portrait) then
     place(t,b[2],b[3])
     if d.map==389 then m:Hide() else place(m,b[2],b[3]+14/a.viewScale) end
    end
   end
   if d.map==389 then
    local f=names[i] or label(board,0,0,170,22,"",c.sand,"GameFontHighlightSmall")
    names[i]=f
    f:SetText((a.kills[b[1]] and "Done • " or i..". ")..b[1])
    f:SetJustifyH("CENTER")
    f:ClearAllPoints()
    local x,y=xy(b[2],b[3])
    f:SetPoint("CENTER",board,"CENTER",x+(i==3 and -40 or i==4 and 26 or 0),y+(i==3 and 20 or -20))
    f:Show()
   end
  end
 end
 for _,t in pairs(marks) do t:Hide() end
 local used={}
 local function mark(i,text,u,v)
  local x,y=xy(u,v)
  if math.abs(x)>237 or math.abs(y)>163 then return end
  for _,pos in ipairs(used) do if math.abs(pos[1]-x)<60 and math.abs(pos[2]-y)<15 then return end end
  used[#used+1]={x,y}
  local t=marks[i] or label(board,0,0,76,18,"",c.ochre,"GameFontHighlightSmall")
  marks[i]=t
  t:SetJustifyH("CENTER")
  t:SetText(text)
  place(t,u,v-11/a.viewScale)
 end
 if d.entrance and a.onPage(d.pages.entryPage or 1) then
  mark(0,d.pages.start and "Start" or "In / Out",d.entrance[1],d.entrance[2])
 end
 for i,m in ipairs(d.pages.marks) do
  if a.onPage(m.page) then mark(i,m[1],m[2],m[3]) end
 end
 place(entry,a.onPage(d.pages.entryPage or 1) and d.entrance and d.entrance[1],d.entrance and d.entrance[2])
 local p=a.points and a.points[a.index]
 local boss=d.bosses[a.index]
 if p then
  local u,v=51200/3-p.y,51200/3-p.x
  local from,to=p,a.points[a.index+1]
  if not to then from,to=a.points[a.index-1],p end
  cursor:orient(from.y-to.y,to.x-from.x)
  place(cursor,a.onPage(a.routeFloor()) and u,v)
  if a.joining and a.following then cursor:Hide() end
  local near,dist="",math.huge
  for _,b in ipairs(d.bosses) do
   local r=(b[2]-u)^2+(b[3]-v)^2
   if b.page==a.routeFloor() and r<dist then dist,near=r,b[1] end
  end
  note:SetText(("Segment %d/%d   •   Point %d/%d%s\n%s"):format(a.branch,#d.routes,a.index,#a.points,
   (a.reversed and "   •   Reverse" or "")..(d.routes.approx and "   •   Approximate" or ""),dist<1600 and ("Near "..near) or "Shift-click a boss to route    Blue = group"))
 else
  cursor:orient(0,0)
  place(cursor,boss and a.onPage(boss.page) and boss[2],boss and boss[3])
  note:SetText(("Boss %d/%d   •   %s\nLocations only • no walking path"):format(a.index,#d.bosses,boss and boss[1] or "Unknown"))
 end
 list()
end
function a.select(name,branch,keep)
 if not a.DUNGEON_MAPS[name] then return end
 if not keep or name~=a.selected then a.release() end
 a.updatePins(nil)
 a.goal=nil
 a.height,a.floorLabel,a.floorID=nil,nil,nil
 a.floorClock=nil
 a.resetPages()
 a.selected,a.data,a.branch,a.index=name,a.DUNGEON_MAPS[name],branch or 1,1
 a.reversed=false
 a.points=a.walk(a.data,a.branch)
 a.startJoin()
 a.following=false
 for i,n in ipairs(a.names) do if n==name then offset=math.min(i-1,#a.names-12) break end end
 a.refresh()
end
local bar=at(CreateFrame("Frame",nil,win),0,0,538,35)
box(bar,0,0,538,35,c.ink)
local mini=label(bar,8,0,320,35,"",c.sand,"GameFontHighlightSmall")
local toggle=button(bar,333,3,79,"Locate",a.clickLocate)
button(bar,417,3,76,"Atlas",function() a.command("overlay") end)
a.closeButton=button(bar,498,3,34,"X",function() a.closeOverlay() end)
bar:Hide()
button(chrome,147,10,73,"Overlay",function() a.command("overlay") end)
function a.compactStatus(s)
 mini:SetText(s)
 toggle.caption:SetText(a.DungeonLocator.IsRunning() and "Release" or a.DungeonLocator.Paused() and "Paused" or "Locate")
end
function a.showAtlas()
 if a.outside then a.outside:Hide() end
 a.arrowLayout(false)
 local compact=a.compact
 a.resizeGrip:SetShown(compact and true or false)
 local w,h=compact and 538 or 790,compact and 398 or 556
 chrome:SetShown(not compact)
 bar:SetShown(compact and true or false)
 board:ClearAllPoints()
 board:SetPoint("TOPLEFT",compact and 0 or 234,compact and -35 or -55)
 a.sizeMap(w,h)
 win:SetAlpha(a.db.opacity or 1)
 win:Show()
 a.refresh()
end
function a.open()
 a.showAtlas()
 a.tick()
end
