local Camp=require('src.campaign')
local Ch=require('src.characters')
local P=require('src.progression')
local G=require('src.grid')
local M=require('src.monsters')
local AI=require('src.enemy_ai')
local C=require('src.combat')
local D=require('src.damage')
local N=require('src.navigation')
local Move=require('src.movement')
local W=require('src.world')
local count=0
local function check(v,msg) assert(v,msg);count=count+1 end
local function eq(a,b) check(a==b,tostring(a)..' ~= '..tostring(b)) end
for i,p in ipairs(M) do
 local sum=0;for _,v in ipairs(p.stats) do sum=sum+v end
 eq(sum,({253,270,305,210,195,300,195,250,299,410,385,335,330,525,475,455,505,534,530,485,535,498,600,500,680})[i])
 eq(#p.skill.offsets,({4,8,24,48})[p.grade])
end
for i,size in ipairs({100,200,300,400}) do eq(#Camp.map(i).tiles,size) end
local camp=Camp.new();local b=assert(camp:deploy({Ch[1],Ch[2],Ch[3]}))
b.units[1].health=12;b.units[1].bag[1]=2;b.units[1].bag.equippedGem=6;b.units[1].equippedGem=6;b.units[1].extraElement='노말'
b.units[3].health=0;P.get(Ch[1]).rank=2;P.get(Ch[1]).uses.axe_strike=4
b.won=true;eq(camp:complete(b),'next');eq(camp.stage,2)
check(not camp:validate({Ch[2],Ch[4]}),'cannot replace survivor')
check(not camp:validate({Ch[1],Ch[2],Ch[3]}),'dead cannot deploy')
b=assert(camp:deploy({Ch[1],Ch[2],Ch[4]}));eq(b.units[1].health,12);eq(b.units[1].bag[1],2);eq(b.units[1].equippedGem,6)
eq(P.get(Ch[1]).rank,2);eq(P.get(Ch[1]).uses.axe_strike,4)
local oldMap=b.map;b.map.edges[1].hp=0;local tile=next(b.chests);b.chests[tile]=nil
for _,u in ipairs(b.units) do u.health=0 end;b.lost=true;b.won=false
eq(camp:complete(b),'retry');eq(camp.stage,2)
b=assert(camp:deploy({Ch[5]}));check(b.map~=oldMap,'retry fresh world');eq(b.map.edges[1].hp,20)
check(#b.units>=5,'previous casualties available for resurrection')
for _,e in ipairs(b.enemies) do eq(e.health,e.maxHealth) end
b.won=true;b.lost=false;eq(camp:complete(b),'next')
b=assert(camp:deploy({Ch[5]}));b.won=true;eq(camp:complete(b),'next')
b=assert(camp:deploy({Ch[5]}));eq(b.enemies[#b.enemies].profile.grade,4);b.won=true
local status,records=camp:complete(b);eq(status,'clear');eq(#records,7);check(records[3].dead,'death in clear record');eq(records[1].rank,'중급');eq(P.get(Ch[1]).rank,1);check(not camp.active)
-- All-roster death, quitting, and unused members.
camp=Camp.new();b=assert(camp:deploy({Ch[1]}));b.units[1].health=0;b.lost=true;eq(camp:complete(b),'retry')
for _,c in ipairs(Ch) do if not camp.members[c.name] then camp.members[c.name]={health=0} end end
eq(camp:complete(b),'gameover')
camp=Camp.new();P.get(Ch[1]).rank=3;camp:reset();eq(P.get(Ch[1]).rank,1)
-- Ordinary eight-direction navigation and all-or-nothing AP.
camp=Camp.new();b=assert(camp:deploy({Ch[1]}));b.enemies={M.new(1,G.get(b.map,9,9),1)};b.chests={};b.rolled=6;b.remaining=1
local from=G.get(b.map,1,4);b.tile=from;local dest=G.get(b.map,3,4)
eq(b:act(dest,false),'행동력 부족');eq(b.tile,from);eq(b.remaining,1)
b.remaining=6;b.moveMode=true;b:act(dest,false);eq(b.tile,dest);eq(b.remaining,4);eq(#b.lastPath,2)
local a=G.get(b.map,6,6);local z=G.get(b.map,7,7);eq(Move.step(b.map,a,z,{},false),1)
local side=G.get(b.map,7,6);side.object='tree';check(not Move.step(b.map,a,z,{},false),'blocked corner tree');side.object=nil
check(not Move.step(b.map,a,z,{[side]=true},false),'blocked corner unit')
for n,cost in ipairs({1,2,2,2,3,4,4,4,5}) do eq(AI.moveCost(n,true),cost) end
-- Exclusive esper and gem strengths.
eq(D.effectiveness('에스퍼',{'물','악'}),1.5);eq(D.effectiveness('격투',{'에스퍼'}),1.5);eq(D.effectiveness('독',{'에스퍼'}),1.5);eq(D.effectiveness('물',{'에스퍼'}),1)
local e=M.new(25,G.get(b.map,7,7),1);local u=b.active;u.tile=G.get(b.map,6,7);u.tile.height=99
check(C.canTarget(b.map,e,u,e.profile.skill),'boss unlimited height');eq(C.input(e,u,e.profile.skill).ignoreTerrain,true)
local lesser=M.new(1,e.tile,2);check(not C.canTarget(b.map,lesser,u,lesser.profile.skill),'regular same height only');u.tile.height=0
-- Boss single accuracy roll, attack cap, and cycle continuation (not reset every turn).
b.enemies={e};b.units={u};u.health=10000;u.maxHealth=10000;b.map.edges={};b.random=function(lo,hi) return hi==99 and 0 or hi end;b.won=false;b.lost=false
AI.begin(b);local rounds=0
while b.enemyPhase do AI.tick(b);rounds=rounds+1;assert(rounds<90) end
eq(e.attacks,3);eq(e.bossCycle,1);check(u.health<10000,'boss attacks damage')
e.bossCycle=2;AI.begin(b);AI.tick(b);eq(e.bossCycle,3);e.ap=0;AI.tick(b)
AI.begin(b);eq(e.bossCycle,3);eq(AI.skill(e).category,'special');e.ap=0;AI.tick(b)
-- Existing revival resolves one attack at a time, AI limits regular grades.
for _,id in ipairs({1,9,17}) do
 local enemy=M.new(id,G.get(b.map,7,7),1);b.enemies={enemy};u.tile=G.get(b.map,6,7);u.health=10000;b.won=false;b.lost=false
 AI.begin(b);while b.enemyPhase do AI.tick(b) end
 eq(enemy.attacks,id==1 and 3 or id==9 and 6 or 2)
end
-- Hypnotized units do not spend their normal AP.
e=M.new(1,G.get(b.map,7,7),1);e.hypnotized=true;b.enemies={e};AI.begin(b);AI.tick(b);eq(e.attacks,0)
-- High speed, type, health, then stable fallback.
local x=M.new(1,G.get(b.map,7,7),1);local y=M.new(1,x.tile,2)
x.stats[6]=80;y.stats[6]=70;check(AI.priority(x,y));x.stats[6]=70;x.element='에스퍼';check(AI.priority(x,y));x.element=y.element;x.health=31;check(AI.priority(x,y));x.health=y.health;check(AI.priority(x,y))
-- Natural objects and walls use pure Attack, no aura bonus.
b.active=u;u.tile=G.get(b.map,4,4);b.rolled=6;b.remaining=6;b.won=false;b.lost=false
local rock=G.get(b.map,5,4);rock.object='rock';rock.objectHP=30;u.attackBonus=100
b:breakObstacle(rock);eq(rock.object,nil);eq(b.remaining,5)
print('Expedition/AI/navigation checks passed: '..count)
-- One canceled enemy action consumes its cost, not the entire enemy turn.
e=M.new(9,G.get(b.map,7,7),1);b.enemies={e};u.tile=G.get(b.map,6,7);u.health=10000;b.won=false;b.lost=false;e.actionLocks=1
AI.begin(b);AI.tick(b);check(b.enemyPhase~=nil,'canceled action preserves remaining AP');while b.enemyPhase do AI.tick(b) end;eq(e.attacks,5)
-- Shared boss accuracy: two adjacent players either both hit or both miss.
e=M.new(25,G.get(b.map,7,7),1);b.enemies={e}
local other=require('src.units').new(Ch[2],G.get(b.map,6,6),{})
b.units={u,other};u.tile=G.get(b.map,6,7);u.health=10000;other.health=10000;b.won=false;b.lost=false
local rolls=0;b.random=function(lo,hi) if hi==99 then rolls=rolls+1;return 99 end;return hi end
AI.begin(b);AI.tick(b);eq(u.health,10000);eq(other.health,10000);eq(rolls,1)
b.random=function(lo,hi) if hi==99 then return 0 end;return hi end
AI.tick(b);check(u.health<10000 and other.health<10000,'shared hit');e.ap=0;AI.tick(b)
-- Collision winner moves; loser remains in its old tile. No AP charged for waiting.
local first=M.new(1,G.get(b.map,6,5),1);local second=M.new(1,G.get(b.map,5,6),2)
first.stats[6]=100;second.stats[6]=20;b.enemies={second,first};b.won=false;b.lost=false
local destination=G.get(b.map,6,6);other.tile=G.get(b.map,3,3)
local oldIntent=AI.intent
AI.intent=function() return {kind='move',cells={destination},cost=1} end
AI.begin(b);AI.tick(b);eq(first.tile,destination);eq(second.tile,G.get(b.map,5,6));eq(first.ap,2);eq(second.ap,3)
AI.intent=oldIntent;b.enemyPhase=nil
print('Additional simultaneous action checks passed; total expedition checks: '..count)
