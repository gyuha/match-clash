<!-- forge-slug: game-project-skeleton -->
<!-- task: 1 -->
<!-- priority: high -->
<!-- part: 1/7 -->
<!-- tdd: off -->
# Godot 4 프로젝트 골격 (세로 모바일)

## Goal / Non-goals
- Goal: 리포 루트에 Godot 4 프로젝트를 만든다. 세로 720×1280, stretch mode canvas_items, 빈 메인 씬으로 headless 실행 가능.
- Non-goals: 게임 로직, 이미지 리소스(아이콘도 기본 svg만), 전투 화면 구현.

## Source of truth
- Glossary terms: none
- Related ADRs: none
- Definition of Done: `godot --headless --path . --quit` exit 0이고 에러 출력 0건. project.godot에 viewport 720×1280·portrait 설정이 있음.

## Work slices
- [ ] S1. project.godot(4.x, 이름 "World Match: Puzzle Fighters"), 세로 720×1280 window/stretch 설정, scenes/main.tscn + scripts/flow/main.gd(빈 루트) 생성, .gitignore에 .godot/ 추가 — completion criterion: `godot --headless --path . --quit` exit 0, 출력에 ERROR 없음
