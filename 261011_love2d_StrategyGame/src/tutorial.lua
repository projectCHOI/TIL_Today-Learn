local T={}
function T.mark(b,key) if b.campaign and b.campaign.stage==1 then b.tutorialProgress=b.tutorialProgress or {};b.tutorialProgress[key]=true end end
function T.message(b)
 local p=b.tutorialProgress or {}
 if not p.rolled then return '① 왼쪽 캐릭터 선택 → 오른쪽 주사위를 굴려 공유 행동력을 얻으세요.' end
 if not p.moved then return '② 위쪽 이동 버튼 → 빈칸에 커서를 두어 경로 확인 → 클릭해 이동하세요.' end
 if not p.opened then return '③ 깃발 앞 전용 상자에 인접 → 상자 선택 → 상자 열기. 내용물을 확인하세요.' end
 if not p.taken then return '④ 상자 창의 가져가기를 누르면 선택 캐릭터의 개인 가방에 들어갑니다.' end
 if not p.gem then return '⑤ 보석 상자를 획득하고 가방에서 장착하세요. 장착·교체·해제는 행동력 1입니다.' end
 if not p.attacked then return '⑥ 기술 선택 → 빨간 공격 범위의 적 클릭. 범위·자기 기술은 위쪽 기술 사용 버튼을 누르세요.' end
 return '안내 완료 · 턴 종료 시 적이 행동합니다. 적 전멸 또는 적 깃발 도착으로 다음 스테이지에 진입하세요.'
end
return T
