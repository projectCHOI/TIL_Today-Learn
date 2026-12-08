# 불가능 길드 — 기술 문서
## 1. 실행 환경과 진입점

| 항목 | 구성 |
|---|---|
| 엔진 | LÖVE 11.5 |
| 구현 언어 | Lua, LÖVE의 LuaJIT 환경에서 실행 |
| 시작 파일 | `main.lua` |
| 실제 콜백 정의 | `ImpossibilityGuildMain.lua` |
| 창 설정 | `conf.lua`, 기본 1200×850, 크기 조절 가능 |
| 한글 폰트 | `assets/fonts/SLEIGothicOTF.otf` |
| 저장 방식 | 메모리 기반 원정 상태, 디스크 저장 없음 |
| 검증 환경 | 독립 Lua 5.4와 LÖVE API 대역 |

`main.lua`는 다음 모듈을 로드합니다. LÖVE가 찾는 진입점이므로 삭제하거나 임의로 이름을 바꾸지 않습니다.

```lua
require("ImpossibilityGuildMain")
```

LÖVE 콜백은 `love.load`, `love.draw`, `love.update`, `love.mousepressed`, `love.keypressed`, `love.resize`, `love.wheelmoved`, `love.quit`에서 처리합니다.
`run.ps1`은 지정한 LÖVE 실행 파일 또는 PATH의 `love`를 찾아 프로젝트 폴더를 인자로 넘기는 실행 보조 스크립트입니다.

## 2. 폴더와 모듈 책임

| 경로 | 책임 |
|---|---|
| `ImpossibilityGuildMain.lua` | 입력, 화면 구성, 전투 버튼, 모달, 이미지 로딩, 시점과 원정 화면 연결 |
| `src/game_flow.lua` | 타이틀·편성·상세·재시작 확인·포기·결과 화면과 기록 표시 |
| `src/campaign.lua` | 원정 전체 상태, 배치, 재출전/재시작, 클리어 기록·초기화 |
| `src/stage_layouts.lua` | 고정 기본 지형, 무작위 배치 후보, 상자 접근성 검사 |
| `src/skirmish.lua` | 현재 전투 제어, 공유 행동력, 이동·기술·가방·문·승패 API |
| `src/characters.lua`, `src/character_data/*.lua` | 일곱 캐릭터의 능력치·승급·기술 목록 |
| `src/skills.lua`, `src/advanced_skills.lua` | 기술 위력·명중률·비용·범위·효과 데이터 |
| `src/monsters.lua` | 일반 24종·보스 1종의 프로필과 전투 유닛 생성 |
| `src/units.lua` | 아군 생성, 점유 조회, 선택 유닛으로 전달할 필드 정의 |
| `src/progression.lua` | 캐릭터별 등급·기술 누적·승급 후 능력치 갱신 |
| `src/combat.lua`, `src/damage.lua` | 공격 대상·경로 검증, 명중·피해·사망 처리 / 순수 피해 계산 |
| `src/type_chart.lua`, `src/type_colors.lua` | 상성표 / UI 속성 색상 |
| `src/area.lua`, `src/charge.lua` | 구역 공격·밀치기 / 이동 후 공격 |
| `src/special.lua`, `src/summoning.lua` | 회복·명상·순간이동·귀환·하울링 등 / 정령·폭발·최면 이동 |
| `src/items.lua`, `src/loot.lua`, `src/life.lua` | 아이템 정의 / 추첨 / 사망 시 부활석 |
| `src/grid.lua`, `src/movement.lua`, `src/navigation.lua` | 타일과 좌표 / 한 번의 이동 검증 / BFS 경로 탐색 |
| `src/world.lua`, `src/board.lua` | 벽·문·자연물 및 구 테스트 맵 / 빈칸·주변 배치·기술 경로 보조 |
| `src/enemy_ai.lua` | 적 의도, 개별 행동력, 충돌 우선권, 공격 순환 |
| `src/camera.lua`, `src/pixel_view.lua` | 화면 투영·전체 맵 맞춤 / 도트 장면 출력 |
| `src/tutorial.lua` | 기본 행동 완료 표시와 안내 문구 |
| `src/rules.lua` | 아직 별도 데이터화되지 않은 구현 기본값 |
| `src/outpost.lua` | 이전 초소 테스트 맵의 호환 데이터. 현재도 참조하므로 유지 |
| `assets/` | 게임 이미지·폰트 및 향후 리소스 |
| `tests/` | 규칙 검사와 헤드리스 UI 검사. 실행 배포에서는 선택, 개발 중에는 보존 권장 |

