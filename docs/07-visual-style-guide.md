# 07. 비주얼 스타일 및 이미지 생성 지침 (Concept A-v2 확정안)

이 문서는 **World Match: Puzzle Fighters**의 모든 화면 시안, 캐릭터 일러스트, 스테이지, UI 에셋을 **동일한 비주얼 스타일**로 지속적으로 생성·제작하기 위한 실행 지침이다.

---

## 1. 확정 스타일 아이덴티티

- **스타일명**: 에디토리얼 스트리트 포스터 × 스테이지 중심 세로 롱 UI (`Concept A-v2`)
- **핵심 인상**:
  - 상단은 화보 포스터처럼 밝고 시원한 갤러리 화이트 여백과 과감한 대각선 잉크 브러시 스트로크
  - 하단은 몰입감 높은 딥 차콜 아키텍처 프레임 위에 **8×7 퍼즐 스테이지가 주인공**으로 돋보이는 구조
  - 캐릭터는 멋있고 세련된 세미리얼 스트리트 패션 + 직업별 소품으로 황당하고 유쾌한 매력을 표현

### 기준 레퍼런스 이미지 (모든 생성 시 필수 참조)

1. **확정 화면/UI·보드·비율 기준**: [concept-a-v2-tall-stage.png](../images/design-concepts/concept-a-v2-tall-stage.png)
2. **캐릭터 렌더링·포스터 감성 기준**: [style-reference.png](../images/style-reference.png)

> 기존 참고 이미지(`style-reference.png`)의 캐릭터·로고·의상·이름은 절대 복제하지 않는다. 렌더링 품질, 인체 비율, 스트리트 패션 디테일, 브러시 스트로크와 타이포 구성만 계승한다.

---

## 2. 컬러 토큰 및 표면 재질

### UI & 배경 코어 팔레트

| 역할 | 컬러명 | HEX 가이드 | 용도 |
|---|---|---|---|
| 상단 배경 | Gallery Off-White | `#F6F5F0` ~ `#FFFFFF` | 상단 HUD, 캐릭터 영역 여백, 턴 바 배경 |
| 메인 잉크/프레임 | Editorial Charcoal | `#15171E` ~ `#1E212B` | 퍼즐 보드 프레임, 하단 독, 굵은 타이틀 텍스트 |
| 메인 액센트 | Royal Purple | `#6D28D9` ~ `#7C3AED` | 대각선 브러시 스트로크, 좌측 코너 브래킷, 에너지 게이지 |
| 서브 액센트 | Championship Gold | `#F59E0B` ~ `#FACC15` | 대각선 브러시 스트로크, 우측 코너 브래킷, 라운드 배지, 투지 게이지 |
| 아군 HP / 보호막 | Teal Green / Shield Blue | `#10B981` / `#2563EB` | 플레이어 HP 바, 보호막 배지 |
| 적군 HP | Coral Red | `#EF4444` | 상대 HP 바 |

### 5종 기본 블록 고정 컬러 & 심볼

모든 이미지와 인게임 에셋에서 블록 색과 심볼 매핑을 절대 변경하지 않는다.

| 속성 | 컬러 | HEX 가이드 | 고정 심볼 |
|---|---|---|---|
| **POWER (공격)** | 빨강 (Crimson Red) | `#E53935` | 쥔 주먹 (Fist) |
| **GUARD (방어)** | 파랑 (Cobalt Blue) | `#1E88E5` | 방패 (Shield) |
| **VITAL (회복)** | 초록 (Leaf Green) | `#43A047` | 하트 잎사귀 (Heart-Leaf) |
| **FURY (투지)** | 노랑 (Bolt Yellow) | `#FBC02D` | 번개 (Lightning) |
| **ENERGY (에너지)** | 보라 (Star Purple) | `#8E24AA` | 4각 별 (4-Point Star) |

### 표면·형태 규칙

- **컨테이너 형태**: 사선 컷(Angled Cut / Slanted Edge)이 들어간 기하학적 바·버튼 사용. 둥근 알약형(pill) 남발 금지.
- **질감**: 상단 화이트 영역은 미세한 인쇄용 종이 질감(paper grain), 하단 보드 프레임은 매트한 차콜 메탈/아키텍처 베벨.
- **블록 재질**: 매트+부드러운 입체 베벨의 라운드 스퀘어 타일. 과도한 유리광(glassmorphism)이나 눈부신 네온 번짐은 피하고, 아이콘 실루엣이 작은 화면에서도 즉시 읽히게 유지한다.
- **타이포그래피**: 굵고 압축된 산세리프(Condensed Bold Sans) 대문자 중심, 높은 명암비(화이트 위 블랙, 차콜 위 화이트/골드).

---

## 3. 전투 화면 세로 비율 규칙 (Tall Stage-First)

