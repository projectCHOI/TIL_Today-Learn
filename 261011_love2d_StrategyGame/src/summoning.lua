local G=require('src.grid')
local C=require('src.combat')
local W=require('src.world')
local Board=require('src.board')
local Life=require('src.life')
local Rules=require('src.rules')
local Summon={}
local shapes=require('src.character_data.mortarion').summons.explosion.offsets
function Summon.owned(b,grade)
 local out={}
 for _,spirit in ipairs(b.spirits) do
  if spirit.health>0 and spirit.owner==b.active and spirit.grade==grade then out[#out+1]=spirit end
 end
 return out
end
function Summon.canPlace(b,tile,skill)
 return #Summon.owned(b,skill.grade)<5 and Board.empty(b,tile)
  and math.max(math.abs(tile.q-b.tile.q),math.abs(tile.r-b.tile.r))<=skill.radius
  and tile.height==b.tile.height and C.pathClear(b.map,b.tile,tile)
end
function Summon.place(b,tile,skill)
 local stats={};for i,v in ipairs(Rules.spiritStats) do stats[i]=v end
 local unit={name=skill.grade=='lower' and '하급 정령' or '중급 정령',owner=b.active,grade=skill.grade,
  tile=tile,health=stats[1],maxHealth=stats[1],stats=stats,element=b.element,extraElement=b.extraElement,
  faction='ally',attackers={},isSpirit=true}
 b.spirits[#b.spirits+1]=unit
 b.health=math.max(0,b.health-skill.selfDamage)
 local revived=Life.tryRevive(b.active)
 return unit.name..' 소환 · 자해 '..skill.selfDamage..(revived and ' · 부활석 발동' or '')
end
local function blastCells(map,spirit)
 local cells={}
 for _,d in ipairs(shapes[spirit.grade]) do
  local t=G.get(map,spirit.tile.q+d[1],spirit.tile.r+d[2])
  if t and math.abs(t.height-spirit.tile.height)<=Rules.spiritMaxAttackHeight and C.pathClear(map,spirit.tile,t) then cells[t]=true end
 end
 return cells
end
function Summon.detonate(b,skill)
 local spirits=Summon.owned(b,skill.grade)
 local waves={}
 -- Snapshot all blockages before any wall is destroyed: explosions are simultaneous.
 for _,spirit in ipairs(spirits) do
  local cells=blastCells(b.map,spirit);local wave={spirit=spirit,units={},edges={}}
  for _,list in ipairs({b.units,b.enemies,Rules.blastHitsSpirits and b.spirits or {}}) do
   for _,unit in ipairs(list) do if unit.health>0 and cells[unit.tile] then wave.units[#wave.units+1]=unit end end
  end
  for _,edge in ipairs(b.map.edges) do
   if edge.hp>0 and (cells[edge.tile] or cells[edge.neighbor] or edge.tile==spirit.tile or edge.neighbor==spirit.tile) then
    wave.edges[#wave.edges+1]=edge
   end
  end
  waves[#waves+1]=wave
 end
 for _,spirit in ipairs(spirits) do spirit.health=0 end
 local damage,hits=0,0
 for _,wave in ipairs(waves) do
  local spirit=wave.spirit;local owner=spirit.owner
  local source={tile=spirit.tile,stats=owner.stats,health=1,element=owner.element,extraElement=owner.extraElement,
   specialBonus=owner.specialBonus,faction='ally',attackers={}}
  for _,unit in ipairs(wave.units) do
   if unit.health>0 then
    local amount=C.execute(source,unit,skill,b.random or math.random);damage=damage+amount;hits=hits+1
   end
  end
  for _,edge in ipairs(wave.edges) do W.damage(edge,30) end
 end
 return '정령 '..#spirits..'마리 폭발 · 피격 '..hits..'회 · 피해 '..damage
end
function Summon.wander(b,enemy)
 for i=1,4 do
  local dirs={{1,0},{0,1},{-1,0},{0,-1}}
  local d=dirs[(b.random or math.random)(1,4)]
  local t=G.get(b.map,enemy.tile.q+d[1],enemy.tile.r+d[2])
  if Board.step(b,enemy,t,true) then b:moveEnemy(enemy,t,false) end
 end
end
local function advance(b,spirit)
 for step=1,3 do
  if (spirit.moveLocks or 0)>0 then spirit.moveLocks=spirit.moveLocks-1;break end
  local occupied=b:occupied(spirit)
  local queue={{tile=spirit.tile,first=nil}};local seen={[spirit.tile]=true};local i=1;local first
  while queue[i] do
   local node=queue[i];i=i+1
   local goal=false
   for _,enemy in ipairs(b.enemies) do
    if enemy.health>0 and enemy.tile.height==node.tile.height and G.distance(node.tile,enemy.tile)==1
     and C.pathClear(b.map,node.tile,enemy.tile) then goal=true;break end
   end
   if goal then first=node.first;break end
   for _,d in ipairs(require('src.navigation').dirs) do
    local t=G.get(b.map,node.tile.q+d[1],node.tile.r+d[2])
    if t and not seen[t] and not occupied[t] and not b.chests[t] and t.object~='rock' and t.height==spirit.tile.height
     and require('src.movement').step(b.map,node.tile,t,occupied,false) then
     seen[t]=true;queue[#queue+1]={tile=t,first=node.first or t}
    end
   end
  end
  if not first then break end
  spirit.tile=first
 end
end
function Summon.endTurn(b)
 for _,spirit in ipairs(b.spirits) do
  if spirit.health>0 then
   spirit.element=spirit.owner.element;spirit.extraElement=spirit.owner.extraElement
   advance(b,spirit)
  end
 end
 return {}
end
return Summon
