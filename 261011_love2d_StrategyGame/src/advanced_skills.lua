local function offsets(rectangles)
 local list={}
 for _,r in ipairs(rectangles) do for q=r[1],r[3] do for y=r[2],r[4] do list[#list+1]={q,y} end end end
 return list
end
local recover=offsets({{-1,-2,1,-2},{-2,-1,2,-1},{-2,0,-1,0},{1,0,2,0},{-2,1,2,1},{-1,2,1,2}})
local tengri={}
for q=-3,3 do for r=-3,3 do
 if (q+r)%2==0 and (q~=0 or r~=0) then tengri[#tengri+1]={q,r} end
end end
local S={
 meditate={name='명상',category='special',element='노말',power=10,accuracy=100,cost=1,effect='meditate',apGain=5,selfDamage=10},
 psychic={name='사이코키네시스',category='special',element='노말',power=80,accuracy=95,cost=2,area='all',
  regions={{-3,-3,-1,-2},{1,-3,3,-2},{-3,2,-1,3},{1,2,3,3}},ignoreTerrain=true,maxHeight=math.huge},
 teleport={name='순간이동',category='special',element='노말',power=5,accuracy=100,cost=1,effect='teleport',radius=2,fixedDamage=5,ignoreTerrain=true,maxHeight=math.huge},
 hyper_voice={name='하이퍼보이스',category='special',element='노말',power=75,accuracy=90,cost=5,area='all',
  regions={{-3,-3,-2,3},{2,-3,3,3}},root=true,rootCount=2,ignoreTerrain=true,maxHeight=math.huge},
 shining={name='빛나리',category='special',element='노말',power=120,accuracy=85,cost=7,area='all',
  regions={{-4,-4,4,-2},{-4,2,4,4}},ignoreTerrain=true,maxHeight=math.huge},
 psyshock={name='사이코쇼크',category='special',element='노말',power=95,accuracy=100,cost=6,area='center',radius=2,ignoreTerrain=true,maxHeight=math.huge},
 summon_elemental={name='정령소환',category='special',element='악',power=10,accuracy=100,cost=1,effect='summon',grade='lower',radius=1,selfDamage=10},
 elemental_bomb={name='정령 폭탄',category='special',element='악',power=85,accuracy=100,cost=5,effect='detonate',grade='lower',maxHeight=3},
 hypnosis={name='최면술',category='special',element='악',power=60,accuracy=75,cost=6,effect='hypnosis',metric='manhattan',minRange=1,maxRange=6,maxHeight=3},
 summon_greater_elemental={name='중급 정령소환',category='special',element='악',power=20,accuracy=100,cost=4,effect='summon',grade='middle',radius=2,selfDamage=20},
 elemental_wrath={name='정령의 분노',category='special',element='악',power=95,accuracy=100,cost=8,effect='detonate',grade='middle',maxHeight=3},
 necromancer={name='귀환',category='special',element='악',power=80,accuracy=50,cost=10,effect='revive',maxHeight=math.huge,ignoreTerrain=false},
 recover={name='HP회복',category='special',element='페어리',power=70,accuracy=100,cost=4,effect='heal',healMode='single',offsets=recover,maxHeight=math.huge,ignoreTerrain=true},
 tengri={name='텡그리',category='special',element='페어리',power=20,accuracy=85,cost=3,effect='reveal',offsets=tengri,maxHeight=math.huge,ignoreTerrain=true},
 dangru={name='당그르의 축복',category='special',element='페어리',power=80,accuracy=80,cost=8,effect='heal',healMode='groups',
  regions={{-3,-3,-1,-2},{1,-3,3,-2},{-3,2,3,3}},maxHeight=math.huge,ignoreTerrain=true},
 focus_blast={name='기합구슬',category='special',element='페어리',power=100,accuracy=75,cost=6,metric='manhattan',minRange=1,maxRange=3,straight=true,maxHeight=math.huge,ignoreTerrain=true},
 isgere={name='이스게레의 노래',category='special',element='페어리',power=120,accuracy=100,cost=9,effect='heal',healMode='all',radius=4,maxHeight=math.huge,ignoreTerrain=true},
 dice_trick={name='주사위 장난',category='special',element='페어리',power=500,accuracy=100,cost=12,effect='heal',healMode='map',maxHeight=math.huge,ignoreTerrain=true},
 shield_bash={name='방패 치기',category='physical',element='격투',power=100,accuracy=90,cost=3,effect='shield',metric='manhattan',minRange=1,maxRange=2,straight=true,maxHeight=0},
 sky_uppercut={name='스카이업퍼컷',category='special',element='드래곤',power=100,accuracy=90,cost=4,stun=1,metric='manhattan',minRange=1,maxRange=1,maxHeight=0},
 sky_walk={name='하늘 걷기',category='special',element='고스트',power=74,accuracy=70,cost=5,effect='sky',radius=4,maxHeight=3,ignoreWalls=true},
 slash={name='참격',category='physical',element='노말',power=80,accuracy=95,cost=8,maxHeight=0,
  offsets={{-1,-2},{1,-2},{-2,-1},{0,-1},{2,-1},{-1,0},{1,0},{-2,1},{0,1},{2,1},{-1,2},{1,2}}},
 howl={name='하울링',category='special',element='드래곤',power=120,accuracy=85,cost=7,effect='howl',maxHeight=math.huge,buff=100},
 berserker={name='광전사',category='physical',element='격투',power=600,accuracy=80,cost=9,effect='berserk',metric='manhattan',minRange=1,maxRange=10,maxHeight=math.huge,ignoreTerrain=true}
}
local Rules=require('src.rules')
S.hypnosis.maxHeight=Rules.summonerMaxAttackHeight
S.hypnosis.metric=Rules.hypnosisDistance
return S