- **기본 해상도/비율**: 풀스크린 세로 `1024 × 1536` (또는 `9:16` ~ `9:20` 모바일 세로 비율)
- **프레이밍**: 별도 요청이 없으면 **스마트폰 외곽 베젤이나 여백 없이 화면을 100% 꽉 채운 풀블리드(Full-bleed)**로 제작한다.

| 영역 | 세로 비중 | 핵심 규칙 |
|---|---:|---|
| 1. 상단 상태 HUD | **~8%** | 좌/우 국기 + 이름 + HP 바 + 보호막 배지, 중앙 `ROUND N` 엠블럼 |
| 2. 캐릭터 대치 스트립 | **~23~25% (화면의 1/4 엄수)** | 상반신(가슴 위) 클로즈업 좌/우 대치. 밝은 화이트 배경 + 대각선 보라/골드 브러시 스트로크 + 은은한 경기장 랜드마크. **절대 화면의 1/4을 넘기지 않는다.** |
| 3. 턴·콤보 바 | **~4%** | 사선 블랙&화이트 티커 (`YOUR TURN \| 18s \| 2x COMBO`) |
| 4. 게임 스테이지 (8×7 보드) | **~52~53% (메인 주인공)** | `STAGE NN · {STAGE_NAME}` 헤더, 보라/골드 코너 브래킷, **8열 × 7행(56칸) 100% 채움(빈 칸 금지)**, 모든 특수 블록은 **1×1 단일 칸** |
| 5. 하단 스킬·자원 독 | **~11~12%** | 가로 에너지/투지 게이지 + 일반 스킬 / 필살기 사선 버튼 2개 |

---

## 4. 에셋 유형별 프롬프트 템플릿

### 템플릿 A — 전투 화면 시안 (신규 스테이지 / 매치업)

생성 전 반드시 `images/design-concepts/concept-a-v2-tall-stage.png`를 스타일 레퍼런스로 첨부하거나 참조 지시한다.

```text
Full-bleed vertical mobile game UI screen (1024x1536 portrait, edge-to-edge UI filling 100% of the canvas, NO phone bezel or outer margin) in the exact "Editorial Street Poster" visual style of World Match: Puzzle Fighters.

Style lock: crisp gallery off-white top half with bold diagonal royal-purple and golden-yellow ink brush strokes, sharp condensed bold typography, angled geometric UI cuts, and deep charcoal matte architectural stage frame for the puzzle board.

Exact vertical proportions from top to bottom:
1. TOP STATUS HUD (~8% height): Crisp white-and-black angled editorial bar with {LEFT_FLAG} + "{LEFT_NAME}" + teal HP bar "{LEFT_HP}/100" + blue Shield badge "{LEFT_SHIELD}" on left; black-and-gold "ROUND {ROUND_NUM}" crest center; {RIGHT_FLAG} + "{RIGHT_NAME}" + coral-red HP bar "{RIGHT_HP}/100" on right.
2. COMPACT CHARACTER BATTLE STRIP (~24% height — strictly 1/4 of screen height): Tight, energetic chest-up face-off between {LEFT_CHARACTER_DESC} on left and {RIGHT_CHARACTER_DESC} on right, against bright gallery-white backdrop with diagonal royal-purple and golden-yellow brush strokes and subtle {STAGE_LANDMARK_DESC} background elements.
3. SLIM TURN STRIP (~4% height): Angled black-and-white ticker reading "YOUR TURN" | "{TIMER}s" | gold "{COMBO_TEXT}" badge.
4. HERO PUZZLE STAGE (~52% height — undeniable centerpiece): Deep charcoal matte stage frame with purple/gold corner brackets and clean top label "STAGE {STAGE_NUM} · {STAGE_TITLE}". Inside is a 100% FULLY POPULATED 8 columns x 7 rows (56 cells) match-3 puzzle grid with ZERO empty cells. Tactile matte rounded-square tiles in strictly 5 fixed color-icon pairs: Red fist, Blue shield, Green heart-leaf, Yellow lightning, Purple 4-point star. Any special bomb (line bomb, area bomb, or color bomb with golden lock) MUST occupy strictly 1 single grid cell (1x1). Show a clean glowing highlight on one 3-tile match.
5. COMPACT BOTTOM SKILL DOCK (~12% height): Dark charcoal dock with Purple "ENERGY {ENERGY}/30" bar and Yellow "FURY {FURY}/10" bar above two sharp angled buttons: "NORMAL SKILL · {SKILL_NAME} ({SKILL_COST})" and "ULTIMATE · {ULT_NAME} ({ULT_COST})".

Crisp readable text, zero gibberish, no generic neon glassmorphism, no empty board slots.
```

### 템플릿 B — 대표 선수 포스터 (캐릭터 선택 / 상세 / 이벤트 배너)

