local G=require('src.grid')
local C=require('src.combat')
local D=require('src.damage')
local Life=require('src.life')
local Board=require('src.board')
local Rules=require('src.rules')
local Summon=require('src.summoning')
local Skills=require('src.skills')
local Special={}
local function rng(b) return b.random or math.random end
local function unitAt(b,target,dead)
 if target and target.tile and target.health~=nil then return target end
 if target and not target.kind then return b:unitAt(target,dead) end
end
local function inShape(from,tile,skill)
 if not tile or tile.kind then return false end
 if skill.healMode=='map' then return true end
 local dx,dy=tile.q-from.q,tile.r-from.r
 if skill.offsets then
  for _,d in ipairs(skill.offsets) do if dx==d[1] and dy==d[2] then return true end end
  return false
 elseif skill.regions then
  for i,r in ipairs(skill.regions) do if dx>=r[1] and dx<=r[3] and dy>=r[2] and dy<=r[4] then return i end end
  return false
 end
 return math.max(math.abs(dx),math.abs(dy))<=(skill.radius or 0)
end
local function validAlly(b,unit,skill)
 return unit and unit~=b.active and unit.faction=='ally' and unit.character and unit.health>0
  and inShape(b.tile,unit.tile,skill) and C.pathClear(b.map,b.tile,unit.tile)
end
function Special.fixed(unit,amount)
 unit.health=math.max(0,unit.health-amount)
 return Life.tryRevive(unit)
end
function Special.refreshAuras(b)
 for _,unit in ipairs(b.units) do
  unit.attackBonus=0;unit.specialBonus=0
  for i=#(unit.auras or {}),1,-1 do
   local aura=unit.auras[i];local from=aura.source
   if unit.health<=0 or from.health<=0 or math.max(math.abs(unit.tile.q-from.tile.q),math.abs(unit.tile.r-from.tile.r))>1 then
    table.remove(unit.auras,i)
   else unit.attackBonus=100;unit.specialBonus=100 end
  end
 end
 for _,spirit in ipairs(b.spirits) do spirit.element=spirit.owner.element;spirit.extraElement=spirit.owner.extraElement end
end
function Special.canTarget(b,target)
 local s=Skills[b.skillId];local u=unitAt(b,target,true)
 if s.effect=='heal' then return validAlly(b,u,s) end
 if s.effect=='reveal' or s.effect=='hypnosis' or s.effect=='shield' then
  return u and u.faction=='enemy' and C.canTarget(b.map,b.active,u,s) or false
 end
 if s.effect=='teleport' then
  if b.pendingAction then return Board.empty(b,target,b.pendingAction.target) end
  return u and u.health>0 and inShape(b.tile,u.tile,s) and C.pathClear(b.map,b.tile,u.tile) or false
 end
 if s.effect=='summon' then return target and not target.kind and Summon.canPlace(b,target,s) or false end
 if s.effect=='sky' then return Board.empty(b,target,b.active) and target~=b.tile and inShape(b.tile,target,s) and math.abs(target.height-b.tile.height)<=3 end
 if s.effect=='revive' then return u and u.character and u.faction=='ally' and u.health<=0 or false end
 if s.effect=='berserk' then return u and u~=b.active and u.health>0 and G.distance(b.tile,u.tile)<=10 or false end
 return false
end
function Special.preview(b,unit)
 local skill=Skills[b.skillId]
 if skill.effect=='shield' then
  local dx=unit.tile.q>b.tile.q and 1 or unit.tile.q<b.tile.q and -1 or 0
  local dy=unit.tile.r>b.tile.r and 1 or unit.tile.r<b.tile.r and -1 or 0
  local first=G.get(b.map,unit.tile.q+dx,unit.tile.r+dy)
  if not Board.step(b,unit,first,false) then
   local clone={};for k,v in pairs(skill) do clone[k]=v end;clone.finalMultiplier=3;skill=clone
  end
 end
 return C.preview(b.active,unit,skill)
