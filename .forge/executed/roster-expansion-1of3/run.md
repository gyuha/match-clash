<!-- forge-slug: roster-expansion-1of3 -->
# 실행 기록 — 로스터 확장 1/3

워크플로 wf_87a3ebf9-3a9(에이전트 5개: 콘텐츠·UI·시뮬 병렬 → 테스트·DoD → 독립 검증), 이후 메인 세션에서 1건 보정.

## 작업 단위 결과
- S1 tools/check_roster.py(명세와 바이트 동일, 변경 전 FAIL/exit 1 확인) — ✅ 계획대로
- S2 docs/03 40명 컨셉 시트(13항목 전부, 유형 10종×4명, 임시 매핑 규칙 표) — ⚠ 기존 직업 2건 표현 구체화(복순 이모 '식당 주인'→'백반집 사장', 아르준 '개발자'→'소프트웨어 개발자'), '초기 6개국 추천' 문장 삭제
- S3 countries 20 / characters 40 / skills 120(임시 매핑 83개, temp_mapping·target_effect 부착), README 갱신 — ✅ 계획대로
- S4 국가·선수 선택 ScrollContainer 목록, 계정 국가 선수 상단, 성별·직업·motto 표시 — ⚠ 데스크톱에서는 마우스 드래그 스크롤 불가(휠·스크롤바만). project.godot의 emulate_touch_from_mouse 미설정
- S5 data_counts_20_40_5, select_lists_scroll, 스모크 2회차(마지막 국가·선수), C2_IDS 갱신 — ✅ 계획대로
- S6 --round-robin(선공을 쌍 순서와 독립 교대), per_character_games, Taskfile sim-rr — ✅ 계획대로

## 계획과 달라진 점·현장 결정
- 메인 세션 보정: scripts/ui/battle.gd의 TYPE_NAMES가 chain/attack 2종뿐이라 전투 화면에 8개 유형이 영문으로 표시됨 → player_select.gd의 TYPE_NAMES를 preload로 공유하도록 1줄 수정. 계획 S4 범위(유형 이름 확장)의 누락분.
- 스킬 description은 현재(임시) effect 동작을 적어서, 예컨대 회복 컨셉 스킬이 '상대에게 직접 피해 6'으로 보인다. 파트 2·3에서 교체될 때까지 유지.
- 방어형·회복형·반격형의 임시 매핑이 direct_damage라 지금은 공격 스킬처럼 동작한다(의도된 임시 상태).
- 독립 검증이 찾은 테스트 약점(수리하지 않음): 국가 버튼↔국가 id 대응 미검사, 스모크 2회차가 고른 선수가 실제 전투에 쓰였는지 단언하지 않음, country_no_stat_diff는 Battle.create가 국가를 받지 않아 구조적으로 공허(기존 문제).
- docs/03 끝의 기존 절 '캐릭터 수집 및 정체성'(월드투어 영입)이 '40명 전원 선택 가능' 결정과 충돌(기존 문장, 해금은 비목표).

## DoD 사전 상태 → 결과
1. check_roster: FAIL(exit 1) → ROSTER_OK
2. EFFECTS_OK: 통과 → 통과(회귀 방지, 예상대로 유지)
3. DOCS_OK: 통과(2명) → 통과(40명)
4. task ci: 전부 PASS(24개) → 전부 PASS(25개), SMOKE_FLOW_OK
5. loop-checks all: C1~C5 PASS → C1~C5 PASS(C3 fpwr 0.690→0.580)
6. 리그전: 옵션 없음 → games 1560, unfinished 0, 키 40개, 2회 실행 cmp 동일(1회 7분 40초~8분)
7. select_lists_scroll: 없음 → PASS, 스모크 2회차 th/elif 통과
8. UAT: 사람 확인 대기

## 측정값(참고, 통과 조건 아님)
리그전 선공 승률 0.607. 상위: nour 0.756, luca 0.718, soledad 0.679, arjun 0.667. 하위: patty 0.321, greta 0.321, claire 0.333, hanako 0.346. bokssun 0.603, bigmike 0.372.

## Follow-ups
- 선공 승률 0.607: 선공 이점이 커서 파트 3 승률 밴드와 별개로 조정이 필요할 수 있음.
- 데스크톱 마우스 드래그 스크롤(emulate_touch_from_mouse) 설정 여부.
