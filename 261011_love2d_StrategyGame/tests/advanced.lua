local G=require('src.grid')
local B=require('src.skirmish')
local P=require('src.progression')
local S=require('src.skills')
local C=require('src.combat')
local D=require('src.damage')
local Life=require('src.life')
local Special=require('src.special')
local Summon=require('src.summoning')
local Board=require('src.board')
local chars=require('src.characters')
local count,serial=0,0
local function check(v,label) assert(v,label);count=count+1 end
local function fixture(indices,rank)
 serial=serial+1;local profiles={};local bags={}
 for _,index in ipairs(indices) do
  local char={};for k,v in pairs(chars[index]) do char[k]=v end
  char.name=char.name..'_advanced_'..serial
  P.get(char).rank=rank or 1;profiles[#profiles+1]=char;bags[char.name]={}
 end
 local map=G.rectangle(14,14);map.edges={};map.pulleys={}
 for _,tile in ipairs(map.tiles) do tile.height=0 end
 local b=B.new(map,profiles,bags);b.chests={};b.enemies={}
 local pos={{6,6},{5,6},{6,5}}
 for i,u in ipairs(b.units) do u.tile=G.get(map,pos[i][1],pos[i][2]) end
 b.rolled=12;b.remaining=100;b.random=function(lo,hi) return hi==99 and 0 or hi end
 return b,map
end
local function add(b,q,r,hp)
 local e={name='시험 적',faction='enemy',health=hp or 1000,maxHealth=hp or 1000,
  stats={hp or 1000,30,35,20,20,45},element='노말',attackers={},tile=G.get(b.map,q,r)}
 b.enemies[#b.enemies+1]=e;return e
end
local stone
for i,item in ipairs(require('src.items')) do if item.revive then stone=i end end
-- Party ownership and shared action economy, including two independent dice.
do
 local b=fixture({4,5,6});add(b,12,12)
 b.rolled=nil;local calls=0;b:roll(function(a,z) calls=calls+1;return calls==1 and 2 or 5 end)
 check(calls==2 and b.rolled==7 and b.remaining==7,'two dice shared')
 b:selectSkill('meditate');b:cast(nil)
 check(b.remaining==11 and b.units[1].health==18,'meditation net +4 and fixed self10')
 b.units[1].bag[stone]=1;b:selectUnit(b.units[2]);check(not b.bag[stone],'bags not shared')
 check(b.remaining==11,'selecting unit is free')
 local one=fixture({4});one.rolled=nil;calls=0;one:roll(function(a,z) calls=calls+1;return 6 end)
 check(calls==1 and one.remaining==6,'solo uses one die')
end
-- Meditation repeats without a cap, revives before promotion, and counts once each.
do
 local b=fixture({4});add(b,12,12);b.bag[stone]=1;b.remaining=6
 for i=1,3 do b:cast(nil) end
 check(b.remaining==18,'unlimited meditation increases AP')
 check(b.health==38 and b.maxHealth==38 and P.get(b.character).rank==2,'meditation death, stone and middle promotion')
 check(b.bag[stone]==0 and P.get(b.character).uses.meditate==3,'stone and uses consumed correctly')
 local c=fixture({4});add(c,12,12);c.health=10;c:cast(nil)
 check(c.lost and c.health==0,'self damage without stone defeats solo caster')
end
-- Psychic hits all four regions, ignores arbitrary height, but not walls.
do
 local b,map=fixture({4});b:selectSkill('psychic')
 local coords={{3,3},{7,3},{3,8},{7,8}};local enemies={}
 for i,xy in ipairs(coords) do enemies[i]=add(b,xy[1],xy[2]);enemies[i].tile.height=i*10 end
 local low,high=C.preview(b.active,enemies[1],S.psychic)
 b:castArea(1)
 for _,e in ipairs(enemies) do check(e.health==1000-high,'all psychic regions damage with terrain x1') end
 check(b.remaining==98 and P.get(b.character).uses.psychic==1,'one cast count and AP across four regions')
 b:castArea(1);check(P.get(b.character).uses.psychic==2,'psychic uses count')
 local c,m=fixture({4},2);c:selectSkill('hyper_voice');local e=add(c,3,6)
 c:castArea(1);check(e.moveLocks==2,'hyper voice blocks two future moves')
 local d,n=fixture({4});d:selectSkill('psychic');local blocked=add(d,7,3)
 n.edges={{kind='wall',hp=100,tile=G.get(n,6,5),neighbor=G.get(n,6,4)}}
 -- Build a complete horizontal barrier so no ray can pass.
 for q=0,13 do n.edges[#n.edges+1]={kind='wall',hp=100,tile=G.get(n,q,5),neighbor=G.get(n,q,4)} end
 local before=d.remaining;d:castArea(1)
 check(blocked.health==1000 and d.remaining==before,'walls exclude all blocked targets')
end
-- Teleport is staged, can move self/ally/enemy across walls, and charges fixed5 only on arrival.
do
 local b,map=fixture({4,1},2);local e=add(b,7,6);b:selectSkill('teleport')
 local before=b.remaining;local health=e.health
 b:cast(e.tile);check(b.pendingAction and b.remaining==before,'select target costs nothing')
 b:cast(b.units[2].tile);check(b.pendingAction and e.health==health,'occupied landing rejected')
 local far=G.get(map,13,13);far.height=20
 b:cast(far)
 check(e.tile==far and e.health==health-5 and b.remaining==before-1,'enemy teleported anywhere with fixed5')
 b:cast(b.active);b:cancelCharge();check(not b.pendingAction and b.remaining==before-1,'teleport cancel is free')
 b.health=5;b.bag[stone]=1;b:cast(b.active);b:cast(G.get(map,12,0))
 check(b.health==b.maxHealth and b.bag[stone]==0,'teleport self penalty triggers stone')
end
-- Support spell formula includes dual types; self and hidden allies are excluded.
do
 local b,map=fixture({6,1,2});add(b,12,12);local ally=b.units[2];local other=b.units[3]
 ally.health=1;other.health=1;ally.tile.height=99
 b:selectSkill('recover')
 local _,expected=C.preview(b.active,ally,S.recover)
 b:cast(ally)
 check(ally.health==math.min(ally.maxHealth,1+expected),'healing uses special formula without terrain')
 ally.health=1;ally.secondaryElement='독'
 local _,dual=C.preview(b.active,ally,S.recover)
 check(dual<expected,'dual fighting poison changes healing multiplier')
 local before=b.remaining;b:cast(b.active)
 check(b.remaining==before,'Magnus cannot target self')
 map.edges={{kind='wall',hp=100,tile=b.tile,neighbor=ally.tile}}
 b:cast(ally);check(b.remaining==before and ally.health==1,'wall blocks healing')
end
-- Blessing heals only one selected region with independent 80% rolls.
do
 local b,map=fixture({6,1,2},2);add(b,12,12);b:selectSkill('dangru')
 local a,c=b.units[2],b.units[3];a.tile=G.get(map,3,3);c.tile=G.get(map,4,3);a.health=1;c.health=1
 local rolls=0;b.random=function(lo,hi) if hi==99 then rolls=rolls+1;return rolls==1 and 80 or 79 end;return hi end
 local before=b.remaining;b:cast(G.get(map,3,3))
 check(a.health==1 and c.health>1 and rolls==2,'blessing rolls independently at80 percent boundary')
 check(b.remaining==before-8,'group heal charged once')
 local own=b.health
 a.tile=G.get(map,5,6);c.tile=G.get(map,6,5)
 b:selectSkill('recover');b:cast(a);b:cast(c);b:cast(a)
 check(P.get(b.character).uses.recover==3,'recover usage counted')
 check(b.health==own,'heals do not heal caster')
end
-- Map healing excludes self and dead allies, reveal applies only on a successful attack.
do
 local b,map=fixture({6,1,2},3);local e=add(b,7,7);b:selectSkill('dice_trick')
 local own=b.health;b.units[2].health=1;b.units[2].tile=G.get(map,13,13);b.units[3].health=0
 b:cast(nil)
 check(b.units[2].health>b.units[2].maxHealth-1 and b.units[3].health==0 and b.health==own,'map heal is not self heal or revival')
 b:selectSkill('tengri');e.tile=G.get(map,5,5)
 b:cast(e);check(e.revealed and e.health<1000,'tengri damage and permanent type reveal')
end
-- Summoning: independent caps, self cost, inherited type, and same-height navigation.
do
 local b,map=fixture({5},2);add(b,6,12);b.extraElement='얼음'
 for i=1,5 do
  b.health=1000;b.maxHealth=1000;b:selectSkill('summon_elemental')
  local tile
  for q=5,7 do for r=5,7 do local t=G.get(map,q,r);if Summon.canPlace(b,t,S.summon_elemental) then tile=t end end end
  b:cast(tile)
 end
 check(#Summon.owned(b,'lower')==5,'five lower spirits')
 local before=b.remaining;b:cast(G.get(map,7,7));check(b.remaining==before,'sixth spirit rejected')
 b:selectSkill('summon_greater_elemental')
 for i=1,5 do
  b.health=1000;b.maxHealth=1000
  local tile
  for q=4,8 do for r=4,8 do local t=G.get(map,q,r);if Summon.canPlace(b,t,S.summon_greater_elemental) then tile=t end end end
  b:cast(tile)
 end
 check(#Summon.owned(b,'lower')==5 and #Summon.owned(b,'middle')==5,'separate five-per-grade caps')
 Special.refreshAuras(b)
 check(b.spirits[1].element=='악' and b.spirits[1].extraElement=='얼음','spirits inherit both types')
 local c,m=fixture({5});add(c,6,12);c:cast(G.get(m,6,7));local spirit=c.spirits[1]
 Summon.endTurn(c);check(spirit.tile==G.get(m,6,10),'spirit approaches enemy by three cells')
 local d,n=fixture({5});add(d,6,12);d:cast(G.get(n,6,7));local stay=d.spirits[1];stay.tile.height=1
 Summon.endTurn(d);check(stay.tile==G.get(n,6,7),'spirit cannot leave its elevation')
end
-- Overlap and facility damage, simultaneous detonation, grade isolation and friendly fire.
do
 local b,map=fixture({5},2);add(b,12,12)
 for _,pos in ipairs({{5,5},{5,6},{6,5}}) do b.health=1000;b.maxHealth=1000;b:selectSkill('summon_elemental');b:cast(G.get(map,pos[1],pos[2])) end
 b.health=1000;b.maxHealth=1000;b:selectSkill('summon_greater_elemental');b:cast(G.get(map,8,8))
 local middle=b.spirits[4]
 b.health=1000;b.maxHealth=1000
 local first=b.spirits[1]
 local source={tile=first.tile,stats=b.stats,health=1,element='악',attackers={}}
 local _,one=C.preview(source,b.active,S.elemental_bomb)
 map.edges={{kind='wall',hp=100,tile=b.tile,neighbor=G.get(map,7,6)}}
 b:selectSkill('elemental_bomb');b:cast(nil)
 check(b.health==1000-3*one,'each overlapping spirit damages summoner separately')
 check(map.edges[1].hp==10,'facility takes fixed30 from each of three explosions')
 check(middle.health>0 and #Summon.owned(b,'lower')==0,'only selected grade consumed')
end
-- Hypnosis is hostile, suppresses attack, wanders at same height, and an ally attack wakes it even on miss.
do
 local b,map=fixture({5},2);local e=add(b,6,8);b:selectSkill('hypnosis');local hp=b.health
 b:cast(e)
 check(e.hypnotized and e.faction=='enemy' and e.health<1000 and not b.won,'hypnosis is not conversion or elimination')
 b:endTurn();check(b.health==hp and e.tile.height==0,'hypnotized enemy wanders instead of attacking')
 C.execute(b.active,e,S.axe_strike,function(lo,hi) return hi end)
 check(not e.hypnotized,'missed ally attack wakes hypnosis')
end
-- Necromancer consumes10 on no-space and miss; success resurrects then applies formula damage.
do
 local b,map=fixture({5,1},3);add(b,12,12);local dead=b.units[2];dead.health=0;b:selectSkill('necromancer')
 for q=5,7 do for r=5,7 do if q~=6 or r~=6 then G.get(map,q,r).object='rock' end end end
 local before=b.remaining;b:cast(dead)
 check(dead.health==0 and b.remaining==before-10,'no-space failure still costs10')
 for q=5,7 do for r=5,7 do G.get(map,q,r).object=nil end end
 b.random=function(lo,hi) return hi end;b:cast(dead)
 check(dead.health==0 and b.remaining==before-20,'accuracy failure still costs10')
 b.random=function(lo,hi) return hi==99 and 0 or hi end;dead.bag[stone]=1;b:cast(dead)
 check(dead.health>0 and G.distance(b.tile,dead.tile)<=2,'revived nearby after penalty/stone')
end
-- Shield collision multiplier, same-height gates, and one-action stun.
do
 local b,map=fixture({7});local e=add(b,7,6);b:selectSkill('shield_bash')
 local _,normal=C.preview(b.active,e,S.shield_bash)
 G.get(map,8,6).object='rock';b:cast(e)
 check(e.health==1000-normal*3 and e.tile==G.get(map,7,6),'fully blocked shield triple damage')
 G.get(map,8,6).object=nil;G.get(map,9,6).object='rock';e.health=1000;b:cast(e)
 check(e.health==1000-normal and e.tile==G.get(map,8,6),'partial push is not triple')
 e.tile=G.get(map,7,6);e.tile.height=1
 check(not b:canAttack(e.tile),'shield only same height')
 e.tile.height=0;b:selectSkill('sky_uppercut');b:attack(e.tile)
 check(e.actionLocks==1,'uppercut applies one action lock')
 local before=e.tile;b:moveEnemy(e,G.get(map,7,5),false);check(e.tile==before and e.actionLocks==0,'enemy movement consumes stun')
 local c,n=fixture({7,1});add(c,12,12);c.units[2].actionLocks=1;c:selectUnit(c.units[2])
 local remaining=c.remaining;c:act(G.get(n,4,6),false)
 check(c.tile==G.get(n,5,6) and c.remaining==remaining-1 and c.actionLocks==0,'allied action canceled and charged once')
end
-- Sky Walk chooses a deterministic shortest route, jumps barriers, and uses one shared accuracy roll.
do
 local b,map=fixture({7},2);local a=add(b,7,6);local e=add(b,8,6);local destination=G.get(map,9,7);destination.height=3
 map.edges={{kind='wall',hp=100,tile=b.tile,neighbor=a.tile}}
 b:selectSkill('sky_walk');local rolls=0
 b.random=function(lo,hi) if hi==99 then rolls=rolls+1;return 69 end;return hi end
 b:cast(destination)
 check(b.tile==destination and a.health<1000 and e.health<1000,'jump crosses wall and strikes path enemies')
 check(rolls==1,'single shared sky accuracy roll')
 local c,m=fixture({7},2);local one=add(c,7,6);local two=add(c,8,6);c:selectSkill('sky_walk')
 c.random=function(lo,hi) return hi==99 and 70 or hi end;c:cast(G.get(m,9,6))
 check(one.health==1000 and two.health==1000 and c.tile==G.get(m,9,6),'shared miss still completes jump')
end
-- Howl gives fixed bonuses once, follows the caster, and never regrants an expired buff.
do
 local b,map=fixture({7,1,4},3);add(b,12,12);b:selectSkill('howl')
 b.units[2].tile=G.get(map,0,0);b.units[3].tile=G.get(map,13,13)
 b:cast(nil);local ally=b.units[2]
 check(ally.attackBonus==100 and ally.specialBonus==100,'howl fixed bonuses')
 check(math.max(math.abs(ally.tile.q-b.tile.q),math.abs(ally.tile.r-b.tile.r))<=1,'howl gathers adjacent')
 ally.tile=G.get(map,0,0);Special.refreshAuras(b)
 check(ally.attackBonus==0 and ally.specialBonus==0,'leaving aura removes bonus')
 b:cast(nil);check(ally.attackBonus==0 and ally.specialBonus==0,'second howl gathers without regrant')
 check(b.units[3].attackBonus==100,'remaining first-cast buff does not stack')
end
-- Berserker uses Manhattan10, ignores height and hits allies as well as enemies.
do
 local b,map=fixture({7,1},3);local close=add(b,6,12);local far=add(b,13,13)
 close.tile.height=100;local own=b.health;local ally=b.units[2];local allyHP=ally.health
 b:selectSkill('berserker');b:cast(nil)
 check(close.health<1000 and far.health==1000,'berserker distance and arbitrary height')
 check(ally.health<allyHP and b.health==own,'friendly fire excludes caster')
end
print('Advanced character integration tests passed: '..count)
