local G=require('src.grid')
local Move=require('src.movement')
local N={dirs={{1,0},{0,1},{-1,0},{0,-1},{1,1},{1,-1},{-1,1},{-1,-1}}}
-- BFS: shortest legal eight-direction path. Every step, including diagonal, costs one.
function N.routes(map,from,occupied)
 local paths={[from]={}};local queue={from};local head=1
 while queue[head] do
  local at=queue[head];head=head+1
  local nexts={}
  for _,d in ipairs(N.dirs) do nexts[#nexts+1]=G.get(map,at.q+d[1],at.r+d[2]) or false end
  if map.pulleys[at] then nexts[#nexts+1]=map.pulleys[at] end
  for _,to in ipairs(nexts) do
   if to and not paths[to] and Move.step(map,at,to,occupied,map.pulleys[at]==to) then
    local path={};for i,t in ipairs(paths[at]) do path[i]=t end
    path[#path+1]=to;paths[to]=path;queue[#queue+1]=to
   end
  end
 end
 return paths
end
function N.path(map,from,to,occupied) return N.routes(map,from,occupied)[to] end
return N
