# 불가능 길드 · Impossibility Guild

![불가능 길드 게임 타이틀](assets/images/Title_ImpossibilityGuild_Kor.png)

**주사위 행동력을 공유하는 1~3명의 캐릭터로 네 개의 스테이지를 돌파하는 턴제 전술 RPG.**
Lua + LÖVE2D로 제작했으며, 고도·장애물·범위 기술·속성 보석을 조합해 최종 보스를 처치합니다.

## 게임 이미지

현재 프로젝트에 포함된 캐릭터 카드입니다.

<p>
  <img src="assets/images/characters/Vulkan.png" alt="불칸" width="110">
  <img src="assets/images/characters/Fulgrim.png" alt="펄그림" width="110">
  <img src="assets/images/characters/Konrad.png" alt="콘라드" width="110">
  <img src="assets/images/characters/Angron.png" alt="앙그론" width="110">
  <img src="assets/images/characters/Mortarion.png" alt="모리타운" width="110">
  <img src="assets/images/characters/Magnus.png" alt="마그누스" width="110">
  <img src="assets/images/characters/Lorgar.png" alt="로가" width="110">
</p>

<!-- 실제 플레이 캡처를 docs/media/screenshots/gameplay.png로 저장한 뒤 아래 줄의 주석을 해제하세요.
![전투 플레이 화면](docs/media/screenshots/gameplay.png)
-->

## 실행

LÖVE 11.5가 설치된 환경에서 프로젝트 폴더를 실행합니다.
Windows PowerShell에서 `main.lua`가 있는 폴더로 이동한 뒤:

```powershell
& "C:\설치_soft\260817_Code\LOVE\love.exe" .
```

LÖVE가 PATH에 등록되어 있다면 `love .`으로 실행할 수도 있습니다.
실행 파일의 설치 위치가 다르면 해당 경로로 바꿔주세요.

## 기획 요약

- **출전과 성장:** 일곱 캐릭터 중 1~3명을 선택합니다. 기술을 사용해 승급하며, 생존 출전자는 다음 스테이지에도 계속 출전합니다.
- **전략 전투:** 8방향 이동, 고도와 벽·문, 범위 공격, 소환·회복 기술을 활용합니다.
- **아이템:** 개인 가방과 교체 가능한 속성 보석으로 원정을 준비합니다. 보석은 공격 상성의 강점을 곱해 강화합니다.
- **연속 원정:** 체력·사망·승급·아이템은 원정 동안 유지됩니다. 파티가 전멸해도 대기 생존자로 재도전할 수 있습니다.

| 스테이지 | 타일 수 | 적 구성 | 상자 수 |
|---|---:|---|---:|
| 튜토리얼 | 100 | 하급 10 | 필드 10 + 전용 3 |
| 스테이지 1 | 200 | 하급 10 + 중급 5 | 20 |
| 스테이지 2 | 300 | 하급 5 + 중급 10 + 상급 3 | 30 |
| 보스전 | 400 | 하급 20 + 보스 1 | 40 |

일반 스테이지는 적 전멸 또는 적 깃발 도착으로 승리합니다. 보스전은 **보스 처치**로 승리합니다.
게임 종료·원정 포기·전체 명단 사망·최종 클리어 시 원정 데이터는 초기화됩니다. 중간 저장은 없습니다.

## 기본 조작

| 입력 | 기능 |
|---|---|
| 좌클릭 | 유닛·타일 선택, 이동·기술·상자 조작 |
| 오른쪽 주사위 / 턴 종료 | 공유 행동력 결정 / 적 턴 진행 |
| 위쪽 이동 / 기술 / 가방 | 이동 모드 / 기술 선택 / 아이템 관리 |
| W / A / S / D | 위에서 보기 / 왼쪽 45° / 정면 / 오른쪽 45° |
| Q | 조작 안내 |
| 우클릭 / Esc | 선택·진행 중 조작 취소 |

## 문서

- [게임 기획·규칙](docs/design.md): 원정, 캐릭터, 몬스터, 아이템, 승리·패배 규칙.
- [기술 문서](docs/technology.md): 코드 구조, 데이터 흐름, 알고리즘과 검증 방법.

기술적인 세부 사항은 기술 문서에서, 게임 플레이의 세부 규칙은 기획 문서에서 관리합니다.
