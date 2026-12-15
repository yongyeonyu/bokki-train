# 《BOKKI Train》 정통 전략게임 구조 & 16-Bit Pixel Noir 그래픽 에셋 바이블

> **절대 원칙 — 원작 100% 보존 + 전략적 명료성 극대화**
> 1. **규칙의 순수성 (Original Purity Contract)**: 모든 메인 모드(Classic 1983 · 1v1 랭크 · Duplicate Mirror · 데일리 3턴 필승 · Chase Rush · 12인 보스)는 **1983 원작 《Scotland Yard》 규칙을 단 한 줄도 변질시키지 않고 100% 유지**합니다. (주사위·전투·판타지 스킬 0%)
> 2. **전략 게임 UI/UX 혁신 (*Into the Breach* · *Letters from Whitechapel* · *Mr. Jack* 벤치마킹)**: 규칙을 복잡하게 덧칠하는 대신, **정보 시각화·작전 입안·티켓 경제 대시보드·정수 픽셀 시인성**으로 순수 전략의 깊이를 극대화합니다.

---

## 1. 유사 순수 전략게임 벤치마킹 & 《BOKKI Train》 전략 구조

| 벤치마크 게임 | 핵심 전략성 & UX 강점 | 원작을 훼손하지 않는 《BOKKI Train》 적용 방식 |
|---|---|---|
| **Letters from Whitechapel** | 주사위/카드 운 **0%**, 순수 도로 봉쇄·길목 차단(Chokepoint)과 수학적 반경 교차 추론 | **Duplicate Mirror 2-Leg**로 시작 배치 운까지 0% 소거. 환승 허브·절단점(Articulation Point) 통제력을 핵심 전략 지표화 |
| **Mr. Jack** | 완벽한 1v1 비대칭 심리전, 소거법(Elimination)과 **턴 순서(Tempo)** 장악 | **1v1 지휘관 듀얼**을 기본 경쟁 포맷으로 채택 — 형사 3~5명의 이동 순서를 전략적으로 조율해 길막과 포위망을 완성 |
| **Into the Breach** | **"Clarity > Complexity"** — 16비트 픽셀 UI의 극강 가독성, **이동 전 예고 투영(Telegraphing)**, 움직이는 미니 툴팁 | 1) **작전 입안 샌드박스(`Squad Staging`)**: 턴 확정 전 형사 전원의 이동을 고스트 화살표로 미리 배치해 포위망 빈틈 확인 후 일괄 실행<br/>2) **도달 반경 투영**: 역/형사 탭 시 1홉/2홉 택시·버스·지하철 통제선 즉시 표시<br/>3) **움직이는 2초 픽셀 툴팁**: `2x`, 블랙티켓, 수변 회랑, 형사 점유 규칙을 텍스트 대신 미니 픽셀 애니메이션으로 설명 |
| **Mini Metro** | 직관적 노선 색상 기하학, 최소 시각 노이즈, 촉각적 사운드 피드백 | 배경 지형을 낮은 채도(Noir Slate)로 억제하고 **교통 노선·역 3분할 배지·유닛 실루엣**만 고대비로 띄우는 시각 위계(Visual Hierarchy) 강제 |

### 1.1 모드 계층 분리 (원작 순수성 보호)
```mermaid
flowchart TB
    PURE["🏆 Tier 1 · 원작 1983 100% 순수 전략 (메인 왕도)<br/>Classic 1983 · 1v1 랭크 · Duplicate Mirror · 데일리 3턴 필승 · Chase Rush · 12인 보스"]
    OPT["🎭 Tier 2 · 아케이드 / 친선 변형 (명확히 격리 · 랭크 미반영)<br/>잔향 추격전(Echo Trail) · 특수 수사대(Squad) · 비경쟁 전술 아이템"]
    PURE -. "규칙 오염 0%" .- OPT
```

### 1.2 전략 게임 4대 전술 인터페이스 (원작 규칙 0% 변경)
1. **작전 입안 모드 (`SquadPlan` Staging)**: 1v1 지휘관 모드에서 형사 `D1..Dk`의 이동을 하나씩 확정하기 전에, 전체 분대의 예정 이동을 **고스트 점선 화살표**로 미리 그려보고 *"반월당과 청라언덕을 동시에 막았을 때 괴도 X가 빠져나갈 구멍이 없는지"* 확인한 뒤 **[작전 개시]** 버튼으로 원작 순서(`D1 → D2 → ...`)대로 순차 실행합니다.
2. **전쟁실 티켓 경제 HUD (`Ticket Conservation War Room`)**: 원작의 가장 깊은 전략 요소인 **"형사가 쓴 티켓은 괴도 X에게 귀속된다"**를 시각화. 형사 지하철 티켓 사용 전 *"이 이동으로 괴도 X 지하철 잔여량 `3 → 4` 증가"* 미세 경고를 표시해 자원 소모전(Attrition)을 체감시킵니다.
3. **지형 통제 & 수변 회랑 레이어 (`Chokepoint & Corridor Lens`)**: 원작 템스강(`108-115-157-194`)처럼 초보자가 놓치기 쉬운 **신천대로 / 광안대교 / 한강 수상택시** 진입 가능 지점을 괴도 X가 블랙티켓을 낼 때 은은한 붉은 수면 파동으로 환기합니다.
4. **터치 추리 보드 (`Detective Sketchpad`)**: 힌트 OFF 마스터 모드에서 전략가가 직접 지도 위에 `?`(의심), `✕`(소거), 예상 도주 벡터를 픽셀 초크로 기록하고, 종료 후 실제 괴도 X의 궤적과 겹쳐 복기합니다.

