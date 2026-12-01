<!-- forge-slug: roster-expansion-1of3 -->
<!-- task: 8 -->
<!-- part: 1/3 -->
<!-- tdd: off -->
<!-- priority: high -->
# 로스터 확장 1/3 — 20개국·40명 컨셉, 데이터, 선택 화면

## 목표 / 비목표
- 목표: 참가국을 20개로, 대표 선수를 국가당 남·여 1명씩 40명으로 늘린다. 40명 전원의 컨셉 시트를 새로 잡아 docs/03에 쓰고, 게임 데이터에 넣어 선택 화면에서 고르고 전투할 수 있게 한다. 컨셉에 맞는 효과가 아직 없는 스킬은 기존 6종 효과로 임시 매핑한다.
- 비목표:
  - 새 스킬 효과 타입 추가(파트 2·3에서 진행). 이번 파트의 skills.json effect.type은 기존 6종만 쓴다.
  - 승률 밸런스 조정. 이번에는 리그전 시뮬레이션이 미완료 없이 돈다는 것만 확인한다.
  - 해금·영입 시스템, 월드투어 스테이지 확장(stages.json은 5개 그대로), 국가별 아이템·경기장·캐릭터 아트.
  - 국가에 능력치 부여(data/README.md 핵심 규칙 유지).

## 기준 문서
- 용어: .forge/CONTEXT.md의 참가국, 대표 선수, 로스터, 계정 국가, 출신 국가, 컨셉 시트, 임시 매핑
- 관련 ADR: 없음
- 근거 문서: docs/01-game-concept.md(세계관, 국가 능력치 없음), docs/03-characters.md(기존 12명), data/README.md(스키마)

### 확정된 결정
- 참가국 20개 = 기존 12개(kr, us, jp, cn, fr, it, br, in, de, gb, mx, au) + 추가 8개(ca 캐나다, ar 아르헨티나, es 스페인, se 스웨덴, eg 이집트, ng 나이지리아, tr 튀르키예, th 태국).
- 기존 12명은 이름·직업을 유지하고 성격·사연·전투 역할만 새 로스터 기준으로 다듬는다. 각 국가의 비어 있는 성별 자리에 새 선수를 만든다. 신규 8개국은 남·여 2명 모두 새로 만든다.
- `bokssun`, `bigmike` id와 두 선수의 기존 스킬 수치는 유지한다(테스트 기준값).
- 컨셉 시트 전체는 docs/03에, characters.json에는 `gender`(male/female), `job`, `motto`(한 줄 소개)만 추가한다.
- 톤: docs/01의 코믹·황당·슬랩스틱. 국가 문화는 환경·복장·음식·소품으로 드러내고 성격과 능력은 직업과 사연에서 나온다(docs/03 기존 원칙). 실존 인물·기존 게임 캐릭터를 본뜨지 않는다.
- 전투 유형(`type`)은 40명 사이에 고르게 분포시키고, 파트 2·3에서 들어올 효과(회복·보호막·에너지·봉인·반사 / 블록 변환·폭탄 생성·잠금·장애물·3×3 제거)를 쓸 유형도 포함한다. 컨셉 시트에는 '목표 능력'(최종 효과 설계)과 '현재 구현'(임시 매핑)을 모두 적는다.
- 선택 화면: 40명 모두 고를 수 있다. 국가·선수 화면 모두 스크롤 목록. 선수 목록은 계정 국가 선수 2명을 맨 위에 둔다.
- 시뮬레이션: 모든 선수 쌍 × 선공 교대의 리그전 모드를 추가한다(40×39 = 1,560판, 측정: advanced 40판 10.9초 → 약 7분 예상 [중간]).

## 완료 정의(DoD)
1. `python3 -I tools/check_roster.py` → `ROSTER_OK`, 종료 코드 0. (작성 시점 사전 상태: S1의 스크립트 초안을 돌린 결과 `FAIL countries 2 ... characters 2 ...`, 종료 코드 1. 진행형 검사로 올바르게 실패함)
2. 파트 1의 효과 타입이 기존 6종뿐인지: `python3 -I -c "import json;t={s['effect']['type'] for s in json.load(open('data/skills.json'))['skills']};x=t-{'combo_bonus_per_step','drain_enemy_energy','clear_rows_adjacent','attack_block_bonus','attack_buff_turn','direct_damage'};print('EFFECTS_OK' if not x else x)"` → `EFFECTS_OK`. (사전 상태: 이미 통과. 회귀 방지용 검사라 정상)
3. docs/03에 40명 모두 있는지: `python3 -I -c "import json;d=open('docs/03-characters.md').read();m=[h['name'] for h in json.load(open('data/characters.json'))['characters'] if h['name'] not in d];print('DOCS_OK' if not m else m)"` → `DOCS_OK`, 그리고 DoD 1이 통과한 상태(40명). (사전 상태: 2명만 있어 통과하지만 DoD 1과 함께여야 의미가 있음)
4. `task ci` → 로드 검사 오류 0, `tests/run_tests.gd`에 `FAIL` 0, `SMOKE_FLOW_OK`. 테스트 `data_counts_2_2_5`는 `data_counts_20_40_5`로 바뀌고 PASS. (사전 상태: 현재 데이터로 전부 PASS — 회귀 방지)
5. `bash .forge/loop-checks.sh all` → C1~C5 PASS(C2_IDS의 `data_counts_2_2_5`를 `data_counts_20_40_5`로 갱신한 뒤).
6. `godot --headless --path . -s tools/sim/run_sim.gd -- --round-robin --difficulty advanced --out /tmp/mc-rr.json` → JSON의 `games` = 1560, `unfinished` = 0, `per_character_win_rate` 키 40개. 같은 명령을 두 번 돌리면 출력이 같음. (사전 상태: `--round-robin` 옵션 없음)
7. 새 테스트 `select_lists_scroll`이 PASS: 국가 선택 화면에 국가 버튼 20개가, 선수 선택 화면에 선수 카드 40개가 ScrollContainer 안에 있고, 선수 목록 첫 두 명이 계정 국가 선수다. 스모크는 목록 마지막 국가와 마지막 선수로 한 번 더 흐름을 통과한다.
8. UAT(사람 확인): `task run`으로 국가 목록과 선수 목록을 끝까지 스크롤해 화면 밖으로 넘치거나 잘리는 항목이 없는지 본다.