```text
Original adult international puzzle tournament fighter poster for World Match: Puzzle Fighters, premium semi-realistic stylized anime game illustration matching the editorial street-poster aesthetic.

Subject: {CHARACTER_NAME} from {COUNTRY}, {AGE_GROUP} {PROFESSION}, {PERSONALITY_EXPRESSION}. Fashionable contemporary streetwear mixed with {PROFESSION_OUTFIT_AND_PROPS}, fictional embroidered patches and accessories, elongated stylish anatomy, confident dynamic 3/4 or full-body pose, humorous personality with heroic presentation.

Color identity: primary {PRIMARY_COLOR}, accent {ACCENT_COLOR}, crisp off-white editorial gallery background with bold diagonal graphic ink brush strokes, subtle original tournament emblem watermark, clean typography zones with bold condensed name "{CHARACTER_NAME}" and subtitle "{TITLE_OR_COUNTRY}". Studio lighting, crisp materials, clean readable silhouette. Original design, no existing franchise characters or logos.
```

### 템플릿 C — 전투용 상반신 캐릭터 스프라이트 (Godot 씬 삽입용)

`codex-image` 사용 시 `--transparent` 옵션을 함께 적용한다.

```text
Original semi-realistic stylized anime game character bust-to-waist battle sprite for World Match: Puzzle Fighters, matching the editorial streetwear illustration style.

Character: {CHARACTER_NAME} ({COUNTRY}, {PROFESSION}), {OUTFIT_AND_PROPS}, {POSE_AND_EXPRESSION} (e.g., idle confident smirk / attacking dynamic swing / hit comedic shock / victory celebration). Crisp cel-assisted 3D semi-realistic shading, clean outer silhouette, vibrant {PRIMARY_COLOR} and {ACCENT_COLOR} palette, high readability at mobile scale.

Isolated character only on a completely transparent background (alpha 0). No backdrop, no text, no brush strokes, no UI elements, no drop shadow outside the silhouette.
```

### 템플릿 D — 비전투 화면 (국가 선택 / 월드투어 / 결과 화면)

```text
Full-bleed vertical mobile game UI screen (1024x1536 portrait, NO phone bezel) for World Match: Puzzle Fighters — {SCREEN_PURPOSE} (e.g., Country Selection / World Tour Map / Victory Screen).

Strictly match the Editorial Street Poster design system: gallery off-white primary canvas (#F6F5F0), editorial charcoal ink panels (#15171E), diagonal royal-purple (#6D28D9) and championship-gold (#F59E0B) graphic brush strokes, angled geometric cards and buttons, condensed bold uppercase headers, generous breathing room, and high-contrast readable labels. No generic purple-blue startup gradients, no cluttered pills, no gibberish text.
```

---

## 5. 생성 후 필수 QA 체크리스트

새 이미지를 채택하기 전에 아래 7항목을 확인한다. 하나라도 크게 어긋나면 해당 항목만 교정해 1회 재생성한다.

1. **비율 준수**: 전투 화면에서 캐릭터 영역이 전체 높이의 **약 1/4(22~26%)**을 넘지 않는가?
2. **스테이지 주인공**: 퍼즐 보드가 전체 높이의 **50% 이상**을 차지하며 시선을 압도하는가?
3. **보드 무결성**: 보드가 **8열 × 7행(56칸)**으로 빈 칸 없이 100% 채워져 있는가?
4. **블록 일관성**: 5종 블록 색-심볼(빨강 주먹 / 파랑 방패 / 초록 하트잎 / 노랑 번개 / 보라 별)이 정확하고, 특수 블록이 1×1 단일 칸 규격을 지키는가?
5. **팔레트·형태 통일**: 화이트 여백 + 차콜 프레임 + 보라/골드 브러시 스트로크 + 사선 컷 UI 언어가 유지되는가?
6. **텍스트 가독성**: 선수명, 수치, 스킬명, 스테이지명에 깨진 글자(gibberish)가 없는가?
7. **독창성**: `style-reference.png`의 기존 캐릭터·로고·이름이 복제되지 않았는가?

---

## 6. 금지 사항 (Don'ts)

- 프레젠테이션 목적이 아닌 일반 시안에서 스마트폰 베젤·여백으로 세로 화면 높이를 낭비하지 않는다.
- 캐릭터를 화면 30% 이상 크게 키워 퍼즐 보드가 작아지게 만들지 않는다.
- 보드 내부에 검은 빈 칸(missing tile)이나 2칸 이상 차지하는 특수 블록을 두지 않는다.
- 블록 5종의 색과 심볼을 임의로 바꾸거나 6번째 색을 섞지 않는다.
- 글래스모피즘, 과도한 네온 글로우, 둥근 젤리형 캐주얼 UI, 지나친 SD/치비 비율로 이탈하지 않는다.