화면·원정·전투·개별 규칙의 책임을 분리합니다. UI에서 직접 몬스터 능력치나 상자 확률을 계산하지 않습니다.

## 3. 주요 데이터 구조

### 원정과 전투

| 객체 | 주요 필드 | 수명 |
|---|---|---|
| `Campaign` | `stage`, `members`, `entered`, `locked`, `chestStates`, `pendingMode`, `battle` | 원정 전체 |
| `Battle` | `map`, `units`, `active`, `enemies`, `spirits`, `chests`, `remaining`, `rolled`, `dice`, `enemyPhase`, `won`, `lost` | 현재 전투 |
| 아군 유닛 | `character`, `stats`, `health`, `maxHealth`, `tile`, `bag`, `equippedGem`, `extraElement`, 임시 상태 | 원정 중 유지 |
| 몬스터 유닛 | `profile`, `stats`, `health`, `tile`, `spawnId`, `ap`, `attacks`, `bossCycle` | 배치마다 새로 생성 |

`Campaign.members[character.name]`은 실제 유닛 객체를 유지합니다. 다음 배치에서 같은 유닛의 타일·임시 상태만 바꾸므로 체력·가방은 유지됩니다.
`Progression`은 캐릭터 이름별 세션 테이블로 등급과 누적 횟수를 별도 관리합니다.

`Battle.__index`와 `Battle.__newindex`는 `Units.fields`에 등록된 접근을 `active` 유닛에 전달합니다.
따라서 `battle.health`, `battle.stats`, `battle.bag`는 선택 중인 캐릭터의 값입니다. 새로운 유닛 필드를 같은 방식으로 접근하려면 `Units.fields`도 갱신해야 합니다.
공격자 정체성을 보존해야 하는 전투 실행에는 선택 컨트롤러가 아닌 실제 `battle.active`를 전달합니다.

### 능력치·기술

능력치 배열은 아래 순서로 고정합니다.

```lua
stats = { HP, Attack, Defense, SpecialAttack, SpecialDefense, Speed }
```

`attackBonus`, `specialBonus`는 기본 능력치와 분리합니다. 하울링을 적용할 때 공유 프로필 배열을 직접 수정하지 않습니다.

```lua
-- 실제 기술 구조의 핵심 필드만 발췌한 예시
{
  name = "창 찌르기",
  category = "physical",
  element = "노말",
  power = 40,
  accuracy = 100,
  cost = 1,
  offsets = { {1, 0}, {-1, 0}, {0, 1}, {0, -1},
              {2, 0}, {-2, 0}, {0, 2}, {0, -2} },
  maxHeight = 3
}
```

`offsets`는 시전자 기준 상대 좌표, `regions`는 직사각형 구역, `area`는 중심/구역/전체 처리 모드, `effect`는 특수 기술 분기입니다.
표기 위력과 실제 처리는 다를 수 있습니다. 명상·소환의 고정 자해, 목숨걸기 즉사 등은 `Damage.calculate`를 그대로 쓰지 않습니다.

## 4. 화면과 원정 전환

타이틀 → 대기실 → 캐릭터 선택 → 전투 → 결과 순으로 진행합니다.
다음 스테이지·재출전은 대기실에서 생존자 잠금과 사망 빈자리를 확인한 뒤 배치합니다.
별도 재시작과 원정 포기는 서로 다른 확인 화면을 사용합니다.

```mermaid
sequenceDiagram
    participant UI as 화면
    participant C as Campaign
    participant B as Battle
    participant AI as EnemyAI
    UI->>C: deploy(party)
    C->>B: 새 전투 생성·원정 유닛 연결
    UI->>B: 이동·기술·아이템 실행
    UI->>B: endTurn()
    B->>AI: begin(battle)
    loop 적 행동 단위
        UI->>AI: tick(battle)
        AI->>B: 위치·피해·승패 갱신
    end
    UI->>C: complete(battle)
    C-->>UI: next / retry / gameover / clear
```

