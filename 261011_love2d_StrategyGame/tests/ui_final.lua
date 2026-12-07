-- Exercise the final restart confirmation and tutorial/gem controls in the real callback layer.
local F=require('src.game_flow');local Ch=require('src.characters');local G=require('src.grid')
F.campaign=nil;F.selectedParty={};F.selectedCharacter=nil;F.stageStatus=nil;F.sandbox=false
F:selectCharacter(Ch[1]);F.screen='lobby'
love.mousepressed(600,510,1);assert(F.screen=='battle');local camp=F.campaign;local b=camp.battle
local n=0;for _ in pairs(b.chests) do n=n+1 end;assert(n==13)
love.draw()
b.health=13;b.bag[1]=9;require('src.progression').get(Ch[1]).uses.axe_strike=2
love.mousepressed(1050,80,1);assert(F.screen=='restart');love.draw()
love.mousepressed(600,510,1);assert(F.screen=='lobby' and camp.pendingMode=='restart')
love.mousepressed(600,510,1);assert(F.screen=='battle');local nextBattle=camp.battle
assert(nextBattle~=b and nextBattle.health==13 and nextBattle.bag[1]==9)
assert(require('src.progression').get(Ch[1]).uses.axe_strike==2)
local gemTile=nextBattle.map.tutorialChests[2]
-- Inspection uses actual map adjacency and chest callbacks.
nextBattle.tile=G.get(nextBattle.map,1,gemTile.r);nextBattle:roll(love.math.random);nextBattle.remaining=20
assert(nextBattle:inspect(gemTile));local index=nextBattle.chests[gemTile].item
assert(nextBattle:takeItem(gemTile));assert(nextBattle:useItem(index));assert(nextBattle.equippedGem==index)
assert(nextBattle.tutorialProgress.rolled and nextBattle.tutorialProgress.opened and nextBattle.tutorialProgress.taken and nextBattle.tutorialProgress.gem)
love.draw()
-- The same opened/unclaimed item stays put between closing/reopening.
local tile=nextBattle.map.tutorialChests[1];nextBattle.tile=G.get(nextBattle.map,1,tile.r)
local a=assert(nextBattle:inspect(tile));local item=a.item;local ap=nextBattle.remaining
local c=assert(nextBattle:inspect(tile));assert(c.item==item and nextBattle.remaining==ap)
-- Clear record scrolling callback and title return are available.
F:finish(false,'test cleanup')
print('Final UI passed: restart confirmation, persistent items/health/progress, tutorial gem, stable opened chest')
