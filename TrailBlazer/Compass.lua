local _, addon = ...
local guide = CreateFrame("Frame",nil,UIParent)
guide:SetSize(112,100)
guide:Hide()
local back = guide:CreateTexture(nil,"BACKGROUND")
back:SetAllPoints()
addon.paint(back,addon.colors.ink,.94)
for i=0,31 do
    local t=i*math.pi/16
    local len=i%8==0 and 7 or (i%4==0 and 5 or 2)
    local tick=guide:CreateLine(nil,"BORDER")
    tick:SetStartPoint("CENTER",guide,36*math.sin(t),10+36*math.cos(t))
    tick:SetEndPoint("CENTER",guide,(36-len)*math.sin(t),10+(36-len)*math.cos(t))
    tick:SetThickness(i%8==0 and 3 or 1.5)
    addon.paint(tick,addon.colors.ochre,i%4==0 and 1 or .55)
end
local range = guide:CreateFontString(nil,"OVERLAY","GameFontNormal")
range:SetPoint("BOTTOM",0,6)
range:SetTextColor(unpack(addon.colors.sand))
local function stroke(parent,width)
    local line=parent:CreateLine(nil,"OVERLAY")
    addon.paint(line,addon.colors.turquoise)
    line:SetThickness(width)
    return line
end
local stem,left,right=stroke(guide,6),stroke(guide,6),stroke(guide,6)
local function segment(line,parent,x1,y1,x2,y2)
    line:SetStartPoint("CENTER",parent,x1,y1)
    line:SetEndPoint("CENTER",parent,x2,y2)
end

local lines,tip={},nil
local function hideMap()
    for _,line in ipairs(lines) do line:Hide() end
    if tip then tip:Hide() end
end
addon.hideLine=hideMap
function addon.hideNavigation()
    addon.arrowMode=nil
    addon.cancelRoute()
    guide:Hide()
    hideMap()

end

-- Draw only the portion from the player to the first exit from the minimap.
-- Reuse our own regions and never change minimap scripts, children or zoom.
local function drawMap(east,north,yards,facing,route)
    hideMap()
    if not Minimap or not Minimap:IsVisible() then return end
    local rotate=C_CVar and C_CVar.GetCVarBool and C_CVar.GetCVarBool("rotateMinimap")
    if C_Minimap and C_Minimap.IsRotateMinimapIgnored and C_Minimap.IsRotateMinimapIgnored() then rotate=false end
    if rotate and not facing then return end
    local c,s=math.cos(rotate and facing or 0),math.sin(rotate and facing or 0)
    local radius=math.min(Minimap:GetWidth(),Minimap:GetHeight())*.5
    local view=C_Minimap and C_Minimap.GetViewRadius and C_Minimap.GetViewRadius()
    if radius<=8 or (issecretvalue and issecretvalue(view)) then return end
    local limit=radius-5
    local scaled=type(view)=="number" and view>0
    local scale=scaled and radius/view or limit/yards
    local x,y,count=0,0,0
    local function extend(e,n)
        local u,v=(e*c+n*s)*scale,(n*c-e*s)*scale
        local dx,dy=u-x,v-y
        local d=dx*dx+dy*dy
        if d<.01 then return true end
        local outside=u*u+v*v>limit*limit
        if outside then
            local dot=x*dx+y*dy
            local t=(math.sqrt(math.max(0,dot*dot+d*(limit*limit-x*x-y*y)))-dot)/d
            u,v=x+t*dx,y+t*dy
        end
        count=count+1
        local line=lines[count]
        if not line then line=stroke(Minimap,3) lines[count]=line end
        segment(line,Minimap,x,y,u,v)
        line:Show()
        x,y=u,v
        return not outside and count<48
    end
    if route and scaled then
        local pos=route.pos
        if extend(pos.y-route.rejoin.y,route.rejoin.x-pos.x) then
            for i=route.nextIndex,#route.points do
                local p=route.points[i]
                if not extend(pos.y-p.y,p.x-pos.x) then break end
            end
        end
    else
        extend(east*yards,north*yards)
    end
    if count==0 then return end
    if not tip then
        tip=Minimap:CreateTexture(nil,"OVERLAY")
        tip:SetSize(6,6)
        addon.paint(tip,addon.colors.ochre)
    end
    tip:ClearAllPoints()
    tip:SetPoint("CENTER",Minimap,"CENTER",x,y)
    tip:Show()
end

local function drawArrow(east,north,yards,facing)

    local c,s=math.cos(facing),math.sin(facing)
    local x,y=east*c+north*s,north*c-east*s
    local tx,ty=26*x,26*y+10
    segment(stem,guide,-23*x,10-23*y,tx,ty)
    segment(left,guide,tx,ty,6*x-17*y,10+6*y+17*x)
    segment(right,guide,tx,ty,6*x+17*y,10+6*y-17*x)
    range:SetText(string.format("%.0f yd",yards))
    guide:Show()
end


addon.guide=guide
-- Camera yaw is measured from north toward west, like player facing.
-- Never rotate a character-oriented minimap by the camera heading.
function addon.point(east,north,yards,route,held)
 local facing=addon.read(GetPlayerFacing)
 if not addon.number(facing) then facing=nil end
 local heading,reference=facing,"Player"
 if held then
  heading,reference=held.heading,"Last • "..held.reference
 elseif not facing then
  heading=addon.DungeonLocator.CameraYaw()
  reference=heading and "Camera" or "North up"
 end
 addon.arrowMode=reference
 guide:SetAlpha(held and .55 or 1)
 drawArrow(east,north,yards,heading or 0)
 if not addon.arrowOnly and addon.db.line and not held then drawMap(east,north,yards,facing,route) else hideMap() end
 return reference,heading or 0
end