`Campaign.prepare`는 임시 효과를 지우고 생존 출전자를 잠급니다. `Campaign.complete`는 결과와 다음 단계 모드를 결정합니다.
클리어에서는 `Campaign.record`로 가방과 최종 등급을 복사한 뒤 `reset`합니다. 결과 화면이 원정 초기화 후의 빈 데이터를 읽지 않도록 합니다.
`love.quit`도 활성 원정을 초기화하며 별도 저장 파일을 만들지 않습니다.

## 5. 상자 상태와 재시작 모드

`Battle.chests[tile]`은 현재 맵의 상자를, `Campaign.chestStates[id]`는 재출전 동안 유지할 기록을 보유합니다.
타일 객체는 새 맵마다 달라지므로 원정 기록에는 타일 참조 대신 `q`, `r`을 저장합니다.

```lua
-- 상태 구조 예시
{
  id = "field_1", q = 5, r = 6,
  item = 1, open = false, taken = false,
  tutorial = nil
}
```

| 모드 | 용도 | 상자 기록 |
|---|---|---|
| `new` | 첫 배치·다음 스테이지 | 새 기록 |
| `retry` | 전멸 후 생존자 재출전 | 획득 기록 제외·열린 상자 복원·미개봉 재추첨 |
| `restart` | 별도 스테이지 재시작 | 기록을 비우고 전부 새로 생성 |

`Battle.inspect`가 처음 열 때 `Campaign.openChest`, `Battle.takeItem`이 획득할 때 `Campaign.takeChest`를 호출합니다.
내용물은 배치 시 정하지만 UI는 열기 전 공개하지 않습니다. 열 때마다 다시 추첨하지 않습니다.
튜토리얼 전용 상자는 `tutorial_heal`, `tutorial_gem`, `tutorial_revive`로 식별하고 지정 위치를 유지합니다.

### 정확한 확률

`Loot.field(random)`은 1~6000 정수를 한 번 뽑아 누적 가중치로 아이템을 고릅니다.

```lua
{990, 660, 660, 660, 330,
 200, 200, 200, 200, 200, 200,
 200, 200, 200, 200, 200, 200,
 300}
```

앞의 5개는 회복, 다음 12개는 보석, 마지막은 부활석입니다. 이 방식은 보석의 1/30 확률을 반올림하지 않습니다.
튜토리얼 회복은 `random(1,5)`, 보석은 `random(6,17)`, 부활석은 아이템 18로 처리합니다.
아이템 번호는 가방 수량과 추첨 결과에 쓰이므로 배열 순서를 변경할 때 함께 수정해야 합니다.

## 6. 맵 생성과 이동 경로

`Grid.rectangle(width,height)`가 타일 배열과 좌표 조회 테이블을 생성합니다. `q`, `r`은 사각 격자의 정수 좌표이며, `height`는 별도 고도입니다.
`Layout.make`는 기본 지형과 보호 위치를 만들고 `fieldCells`에서 무작위 배치 후보를 선정합니다.
`Layout.shuffle`은 주입받은 난수를 사용하는 Fisher–Yates 섞기입니다.

상자 배치는 후보를 임시로 막은 뒤 BFS를 수행해 새 상자와 기존 상자에 인접 접근할 수 있는지 확인합니다.
일반 스테이지는 깃발 접근성도 확인합니다. 그 후 상자·유닛과 겹치지 않는 칸에 적을 배치하며 먼 구역을 우선 사용합니다.

`Movement.step`은 한 칸의 유효성, `Navigation.routes`는 BFS 최단 경로를 담당합니다.
모든 기본 이동 비용이 같아 BFS를 사용하며, 8방향과 연결 도르래를 이웃 후보로 취급합니다.
대각선은 양옆 칸의 점유·단차·벽·문을 함께 검사합니다.

