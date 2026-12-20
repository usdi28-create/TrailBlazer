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
box(hud,0,0,345,100,c.ink)
box(hud,0,0,345,2,c.turquoise,"BORDER")
a.guide:SetParent(hud)
a.guide:SetPoint("LEFT",hud,"LEFT")
a.target=label(hud,118,6,218,28,"",c.ochre)
a.message=label(hud,118,32,218,32,"",c.sand,"GameFontHighlightSmall")
button(hud,118,65,66,"Atlas",function() a.open() end)
button(hud,190,65,66,"Next",function() a.command("next") end)
button(hud,262,65,75,"Stop",function() a.command("stop") end)
hud:Hide()
local win=CreateFrame("Frame","TrailBlazerAtlas",UIParent)
a.win=win
win:SetSize(790,556)
win:SetPoint("CENTER")
win:SetFrameStrata("HIGH")
movable(win)
win:Hide()
if UISpecialFrames then table.insert(UISpecialFrames,"TrailBlazerAtlas") end
box(win,0,0,790,556,c.ink)
box(win,0,0,790,3,c.turquoise,"BORDER")
label(win,20,12,210,26,"TRAILBLAZER",c.ochre,"GameFontNormalLarge")
local title=label(win,234,12,500,26,"",c.sand,"GameFontNormalLarge")
button(win,741,11,32,"X",function() win:Hide() end)
local board=at(CreateFrame("Frame",nil,win),234,55,538,363)
box(board,0,0,538,363,{.065,.085,.084})
for i=1,9 do box(board,i*54,0,1,363,{.095,.12,.118},"BORDER") end
for i=1,6 do box(board,0,i*54,538,1,{.095,.12,.118},"BORDER") end
local note=label(win,235,420,538,36,"",c.turquoise,"GameFontHighlightSmall")
a.status=label(win,235,457,536,38,"",c.sand)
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
 local b=button(win,18,55+(i-1)*33,202,"",function(self) a.select(self.name) end)
 b:EnableMouseWheel(true)
 b:SetScript("OnMouseWheel",function(_,d) scroll(-3*d) end)
 rows[i]=b
end
button(win,18,457,97,"Previous",function() scroll(-12) end)
button(win,120,457,100,"More",function() scroll(12) end)
button(win,18,508,202,"Ragefire entrance",function() a.command("rfc") end)
local lineButton=button(win,235,508,115,"Minimap",function() a.command("line") end)
button(win,356,508,97,"Segment",function() a.command("segment") end)
button(win,459,508,82,"Back",function() a.command("back") end)
button(win,547,508,82,"Next",function() a.command("next") end)
button(win,635,508,137,"Follow / Pause",function() a.command("follow") end)
local function pin(color,size)
 local t=box(board,0,0,size,size,color,"OVERLAY")
 t:Hide()
 return t
end
local cursor=pin(c.ochre,13)
local entry=pin(c.sand,7)
local function xy(u,v)
 local x,y,r,b=unpack(a.data.bounds)
 local s=math.min(500/(r-x),321/(b-y))
 return (u-(x+r)*.5)*s,((b+y)*.5-v)*s
end
board:EnableMouse(true)
board:SetScript("OnMouseDown",function(_,button)
 if InCombatLockdown() then return end
 if button=="RightButton" then a.command("reverse") return end
 local mx,my=GetCursorPosition()
 local cx,cy=board:GetCenter()
 local scale=board:GetEffectiveScale()
 local best,index=18^2
 local function consider(i,u,v)
  local x,y=xy(u,v)
  local d=(mx/scale-cx-x)^2+(my/scale-cy-y)^2
  if d<best then best,index=d,i end
 end
 if a.points then
  for i,p in ipairs(a.points) do consider(i,51200/3-p.y,51200/3-p.x) end
 else
  for i,b in ipairs(a.data.bosses) do consider(i,b[2],b[3]) end
 end
 if index then a.index=index a.refresh() a.tick() end
end)
local function place(t,u,v)
 if not u then t:Hide() return end
 local x,y=xy(u,v)
 if math.abs(x)>265 or math.abs(y)>177 then t:Hide() return end
 t:ClearAllPoints()
 t:SetPoint("CENTER",board,"CENTER",x,y)
 t:Show()
end
function a.updatePins(id,u,v)
 if not win:IsShown() then return end
 for _,t in ipairs(pins) do t:Hide() end
 if id~=a.data.map or InCombatLockdown() then return end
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
 pins[41]=pins[41] or pin({.54,1,.38},9)
 place(pins[41],u,v)
end
function a.refresh()
 local d=a.data
 title:SetText(d.name.."   •   "..(d.raid and "Raid" or "Dungeon"))
 lineButton.caption:SetText(a.db.line and "Minimap on" or "Minimap off")
 local j=0
 for _,l in ipairs(paths) do l:Hide() end
 for k,p in ipairs(d.routes) do
  for i=2,#p-3,2 do
   j=j+1
   local l=paths[j] or board:CreateLine(nil,"ARTWORK")
   paths[j]=l
   l:SetThickness(k==a.branch and 3 or 1.5)
   a.paint(l,k==a.branch and c.turquoise or c.rust)
   l:SetStartPoint("CENTER",board,xy(p[i],p[i+1]))
   l:SetEndPoint("CENTER",board,xy(p[i+2],p[i+3]))
   l:Show()
  end
 end
 for _,m in ipairs(markers) do m:Hide() end
 for i,b in ipairs(d.bosses) do
  local m=markers[i] or label(board,0,0,30,17,"",c.ochre)
  markers[i]=m
  m:SetJustifyH("CENTER")
  m:SetText(tostring(i))
  place(m,b[2],b[3])
 end
 place(entry,d.entrance and d.entrance[1],d.entrance and d.entrance[2])
 local p=a.points and a.points[a.index]
 local boss=d.bosses[a.index]
 if p then
  local u,v=51200/3-p.y,51200/3-p.x
  place(cursor,u,v)
  local near,dist="",math.huge
  for _,b in ipairs(d.bosses) do
   local r=(b[2]-u)^2+(b[3]-v)^2
   if r<dist then dist,near=r,b[1] end
  end
  note:SetText(("Segment %d/%d   •   Point %d/%d%s\n%s"):format(a.branch,#d.routes,a.index,#a.points,
   (a.reversed and "   •   Reverse" or "")..(d.routes.approx and "   •   Approximate" or ""),dist<1600 and ("Near "..near) or "Gold = checkpoint    Green = you    Blue = group"))
 else
  place(cursor,boss and boss[2],boss and boss[3])
  note:SetText(("Boss %d/%d   •   %s\nLocations only • no walking path"):format(a.index,#d.bosses,boss and boss[1] or "Unknown"))
 end
 list()
end
function a.select(name,branch)
 if not a.DUNGEON_MAPS[name] then return end
 a.selected,a.data,a.branch,a.index=name,a.DUNGEON_MAPS[name],branch or 1,1
 a.reversed=false
 a.points=a.walk(a.data,a.branch)
 a.following=false
 for i,n in ipairs(a.names) do if n==name then offset=math.min(i-1,#a.names-12) break end end
 a.refresh()
end
function a.showAtlas()
 win:SetScale(math.min(1,(UIParent:GetWidth()-20)/790,(UIParent:GetHeight()-20)/556))
 win:Show()
 a.refresh()
end
function a.open()
 a.showAtlas()
 a.tick()
end