end
function Special.cells(b)
 local out={};local s=Skills[b.skillId]
 for _,tile in ipairs(b.map.tiles) do
  if s.effect=='heal' and inShape(b.tile,tile,s) and tile~=b.tile and C.pathClear(b.map,b.tile,tile) then out[tile]=true
  elseif s.effect=='teleport' then
   if b.pendingAction then if Board.empty(b,tile,b.pendingAction.target) then out[tile]=true end
   elseif inShape(b.tile,tile,s) and C.pathClear(b.map,b.tile,tile) then out[tile]=true end
  elseif s.effect=='summon' and Summon.canPlace(b,tile,s) then out[tile]=true
  elseif s.effect=='sky' and Special.canTarget(b,tile) then out[tile]=true
  elseif s.effect=='berserk' and tile~=b.tile and G.distance(tile,b.tile)<=10 then out[tile]=true end
 end
 return out
end
local function heal(b,targets,s)
 local healed,hits=0,0
 for _,u in ipairs(targets) do
  if rng(b)(0,99)<s.accuracy then
   local amount=D.calculate(C.input(b.active,u,s,rng(b)))
   local gain=math.min(amount,u.maxHealth-u.health);u.health=u.health+gain
   healed=healed+gain;hits=hits+1
  end
 end
 return s.name..' · 성공 '..hits..'/'..#targets..' · 회복 '..healed