`Battle.canMove`는 경로 길이를 비용으로 반환하고 `Battle.act`는 행동력이 부족하면 위치를 전혀 바꾸지 않습니다.
경로 중 깃발에 도착하면 그 위치에서 승리를 처리합니다.
화면 이동 범위는 갱신당 한 번 구한 `movementPaths`를 재사용하여 타일마다 BFS를 반복하지 않습니다.
`Grid.distance`의 상하좌우 거리와 기본 8방향 최단 이동 거리는 서로 다른 개념이므로 혼용하지 않습니다.

## 7. 전투 계산과 효과 분리

`Combat.canTarget`은 범위·고도·벽을, `Combat.input`은 피해 계산 입력값을 구성합니다.
`Damage.calculate`는 명시적인 입력과 선택적인 난수를 받아 계산 결과를 반환합니다. `Damage.range`는 난수 소비 없이 UI 예상 피해 범위를 제공합니다.
`Combat.execute`가 명중, 공격자 기록, 피해, 상태 효과, 부활석을 연결합니다.

- 물리 배열 인덱스는 공격 2 / 방어 3, 특수는 특공 4 / 특방 5입니다.
- `ignoreTerrain`은 고저차 배율을 1로 처리합니다. 공격 가능 고도는 기술의 `maxHeight`에서 별도 검사합니다.
- `extraElement`는 이름과 달리 **장착 보석의 공격 강화 속성**입니다. 방어 상성에는 넣지 않습니다.
- 실제 복합 방어 속성은 `secondaryElement`로 구분합니다.
- 회복은 `effect='heal'`일 때 보석을 제외한 입력을 사용합니다.
- 보석 장착은 기술/보석 속성을 각각 비교하여 `max(1, 배율)`을 곱합니다. 같은 공격 속성도 두 번 계산합니다.
- 에스퍼의 일반 공격 상성은 대상 수의 속성과 관계없이 1.5를 한 번 반환합니다.
- 고정 피해·즉사·시설물 피해는 별도 분기입니다. 일반 장애물은 `stats[2]`, 정령의 시설물 폭발은 30입니다.

`Combat.pathClear`는 선분이 통과하는 타일 경계를 따라 벽·닫힌 문을 확인합니다.
대각선 모서리에서는 네 경계가 모두 열려 있어야 합니다. 나무·바위는 기본 이동 장애물이며 공격 경로 차단물로는 처리하지 않습니다.

`Life.tryRevive`는 체력 0 이하에서 자신의 가방에 있는 부활석 1개를 소모하고 현재 최대 체력으로 되돌립니다.
이 처리를 마친 뒤 승패를 확인하므로, 사망을 먼저 원정 실패로 확정하지 않습니다.

## 8. 적의 동시 행동

`Battle.endTurn`은 정령 이동과 최면 이동을 먼저 처리하고 `AI.begin`으로 개체별 AP와 공격 횟수를 갱신합니다.
화면의 `love.update`는 적 단계 동안 약 0.12초 간격으로 `AI.tick`을 호출합니다. 적 단계에는 플레이어 입력을 잠급니다.

한 tick은 다음과 같습니다.

1. 각 적이 현재 점유 상태에서 이동·공격·파괴 의도를 수립합니다.
2. 이동 의도를 스피드·속성·체력·생성 순으로 정렬합니다.
3. 목적지와 통과칸을 예약하여 겹치는 이동을 막습니다. 점유된 타일을 서로 교환하며 통과하지 않습니다.
4. 공격은 생성 순으로 피해·사망·부활석까지 완료합니다.
5. 승패와 남은 행동을 확인하고 다음 tick 또는 새 플레이어 턴으로 넘어갑니다.

화면상 같은 행동 단위로 처리하지만 논리 판정은 재현 가능한 순서를 사용합니다. 복잡한 보간 애니메이션은 없습니다.
방어용 종료 상한은 적 단계 80 tick입니다. 규칙상 정상 개체 AP는 그 전에 소진되도록 구성합니다.

`AI.skill`은 `bossCycle`에 따라 물리/물리/특수를 선택합니다. 순환 값은 턴 갱신 때 초기화하지 않습니다.
보스의 구역 명중은 한 번 뽑고 각 대상에 같은 명중 결과를 전달하되 피해 난수는 대상별로 계산합니다.
목표 거리는 목표의 점유 칸까지가 아니라 **공격 가능한 위치까지의 합법적 접근 경로 길이**로 비교합니다.

