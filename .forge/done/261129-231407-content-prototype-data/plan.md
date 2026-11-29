<!-- forge-slug: content-prototype-data -->
<!-- task: 2 -->
<!-- priority: high -->
<!-- part: 2/7 -->
<!-- tdd: off -->
# 프로토타입 콘텐츠 데이터 (2개국·2캐릭터·5스테이지)

## Goal / Non-goals
- Goal: data/에 JSON으로 국가 2개(대한민국, 미국 — 표시 정보만, 능력치 없음), 캐릭터 2명(복순 이모: docs/03 수치 그대로, 빅 마이크: 공격형 임시 수치), 스킬 정의, 프롤로그 5스테이지(상대·AI 난이도·대사 2~4줄), 원정 아이템·이벤트 샘플을 작성한다. 스킬 효과는 엔진이 구현할 effect type id + 파라미터로 표현한다.
- Non-goals: 이미지, 엔진 코드, 국가별 능력치 보너스.

## Source of truth
- Glossary terms: none
- Related ADRs: none
- Definition of Done: data/*.json이 모두 `python3 -m json.tool`로 파싱되고, 국가 2·캐릭터 2·스테이지 5, 국가 객체에 hp/attack/stat 계열 키 없음. data/README.md에 스키마(필드·effect type 목록)가 문서화됨.

## Work slices
- [ ] S1. data/countries.json, data/characters.json, data/skills.json, data/stages.json, data/items.json, data/events.json 작성 — completion criterion: 전부 JSON 파싱 성공, 개수 2/2/5
- [ ] S2. data/README.md에 스키마와 skill effect type 목록(엔진 구현 대상) 기술 — completion criterion: 파일에 모든 effect type이 나열됨 (depends: S1)
