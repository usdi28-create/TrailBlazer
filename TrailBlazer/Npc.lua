local _,a=...
local function label(id)
 local r=a.npcData[id]
 return r[1]..(r[2]~="" and " ("..r[2]..")" or "").." #"..id
end
local function zone(m)
 local info=a.read(C_Map.GetMapInfo,m)
 return info and info.name or ("Map "..m)
end
local function locations(row)
 return row[4]:gmatch("(%d+),([%d.]+),([%d.]+),(%d+)")
end

-- Prefer the current map. Do not compare raw percentages between maps.
local function nearest(row,current)
 local pos=a.read(C_Map.GetPlayerMapPosition,current,"player")
 if not pos or (issecretvalue and issecretvalue(pos)) then return end
 local x,y=a.read(pos.GetXY,pos)
 if not (a.number(x) and a.number(y)) then return end
 local origin=a.world(current,x,y)
 local w,h=a.read(C_Map.GetMapWorldSize,current)
 local best,score
 for m,u,v,phase in locations(row) do
  m,u,v=tonumber(m),tonumber(u),tonumber(v)
  local d
  if m==current and a.number(w) and a.number(h) and w>0 and h>0 then
   d=((u/100-x)*w)^2+((v/100-y)*h)^2
  elseif origin and (m==current or m<1459 or m>1461) then
   local p=a.world(m,u/100,v/100)
   if p and p.c==origin.c then d=(origin.x-p.x)^2+(origin.y-p.y)^2 end
  end
  if d and (not best or (m==current and best.map~=current) or
       ((m==current)==(best.map==current) and d<score)) then
   best,score={map=m,x=u,y=v,phase=phase},d
  end
 end
 return best
end

function a.npcCommand(cmd,q,say,waypoint)
 local page=1
 if cmd=="find" then
  local term,n=q:match("^(.+)%s+#(%d+)$")
  if term then q,page=term,tonumber(n) end
 end
 if q=="" then say(a.alias.." find NAME or SERVICE • "..a.alias.." npc ID or exact NAME") return end
 local current=a.read(C_Map.GetBestMapForUnit,"player")
 if not a.number(current) then current=nil end
 local id=tonumber(q)
 local matches,exact={},0
 if id then
  if not a.npcData[id] then say("No recorded spawn for that ID.") return end
  matches[1]=id
 else
  local rank={}
  for key,row in pairs(a.npcData) do
   local name=row[1]:lower()
   if name:find(q,1,true) or row[2]:lower():find(q,1,true) then
    if name==q then exact=exact+1 id=key end
    local here=current and (";"..row[4]):find(";"..math.floor(current)..",",1,true)
    rank[key]=(name==q and 0 or 2)+(here and 0 or 1)
    matches[#matches+1]=key
   end
  end
  if exact~=1 then id=nil end
  table.sort(matches,function(l,r)
   if rank[l]==rank[r] then return l<r end
   return rank[l]<rank[r]
  end)
 end
 if #matches==0 then say("No recorded NPC matches.") return end
 if cmd=="find" or not id then
  local pages=math.ceil(#matches/8)
  if page<1 or page>pages then say("Choose a page from 1 to "..pages) return end
  say(#matches.." matches • page "..page.."/"..pages.." • "..a.alias.." npc ID to navigate")
  a.testEvent("searchNPC")
  a.searchNPC={}
  for i=(page-1)*8+1,math.min(page*8,#matches) do
   local key=matches[i]
   table.insert(a.searchNPC,key)
   local map,x,y
   for m,u,v in locations(a.npcData[key]) do
    if not map or tonumber(m)==current then map,x,y=tonumber(m),u,v end
    if map==current then break end
   end
   say(label(key).." • "..zone(map).." "..x..", "..y)
  end
  a.worldMap(false)
  if page<pages then say("Next page • "..a.alias.." find "..q.." #"..(page+1)) end
  return
 end
 if not current or a.read(IsInInstance) then say("NPC navigation requires an outdoor map.") return end
 local row=a.npcData[id]
 local p=nearest(row,current)
 if not p then say("No comparable outdoor spawn. Try "..a.alias.." find "..id) return end
 say(zone(p.map)..(" %.2f, %.2f"):format(p.x,p.y)..(row[3] and " • patrol" or "")..
     (p.phase~="0" and " • phase dependent" or "").." • recorded spawn")
 waypoint(p.map,p.x,p.y,row[1])
 a.tick()
end