## 9. 화면·이미지·기록

`Camera.project`는 타일을 위 보기 또는 45도 사선 화면 좌표로 변환합니다. `Camera.fit`은 현재 맵 크기에 맞춰 전체를 배치합니다.
`PixelView`는 도트 장면을, 일반 UI는 읽기 쉬운 폰트로 그립니다.
이동 주황·공격 빨강·도르래 민트와 파란 기술 범위를 구분합니다.

이미지 경로는 `assets/images/` 및 `assets/images/characters/` 기준입니다. 파일 존재를 확인하고 없는 개별 이미지에는 대체 도형을 사용합니다.
한글 폰트는 실행 필수 리소스입니다. README의 타이틀·카드 이미지는 이 경로를 그대로 참조하며 실제 플레이 캡처로 표기하지 않습니다.
클리어 기록은 원정 초기화 전에 복사하고, 결과 화면에서 마우스 휠로 스크롤합니다.

## 10. 검증

프로젝트 루트에서 독립 Lua 실행기로 실행합니다. LÖVE 게임 실행 명령과 다릅니다.

```sh
lua tests/run.lua
```

| 검사 | 확인 내용 |
|---|---|
| `vulkan`, `fulgrim`, `konrad`, `advanced` | 캐릭터 피해·범위·승급·이동형 기술 |
| `revival`, `items` | 부활석·보석 장착·상성·소모·상태 유지 |
| `expedition` | 원정 상태·적 AP·충돌·고도·보스 공격 |
| `final_rules` | 6000개 추첨 구간, 전용 상자, 24개 난수×4스테이지의 배치/접근성, A/B 재시작 |
| `playthrough` | 각 스테이지 5턴 자동 진행·중복 점유 확인 |
| `ui_*` | 실제 콜백 연결·입력·모달·재시작·클리어 화면, LÖVE API 대역 사용 |

최종 코드 작성 시 독립 Lua 5.4 검사와 헤드리스 UI 검사를 통과했습니다. 실제 LÖVE 창/그래픽 검증과 같은 의미는 아닙니다.
이번 문서 수정은 링크·이미지 경로·파일 대응만 확인하며 게임 코드는 변경하지 않습니다.
`tests/`를 지운 실행용 폴더에서는 검사 파일을 복원해야 위 명령을 사용할 수 있습니다.

## 11. 변경 지점과 유지보수

| 바꿀 내용 | 우선 수정할 파일 |
|---|---|
| 스테이지 크기·등급별 적 수·상자 수 | `src/campaign.lua`의 `Campaign.stages` |
| 고정 지형·시작점·안전구역·도르래 | `src/stage_layouts.lua` |
| 상자 확률 | `src/loot.lua` |
| 아이템 효과·이미지 이름 | `src/items.lua`, 사용 처리는 `src/skirmish.lua`·`src/life.lua` |
| 캐릭터 능력치·승급 | `src/characters.lua`, `src/character_data/`, `src/progression.lua` |
| 기술 비용·범위·효과 | `src/skills.lua`, `src/advanced_skills.lua`, 해당 효과 모듈 |
| 몬스터 능력치·기술 | `src/monsters.lua` |
| 적 목표·충돌·행동 순환 | `src/enemy_ai.lua` |
| 상성·피해 배율 | `src/type_chart.lua`, `src/damage.lua` |
| 화면·문구·입력 | `ImpossibilityGuildMain.lua`, `src/game_flow.lua`, `src/tutorial.lua` |

규칙 변경 시 기획 문서 → 데이터/구현 → 관련 검사 → 실행 확인 순으로 반영합니다.
확률은 모든 가중치의 합과 실제 도달 구간을 확인하고, 재시작은 캐릭터 상태와 월드 상태의 초기화 범위를 구분합니다.
이번 정리에서는 기존 버전 문서를 삭제하지 않습니다. 이후 별도 보관하더라도 실행 코드가 참조하는 `src/` 모듈과 리소스를 함께 삭제하지 않습니다.
