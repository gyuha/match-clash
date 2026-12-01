<!-- forge-slug: roster-expansion-3of3 -->
<!-- task: 10 -->
<!-- part: 3/3 -->
<!-- tdd: on -->
# 로스터 확장 3/3 — 보드 효과 5종, 임시 매핑 제거, 승률 밴드

## 목표 / 비목표
- 목표: 보드 효과 5종을 퍼즐 엔진·전투 엔진·AI·UI에 추가하고, 남은 임시 매핑 스킬을 모두 실제 효과로 교체한 뒤, 40명 리그전에서 모든 선수의 승률을 35~65%에 맞춘다.
- 비목표:
  - 대상 선택 UI가 필요한 새 효과(clear_area만 기존 줄 제거와 같은 인덱스 방식 대상 지정을 쓴다).
  - 빙결·독 등 docs/02 §8의 다른 상태 이상, 보스 기믹.
  - 스토리 선공 고정 규칙에서 생기는 선공 승률 편향 조정(측정·기록만).

## 기준 문서
- 용어: .forge/CONTEXT.md의 보드 효과, 임시 매핑, 로스터
- 관련 ADR: 없음
- 근거 문서: docs/02 §2(시작판·재배치), §4(특수 블록·소유권), §5(N에서 장애물 제외), §8(잠금·장애물), scripts/core/README.md(셀 구조)
- 참고 회고: .forge/retro/261129-233713-engine-ai.md — 보드를 바꾸는 스킬 뒤에는 AI가 바뀐 보드로 다시 판단해야 함(재질의)

### 확정된 결정
- 무작위가 필요한 효과는 전투 RNG로 대상을 고른다(같은 시드면 같은 결과). 대상 선택 UI는 만들지 않는다.

| type | 파라미터 | 동작 |
|---|---|---|
| convert_blocks | count, to_color | 무작위 일반 블록 count개(이미 to_color인 블록 제외)를 to_color로 바꾼 뒤 매치·연쇄 처리 |
| spawn_special | special(line_h/line_v/area/color_bomb), count | 무작위 일반 블록 count개를 해당 특수 블록으로 바꿈(사용자 소유, 기존 보호 규칙 적용) |
| lock_blocks | count, turns | 무작위 일반 블록 count개를 상대의 다음 turns개 자기 턴 동안 교환 불가로 잠금 |
| place_obstacles | count | 무작위 일반 블록 count개를 장애물로 바꿈. 장애물은 인접 매치로 제거되고 N에 들어가지 않으며 스스로 매치되지 않음 |
| clear_area | size(3), target index | 지정 칸 중심 size×size 제거(경계에서는 안쪽으로 밀어 넣음) |

- 잠금·장애물 때문에 유효 수가 없어지면 기존 재배치 규칙을 따른다. 재배치 때 잠금·장애물이 어떻게 되는지는 fg-run이 docs/02와 맞게 정하고 docs/02 §8에 적는다.

## 완료 정의(DoD)
1. `task test` → `FAIL` 0. 아래 테스트 ID가 PASS이고 각자 시나리오의 기대값을 검사한다(빈 테스트 금지):
   - `convert_blocks_deterministic`: 같은 시드 두 번 → 같은 칸이 같은 색으로 변환, 변환 수 = count
   - `convert_blocks_triggers_match`: 변환으로 생긴 매치가 제거·연쇄 처리됨
   - `spawn_special_owner_protection`: 생성된 특수 블록이 사용자 소유이고 상대 다음 턴 직접 교환 불가
   - `lock_blocks_blocks_swap_one_turn`: 잠긴 블록 교환 거부(턴 미소비), turns 경과 후 허용
   - `obstacle_adjacent_clear_not_counted`: 인접 매치로 장애물 제거, 피해 계산 N에서 제외
   - `obstacle_lock_reshuffle_playable`: 장애물·잠금으로 유효 수가 0이 되면 재배치 후 유효 수 ≥ 1
   - `clear_area_3x3_edges`: 중앙 9칸, 모서리 지정 시 안쪽으로 밀린 9칸
   - `ai_requery_after_board_skill`: 보드 효과 스킬 뒤 AI의 교환이 바뀐 보드 기준으로 유효
