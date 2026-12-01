# 05. 아트 디렉션

## 스타일 참고 이미지

![사용자 제공 스타일 참고 이미지](../images/style-reference.png)

> 확정된 전투 화면 UI·레이아웃·컬러 토큰 및 복붙용 이미지 생성 프롬프트 지침은 [07. 비주얼 스타일 및 이미지 생성 지침](07-visual-style-guide.md)을 따른다.

사용자가 제공한 이미지의 시각적 방향을 참고하되 기존 캐릭터, 로고, 의상, 이름을 그대로 재현하지 않는다. 새로운 독창적인 세계 대회 선수 디자인을 제작한다.

## 핵심 스타일

**글로벌 코믹 배틀 + 프리미엄 캐릭터 포스터**

설정은 유쾌하고 황당하게, 비주얼은 멋있고 세련되게, 연출은 과장되고 통쾌하게 구성한다. 이전 SD 중심의 3D 카툰 제안은 최신 참고 이미지에 맞춰 세미리얼 방향으로 변경한다.

| 요소 | 가이드 |
|---|---|
| 인체 | 사실적인 비율에 가까운 스타일라이즈드 인체, 길고 시원한 실루엣 |
| 얼굴 | 매력적인 세미리얼 애니메이션풍, 캐릭터별 개성 있는 표정 |
| 의상 | 스트리트 패션, 스포츠 유니폼, 직업별 소품, 테크웨어 혼합 |
| 디테일 | 패치, 태그, 체인, 벨트, 하네스, 가상 브랜드 로고 |
| 헤어 | 기억하기 쉬운 실루엣과 개성 |
| 색상 | 메인 컬러 1개, 보조/강조 컬러 중심의 명확한 아이덴티티 |
| 렌더링 | 입체적인 조명, 정교한 소재, 선명한 색 대비 |
| 배경 | 밝은 여백, 브러시 스트로크, 심볼, 그래픽 패턴 |
| 타이포 | 대형 이름, 소속, 별칭, 번호, 슬로건, 가로·세로 조합 |
| 포즈 | 전신 또는 3/4 구도의 당당하고 역동적인 포즈 |

국가 문화는 소품과 배경으로 자연스럽게 표현. 고정관념, 지나친 SD, 아동용 단순화, 과도하게 어두운 톤, 실사 AAA풍은 피한다.

## 국가별 비주얼 방향 (제안)

| 국가 | 팔레트 | 패션 및 소품 |
|---|---|---|
| 한국 | 보라, 흰색, 노랑/네온 포인트 | 스트리트, 한글 패치, 직업 소품 |
| 미국 | 레드, 블루, 화이트 | 스포츠 스트리트웨어, 가상 스폰서 |
| 일본 | 블랙, 시안, 네온 핑크 | 아케이드 테크웨어, 컨트롤러 |
| 프랑스 | 민트, 크림, 골드 | 패션과 파티시에 유니폼 결합 |
| 브라질 | 그린, 옐로, 블루 | 스트리트 스포츠, 축구공 |
| 인도 | 미정 | 개발자, 전자기기, 개인적 패션 |

색상은 캐릭터 개별 제안이며 국적에 따른 능력이나 성격 고정 규칙이 아니다.

## 에셋 계층

1. 대표 포스터: 캐릭터 선택, 상세, 획득, 이벤트 배너에 사용. 최고 품질.
2. 전투 스프라이트: 하프바디 또는 전신, 포스터의 실루엣과 의상 유지. 표정과 모션 중심으로 단순화.
3. 경량 초상화/아이콘: 프로필, 랭킹, 팀 편성. 작은 크기 가독성 우선.

## 이미지 생성 공통 프롬프트 (이번 패키지에 추가한 초안)

```text
Original adult international puzzle tournament fighter, premium semi-realistic stylized anime game character illustration, polished three-dimensional rendering, expressive distinctive face, natural elongated anatomy, fashionable contemporary streetwear mixed with profession-specific sports uniform, fictional embroidered patches and accessories, clear iconic silhouette, strong primary and accent colors, confident dynamic full-body pose, bright white editorial poster background with bold graphic brush strokes and original emblem, clean typography zones, dramatic yet readable studio lighting, humorous personality with stylish heroic presentation. Original design, no existing character or franchise logos.
```

변수: 이름 / 출신 국가 / 직업 / 성격 / 대표 색상 / 헤어 / 의상 / 시그니처 소품 / 포즈 / 필살기 / 포스터 문구. 캐릭터 시트 확정 후 변수 고정. 정확한 포스터 문구는 별도 UI 또는 디자인 작업으로 배치하는 편이 안정적이다.

전투 스프라이트 제작 시에는 동일 캐릭터 레퍼런스를 사용하고 배경과 타이포를 제거한다. 기본 대기, 공격, 피격, 방어, 스킬, 필살기, 승리, 패배 포즈를 준비한다. 코믹한 표정과 타격 반응은 캐릭터의 매력을 해치지 않도록 조절한다.
