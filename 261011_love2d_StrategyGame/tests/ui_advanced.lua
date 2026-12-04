require('src.game_flow').sandbox=true
local noop=function() end
local logs={}
local art={setFilter=noop,getWidth=function() return 600 end,getHeight=function() return 400 end,getDimensions=function() return 600,400 end}
local g=setmetatable({print=function(s) logs[#logs+1]=tostring(s) end,printf=function(s) logs[#logs+1]=tostring(s) end,
 getDimensions=function() return 1200,800 end,getWidth=function() return 1200 end,getHeight=function() return 800 end,
 newCanvas=function() return art end,newFont=function() return art end,newImage=function() return art end}, {__index=function() return noop end})
love={graphics=g,filesystem={getInfo=function() return false end},mouse={getPosition=function() return 600,400 end},math={random=function(lo,hi) return hi==99 and 0 or hi end}}
local G=require('src.grid');local B=require('src.skirmish');local original=B.new;local current
B.new=function(...)
 current=original(...);current.map.edges={};current.chests={}
 for _,t in ipairs(current.map.tiles) do t.height=0;t.object=nil end
 local pos={{5,5},{4,5},{5,4}}
 for i,u in ipairs(current.units) do u.tile=G.get(current.map,pos[i][1],pos[i][2]) end
 local e=current.enemies[1];e.tile=G.get(current.map,4,2);e.health=1000;current.enemies={e}
 return current
end
package.loaded['ImpossibilityGuildMain']=nil;require('ImpossibilityGuildMain');love.load()
local flow=require('src.game_flow');local chars=require('src.characters');local P=require('src.progression');local camera=require('src.camera')
local function start(ids)
 flow.selectedParty={};flow.selectedCharacter=nil
 for _,i in ipairs(ids) do P.get(chars[i]).rank=3;assert(flow:selectCharacter(chars[i])) end
 flow.screen='lobby';love.mousepressed(600,490,1);assert(flow.screen=='battle')
 love.mousepressed(70,200,1);love.mousepressed(1050,260,1);assert(current.remaining==12 and #current.units==3)
end
local function actor(i) love.mousepressed(70,200+(i-1)*48,1);assert(current.active==current.units[i]) end
local function slot(i) love.mousepressed(30+((i-1)%3)*320,110+math.floor((i-1)/3)*36,1) end
local function tile(q,r)
 local t=G.get(current.map,q,r);local x,y=camera.project(q*2,r*2,t.height);love.mousepressed(x,y,1)
end
start({4,6,1})
slot(1);love.mousepressed(600,80,1);assert(current.remaining==16 and current.units[1].health==58)
actor(2);current.units[3].health=1;slot(1);love.mousepressed(160,296,1)
assert(current.units[3].health>1 and current.remaining==12)
actor(1);slot(3);love.mousepressed(160,296,1);assert(current.pendingAction)
tile(8,8);assert(not current.pendingAction and current.units[3].tile==G.get(current.map,8,8) and current.remaining==11)
actor(2);slot(3);current.units[3].tile=G.get(current.map,3,2);current.units[3].health=1
tile(3,2);assert(current.units[3].health>1 and current.remaining==3)
love.draw()
start({5,4,7});current.remaining=100
actor(1);slot(1);tile(6,5);tile(6,6);tile(5,6);assert(#current.spirits==3 and current.health==25)
slot(2);love.mousepressed(600,80,1);assert(current.spirits[1].health==0)
actor(3);slot(3);tile(8,4);assert(current.tile==G.get(current.map,8,4))
slot(5);love.mousepressed(600,80,1);assert(current.units[1].attackBonus==100)
actor(1);slot(6);current.units[2].health=0;love.mousepressed(160,248,1)
assert(current.units[2].health>0)
love.draw()
-- Ordinary movement remains available even while a support/summon skill is selected.
actor(1);slot(1);love.mousepressed(950,80,1);assert(current.moveMode)
local destination
for _,d in ipairs({{1,0},{0,1},{-1,0},{0,-1}}) do
 local t=G.get(current.map,current.tile.q+d[1],current.tile.r+d[2]);if current:canMove(t,false) then destination=t;break end
end
assert(destination);tile(destination.q,destination.r);assert(current.tile==destination)
B.new=original
print('Advanced UI passed: party/dice/meditate/heal/teleport/group heal/summon/blast/sky/howl/revive/move mode')
