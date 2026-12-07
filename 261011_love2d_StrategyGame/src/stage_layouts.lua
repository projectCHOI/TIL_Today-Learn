local G=require('src.grid')
local N=require('src.navigation')
local Layout={}
function Layout.make(spec,index)
 local map=G.rectangle(spec.width,spec.height);local mid=math.floor(spec.height/2)
 map.edges={};map.buildings={};map.pulleys={};map.campaign=true;map.stage=index;map.width=spec.width;map.height=spec.height
 map.protected={};map.spawns={};map.tutorialChests={}
 for i,t in ipairs(map.tiles) do
  t.id=i;t.height=0
  if index>=2 and t.q>=spec.width-5 then t.height=1 end
  if index>=3 and t.q>=spec.width-2 then t.height=2 end
 end
 map.playerFlag=G.get(map,1,mid);map.playerFlag.flag=1
 for i=-1,1 do local t=G.get(map,1,mid+i);map.spawns[#map.spawns+1]=t;map.protected[t]=true end
 for i=-1,1 do local t=G.get(map,2,mid+i);map.tutorialChests[#map.tutorialChests+1]=t;map.protected[t]=true end
 if index<4 then local flag=G.get(map,spec.width-1,mid);flag.flag=2;map.enemyFlag=flag;map.protected[flag]=true end
 local function object(x,y,kind)
  local t=G.get(map,x,y);t.object=kind;t.objectHP=kind=='tree' and 15 or kind=='rock' and 30 or nil
 end
 object(4,1,'tree');object(4,spec.height-2,'rock');object(3,1,'grass')
 -- A fixed 2x2 refuge. Door and walls block all attacks until opened/broken.
 local x=math.floor(spec.width/2);local y=math.max(2,mid-2)
 for dx=0,1 do for dy=0,1 do local t=G.get(map,x+dx,y+dy);map.protected[t]=true;t.height=0 end end
 local function edge(t,n,kind)
  local v=G.vertices(t,1);local ax,ay,bx,by
  if n.q>t.q then ax,ay,bx,by=v[1],v[2],v[3],v[4]
  elseif n.q<t.q then ax,ay,bx,by=v[5],v[6],v[7],v[8]
  elseif n.r>t.r then ax,ay,bx,by=v[3],v[4],v[5],v[6]
  else ax,ay,bx,by=v[7],v[8],v[1],v[2] end
  local hp=kind=='door' and 10 or 20
  map.edges[#map.edges+1]={tile=t,neighbor=n,kind=kind,hp=hp,maxhp=hp,open=false,ax=ax,ay=ay,bx=bx,by=by,height=1.45}
 end
 for dx=0,1 do for dy=0,1 do
  local t=G.get(map,x+dx,y+dy)
  for _,d in ipairs({{1,0},{0,1},{-1,0},{0,-1}}) do
   local q,r=t.q+d[1],t.r+d[2]
   if q<x or q>x+1 or r<y or r>y+1 then
    local n=G.get(map,q,r)
    if n then edge(t,n,dx==0 and dy==1 and d[1]==-1 and 'door' or 'wall') end
   end
  end
 end end
 -- Shared one-action pulley; other plateaus have walking routes around them.
 if index>=2 then
  local low,high=G.get(map,3,spec.height-2),G.get(map,3,spec.height-3)
  high.height=2;map.pulleys[low]=high;map.pulleys[high]=low;map.protected[low]=true;map.protected[high]=true
 end
 return map
end
function Layout.shuffle(list,random)
 for i=#list,2,-1 do local j=random(1,i);list[i],list[j]=list[j],list[i] end
 return list
end
function Layout.fieldCells(map,occupied,random)
 local cells={}
 local routes=N.routes(map,map.spawns[1],{})
 for _,t in ipairs(map.tiles) do
  if routes[t] and not map.protected[t] and not occupied[t] and t.object~='tree' and t.object~='rock' then cells[#cells+1]=t end
 end
 return Layout.shuffle(cells,random)
end
-- Pick boxes only when their removal from walkable space preserves access to every box.
function Layout.placeChest(map,candidates,occupied,existing)
 for i=#candidates,1,-1 do
  local tile=candidates[i]
  if not occupied[tile] then
   occupied[tile]=true
   local paths=N.routes(map,map.spawns[1],occupied)
   local function accessible(t)
    for _,d in ipairs({{1,0},{0,1},{-1,0},{0,-1}}) do
     local near=G.get(map,t.q+d[1],t.r+d[2])
     if near and paths[near] and math.abs(near.height-t.height)<=1 and not require('src.world').blocked(map,near,t) then return true end
    end
    return false
   end
   local ok=accessible(tile)
   for t in pairs(existing) do if not accessible(t) then ok=false;break end end
   if map.enemyFlag and not paths[map.enemyFlag] then ok=false end
   if ok then table.remove(candidates,i);return tile end
   occupied[tile]=nil
  end
 end
 error('No accessible chest position available')
end
return Layout
