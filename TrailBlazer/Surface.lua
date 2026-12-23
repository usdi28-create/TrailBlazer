local _,a=...
-- Each continent keeps its own yard scale and internal coordinates. Only the
-- ocean spacing is illustrative. Never use this layout for travel distances.
local unit=1600/3
local sets={{"Kalimdor",0,0,"Kalimdor"},{"Azeroth",39,0,"Eastern Kingdoms"},{"2991",26,22,"Zephras Isle"}}
local offsets={}
for _,v in ipairs(sets) do offsets[v[1]]=v end
local parents={[1412]=1456,[1411]=1454,[1426]=1455,[1429]=1453,[1438]=1457,[1420]=1458}
a.childCity=parents
local function rect(id)
 local b=a.zoneRects[id]
 if not b then return end
 local shift=offsets[b[1]]
 return 32+shift[2]-b[2]/unit,32+shift[3]-b[4]/unit,(b[2]-b[3])/unit,(b[4]-b[5])/unit
end
function a.projectCity(id,source,x,y,wide)
 if source==id then return x,y end
 if not wide and parents[id]~=source then return end
 local l,t,w,h=rect(id)
 local u,v,s,r=rect(source)
 if not l or not u then return end
 x,y=(u+x*s-l)/w,(v+y*r-t)/h
 if wide or (x>=0 and x<=1 and y>=0 and y<=1) then return x,y end
end
function a.worldBounds(id)
 local l,t,w,h=rect(id)
 if l then return (17-l)/w,(7-t)/h,(87-l)/w,(64-t)/h end
end
function a.zoneAt(id,x,y)
 local l,t,w,h=rect(id)
 if not l then return id end
 local u,v=l+x*w,t+y*h
 local near,area
 for key in pairs(a.zoneRects) do
  local left,top,r,d=rect(key)
  if u>=left and u<=left+r and v>=top and v<=top+d and (not area or r*d<area) then
   near,area=key,r*d
  end
 end
 return near
end

-- Pool by visible cell and pace new textures across frames at world scale.
local live,free,pending,at={},{},{},1
local function paint(tile,p)
 tile:ClearAllPoints()
 tile:SetPoint("TOPLEFT",p.board,"TOPLEFT",p.x,-p.y)
 tile:SetSize(p.w,p.h)
 tile:SetTexCoord(p.l,p.r,p.t,p.b)
 tile:Show()
end
function a.fillSurface()
 for i=1,40 do
  local p=pending[at]
  if not p then break end
  at=at+1
  local tile=table.remove(free) or p.board:CreateTexture(nil,"ARTWORK")
  local ok,v=pcall(tile.SetTexture,tile,p.file,"CLAMP","CLAMP","TRILINEAR")
  if ok and v~=false then
   live[p.key]=tile
   paint(tile,p)
  else
   tile:Hide()
   free[#free+1]=tile
  end
 end
end
function a.surface(board,id,ox,oy,w,h)
 local l,t,sw,sh=rect(id)
 local used,n={},0
 pending,at={},1
 if l then
  local dx,dy=w/sw,h/sh
  local bw,bh=board:GetWidth(),board:GetHeight()
  for _,s in ipairs(sets) do
   local files=a.tileFiles[s[1]]
   local x0,y0=ox+(s[2]-l)*dx,oy+(s[3]-t)*dy
   for j=math.max(0,math.floor(-y0/dy)),math.min(63,math.floor((bh-y0)/dy)) do
    for i=math.max(0,math.floor(-x0/dx)),math.min(63,math.floor((bw-x0)/dx)) do
     local file=files[j*64+i]
     if file and i>3 then
      local x,y=x0+i*dx,y0+j*dy
      local left,top,right,bottom=math.max(0,x),math.max(0,y),math.min(bw,x+dx),math.min(bh,y+dy)
      if right-left>.01 and bottom-top>.01 then
       local key=s[1]..":"..(j*64+i)
       local p={board=board,key=key,file=file,x=left,y=top,w=right-left,h=bottom-top,
        l=(left-x)/dx,r=(right-x)/dx,t=(top-y)/dy,b=(bottom-y)/dy}
       used[key]=true
       n=n+1
       if live[key] then paint(live[key],p) else pending[#pending+1]=p end
      end
     end
    end
   end
  end
 end
 for key,tile in pairs(live) do
  if not used[key] then tile:Hide() tile:SetTexture(nil) free[#free+1]=tile live[key]=nil end
 end
 a.fillSurface()
 return n
end
