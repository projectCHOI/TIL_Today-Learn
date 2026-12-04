local Hex=require('src.grid')
local World=require('src.world')
local M={}

function M.step(map,from,to,occupied,pulley)
 if not to then return nil,'이동할 타일을 선택하세요.' end
 if pulley then
  if map.pulleys[from]~=to then return nil,'연결된 도르래가 없습니다.' end
 elseif math.max(math.abs(from.q-to.q),math.abs(from.r-to.r))~=1 then
  return nil,'인접한 칸을 선택하세요.'
 elseif math.abs(from.height-to.height)>1 then
  return nil,'단차가 큽니다. 도르래나 우회로를 이용하세요.'
 end
 if occupied[to] then return nil,'도착 칸이 점유되어 있습니다.' end
 if to.object=='rock' or to.object=='tree' then return nil,'자연물이 이동을 막습니다.' end
 if not pulley and from.q~=to.q and from.r~=to.r then
  local a=Hex.get(map,to.q,from.r);local b=Hex.get(map,from.q,to.r)
  if not a or not b or occupied[a] or occupied[b] or a.object=='tree' or a.object=='rock' or b.object=='tree' or b.object=='rock'
   or math.abs(from.height-a.height)>1 or math.abs(from.height-b.height)>1
   or math.abs(to.height-a.height)>1 or math.abs(to.height-b.height)>1
   or World.blocked(map,from,a) or World.blocked(map,from,b) or World.blocked(map,a,to) or World.blocked(map,b,to) then
   return nil,'대각선 모서리가 막혀 있습니다.'
  end
 end
 if World.blocked(map,from,to) then return nil,'벽이나 닫힌 문이 이동을 막습니다.' end
 return 1
end

return M
