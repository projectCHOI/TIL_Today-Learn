local Camp=require('src.campaign')
local Ch=require('src.characters')
local P=require('src.progression')
local G=require('src.grid')
local Loot=require('src.loot')
local N=require('src.navigation')
local count=0
local function check(v,msg) assert(v,msg);count=count+1 end
local function eq(a,b) check(a==b,tostring(a)..' ~= '..tostring(b)) end
local function rng(seed)
 return function(lo,hi) seed=(seed*48271)%2147483647;return lo+seed%(hi-lo+1) end
end
-- Enumerate the complete exact probability space, rather than a flaky sample distribution.
local counts={}
for roll=1,6000 do local id=Loot.field(function(lo,hi) eq(lo,1);eq(hi,6000);return roll end);counts[id]=(counts[id] or 0)+1 end
for i,w in ipairs(Loot.weights) do eq(counts[i],w) end
for i=1,5 do eq(Loot.tutorial('heal',function(lo,hi) eq(lo,1);eq(hi,5);return i end),i) end
for i=6,17 do eq(Loot.tutorial('gem',function(lo,hi) eq(lo,6);eq(hi,17);return i end),i) end
eq(Loot.tutorial('revive',function() error('guaranteed stone should not roll') end),18)
-- Repeated layouts: all counts/grades, no overlapping occupants, inspectable chests and fixed terrain.
for seed=1,24 do
 local camp=Camp.new(rng(seed))
 for stage=1,4 do
  camp.stage=stage;camp.pendingMode='new'
  local b=assert(camp:deploy({Ch[1],Ch[2],Ch[3]}));local spec=Camp.stages[stage]
  eq(#b.enemies,({10,15,18,21})[stage]);eq(#b.map.tiles,({100,200,300,400})[stage])
  local seen={};local grades={0,0,0,0};local chestCount=0
  for _,u in ipairs(b.units) do if u.health>0 then check(not seen[u.tile]);seen[u.tile]=true end end
  local blocked={}
  for tile,chest in pairs(b.chests) do
   check(not seen[tile],'chest/actor overlap');seen[tile]=true;blocked[tile]=true;chestCount=chestCount+1
   check(chest.item>=1 and chest.item<=18 and not chest.open)
  end
  eq(chestCount,({13,20,30,40})[stage])
  local paths=N.routes(b.map,b.map.playerFlag,blocked)
  for tile in pairs(b.chests) do
   local accessible=false
   for _,d in ipairs({{1,0},{0,1},{-1,0},{0,-1}}) do
    local t=G.get(b.map,tile.q+d[1],tile.r+d[2])
    if t and paths[t] and math.abs(t.height-tile.height)<=1 and not require('src.world').blocked(b.map,t,tile) then accessible=true end
   end
   check(accessible,'inaccessible chest')
  end
  for _,e in ipairs(b.enemies) do
   check(not seen[e.tile],'enemy overlap');seen[e.tile]=true;grades[e.profile.grade]=grades[e.profile.grade]+1
  end
  for i=1,3 do eq(grades[i],spec.counts[i]) end;eq(grades[4],stage==4 and 1 or 0)
  if stage==1 then for i,t in ipairs(b.map.tutorialChests) do check(b.chests[t] and b.chests[t].tutorial);eq(t.q,b.map.playerFlag.q+1) end end
  if stage<4 then check(paths[b.map.enemyFlag]~=nil,'flag unreachable') else check(not b.map.enemyFlag) end
 end
end
-- Exact A scenario: 5 taken, 2 opened/unclaimed, 3 unopened field chests.
local camp=Camp.new(rng(77));local b=assert(camp:deploy({Ch[1]}));b.rolled=6;b.remaining=100
local list={}
for tile,chest in pairs(b.chests) do if not chest.tutorial then list[#list+1]={tile=tile,chest=chest} end end
table.sort(list,function(a,c) return a.chest.id<c.chest.id end)
local function standBy(b,tile)
 for _,d in ipairs({{1,0},{0,1},{-1,0},{0,-1}}) do
  local t=G.get(b.map,tile.q+d[1],tile.r+d[2])
  if t and math.abs(t.height-tile.height)<=1 and not require('src.world').blocked(b.map,t,tile) then b.tile=t;return end
 end
 error('No inspection neighbor')
end
for i=1,7 do
 standBy(b,list[i].tile);assert(b:inspect(list[i].tile))
 if i<=5 then assert(b:takeItem(list[i].tile)) end
end
local bag=b.bag;local snapshot={}
for k,v in pairs(bag) do snapshot[k]=v end
local openedItem=list[6].chest.item;local openedQ,openedR=list[6].tile.q,list[6].tile.r
local oldUnopened=camp.chestStates[list[8].chest.id]
b.health=0;b.lost=true;eq(camp:complete(b),'retry')
b=assert(camp:deploy({Ch[2]}))
local field=0;for _,chest in pairs(b.chests) do if not chest.tutorial then field=field+1 end end;eq(field,5)
for i=1,5 do check(camp.chestStates[list[i].chest.id].taken) end
local preserved=b.chests[G.get(b.map,openedQ,openedR)];check(preserved and preserved.open);eq(preserved.item,openedItem)
check(camp.chestStates[list[8].chest.id]~=oldUnopened,'unopened chest redrawn')
for k,v in pairs(snapshot) do eq(camp.members[Ch[1].name].bag[k],v) end;eq(camp.members[Ch[1].name].health,0)
-- B refills all boxes without rolling back party health/progression/inventory/deaths.
b.health=11;b.bag[1]=7;P.get(Ch[2]).rank=2;P.get(Ch[2]).uses.spear_thrust=3
camp:restart(b);b=assert(camp:deploy({Ch[2]}));eq(b.health,11);eq(b.bag[1],7);eq(P.get(Ch[2]).rank,2)
eq(P.get(Ch[2]).uses.spear_thrust,3);eq(camp.members[Ch[1].name].health,0)
local total=0;for _,chest in pairs(b.chests) do total=total+1;check(not chest.open) end;eq(total,13)
-- Boss elimination is the only final victory, even while twenty lower enemies live.
camp=Camp.new(rng(18));camp.stage=4;b=assert(camp:deploy({Ch[1]}));b:resolveOutcome();check(not b.won)
local boss=b.enemies[#b.enemies];eq(boss.profile.grade,4);boss.health=0;b:resolveOutcome();check(b.won)
local status,records=camp:complete(b);eq(status,'clear');eq(#records,7);check(not camp.active)
-- Party cap for resurrection, previous expedition casualties eligible below the cap.
camp=Camp.new(rng(13));b=assert(camp:deploy({Ch[5],Ch[1],Ch[2]}));P.get(Ch[5]).rank=3;b.active.stats=P.stats(Ch[5]);b.maxHealth=b.stats[1]
local dead=require('src.units').new(Ch[3],G.get(b.map,0,0),{});dead.health=0;b.units[#b.units+1]=dead
b.skillId='necromancer';b.rolled=12;b.remaining=12
local before=b.remaining;local msg=b:cast(dead);eq(b.remaining,before);check(msg:find('3명')~=nil)
print('Final loot/placement/retry/restart/boss checks passed: '..count)