---

## 2. 16-Bit Pixel Noir 마스터 팔레트 & 4종 실시간 LUT

*Into the Breach*의 시인성 철학에 따라 **배경(명도 10~25%) < 노선(명도 45~65%) < 역 배지 & 말 & 전술 경고(명도 80~100%)**의 엄격한 명도 위계를 지킵니다.

### 2.1 기본 32색 마스터 팔레트 (`Midnight Rain` — 기본)
| 그룹 | 인덱스 | 용도 | Hex 코드 |
|---|---:|---|---|
| **Noir Terrain (배경)** | 0~5 | 심야 아스팔트 · 블록 · 등고선 · 외곽선 | `#0B0F1A` `#121826` `#1A2234` `#232E45` `#2F3D59` `#3E4F70` |
| **Water / Corridor (수변)** | 6~9 | 신천·한강·수영강 · 수면 쉼머 · 회랑 점선 | `#0D1F38` `#153257` `#1F4A7A` `#38BDF8` |
| **Transit Core (교통 3원색)** | 10~15 | 택시(앰버 2톤) · 버스(틸 2톤) · 지하철(크림슨/노선색) | `#F59E0B` `#FDE68A` `#14B8A6` `#5EEAD4` `#EF4444` `#FCA5A5` |
| **Metro Line Accents** | 16~19 | 대구 1호선(적) · 2호선(녹) · 3호선(황) · 대경선(청) | `#D93848` `#22C55E` `#EAB308` `#3B82F6` |
| **Detectives & Phantom** | 20~26 | 형사 5인 고유색 · 보비 네이비 · 괴도 X 퍼플/블랙 | `#F43F5E` `#06B6D4` `#10B981` `#F97316` `#A855F7` `#64748B` `#C084FC` |
| **Tactical UI & Ink** | 27~31 | 순백 하이라이트 · 종이 크림 · 골드(노출) · 검거 적잉크 · 장비 청잉크 | `#F8FAFC` `#E2E8F0` `#FACC15` `#DC2626` `#2563EB` |

### 2.2 4종 동적 팔레트 LUT (`lut_palettes.png`, `32×4` 픽셀 텍스처, `SKShader` 실시간 전환)
1. **Row 0 — `Midnight Rain` (기본)**: 딥 슬레이트 블루 야경 + 앰버/틸/크림슨 고대비.
2. **Row 1 — `Crimson Reveal` (노출 턴 `3·8·13·18·24`)**: 배경을 짙은 버건디/차콜로 전환 + 노출 지점 황금 서치라이트 강조.
3. **Row 2 — `Final 5 Turns` (20~24턴 막판 추격)**: 하이콘트라스트 네온 스틸 + 붉은 심박 비네팅.
4. **Row 3 — `Colorblind Safe` (Okabe-Ito 색각 보정)**: 적녹 색약에서도 100% 구분되는 블루/오렌지/스카이블루/마젠타 + 고유 도형 이중 코딩.

---

## 3. SpriteKit 렌더링 레이어 위계 (`zPosition` 명세)

