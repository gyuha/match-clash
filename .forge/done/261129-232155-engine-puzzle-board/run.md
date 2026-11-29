# RUN — 순수 GDScript 퍼즐 보드 엔진
실행: 팀 역할 engine (paseo agent bb32fc30, engine#5D29, claude-opus-5-5)

## 슬라이스 결과
- S1 ✓ — rng.gd(PuzzleRng, 상태/복제/큐 주입), board.gd(Board, 시작판·from_rows·유효수·재배치)
- S2 ✓ — resolver.gd(PuzzleResolver: 교환 검증·그룹·특수 생성/발동·조합 6종·보호·낙하/리필·연쇄 상한 50·이벤트 리스트)
- S3 ✓ — scripts/core/README.md 공개 API + 임시 결정 13개

## 계획 대비
- 계획대로. 기획 미결 항목 13개를 임시 규칙으로 확정해 README "임시 결정"에 기록(그룹 중앙 동률, 간접 컬러 폭탄 색 선택, 컬러+라인 변환 방향 등).
- 전투 엔진 연계 주의: turn은 행동마다 +1 전역 번호, 턴 시작마다 ensure_playable 호출.
