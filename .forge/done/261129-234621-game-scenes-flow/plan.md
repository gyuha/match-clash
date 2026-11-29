<!-- forge-slug: game-scenes-flow -->
<!-- task: 6 -->
<!-- priority: medium -->
<!-- part: 6/7 -->
<!-- tdd: off -->
# 씬과 흐름 (이미지 없이 도형·텍스트로)

## Goal / Non-goals
- Goal: scenes/와 scripts/ui·scripts/flow에 국가 선택 → 선수 선택 → 월드투어(프롤로그 5스테이지 목록·잠금) → 전투 화면 → 결과 흐름. 전투 화면 비율 상단 10%/캐릭터 26%/턴정보 5%/보드 45%/스킬 14%. 블록은 ColorRect+글자 심볼, 캐릭터는 이름 박스. 보드 입력(탭-탭/드래그 교환), 엔진 이벤트 리스트를 Tween으로 재생하는 동안 입력 잠금, 피해 숫자·콤보 텍스트. 상대 턴은 AI. 모든 규칙은 엔진 API로만. 헤드리스 스모크가 몰 수 있도록 각 씬에 프로그램 조작용 공개 메서드(select_country, select_player, start_stage, perform_swap 등)와 씬 진입 시 `print("SCENE <name>")`, 전투 종료 시 `print("BATTLE_END winner=...")`.
- Non-goals: 이미지/폰트 리소스, 사운드, 원정·월드컵 모드.

## Source of truth
- Glossary terms: none
- Related ADRs: none
- Definition of Done: 메인 씬 실행 시 국가 선택 화면이 뜨고, 위 흐름을 수동 클릭으로 끝까지 진행 가능. `godot --headless --path . --quit` 에러 0. scripts/ui·flow에 피해/매치 계산 코드 없음.

## Work slices
- [ ] S1. flow(GameState 자동로드: 선택 국가·선수·진행도, 씬 전환) + 국가/선수 선택 + 월드투어 씬 — completion criterion: 헤드리스 로드 에러 0
- [ ] S2. 전투 씬: HUD·보드 뷰·입력·애니메이션 재생·입력 잠금·AI 턴·결과 — completion criterion: 헤드리스 로드 에러 0, 공개 조작 메서드 존재 (depends: S1)