| `zPosition` | 레이어명 | 포함 에셋 | 필터/셰이더 |
|---:|---|---|---|
| `0` | `terrainBase` | `512×512` Bayer 4×4 디더링 도시 지형 청크 | `.nearest` + LUT `SKShader` |
| `5` | `waterAnimated` | 신천·한강·바다 4프레임 픽셀 수면 반짝임 | `.nearest` |
| `10` | `landmarks` | `32×32` / `48×48` 도시 랜드마크 도트 실루엣 (83타워·반월당 등) | `.nearest` |
| `20` | `routesTaxi` | 택시 도로망 (2px 점선, 줌아웃 시 자동 페이드 LOD) | `.nearest` |
| `24` | `routesBus` | 버스 간선망 (3px 청록 픽셀 대시) | `.nearest` |
| `28` | `routesSubway` | 도시철도 노선 (4px 고유색 + 1px `#0B0F1A` 외곽선, 45°/90° 코너) | `.nearest` |
| `32` | `routesCorridor` | 괴도 X 전용 수변/급행 회랑 (애니메이션 물결 대시) | `.nearest` |
| `40` | `tacticalOverlay` | `BeliefSet` 후보 파동 · 1~2홉 도달 투영 · `SquadPlan` 고스트 화살표 | Additive Pulse |
| `50` | `stationBadges` | `24×24` / `32×32` 3분할 정거장 배지 + 역 번호 픽셀 폰트 | `.nearest` |
| `55` | `sketchpadLayer` | 유저가 직접 찍은 `?` 핀 · `✕` 소거 · 예상 경로 점선 | `.nearest` |
| `60` | `pawns` | `24×32` 형사/보비/괴도 X 스프라이트 + 발밑 픽셀 그림자 | `.nearest` |
| `70` | `vfxEffects` | 빗방울 `SKEmitterNode`, 노출 서치라이트, 붉은 목격 핑, 검거 플래시 | Additive |
| `80` | `worldTooltips` | 선택 역 이름표, 티켓 소모 예고 배지, 스쳐 지나감(`Near-Miss`) 마커 | `.nearest` |
| `95` | `postProcess` | 미세 CRT 스캔라인 + 야경 비네팅 (설정에서 토글 가능) | `SKShader` |

---

## 4. 전체 그래픽 에셋 인벤토리 (제작 명세 총괄표)

모든 에셋은 **1px 다크 아웃라인(`#0B0F1A`) · 정수 픽셀 크기 · `.nearest` 필터 · Texture Atlas 패킹**을 준수합니다.

### 4.1 정거장 배지 시트 (`station_badges_sheet.png`)
- **규격**: 셀당 `24×24` px (메가 환승 허브 `32×32` px), 7개 교통 조합 × 5개 전술 상태 = **35스프라이트**.
- **교통 조합 (7종 — 색각 이상 대응 도형 이중 코딩)**:
  1. `taxi_only`: 상단 원형 · 앰버 단색 (`●`)
  2. `taxi_bus`: 상단 앰버 / 하단 틸 2분할 (`◐`)
  3. `taxi_subway`: 상단 앰버 / 하단 크림슨 2분할 + 다이아 코너 (`◆`)
  4. `taxi_bus_subway`: **3분할 링** (좌상 앰버 · 우상 틸 · 하단 크림슨 + 중앙 번호창)
  5. `corridor_dock`: 3분할 + 하단 물결/회랑 블루 앵커 배지 (`⚓`)
  6. `mega_transfer`: `32×32` 이중 테두리(반월당·동대구역·서면·서울역 등)
  7. `start_card_hub`: 미세 황금 코너 리벳 (셋업 시 연출용)
- **전술 상태 (5종)**: `idle`, `reachable` (발광 테두리), `belief_candidate` (시안 점선 링), `revealed_alert` (크림슨+골드 경고 링), `staged_target` (에메랄드 작전 화살표 락온).

### 4.2 캐릭터 말(Pawn) & 애니메이션 시트 (`pawns_sheet.png`)
- **규격**: 셀당 `24×32` px (발밑 그림자 포함, 정거장 중앙 앵커 `(0.5, 0.25)`).
- **유닛 목록 (8종 × 4프레임 기본 사이클)**:
  - `detective_1` (크림슨 페도라 반장) · `detective_2` (시안 트렌치) · `detective_3` (에메랄드 스카프) · `detective_4` (앰버 캡) · `detective_5` (바이올렛 코트)
  - `bobby_1`, `bobby_2` (네이비 순찰모 보비 — 티켓 무제한 아이콘 `∞` 미세 표시)
  - `mrx_phantom` (흑백 누아르 실루엣 페도라 + 붉은 눈빛/깃, 상태: `idle_shadow`, `reveal_spotlight`, `black_glitch`, `double_afterimage`)
- **동작 애니메이션**: `idle` (4f @ 6fps 미세 호흡/트렌치 흔들림), `move_hop` (4f @ 16fps 포물선 점프 + 먼지/스파크), `arrest_slam` (6f @ 15fps 검거 섬광), `stuck` (2f @ 4fps 땀방울 아이콘).

### 4.3 티켓 · 트래블 로그 · 추리 스케치패드 시트 (`tickets_and_markers_sheet.png`)
- **규격**: 셀당 `16×16` px (2×/3× 정수 확대).
- **포함 아이콘 (16종)**:
  - 이동 티켓 5종: `ticket_taxi` (노랑 택시), `ticket_bus` (청록 버스), `ticket_subway` (적색 지하철), `ticket_black` (흑금 `?` 기밀권), `ticket_double` (황동 `2×` 더블무브)
  - 로그 프레임 3종: `slot_normal`, `slot_reveal_gold` (3·8·13·18·24턴 황금 리벳), `slot_current_pulse`
  - 추리 스케치패드 5종: `pin_suspect` (`?` 노랑 초크), `pin_eliminated` (`✕` 적색 소거), `pin_corridor_warn` (수변 경고), `arrow_staged` (고스트 작전 화살표), `near_miss_spark` (스쳐 지나감 섬광)
  - 등급 배지 3종: `grade_brilliant` (`!!` 시안), `grade_best` (`!` 그린), `grade_blunder` (`??` 레드)

