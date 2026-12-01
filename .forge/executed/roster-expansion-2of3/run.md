<!-- forge-slug: roster-expansion-2of3 -->
# 실행 기록 — 로스터 확장 2/3

워크플로 wf_7ccac1da-50e(직렬: 테스트 → 엔진 → AI·UI 병렬 → 리맵 → 검사 → 독립 검증), 이후 메인 세션에서 버그 1건 수정.

## 작업 단위 결과
- S1 실패하는 시나리오 테스트 11개(엔진 훅 추가 없이 테스트 내부 주입) — ✅ 계획대로(작성 직후 11개 FAIL, 기존 25개 PASS)
- S2 엔진: 스킬 효과 5종·패시브 4종·ERR_SKILL_SEALED·봉인/반사 상태·public state sealed — ⚠ 반사 KO 후 블록 회복 부활 버그(독립 검증이 발견, 메인 세션에서 수정)
- S3 AI(봉인 슬롯 회피, 9종 휴리스틱)·전투 UI(회복·보호막·에너지·봉인·반사 연출) — ⚠ AI의 반사 판단은 '상대 위협' 휴리스틱(반사 상태가 public state에 없음)
- S4 임시 매핑 53개 → 실제 효과, docs/03·docs/02 §6·README 갱신 — ⚠ giulia/karim 필살기의 '일반+필살 동시 봉인'은 슬롯 1개만 지원해 필살기만 봉인. gain_energy 5개는 순이득 ≤ 0(문서 수치 그대로라 결함 유지 → 파트 3 S6로 이월)
- S5 C2_IDS 갱신, 전체 DoD, 리그전 — ✅ 계획대로

## 현장 결정·발견
- 반사 부활 버그: _settle에서 반사가 공격자 HP를 0으로 만든 뒤 같은 교환의 초록 블록 회복이 되살림(독립 검증의 재현: HP 3 → 반사 6 → 0 → 회복 +3). 회귀 테스트 reflect_ko_no_revive_by_heal 추가(수정 전 FAIL "attacker revived to HP 6" → 수정 후 PASS), battle.gd에서 HP 0이면 블록 회복 0. C2_IDS에도 추가.
- 파트 3 계획(백로그, 미실행)에 두 결함을 S6로 이월해 적어 둠: gain_energy 5개 순이득 양수화, fury_gain_bonus(0.2~0.3)가 3매치에서 보너스 0인 문제.
- docs/02 §11 미확정 목록에서 '회복 상한' 삭제(§6에서 확정).
- 테스트 약점(독립 검증): 봉인 시 쿨다운 불변 미단언, 반사 만료·재반사 없음 미단언(코드·프로브로는 정상 확인), 소수 per_block 절사 경로 미검사.

## DoD 사전 상태 → 결과
1. 새 테스트 11개: 없음 → 전부 PASS(전체 37 PASS, 회귀 테스트 1개 포함)
2. P2_REMAP: 53개 남음 → P2_REMAP_OK
3. check_roster ROSTER_OK 유지, task ci 통과, loop-checks C1~C5 PASS(C3 fpwr 0.530)
4. 리그전: games 1560, unfinished 0 → 동일 조건 유지(1560, unfinished 0, draws 0)
5. docs/02 §6·README 9종: 미반영 → 반영

## 측정값(참고)
리그전 선공 승률 0.603(파트 1: 0.607). 평균 5.98라운드. 상위: nour .744, luca .731, karim .679, eltaco .667. 하위: praphai .295, bigmike .321, maddie .333. 폭은 좁아지지 않음(.295~.744).

## Follow-ups
- giulia/karim 필살기: 두 슬롯 동시 봉인을 원하면 seal_enemy_skill의 slot을 목록으로 확장 필요.
- AI가 상대 반사 상태를 모름(public state 미노출) — 반사 중인 상대를 공격할 때 손해를 보지 못함.
