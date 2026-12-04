-- User-supplied stats: HP, Attack, Defense, Special Attack, Special Defense, Speed.
local M={}
local rows={
 {'노말',30,56,35,25,35,72,'물기'},{'노말',42,40,55,40,45,48,'구르기'},
 {'격투',70,80,50,35,35,35,'정권 찌르기'},{'격투',35,35,35,35,35,35,'발차기'},
 {'독',40,35,30,20,20,50,'독침'},{'독',50,75,35,70,30,40,'나뭇잎 치기'},
 {'벌레',45,30,35,20,20,45,'몸통 박치기'},{'벌레',40,60,40,40,40,30,'거미줄 뿜기'},
 {'불꽃',38,41,40,50,65,65,'불장난'},{'불꽃',50,85,55,65,65,90,'불꽃놀이'},
 {'물',65,65,65,50,50,90,'물장구'},{'물',40,40,35,50,100,70,'거품물기'},
 {'전기',40,30,50,55,55,100,'전기주머니'},{'전기',65,65,60,110,95,130,'전기쇼크'},
 {'얼음',90,70,80,70,95,70,'얼음꽁꽁'},{'얼음',65,50,35,115,95,95,'냉동펀치'},
 {'격투',90,130,80,65,85,55,'돌려차기'},{'불꽃',78,84,78,109,85,100,'화염방사'},
 {'물',79,83,100,85,105,78,'물대포'},{'전기',60,90,55,90,80,110,'번개'},
 {'얼음',130,85,80,85,95,60,'냉동빔'},{'고스트',150,80,44,90,54,80,'영혼의 소리'},
 {'드래곤',91,134,95,100,100,80,'용의 숨결'},{'악',75,90,50,110,80,95,'악의 파동'},
 {'에스퍼',106,110,90,154,90,130,'조여오는 힘'}
}
local labels={'하급','중급','상급','보스'}
for i,row in ipairs(rows) do
 local grade=math.ceil(i/8);local stats={};for j=2,7 do stats[#stats+1]=row[j] end
 local offsets={};local radius=grade-1
 if grade==1 then offsets={{1,0},{-1,0},{0,1},{0,-1}}
 else for x=-radius,radius do for y=-radius,radius do if x~=0 or y~=0 then offsets[#offsets+1]={x,y} end end end end
 local skill={name=row[8],category='physical',element=row[1],power=({30,60,80,100})[grade],
  accuracy=({90,80,70,65})[grade],cost=grade==4 and 2 or 1,offsets=offsets,
  maxHeight=grade==4 and math.huge or 0,ignoreTerrain=grade==4}
 local p={id=i,name=grade==4 and 'boss_몬스터' or labels[grade]..' 몬스터_'..string.char(97+(i-1)%8),
  element=row[1],stats=stats,grade=grade,ap=({3,6,9,18})[grade],attackLimit=grade==4 and 3 or grade==3 and 2 or math.huge,skill=skill}
 if grade==4 then
  local s={};for k,v in pairs(skill) do s[k]=v end;s.name='알수없는 힘';s.category='special';s.cost=4;p.special=s
 end
 M[i]=p
end
function M.new(index,tile,id)
 local p=assert(M[index]);local stats={};for i,v in ipairs(p.stats) do stats[i]=v end
 return {profile=p,name=p.name,element=p.element,stats=stats,health=stats[1],maxHealth=stats[1],tile=tile,
  faction='enemy',attackers={},spawnId=id or index,bossCycle=1,ap=0,attacks=0}
end
return M