### 4.4 공식 도장(Stamps) & 결과 인장 시트 (`stamps_sheet.png`)
- **규격**: 셀당 `64×32` px, 4프레임 잉크 스탬프 타격 연출(스케일 1.4→1.0 + 미세 잉크 비산).
- **포함 도장 (6종)**:
  1. `stamp_arrested_red` — **`ARRESTED`** (순수 1983 검거 적색 도장)
  2. `stamp_aided_blue` — **`AIDED`** (전술 장비 사용 검거 청색 도장)
  3. `stamp_escaped_black` — **`ESCAPED`** (괴도 X 탈출 흑색 봉랍)
  4. `stamp_brilliant` — **`BRILLIANT !!`** (묘수 인장)
  5. `stamp_blunder` — **`BLUNDER ??`** (치명 실수 인장)
  6. `stamp_classified` — **`TOP SECRET`** (비공개 턴 기밀 봉인)

### 4.5 인물 초상화 & 보스 도감 시트 (`portraits_sheet.png`)
- **규격**: 셀당 `48×48` px (수사국장 복기 카드 · 12인 보스 도감 · 랭크 프로필).
- **1차 제작 세트 (6종)**:
  1. `chief_neutral` (김 반장 — 기본 무표정/파이프)
  2. `chief_impressed` (김 반장 — `!!` 묘수 감탄)
  3. `chief_shocked` (김 반장 — `??` 블런더 경악)
  4. `mrx_portrait` (괴도 X — 어둠 속 페도라와 안경 광택)
  5. `detective_lead` (플레이어 형사 지휘관)
  6. `boss_sincheon_ghost` (대구 보스 — 신천대로의 유령)
- *(시즌 확장)*: 부산·서울·광주·대전 보스 11인 초상화 추가 (동일 `48×48` 규격).

### 4.6 한국 도시 랜드마크 시트 (`landmarks_daegu_sheet.png` 등 도시별 1장)
- **규격**: 셀당 `32×32` px (주요 랜드마크 `48×48` px), 배경 채도 40% 억제 + 야경 창문 미세 점등.
- **대구 1차 세트 (6종)**: `lm_83tower` (83타워), `lm_banwoldang` (반월당 메트로 돔), `lm_suseong_lake` (수성못 수변 정자), `lm_dongdaegu_ktx` (동대구역 KTX 고속열차), `lm_sincheon_bridge` (신천교 아치), `lm_monorail` (3호선 지상 모노레일 교각).

### 4.7 9-Slice 픽셀 UI 프레임 & 오디오/햅틱 매핑
- **9-Slice UI (`ui_chrome_9slice.png`)**: 수사 서류철 패널(다크 슬레이트 + 1px 코너 볼트), 티켓 바 슬롯, 피셔 체스 시계, 엔트로피 미터 바, 6축 레이더 배경 그리드.
- **8-Bit Noir Foley & `CoreHaptics` 동기화**:
  - 이동 선택: 짧은 픽셀 클릭(`UIImpactFeedbackGenerator(.light)`)
  - 지하철 탑승: 2음 지하철 발차 차임 + 미세 진동
  - 블랙티켓 발동: 저음 노이즈 글리치 + 무거운 탭
  - 노출 턴 (`3·8·13·18·24`): 서치라이트 스위치 찰칵 + 붉은 핑 레이더음 + 이중 햅틱
  - 검거 성공: 도장 쾅! 타격음 + `.heavy` 햅틱 + 8-Bit 누아르 팡파르

---

## 5. 자동화 픽셀 에셋 빌드 파이프라인 (`Tools/build-pixel-assets.py`)

수작업 도트(Aseprite) 교체 전에도 앱과 프리뷰에서 **100% 일관된 16-Bit Pixel Noir 규격의 실제 PNG 스프라이트 시트와 대구 픽셀 지형 타일**을 즉시 빌드하고 검증할 수 있도록 결정론적 파이프라인을 구축합니다.
- **출력 경로**: `Packages/BOKKIKit/Sources/BOKKIPixelRenderer/Resources/Assets/`
- **교체 호환성**: 추후 도트 아티스트가 Aseprite로 동일 파일명·동일 셀 규격(`24×24`, `24×32`, `48×48`, `64×32`)으로 덮어쓰기만 하면 코드 수정 **0줄**로 즉시 반영됩니다.