## 작업 단위
- [ ] S1. `tools/check_roster.py`를 추가한다(아래 명세 그대로). 국가 20개 id 집합 일치, 능력치 키 없음, 선수 40명, 국가마다 gender가 정확히 male 1명·female 1명, 모든 선수에 job·motto 비어 있지 않음, passive_id/skill_id/ultimate_id가 skills.json에 존재, bokssun·bigmike 유지 — 완료 기준: 현재 데이터에서 `FAIL ...`로 종료 코드 1
- [ ] S2. docs/03-characters.md를 40명 컨셉 시트로 다시 쓴다. 국가별로 묶어 남·여 각 1명의 이름, 성별, 나이대, 직업, 참가 동기, 성격, 전투 유형, 일반 스킬/필살기 이름, 패시브 개념, 목표 능력, 현재 구현(임시 매핑), 경기장, 비주얼 키워드, 대표 대사를 쓴다. 기존 '기존 전투 능력 설계 자산' 표는 참고 자산으로 남긴다 — 완료 기준: 20개국 × 2명이 문서에 있고 기존 12명의 이름·직업이 그대로임 (depends: S1)
- [ ] S3. data/countries.json을 20개국으로 늘린다(flag_text, primary_color, intro_dialogue 2~4줄). data/characters.json을 40명으로 늘리고 gender·job·motto를 추가한다. data/skills.json에 선수별 패시브·일반 스킬·필살기 3개씩(총 120개)을 컨셉 이름으로 넣되 effect는 기존 6종으로 임시 매핑하고(임시 매핑 스킬에는 `"temp_mapping": true`와 목표 효과 타입 `"target_effect": "<type>"`을 단다), 비용·쿨다운 규칙(패시브 0/0, 일반 8~12/1, 필살기 20~30/2)을 지킨다. data/README.md 스키마 표에 새 필드를 적는다 — 완료 기준: DoD 1·2·3 통과 (depends: S2)
- [ ] S4. 국가·선수 선택 화면을 ScrollContainer 목록으로 바꾸고, 선수 목록 맨 위에 계정 국가 선수 2명을 둔다. 카드에 성별·직업·한 줄 소개를 표시하고 player_select.gd의 TYPE_NAMES를 모든 전투 유형으로 넓힌다 — 완료 기준: DoD 7 통과 (depends: S3)
- [ ] S5. tests/run_tests.gd의 데이터 수 테스트를 `data_counts_20_40_5`로 바꾸고 `select_lists_scroll` 테스트를 추가하며, 스모크에 마지막 국가·마지막 선수 경로를 더하고, `.forge/loop-checks.sh` C2_IDS를 갱신한다 — 완료 기준: DoD 4·5 통과 (depends: S4)
- [ ] S6. tools/sim/run_sim.gd에 `--round-robin` 모드(모든 순서쌍 1판씩, 선공은 쌍의 순서와 무관하게 교대)를 추가하고 Taskfile에 `sim-rr` 태스크(출력 `/tmp/match-clash-sim-rr.json`, 파트 3의 승률 밴드 검사가 이 경로를 읽음)를 추가한다 — 완료 기준: DoD 6 통과 (depends: S3)

### S1 명세: tools/check_roster.py
```python
import json,sys
C=json.load(open('data/countries.json'))['countries']; H=json.load(open('data/characters.json'))['characters']
S={s['id']:s for s in json.load(open('data/skills.json'))['skills']}
want={'kr','us','jp','cn','fr','it','br','in','de','gb','mx','au','ca','ar','es','se','eg','ng','tr','th'}
err=[]
ids={c['id'] for c in C}
if len(C)!=20 or ids!=want: err.append(f"countries {len(C)} diff={sorted(ids^want)}")
bad=[c['id'] for c in C for k in c if k in('hp','attack','defense','stat','bonus','max_hp')]
if bad: err.append(f"stat keys {bad}")
if len(H)!=40: err.append(f"characters {len(H)}")
for cid in want:
  g=sorted(h.get('gender') for h in H if h['country_id']==cid)
  if g!=['female','male']: err.append(f"{cid} genders {g}")
for h in H:
  for k in('job','motto'):
    if not str(h.get(k,'')).strip(): err.append(f"{h['id']} no {k}")
  for k in('passive_id','skill_id','ultimate_id'):
    if h.get(k) not in S: err.append(f"{h['id']} missing {k}")
for need in('bokssun','bigmike'):
  if need not in {h['id'] for h in H}: err.append(f"{need} removed")
print("FAIL "+"; ".join(err[:8]) if err else "ROSTER_OK"); sys.exit(1 if err else 0)
```
