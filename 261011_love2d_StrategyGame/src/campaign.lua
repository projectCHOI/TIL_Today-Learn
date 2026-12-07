local G=require('src.grid')
local B=require('src.skirmish')
local P=require('src.progression')
local Roster=require('src.characters')
local Monsters=require('src.monsters')
local Layout=require('src.stage_layouts')
local Loot=require('src.loot')
local Campaign={}
Campaign.__index=Campaign
Campaign.stages={
 {name='튜토리얼',width=10,height=10,counts={10,0,0},boxes=10,role='이동·주사위·공격·상자·보석 사용 학습'},
 {name='스테이지 1',width=20,height=10,counts={10,5,0},boxes=20,role='고도·벽·문을 활용하는 전투'},
 {name='스테이지 2',width=20,height=15,counts={5,10,3},boxes=30,role='상급 몬스터 전투·보스전 준비'},
 {name='보스전',width=20,height=20,counts={20,0,0},boxes=40,boss=true,role='보스를 처치하면 원정 클리어'}
}
function Campaign.new(random)
 P.reset()
 return setmetatable({stage=1,members={},entered={},active=true,attempt=0,locked={},random=random or math.random,
  chestStates={},pendingMode='new'},Campaign)
end
function Campaign:eligible(character)
 local u=self.members[character.name]
 return not u or u.health>0
end
function Campaign:validate(party)
 if #party<1 or #party>3 then return false,'생존자 1~3명을 선택하세요.' end
 local selected={}
 for _,c in ipairs(party) do if selected[c.name] or not self:eligible(c) then return false,'사망한 캐릭터는 출전할 수 없습니다.' end;selected[c.name]=true end
 for name in pairs(self.locked) do if not selected[name] then return false,'생존 출전자는 교체할 수 없습니다.' end end
 return true
end
function Campaign.map(index) return Layout.make(Campaign.stages[index],index) end
local function clearTransient(u)
 u.attackers={};u.rageStacks=0;u.moveLocks=nil;u.actionLocks=nil;u.auras=nil
 u.howlUsed=nil;u.attackBonus=0;u.specialBonus=0
end
function Campaign:openChest(chest,tile)
 local state=self.chestStates[chest.id]
 if state then state.open=true;state.item=chest.item;state.q=tile.q;state.r=tile.r end
end
function Campaign:takeChest(chest,tile)
 self:openChest(chest,tile)
 local state=self.chestStates[chest.id];if state then state.taken=true end
end
function Campaign:makeChests(b,mode)
 if mode~='retry' then self.chestStates={} end
 local spec=Campaign.stages[self.stage];local map=b.map;local occupied={};local states=self.chestStates
 for _,u in ipairs(b.units) do if u.health>0 then occupied[u.tile]=true end end
 local fixed=self.stage==1 and 3 or 0
 -- Keep opened/unclaimed chest positions before allocating any other objects.
 for _,state in pairs(states) do
  if state.open and not state.taken then
   local tile=assert(G.get(map,state.q,state.r));b.chests[tile]={id=state.id,item=state.item,open=true,tutorial=state.tutorial}
   occupied[tile]=true
  end
 end
 local candidates=Layout.fieldCells(map,occupied,self.random)
 for i=1,fixed+spec.boxes do
  local tutorial=i<=fixed and ({'heal','gem','revive'})[i] or nil
  local id=tutorial and ('tutorial_'..tutorial) or ('field_'..(i-fixed))
  local state=states[id]
  if not state or (not state.open and not state.taken) then
   local tile
   if tutorial then tile=map.tutorialChests[i];occupied[tile]=true
   else tile=Layout.placeChest(map,candidates,occupied,b.chests) end
   local item=tutorial and Loot.tutorial(tutorial,self.random) or Loot.field(self.random)
   state={id=id,q=tile.q,r=tile.r,item=item,open=false,taken=false,tutorial=tutorial};states[id]=state
   b.chests[tile]={id=id,item=item,open=false,tutorial=tutorial}
  end
 end
 return occupied
end
function Campaign:makeEnemies(b,occupied)
 local spec=Campaign.stages[self.stage];local cells=Layout.fieldCells(b.map,occupied,self.random)
 local far={};for _,t in ipairs(cells) do if t.q>=math.floor(spec.width*.55) then far[#far+1]=t end end
 local ids={}
 for grade,count in ipairs(spec.counts) do for _=1,count do ids[#ids+1]=(grade-1)*8+self.random(1,8) end end
 if spec.boss then ids[#ids+1]=25 end
 for i,id in ipairs(ids) do
  local tile=table.remove(far)
  if not tile then
   for j=#cells,1,-1 do if not occupied[cells[j]] then tile=cells[j];table.remove(cells,j);break end end
  end
  assert(tile,'적 배치 공간이 부족합니다.');occupied[tile]=true
  b.enemies[#b.enemies+1]=Monsters.new(id,tile,i)
 end
end
function Campaign:deploy(party)
 local ok,why=self:validate(party);if not ok then return nil,why end
 local map=Campaign.map(self.stage);local mode=self.pendingMode or 'new'
 local bags={};for _,c in ipairs(party) do bags[c.name]=self.members[c.name] and self.members[c.name].bag or {} end
 local b=B.new(map,party,bags);b.campaign=self;b.units={}
 for i,c in ipairs(party) do
  local u=self.members[c.name] or require('src.units').new(c,map.spawns[i],bags[c.name])
  u.stats=P.stats(c);u.maxHealth=u.stats[1];u.tile=map.spawns[i];clearTransient(u)
  self.members[c.name]=u;self.entered[c.name]=true;b.units[#b.units+1]=u
 end
 for _,c in ipairs(Roster) do
  local u=self.members[c.name]
  if u and u.health<=0 then u.tile=G.get(map,0,0);clearTransient(u);b.units[#b.units+1]=u end
 end
 b.active=b.units[1];b.enemies={};b.chests={}
 local occupied=self:makeChests(b,mode);self:makeEnemies(b,occupied)
 self.attempt=self.attempt+1;self.battle=b;self.pendingMode=nil
 return b
end
function Campaign:record()
 local records={}
 for _,c in ipairs(Roster) do
  local u=self.members[c.name];local bag={}
  if u then for k,v in pairs(u.bag) do if type(k)=='number' then bag[k]=v end end end
  records[#records+1]={name=c.korean,id=c.name,entered=not not self.entered[c.name],dead=u and u.health<=0 or false,
   rank=P.label(c),bag=bag,gem=u and u.equippedGem}
 end
 return records
end
function Campaign:reset()
 self.active=false;self.members={};self.entered={};self.locked={};self.battle=nil;self.chestStates={};P.reset()
end
function Campaign:prepare(b,mode)
 self.locked={}
 for _,u in ipairs(b.units) do
  clearTransient(u)
  if u.health>0 then self.locked[u.character.name]=true end
 end
 b.spirits={};self.pendingMode=mode
end
function Campaign:restart(b)
 self:prepare(b,'restart')
 return true
end
function Campaign:complete(b)
 if b.won and self.stage==4 then local records=self:record();self:reset();return 'clear',records end
 local available=false
 for _,c in ipairs(Roster) do if self:eligible(c) then available=true end end
 if not available then self:reset();return 'gameover' end
 self:prepare(b,b.won and 'new' or 'retry')
 if b.won then self.stage=self.stage+1;self.attempt=0;self.chestStates={};return 'next' end
 return 'retry'
end
return Campaign
