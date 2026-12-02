local D=require('src.damage')
local C=require('src.combat')
local B=require('src.skirmish')
local G=require('src.grid')
local chars=require('src.characters')
local Items=require('src.items')
local n=0
local function eq(a,b) assert(a==b,tostring(a)..' ~= '..tostring(b));n=n+1 end
local function gem(t) for i,v in ipairs(Items) do if v.element==t then return i end end end
local water,fairy,dark=gem('물'),gem('페어리'),gem('악')
eq(D.gemEffectiveness('악','페어리',{'고스트','격투'}),4)
eq(D.gemEffectiveness('악','악',{'고스트'}),4)
-- Verify all pairings directly against the project's custom chart, including duplicate offense.
local chart=require('src.type_chart')
for a,row in pairs(chart) do for b in pairs(chart) do for target in pairs(chart) do
 eq(D.gemEffectiveness(a,b,{target}),math.max(1,row[target])*math.max(1,chart[b][target]))
end end end
local map=G.rectangle(12,12);map.edges={};map.pulleys={}
for _,t in ipairs(map.tiles) do t.height=0 end
local bag={[water]=2,[fairy]=1}
local b=B.new(map,chars[1],bag);b.rolled=6;b.remaining=6
local chest=G.get(map,0,5);b.chests[chest]={item=dark,open=true}
b:takeItem(chest);eq(b.extraElement,nil);eq(b.bag[dark],1)
b:useItem(water);eq(b.remaining,5);eq(b.bag[water],1);eq(b.equippedGem,water)
b:useItem(fairy);eq(b.remaining,4);eq(b.bag[water],2);eq(b.bag[fairy],0)
b:unequipGem();eq(b.remaining,3);eq(b.bag[fairy],1);eq(b.extraElement,nil)
b:useItem(water);local nextBattle=B.new(map,chars[1],bag)
eq(nextBattle.equippedGem,water);eq(nextBattle.extraElement,'물');eq(nextBattle.bag[water],1)
b.remaining=0;b:unequipGem();eq(b.equippedGem,water);eq(b.bag[water],1)
local attacker=b.active;local target=b.enemies[1];target.extraElement='독';target.secondaryElement=nil
local skill={power=60,category='special',element='악'}
local input=C.input(attacker,target,skill);eq(#input.defenderTypes,1);eq(input.gemType,'물')
skill.effect='heal';eq(C.input(attacker,target,skill).gemType,nil)
target.secondaryElement='독';eq(#C.input(attacker,target,skill).defenderTypes,2)
print('Item/gem checks: '..n)
