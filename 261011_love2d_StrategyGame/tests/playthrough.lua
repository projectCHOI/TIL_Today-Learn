local C=require('src.campaign');local Ch=require('src.characters');local AI=require('src.enemy_ai')
for stage=1,4 do
 math.randomseed(100+stage)
 local camp=C.new();camp.stage=stage
 local b=assert(camp:deploy({Ch[1],Ch[2],Ch[3]}))
 for _,u in ipairs(b.units) do u.health=10000;u.maxHealth=10000 end
 for turn=1,5 do
  b.random=math.random;b.rolled=12;b.remaining=12;b:endTurn();local steps=0
  while b.enemyPhase do
   AI.tick(b);steps=steps+1;assert(steps<=80)
   local occupied={}
   for _,list in ipairs({b.units,b.enemies,b.spirits}) do for _,u in ipairs(list) do if u.health>0 then assert(not occupied[u.tile],'overlap');occupied[u.tile]=true end end end
  end
 end
 print('Scripted battle passed: stage '..stage..', enemies '..#b.enemies..', five turns')
end