2. 임시 매핑 완전 제거: `python3 -I -c "import json;r=[x['id'] for x in json.load(open('data/skills.json'))['skills'] if x.get('temp_mapping')];print('NO_TEMP_OK' if not r else r)"` → `NO_TEMP_OK`. (사전 상태: 파트 1 실행 전이라 통과함. 파트 1 봉인 후에는 실패해야 정상 — fg-run 승격 시 사전 상태 재확인)
3. 승률 밴드: 쌍당 2판(`--rr-repeat 2`, 3,120판 — 선수당 156판으로 운에 의한 밴드 이탈 확률 1% 미만) 리그전 `godot --headless --path . -s tools/sim/run_sim.gd -- --round-robin --rr-repeat 2 --difficulty advanced --out /tmp/match-clash-sim-rr.json` 후 `python3 -I -c "import json;d=json.load(open('/tmp/match-clash-sim-rr.json'));r=d['per_character_win_rate'];o={k:v for k,v in r.items() if not .35<=v<=.65};print('BAND_OK' if d['games']==3120 and d['unfinished']==0 and len(r)==40 and not o else o)"` → `BAND_OK`. 경로는 파트 1의 sim-rr 출력 경로에 맞춘다.
4. `python3 -I tools/check_roster.py` → `ROSTER_OK`, `task ci` 통과, `bash .forge/loop-checks.sh all` C1~C5 PASS(새 테스트 ID를 C2_IDS에 추가).
5. docs/03의 40명 '현재 구현'이 '목표 능력'과 같고, data/README.md와 docs/02 §8에 5종과 장애물·잠금 규칙이 적혀 있음.
6. UAT(사람 확인): `task run`으로 보드 효과 스킬을 가진 선수 둘 이상을 골라 변환·잠금·장애물 연출이 보드에서 보이는지 확인.

## 작업 단위
- [ ] S1. DoD 1의 테스트를 시나리오대로 먼저 작성한다 — 완료 기준: 새 테스트가 모두 FAIL로 실행됨
- [ ] S2. 퍼즐 엔진(board.gd, resolver.gd)에 잠금·장애물 셀 상태, 교환 검증·유효 수 탐색·재배치 반영, 장애물 인접 제거를 구현한다 — 완료 기준: `lock_blocks_blocks_swap_one_turn`, `obstacle_adjacent_clear_not_counted`, `obstacle_lock_reshuffle_playable` PASS (depends: S1)
- [ ] S3. 전투 엔진(battle.gd)에 효과 5종을 연결한다 — 완료 기준: DoD 1의 엔진 테스트 전부 PASS (depends: S2)
- [ ] S4. AI가 5종을 평가하고 보드 효과 스킬 뒤 재질의하게 하며, board_view.gd·ui/battle.gd에 잠금·장애물·변환 표시를 추가한다 — 완료 기준: `ai_requery_after_board_skill` PASS, `task smoke` 통과 (depends: S3)
- [ ] S5. 남은 임시 매핑 스킬을 모두 실제 효과로 교체하고 docs/03, docs/02 §8, data/README.md를 갱신한다 — 완료 기준: DoD 2·5 통과 (depends: S4)
- [ ] S6. 파트 2에서 넘어온 결함을 먼저 고친다: gain_energy 스킬 5개(cheolsu_skill, tiago_skill, somchai_skill, adaeze_ultimate, somchai_ultimate)는 비용 ≥ 획득량이라 순이득이 0 이하다 — 순이득이 양수가 되게 수치 또는 효과를 바꾸고 docs/03을 맞춘다. fury_gain_bonus(per_block 0.2~0.3)는 3매치에서 보너스 0이므로 체감되게 조정한다. 그다음 run_sim.gd에 `--rr-repeat N`(순서쌍마다 N판, 시드만 다르게)을 추가하고, 리그전 승률을 보고 밴드 밖 선수의 수치(HP·비용·효과량)를 조정한다. 조정 내역을 run 기록에 남긴다 — 완료 기준: DoD 3·4 통과 (depends: S5)
