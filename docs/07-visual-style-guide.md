# 07. 비주얼 스타일 및 이미지 생성 지침 (Pop-Anime Championship Arena)

이 문서는 **World Match: Puzzle Fighters**의 모든 캐릭터, 스타디움 배경, UI, 퍼즐 블록을 첨부된 공식 참고 이미지와 **동일한 팝 애니메이션 월드 챔피언십 스타일**로 일관되게 생성하기 위한 실행 지침이다.

---

## 1. 공식 기준 레퍼런스 (모든 생성 시 필수 참조)

1. **캐릭터 선택 / 포디움 / 전신 캐릭터 기준**: [style-ref-character-select.jpg](../images/references/style-ref-character-select.jpg)
2. **전투 화면 / 보드 / HUD / 블록 기준**: [style-ref-battle.jpg](../images/references/style-ref-battle.jpg)

---

## 2. 컬러 토큰 및 UI 언어

### 코어 팔레트

| 역할 | 컬러명 | HEX 가이드 | 용도 |
|---|---|---|---|
| 메인 아레나 핑크 | Neon Showdown Magenta | `#E11D74` ~ `#EC4899` | 상단 배너, 네온 무대 바닥, 이름표 필, 공격 스킬 버튼 |
| 서브 아레나 시안 | Electric Arena Cyan | `#06B6D4` ~ `#0EA5E9` | 좌/우 사이드 포디움, 플레이어 HP 바, 방어 스킬 버튼 |
| 챔피언 골드 | Championship Yellow Gold | `#FACC15` ~ `#F59E0B` | 중앙 메인 포디움, `SELECT YOUR REPRESENTATIVE` / `YOUR TURN` 배너, 메인 CTA 버튼, 보드 테두리, 월계관 |
| 나이트 스타디움 | Deep Arena Indigo | `#1E1B4B` ~ `#312E81` | 밤하늘·스타디움 구조물·어두운 퍼즐 보드 배경(`#1B162C`) |
| 굵은 잉크/외곽선 | Crisp Comic Ink | `#23112B` ~ `#140B1F` | 캐릭터 외곽선, 버튼·타이포 스트로크 |

### UI 형태 규칙
- **글로시 라운드 필 (Glossy Rounded Pill)**: 상단에 부드러운 화이트 하이라이트 광택이 들어간 둥근 캡슐형 버튼·네임플레이트 사용.
- **황금 월계관 (Golden Laurel Wreaths)**: 네임플레이트 양옆, HP 바 모서리, 챔피언십 배너에 배치해 "세계 대회" 격식을 강조.
- **기울어진 이탤릭 볼드 타이포 (Skewed Condensed Bold Italic)**: 강렬한 어두운 외곽선(outline)과 드롭 섀도로 밝은 배경에서도 완벽한 가독성 확보.

---

## 3. 화면별 레이아웃 규격

### A. 캐릭터 선택 화면 (`player_select`)
- **상단 (~14%)**: `PUZZLE SHOWDOWN` 로고 + 노란 사선 배너 `SELECT YOUR REPRESENTATIVE`
- **중앙 3단 포디움 스타디움 (~58%)**:
  - 배경: 스포트라이트·관중 실루엣·개최 도시 랜드마크가 있는 네온 스타디움
  - 중앙: 선택된 대표 선수 전신(대형) + 빛나는 **황금 중앙 포디움** & 수직 광선
  - 좌/우: 인접 대표 선수 전신(중형) + 빛나는 **시안 사이드 포디움**
  - 좌/우 끝: 글로시 마젠타+골드 화살표 버튼(`◀` / `▶`)
- **하단 네임플레이트 & CTA (~28%)**:
  - 페이지네이션 점 (`○ ○ ● ○ ○`)
  - 황금 월계관 + 글로시 핫핑크 네임플레이트 (`[국기] 선수명 / 국가명`)
  - 초대형 글로시 옐로-골드 CTA 필 버튼 (`🌐 START WORLD TOUR >>`)

### B. 전투 화면 (`battle`)
- **상단 HUD (~12%)**: `PUZZLE SHOWDOWN` 로고 + 좌측 시안 아군 HP 바 / 중앙 `VS` / 우측 마젠타 적군 HP 바 (양끝 월계관)
- **캐릭터 아레나 (~23%)**: 스타디움 배경 위 활기찬 상반신 캐릭터(콤보·피격 리액션)
- **8×7 퍼즐 보드 (~48%)**: 밝은 골드 테두리의 딥 퍼플-차콜 보드 + 고광택 5종 심볼 젬
- **하단 턴 & 스킬 (~17%)**: 노란 `YOUR TURN` 배너 + 글로시 핫핑크(공격/스킬) & 시안-틸(방어/필살기) 필 버튼

