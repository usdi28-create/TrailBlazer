local _,a=...
local unit=1600/3
local pool={}
local parents={[1412]=1456,[1411]=1454,[1426]=1455,[1429]=1453,[1438]=1457,[1420]=1458}
a.childCity=parents
function a.projectCity(id,source,x,y)
 if source==id then return x,y end
 if parents[id]~=source then return end
 local z,b=a.zoneRects[id],a.zoneRects[source]
 if not z or not b or z[1]~=b[1] then return end
 local u=(z[2]-b[2]+x*(b[2]-b[3]))/(z[2]-z[3])
 local v=(z[4]-b[4]+y*(b[4]-b[5]))/(z[4]-z[5])
 if u>=0 and u<=1 and v>=0 and v<=1 then return u,v end
end

-- World coordinates increase to the north and west. Clip each cell against
-- both the zone and the viewport so edge tiles keep their native aspect.
function a.surface(board,id,ox,oy,w,h)
 local b=a.zoneRects[id]
 local n=0
 local files=b and a.tileFiles[b[1]]
 if files then
  local sw,sh=w*unit/(b[2]-b[3]),h*unit/(b[4]-b[5])
  local x0,y0=ox+(b[2]/unit-32)*sw,oy+(b[4]/unit-32)*sh
  local l,t=math.max(0,ox),math.max(0,oy)
  local r,d=math.min(board:GetWidth(),ox+w),math.min(board:GetHeight(),oy+h)
  for j=math.max(0,math.floor((t-y0)/sh)),math.min(63,math.floor((d-y0)/sh)) do
   for i=math.max(0,math.floor((l-x0)/sw)),math.min(63,math.floor((r-x0)/sw)) do
    local file=files[j*64+i]
    if file then
     local x,y=x0+i*sw,y0+j*sh
     local left,top,right,bottom=math.max(l,x),math.max(t,y),math.min(r,x+sw),math.min(d,y+sh)
     if right-left>.01 and bottom-top>.01 then
      local tile=pool[n+1] or board:CreateTexture(nil,"ARTWORK")
      pool[n+1]=tile
      if tile.file~=file then
       local ok,v=pcall(tile.SetTexture,tile,file,"CLAMP","CLAMP","TRILINEAR")
       tile.file=ok and v~=false and file or nil
      end
      if tile.file then
       n=n+1
       tile:ClearAllPoints()
       tile:SetPoint("TOPLEFT",board,"TOPLEFT",left,-top)
       tile:SetSize(right-left,bottom-top)
       tile:SetTexCoord((left-x)/sw,(right-x)/sw,(top-y)/sh,(bottom-y)/sh)
       tile:Show()
      end
     end
    end
   end
  end
 end
 for i=n+1,#pool do pool[i]:Hide() end
 return n
end
