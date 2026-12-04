local G=require('src.grid')
local B=require('src.skirmish')
local P=require('src.progression')
local Roster=require('src.characters')
local Monsters=require('src.monsters')
local Campaign={}
Campaign.__index=Campaign
-- Only sizes are final. Layout, monster counts, chest contents are playable placeholders.
Campaign.stages={{name='튜토리얼',width=10,height=10,monsters={1,4}},
 {name='스테이지 1',width=20,height=10,monsters={3,9,11,5}},
 {name='스테이지 2',width=20,height=15,monsters={10,13,17,22,16}},
 {name='보스전',width=20,height=20,monsters={25}}}
function Campaign.new()
 P.reset()
 return setmetatable({stage=1,members={},entered={},active=true,attempt=0,locked={}},Campaign)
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
function Campaign.map(index)
 local s=Campaign.stages[index];local m=G.rectangle(s.width,s.height)
 m.edges={};m.buildings={};m.pulleys={};m.campaign=true
 for i,t in ipairs(m.tiles) do t.height=0;t.id=i end
 -- Deliberately sparse test layout; no unconfirmed probability distribution.
 G.get(m,s.width-1,s.height-1).flag=2
 for _,a in ipairs({{4,2,'tree',15},{4,3,'rock',30},{3,2,'grass'}}) do
  local t=G.get(m,a[1],a[2]);t.object=a[3];t.objectHP=a[4]
 end
 local high=G.get(m,2,1);high.height=2
 local low=G.get(m,1,1);m.pulleys[low]=high;m.pulleys[high]=low
 local function edge(x,y,kind)
  local t=G.get(m,x,y);local n=G.get(m,x+1,y);local v=G.vertices(t,1)
  local hp=kind=='door' and 10 or 20
  m.edges[#m.edges+1]={tile=t,neighbor=n,kind=kind,hp=hp,maxhp=hp,open=false,
   ax=v[1],ay=v[2],bx=v[3],by=v[4],height=1.45}
 end
 edge(5,4,'wall');edge(5,5,'door')
 return m
end
function Campaign:deploy(party)
 local ok,why=self:validate(party);if not ok then return nil,why end
 local spec=Campaign.stages[self.stage];local map=Campaign.map(self.stage)
 local bags={};for _,c in ipairs(party) do bags[c.name]=self.members[c.name] and self.members[c.name].bag or {} end
 local b=B.new(map,party,bags);b.campaign=self;b.units={}
 for i,c in ipairs(party) do
  local u=self.members[c.name] or require('src.units').new(c,G.get(map,1,2+i),bags[c.name])
  u.stats=P.stats(c);u.maxHealth=u.stats[1];u.tile=G.get(map,1,2+i)
  u.attackers={};u.rageStacks=0;u.moveLocks=nil;u.actionLocks=nil;u.auras=nil
  u.howlUsed=nil;u.attackBonus=0;u.specialBonus=0
  self.members[c.name]=u;self.entered[c.name]=true;b.units[#b.units+1]=u
 end
 -- Prior expedition casualties remain selectable resurrection targets, not deployed living units.
 for _,c in ipairs(Roster) do
  local u=self.members[c.name]
  if u and u.health<=0 then u.tile=G.get(map,0,0);b.units[#b.units+1]=u end
 end
 b.active=b.units[1];b.enemies={};b.chests={}
 for i,id in ipairs(spec.monsters) do
  local t=G.get(map,spec.width-3-(i-1)%2,math.min(spec.height-2,3+i))
  b.enemies[#b.enemies+1]=Monsters.new(id,t,i)
 end
 for i=1,18 do
  local x=2+(i-1)%math.min(9,spec.width-3);local y=6+math.floor((i-1)/math.min(9,spec.width-3))
  local t=G.get(map,x,y)
  if t and not t.object then b.chests[t]={item=i,open=false} end
 end
 self.attempt=self.attempt+1;self.battle=b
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
 self.active=false;self.members={};self.entered={};self.locked={};self.battle=nil;P.reset()
end
function Campaign:complete(b)
 self.locked={}
 if b.won and self.stage==4 then
  local records=self:record();self:reset();return 'clear',records
 end
 for _,u in ipairs(b.units) do
  u.auras=nil;u.attackBonus=0;u.specialBonus=0;u.moveLocks=nil;u.actionLocks=nil;u.howlUsed=nil;u.attackers={};u.rageStacks=0
  if u.health>0 and b.won then self.locked[u.character.name]=true end
 end
 b.spirits={}
 local available=false
 for _,c in ipairs(Roster) do if self:eligible(c) then available=true end end
 if not available then self:reset();return 'gameover' end
 if b.won then self.stage=self.stage+1;self.attempt=0;return 'next' end
 -- World is discarded on redeployment; casualties/items/progress remain in member records.
 return 'retry'
end
return Campaign