---

## 4. 에셋 유형별 복붙용 프롬프트 템플릿

> 모든 이미지 생성 시 반드시 `images/references/style-ref-character-select.jpg` 또는 `images/references/style-ref-battle.jpg`를 함께 참조한다.

### 템플릿 1 — 전신 대표 선수 스프라이트 (투명 배경 RGBA, `1024 × 1536`)

```text
Full-body isolated 2D anime game character illustration matching the exact art style of 'images/references/style-ref-character-select.jpg' (vibrant pop-anime sports championship style, crisp dark ink outlines, bright glossy cel-shading, expressive joyful energetic face, dynamic 6.5-to-7 head athletic proportions).

Character: {CHARACTER_NAME} ({COUNTRY_NAME} representative, {GENDER}, {PROFESSION_PERSONALITY}). Wearing a stylish contemporary {COUNTRY_COLORS} national sports tracksuit jacket and matching track pants with crisp white stripes, a small {COUNTRY_FLAG} patch on the chest, athletic sneakers, and subtle {SIGNATURE_ACCESSORY_OR_PROP}. Dynamic confident standing pose from head to sneakers: {POSE_DESC} (e.g., cheerful fist-pump victory pose / confident arms-crossed grin).

Create a PNG with a true transparent background (alpha 0 everywhere outside the character silhouette). NO podium, NO stadium background, NO text, NO checkerboard, NO drop shadow outside the character.
```

### 템플릿 2 — 캐릭터 선택용 스타디움 배경 (`1024 × 1536`, 캐릭터/텍스트 없음)

```text
Full-bleed vertical mobile game background illustration (1024x1536) matching the exact vibrant pop-anime World Championship arena aesthetic of 'images/references/style-ref-character-select.jpg'.

Scene: Illuminated night World Championship stadium arena in {CITY_LANDMARK} (e.g., Tokyo Tower with glowing cherry blossoms / Seoul Namsan Tower & lanterns), vibrant neon magenta-pink, electric cyan, and golden stadium spotlights beaming down, cheering crowd silhouettes in the stands, shiny neon-pink and cyan stage floor with perspective lines. In the lower-center foreground, place THREE glowing circular stage podiums: one large glowing GOLD spotlight podium in the center with warm vertical light beams, and two slightly smaller glowing CYAN circular podiums on the left and right.

EMPTY STAGE ONLY: NO characters, NO people on the podiums, NO UI buttons, NO arrows, NO text, NO logos, NO banners with letters. Clean empty arena ready for Godot UI compositing.
```

### 템플릿 3 — 전투 화면 경기장 배경 (`1024 × 1536`, 보드/UI 없음)

```text
Full-bleed vertical mobile game battle arena background (1024x1536) matching 'images/references/style-ref-battle.jpg'. Vibrant pop-anime World Championship stadium set in {CITY_LANDMARK}, dazzling magenta-pink and electric-cyan stadium lights, glowing spotlights, cheering crowd silhouettes, and colorful neon arena floor. NO characters, NO puzzle board, NO HUD, NO text.
```

### 템플릿 4 — 고광택 퍼즐 블록 심볼 아이콘 (`256 × 256`, 투명 배경 RGBA)

```text
Single glossy 2D mobile match-3 puzzle gem icon matching the exact juicy pop-anime style of 'images/references/style-ref-battle.jpg': bold dark outline, rich saturated gradient, crisp white specular shine highlights, immediate silhouette readability at small mobile size.
Icon subject: {GEM_SUBJECT} (e.g., vibrant pink glossy heart / golden-yellow 5-point star / electric-blue water drop / fresh green leaf / faceted purple diamond crystal / bright orange flame).
True transparent background (alpha 0). Centered icon only, no grid box, no text.
```

---

## 5. 생성 후 필수 QA 체크리스트

1. **화풍 일관성**: `style-ref-character-select.jpg` / `style-ref-battle.jpg`의 밝은 2D 팝 애니메이션 셀 셰이딩과 굵은 잉크 외곽선이 유지되는가?
2. **투명 배경 검증**: 캐릭터·아이콘 스프라이트가 실제 `RGBA` PNG이며 네 모서리 `alpha == 0`인가?
3. **배경 클린도**: 스타디움 배경에 잘못 생성된 글자(gibberish)나 불필요한 캐릭터가 섞이지 않았는가?
4. **국가 아이덴티티**: 트랙수트 컬러·국기 패치·도시 랜드마크가 해당 참가국과 자연스럽게 어울리는가?
5. **가독성**: 모바일 세로 화면(`720 × 1280`)과 와이드 화면(`980 × 1280`) 모두에서 캐릭터·네임플레이트·버튼이 선명하게 읽히는가?