end
local function howl(b,s)
 local first=not b.howlUsed;b.howlUsed=true
 local moved=0
 for _,u in ipairs(b.units) do
  if u~=b.active and u.health>0 and rng(b)(0,99)<s.accuracy then
   local tiles=Board.near(b,b.active,Rules.howlPlacementHeight)
   if tiles[1] then u.tile=tiles[1];moved=moved+1 end
   if first and math.max(math.abs(u.tile.q-b.tile.q),math.abs(u.tile.r-b.tile.r))<=1 then
    u.auras=u.auras or {};u.auras[#u.auras+1]={source=b.active}
   end
  end
 end
 Special.refreshAuras(b)
 return '하울링 · 집결 '..moved..(first and ' · 공격력·특수공격 +100' or ' · 재사용: 집결만 적용')
end
local function sky(b,tile,s)
 local path=assert(Board.path(b.map,b.tile,tile));local covered={}
 for _,t in ipairs(path) do covered[t]=true end
 local shared=rng(b)(0,99)<s.accuracy;local hits=0
 for _,e in ipairs(b.enemies) do
  if e.health>0 and covered[e.tile] and math.abs(e.tile.height-b.tile.height)<=3 then
   C.execute(b.active,e,s,function(lo,hi)
    if hi==99 then return shared and 0 or 99 end
    return rng(b)(lo,hi)
   end)
   if shared then hits=hits+1 end
  end
 end
 b.tile=tile
 return '하늘 걷기 · '..(shared and ('명중 '..hits) or '전체 빗나감')..' · 이동 완료'
end
function Special.cast(b,target)
 local s=Skills[b.skillId]
 if not s or not s.effect then return '전용 기술을 선택하세요.' end
 -- A pending teleport is a two-click operation. No action or usage is charged until landing.
 local pending=b.pendingAction
 if pending and pending.kind=='teleport' then
  if not Special.canTarget(b,target) then return '비어 있는 도착 칸을 선택하세요.' end
  if b.remaining<s.cost then return '남은 행동이 부족합니다.' end
  b.pendingAction=nil;b.remaining=b.remaining-s.cost
  pending.target.tile=target
  Special.fixed(pending.target,s.fixedDamage)
  return b:finishSkill(b.skillId,'순간이동 완료 · 후유증 '..s.fixedDamage)
 end
 local locked=b:consumeActionLock();if locked then return locked end
 local problem=b:actionError();if problem then return problem end
 if b.remaining<s.cost then return '행동 '..s.cost..'회가 필요합니다.' end
 local u=unitAt(b,target,true);local targets={}
 if s.effect=='teleport' then
  if not Special.canTarget(b,target) then return '파란 범위 안의 아군 또는 적을 선택하세요.' end
  b.pendingAction={kind='teleport',target=u};return '순간이동 · 맵의 빈 도착 칸을 선택하세요. 우클릭 취소'
 elseif s.effect=='summon' then
  if not Special.canTarget(b,target) then return '동일 높이의 빈 칸 또는 등급별 정령 한도를 확인하세요.' end
 elseif s.effect=='detonate' then
  if #Summon.owned(b,s.grade)<3 then return '해당 등급 정령이 3마리 이상 필요합니다.' end
 elseif s.effect=='heal' then
  if s.healMode=='single' then
   if validAlly(b,u,s) then targets[1]=u end
  else
   local group=s.healMode=='groups' and target and inShape(b.tile,target.tile or target,s)
   if s.healMode=='groups' and not group then return '회복할 빨간 구역을 선택하세요.' end
   for _,ally in ipairs(b.units) do
    if validAlly(b,ally,s) and (not group or inShape(b.tile,ally.tile,s)==group) then targets[#targets+1]=ally end
   end
  end
  if #targets==0 then return '회복 가능한 아군이 없습니다. 자신은 회복할 수 없습니다.' end
 elseif s.effect=='reveal' or s.effect=='hypnosis' or s.effect=='shield' or s.effect=='revive' or s.effect=='sky' then
  if s.effect=='revive' and b.campaign then
   local living=0;for _,ally in ipairs(b.units) do if ally.health>0 then living=living+1 end end
   if living>=3 then return '임시 제한: 생존 출전자 3명일 때 귀환 불가 (편성 규칙 추가 논의 필요)' end
  end
  if not Special.canTarget(b,target) then return '대상·범위·고도·도착 칸을 확인하세요.' end
 end
 b.remaining=b.remaining-s.cost
 local text=s.name
 if s.effect=='meditate' then
  b.remaining=b.remaining+s.apGain
  local revived=Special.fixed(b.active,s.selfDamage)
  text='명상 · 행동 +5 · 자해 10'..(revived and ' · 부활석 발동' or '')
 elseif s.effect=='summon' then text=Summon.place(b,target,s)
 elseif s.effect=='detonate' then text=Summon.detonate(b,s)
 elseif s.effect=='heal' then text=heal(b,targets,s)
 elseif s.effect=='howl' then text=howl(b,s)
 elseif s.effect=='sky' then text=sky(b,target,s)
 elseif s.effect=='revive' then
  local tiles=Board.near(b,b.active,Rules.revivePlacementHeight)
  if not tiles[1] then text='귀환 실패 · 주변 빈칸 없음'
  elseif rng(b)(0,99)>=s.accuracy then text='귀환 실패 · 명중 판정'
  else
   u.tile=tiles[1];u.health=u.maxHealth
   local amount=C.execute(b.active,u,{power=80,category='special',element='악',accuracy=100},function(lo,hi) return hi==99 and 0 or rng(b)(lo,hi) end)
   text='귀환 · '..u.name..' · 후유증 피해 '..amount
  end
 elseif s.effect=='berserk' then
  local n=0
  for _,list in ipairs({b.units,b.enemies}) do
   for _,v in ipairs(list) do
    if (v~=b.active or Rules.berserkerHitsCaster) and v.health>0 and G.distance(b.tile,v.tile)<=10 and C.pathClear(b.map,b.tile,v.tile) then C.execute(b.active,v,s,rng(b));n=n+1 end
   end
  end
  text='광전사 · 아군·적 '..n..'명 공격'
 elseif s.effect=='shield' then
  local dx=u.tile.q>b.tile.q and 1 or u.tile.q<b.tile.q and -1 or 0
  local dy=u.tile.r>b.tile.r and 1 or u.tile.r<b.tile.r and -1 or 0
  local first=G.get(b.map,u.tile.q+dx,u.tile.r+dy)
  local blocked=not Board.step(b,u,first,false)
  local skill={};for k,v in pairs(s) do skill[k]=v end
  skill.finalMultiplier=blocked and 3 or 1
  local amount,hit=C.execute(b.active,u,skill,rng(b))
  local moved=0
  if hit and u.health>0 then
   for i=1,2 do
    local t=G.get(b.map,u.tile.q+dx,u.tile.r+dy)
    if not Board.step(b,u,t,false) then break end
    u.tile=t;moved=moved+1
   end
  end
  text='방패 치기 · 피해 '..amount..' · 밀침 '..moved..(hit and blocked and ' · 완전 차단 ×3' or '')
 else
  local amount,hit=C.execute(b.active,u,s,rng(b))
  if hit and u.health>0 then
   if s.effect=='hypnosis' then u.hypnotized=true end
   if s.effect=='reveal' then u.revealed=true end
  end
  text=s.name..(hit and (' · 피해 '..amount) or ' · 빗나감')
 end
 return b:finishSkill(b.skillId,text)
end
return Special
