# scripts/ui · scripts/flow — 씬과 흐름

ColorRect·Label·Button·기본 테마만 쓰는 코드 생성 UI(세로 720×1280, 이미지/폰트 리소스 없음). 게임 상태·규칙은 엔진(`scripts/core`, `scripts/ai`) 공개 API로만 다루고, 여기서는 **엔진 결과 이벤트를 재생·표시**만 한다. 피해/매치/자원 계산 코드는 없다.

## 씬 흐름

`main.tscn`이 `country_select`로 진입시킨다. 국가 선택은 새 진행을 시작한다(클리어 기록 초기화). 승리하면 스테이지가 클리어되고 월드투어에서 다음 스테이지가 해금된다.

```
main → country_select → player_select → world_tour → (대사) → battle → 결과 오버레이
                                             ↑                         │ 승리/패배/무승부
                                             └──── 월드투어로 ─────────┘   (패배·무승부는 재도전도 가능)
```

| 씬 | 스크립트 | 내용 |
|---|---|---|
| `main.tscn` | `flow/main.gd` | country_select로 전환 |
| `country_select.tscn` | `ui/country_select.gd` | 국가 2개 버튼(국기 텍스트·색) |
| `player_select.tscn` | `ui/player_select.gd` | 캐릭터 카드(이름·타입·출신 국가·패시브/스킬/필살기 설명). 계정 국가는 상단에 따로 표시 |
| `world_tour.tscn` | `ui/world_tour.gd` | 프롤로그 5스테이지 목록(잠금/클리어 표시), 국가 intro 대사, 스테이지 전 대사 오버레이 |
| `battle.tscn` | `ui/battle.gd`, `ui/board_view.gd` | 전투. 결과 오버레이 포함 |
| (자동로드) | `flow/game_state.gd` | `GameState`: 선택 국가/캐릭터, 클리어 목록, 현재 스테이지, 씬 전환 |

전투 레이아웃(화면 높이 비율): 상단 상태 10% · 캐릭터 26% · 턴 정보 5% · 보드 45%(8×7) · 하단 14%(에너지/투지 게이지, 스킬·필살기 버튼).
블록 표시: 색 + 글자(A 공격=빨강, G 방어=파랑, V 회복=초록, F 투지=노랑, E 에너지=보라). 특수는 흰 테두리와 접미 글자(`-` 가로줄, `|` 세로줄, `+` 범위, `*` 컬러 폭탄). 보호 중인 블록은 우상단에 `L`.

## 입력

- 탭-탭(인접 칸) 또는 드래그로 교환 → `swap_requested` → `battle.perform_swap`.
- 일반/필살기 버튼 → `use_skill`. 줄 제거 스킬은 버튼 후 보드의 **줄을 탭**하면 대상으로 쓰인다(다시 누르면 취소).
- 이벤트 재생 중, 상대(AI) 턴, 전투 종료 후에는 입력을 무시한다(`is_input_locked()`).
- 무효 교환은 흔들림 후 턴을 소비하지 않는다.
- 상대 턴: 0.6초 딜레이 후 `AiPlayer(스테이지 ai_difficulty)`. 스킬이 보드를 바꿔 `swap=null`이면 스킬 재생 후 재질의(최대 4회).

## 헤드리스 스모크용 공개 API

씬 로드 완료 시 `SCENE <name>`을 출력하고 `GameState.scene_changed(name)`을 방출한다. 전환은 `change_scene_to_file`이라 **다음 프레임**에 완료된다 → `await GameState.scene_changed`(이름 확인) 후 `await get_tree().process_frame` 한 번을 권장. `GameState.current_scene_name`으로 폴링해도 된다.

| 대상 | API |
|---|---|
| `GameState` | `scene_changed(name)` 시그널, `current_scene_name`, `selected_country_id`, `selected_character_id`, `cleared_stages`, `current_stage_id`, `battle_seed`(0 이상이면 전투 시드 고정, 기본 -1), `reset()`, `mark_cleared(id)`, `is_stage_unlocked(stage)`, `go(name)` |
| `country_select` | `select_country(id) -> bool` (새 진행 시작 후 player_select로) |
| `player_select` | `select_player(id) -> bool` (world_tour로) |
| `world_tour` | `start_stage(stage_id) -> bool` 대사 없이 전투 진입(잠긴 스테이지·없는 id는 false). `show_stage_dialogue(stage_id) -> bool` + `advance_dialogue()`는 대사 후 start_stage |
| `battle` | `perform_swap(a, b) -> bool`, `use_skill(slot, target=null) -> bool`(`target`은 줄 번호 int 또는 `{index}`), `is_input_locked() -> bool`, `get_battle() -> Battle`, `set_fast_mode(bool)`, 시그널 `battle_finished(winner)` |

- `perform_swap` / `use_skill`의 반환값은 **엔진이 받아들였는가**다. 입력이 잠겨 있거나 엔진이 거부하면 false.
- `set_fast_mode(true)`: 애니메이션·딜레이 없이 즉시 재생한다. 이 경우 `perform_swap` 한 번이 내 교환 + 상대 턴 전체를 **동기적으로** 끝내므로 호출 직후 곧바로 다음 입력이 가능하다(전투가 끝났다면 `is_input_locked()`가 true).
- 일반 모드에서는 `while battle.is_input_locked(): await get_tree().process_frame`로 기다린다.
- 전투 종료 시 `BATTLE_END winner=<0|1|draw>` 출력, `battle_finished(winner)` 방출(0 플레이어, 1 상대, -1 무승부). 승리하면 이 시점에 `GameState.cleared_stages`에 반영된다. fast mode에서는 시그널이 `perform_swap` 안에서 방출될 수 있어 `await` 대신 `get_battle().get_public_state().over`를 확인하는 편이 안전하다.
- 플레이어는 엔진 actor 0, 상대는 actor 1.
- 무효 교환 시 일반 모드에서는 흔들림 동안(약 0.2초) 잠기므로 직후의 입력은 false가 될 수 있다.

## 임시 결정

1. 국가는 표시 전용: 플레이어 쪽 국기는 계정 국가, 상대 쪽 국기는 상대 캐릭터의 출신 국가. `Battle.create`에는 캐릭터 id만 넘긴다.
2. 국가 선택 = 새 진행(클리어 기록 초기화). 진행 저장(디스크)은 아직 없다.
3. `start_stage`는 잠긴 스테이지를 거부한다. 스테이지 대사 후 전투 진입은 `show_stage_dialogue`를 쓴다(버튼 동작).
4. 승리 시 `dialogue_after`는 결과 오버레이에 표시한다.
5. 재생 순서는 보드 이벤트(Tween) → 전투 이벤트(피해 숫자·콤보 글자·스킬 메시지) → HUD 갱신. 모든 재생 뒤에 엔진 최종 보드로 한 번 스냅해 어긋남을 막는다(`BoardView.sync_board`).
6. 레이아웃은 뷰포트 크기 기준 비율이며 보드 칸은 정사각형(`min(W/8, 보드높이/7)`). 긴 화면에서는 하단 여백이 생길 수 있다.
7. 스킬 버튼은 쿨다운/에너지 부족 시 회색으로만 표시한다(눌러도 엔진이 거부하고 사유 메시지를 보여 준다).
8. 새 전투 씬은 시드 `randi()`(또는 `GameState.battle_seed`), AI 시드는 +1.
9. 시간 초과 자동 행동, 효과음, 컷인, 캐릭터 모션은 없다.
