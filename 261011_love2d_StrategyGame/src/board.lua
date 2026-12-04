local G=require('src.grid')
local C=require('src.combat')
local Units=require('src.units')
local Board={}
function Board.empty(b,tile,except)
 return tile and tile.q~=nil and tile.r~=nil and not tile.kind and tile.object~='rock' and tile.object~='tree' and not b.chests[tile] and not Units.occupied(b,except)[tile]
end
function Board.near(b,unit,height)
 local out={}
 for q=-1,1 do for r=-1,1 do
  if q~=0 or r~=0 then
   local t=G.get(b.map,unit.tile.q+q,unit.tile.r+r)
   if Board.empty(b,t) and math.abs(t.height-unit.tile.height)<=height and C.pathClear(b.map,unit.tile,t) then out[#out+1]=t end
  end
 end end
 return out
end
function Board.step(b,unit,tile,sameHeight)
 return Board.empty(b,tile,unit) and math.abs(tile.height-unit.tile.height)<=(sameHeight and 0 or 1)
  and C.pathClear(b.map,unit.tile,tile)
end
function Board.path(map,from,to)
 local out={};local q,r=from.q,from.r
 while q~=to.q do q=q+(to.q>q and 1 or -1);local t=G.get(map,q,r);if not t then return nil end;out[#out+1]=t end
 while r~=to.r do r=r+(to.r>r and 1 or -1);local t=G.get(map,q,r);if not t then return nil end;out[#out+1]=t end
 return out
end
return Board
