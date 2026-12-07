local noop=function() end
local seen={}
local art={setFilter=noop,getWidth=function() return 600 end,getHeight=function() return 400 end,getDimensions=function() return 600,400 end}
local g=setmetatable({print=function(s) seen[#seen+1]=tostring(s) end,printf=function(s) seen[#seen+1]=tostring(s) end,
 getDimensions=function() return 1200,850 end,getWidth=function() return 1200 end,getHeight=function() return 850 end,
 newCanvas=function() return art end,newFont=function() return art end,newImage=function() return art end}, {__index=function() return noop end})
love={graphics=g,filesystem={getInfo=function() return false end},mouse={getPosition=function() return 600,400 end},math={random=function(lo,hi) return hi==99 and 0 or hi end}}
local flow=require('src.game_flow');flow.sandbox=false;flow.campaign=nil;flow.selectedParty={};flow.selectedCharacter=nil
package.loaded['ImpossibilityGuildMain']=nil;require('ImpossibilityGuildMain');love.load()
local chars=require('src.characters');flow:selectCharacter(chars[1]);flow:selectCharacter(chars[2]);flow:selectCharacter(chars[3]);flow.screen='lobby'
love.mousepressed(600,510,1);assert(flow.screen=='battle');local campaign=flow.campaign;local b=campaign.battle
assert(#b.map.tiles==100 and #b.enemies==10)
love.draw()
-- One asynchronous enemy phase through actual update callbacks.
love.mousepressed(70,200,1);b:roll(love.math.random);b:endTurn();assert(b.enemyPhase)
for i=1,90 do if b.enemyPhase then love.update(.13) end end
assert(not b.enemyPhase);love.draw()
-- UI transitions: preserve survivors, show record only after final boss, reset growth.
b.won=true;b.lost=false;love.mousepressed(1000,790,1);assert(flow.screen=='result' and flow.stageStatus=='next' and not flow.records)
love.draw();love.mousepressed(600,470,1);assert(flow.screen=='lobby')
for stage=2,4 do
 love.mousepressed(600,510,1);assert(flow.screen=='battle');b=campaign.battle
 assert(#b.map.tiles==({100,200,300,400})[stage]);love.draw()
 b.won=true;b.lost=false;love.mousepressed(1000,790,1);assert(flow.screen=='result');love.draw()
 if stage<4 then love.mousepressed(600,470,1) end
end
assert(flow.stageStatus=='clear' and #flow.records==7 and not campaign.active)
-- Start a fresh expedition and abandon it through the existing confirmation screen.
love.mousepressed(600,470,1);assert(flow.screen=='title')
flow.screen='lobby'
flow:selectCharacter(chars[4]);love.mousepressed(600,510,1);assert(flow.campaign.active)
flow.screen='retreat';love.draw();love.mousepressed(600,510,1);assert(not flow.campaign.active and flow.screen=='result')
print('Expedition UI passed: 4 stage sizes, enemy update, next-stage lobby, clear record, abandon/reset')
