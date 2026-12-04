local G=require('src.grid')
local N=require('src.navigation')
local C=require('src.combat')
local W=require('src.world')
local Units=require('src.units')
local AI={}
local order={}
for i,t in ipairs({'에스퍼','노말','격투','독','벌레','불꽃','물','전기','얼음','고스트','드래곤','악','페어리'}) do order[t]=i end
function AI.priority(a,b)
 if a.stats[6]~=b.stats[6] then return a.stats[6]>b.stats[6] end
 if order[a.element]~=order[b.element] then return (order[a.element] or 99)<(order[b.element] or 99) end
 if a.health~=b.health then return a.health>b.health end
 return (a.spawnId or 0)<(b.spawnId or 0) -- unresolved complete ties: stable spawn order
end
function AI.moveCost(steps,boss)
 if not boss then return steps end
 return math.floor(steps/4)*2+(({[0]=0,1,2,2})[steps%4])
end
function AI.skill(e)
 local p=e.profile
 return p.grade==4 and e.bossCycle==3 and p.special or p.skill
end
local function alive(u) return u.health>0 end
local function can(b,e,u,s) return alive(u) and C.canTarget(b.map,e,u,s) end
local function sortedTargets(b,e,paths,list,s)
 local out={}
 for i,u in ipairs(list) do if alive(u) then
  local distance=math.huge;local route
  for _,tile in ipairs(b.map.tiles) do
   local path=paths[tile]
   if path then
   local proxy={tile=tile,health=e.health}
   if C.canTarget(b.map,proxy,u,s) and #path<distance then
    distance=#path;route=path
   end
   end
  end
  out[#out+1]={unit=u,distance=distance,path=route,id=i}
 end end
 table.sort(out,function(a,c)
  if a.distance~=c.distance then return a.distance<c.distance end
  if a.unit.health~=c.unit.health then return a.unit.health<c.unit.health end
  return a.id<c.id
 end)
 return out
end
function AI.bossTargets(b,e,s)
 local best={};local bestHealth=math.huge
 -- Temporary deterministic aim: maximize eligible player count, then lowest total HP.
 for _,anchor in ipairs(b.map.tiles) do
  local targets={};local hp=0;local legal=true
  for dx=0,1 do for dy=0,1 do
   local tile=G.get(b.map,anchor.q+dx,anchor.r+dy)
   if not tile or math.max(math.abs(tile.q-e.tile.q),math.abs(tile.r-e.tile.r))>3 or tile==e.tile then legal=false end
  end end
  if legal then
   for _,u in ipairs(b.units) do
    if alive(u) and u.tile.q>=anchor.q and u.tile.q<=anchor.q+1 and u.tile.r>=anchor.r and u.tile.r<=anchor.r+1 and can(b,e,u,s) then
     targets[#targets+1]=u;hp=hp+u.health
    end
   end
   if #targets>#best or (#targets==#best and hp<bestHealth) then best=targets;bestHealth=hp end
  end
 end
 return best
end
local function obstacle(b,e,paths,target)
 local best,route,score
 local function consider(object,tile)
  for from,path in pairs(paths) do
   if G.distance(from,tile)<=1 then
    local v=#path+G.distance(tile,target)
    if not score or v<score then best=object;route=path;score=v end
   end
  end
 end
 for _,edge in ipairs(b.map.edges) do if edge.hp>0 and not edge.open then
  if edge.tile then consider(edge,edge.tile) end
  if edge.neighbor then consider(edge,edge.neighbor) end
 end end
 for _,tile in ipairs(b.map.tiles) do if tile.object=='tree' or tile.object=='rock' then consider(tile,tile) end end
 return best,route
end
function AI.intent(b,e)
 local p=e.profile;local s=AI.skill(e)
 local paths=N.routes(b.map,e.tile,b:blockedTiles(e))
 local players=sortedTargets(b,e,paths,b.units,s)
 local target=players[1]
 -- Immediately available players always precede spirits; otherwise approach a reachable player.
 if e.attacks<p.attackLimit and e.ap>=s.cost then
  if p.grade==4 then
   local targets=AI.bossTargets(b,e,s)
   if #targets>0 then return {kind='attack',targets=targets,skill=s,cost=s.cost} end
  elseif target and target.distance==0 then return {kind='attack',targets={target.unit},skill=s,cost=s.cost} end
  local spirits=sortedTargets(b,e,paths,b.spirits,s)
  if spirits[1] and spirits[1].distance==0 then return {kind='attack',targets={spirits[1].unit},skill=s,cost=s.cost} end
 end
 local path=target and target.path
 if not path then
  local spirits=sortedTargets(b,e,paths,b.spirits,s)
  if spirits[1] and spirits[1].path then path=spirits[1].path end
 end
 if not path and target then
  local obj,route=obstacle(b,e,paths,target.unit.tile)
  if obj and route and #route==0 and e.ap>=p.skill.cost and e.attacks<p.attackLimit then
   return {kind='break',target=obj,cost=p.skill.cost}
  end
  path=route
 end
 if path and #path>0 then
  local steps=1
  if p.grade==4 then
   steps=math.min(4,#path)
   while steps>0 and AI.moveCost(steps,true)>e.ap do steps=steps-1 end
  end
  if steps>0 and (e.moveLocks or 0)>0 then return {kind='root',cost=1} end
  if steps>0 then local cells={};for i=1,steps do cells[i]=path[i] end
   return {kind='move',cells=cells,cost=AI.moveCost(steps,p.grade==4)}
  end
 end
end
function AI.begin(b)
 b.enemyPhase={round=0,log={},timer=0}
 for _,e in ipairs(b.enemies) do if e.profile then e.ap=e.profile.ap;e.attacks=0;e.bossCycle=e.bossCycle or 1 end end
end
local function finish(b)
 -- Counters are consumed by their next attempted action, not blanket-decremented.
 require('src.special').refreshAuras(b);b:resolveOutcome()
 b.rolled=nil;b.dice=nil;b.remaining=0;b.turn=b.turn+1
 b.enemyLog=table.concat(b.enemyPhase.log,' / ');b.enemyPhase=nil
end
function AI.tick(b)
 local phase=b.enemyPhase;if not phase then return end
 phase.round=phase.round+1
 local intents={};local movers={};local canceled=false
 for _,e in ipairs(b.enemies) do
  if alive(e) and e.profile and not e.hypnotized and e.ap>0 then
   local intent=AI.intent(b,e)
   if intent then
    if (e.actionLocks or 0)>0 then e.actionLocks=e.actionLocks-1;e.ap=e.ap-intent.cost;canceled=true
    else intents[e]=intent;if intent.kind=='move' then movers[#movers+1]=e end end
   else e.ap=0 end
  end
 end
 table.sort(movers,AI.priority)
 -- Reserve every crossed cell for this action unit. Occupied tiles cannot be swapped through.
 local reserved={}
 for _,e in ipairs(movers) do
  local intent=intents[e];local clear=true
  for _,t in ipairs(intent.cells) do if reserved[t] then clear=false end end
  if clear then
   for _,t in ipairs(intent.cells) do reserved[t]=e end
   e.tile=intent.cells[#intent.cells];e.ap=e.ap-intent.cost
  else intents[e]=nil end
 end
 -- Logical hit order is stable spawn order; animation/movement is concurrent.
 for _,e in ipairs(b.enemies) do
  local a=intents[e]
  if a and a.kind~='move' then
   e.ap=e.ap-a.cost
   if a.kind=='root' then e.moveLocks=e.moveLocks-1
   elseif a.kind=='break' then
    e.attacks=e.attacks+1
    if a.target.kind then W.damage(a.target,e.stats[2]) else W.damageObject(a.target,e.stats[2]) end
   elseif a.kind=='attack' then
    e.attacks=e.attacks+1
    local random=b.random or math.random
    local shared=e.profile.grade==4 and random(0,99)<a.skill.accuracy
    for _,u in ipairs(a.targets) do
     if can(b,e,u,a.skill) then
      local function rng(lo,hi) if hi==99 and e.profile.grade==4 then return shared and 0 or 99 end;return random(lo,hi) end
      local amount,hit,revived=C.execute(e,u,a.skill,rng)
      phase.log[#phase.log+1]=e.name..' → '..(u.name or '아군')..(hit and (' 피해 '..amount) or ' 빗나감')..(revived and #revived>0 and ' · 부활석' or '')
     end
    end
    if e.profile.grade==4 then e.bossCycle=e.bossCycle%3+1 end
   end
  end
 end
 b:resolveOutcome()
 if (not next(intents) and not canceled) or phase.round>=80 or b.won or b.lost then finish(b) end
end
return AI
