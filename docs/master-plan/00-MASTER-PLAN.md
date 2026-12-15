# 《BOKKI Train》 종합 마스터 플랜 (Master Plan v2.0)

> **문서 체계**
> - **[00-MASTER-PLAN.md](./00-MASTER-PLAN.md)** — 제품 비전, 코어 루프, 전체 시스템/클라이언트 아키텍처, Phase 0~5 상세 WBS, KPI 및 리스크 관리 *(현재 문서)*
> - **[01-BRAIN-GAME-DESIGN.md](./01-BRAIN-GAME-DESIGN.md)** — 1983 원작 규칙 수학적 정형화, 베이지안·엔트로피 추리 엔진, 데일리 필승 퍼즐, 6축 두뇌 프로파일, Duplicate Mirror 랭크전, 그랜드마스터 AI
> - **[02-ONLINE-ARCHITECTURE.md](./02-ONLINE-ARCHITECTURE.md)** — Cloudflare Edge(Workers + SQLite DO + D1 + R2 + APNs) 치팅 방지 멀티플레이, Zero-Knowledge 투영 게이트, 실시간/비동기 듀얼 템포, Glicko-2 매치메이킹, 리플레이/인프라 원가
> - **[03-MONETIZATION-PAYMENT-SYSTEM.md](./03-MONETIZATION-PAYMENT-SYSTEM.md)** — Zero-Ads + FairPlaySeal 0% P2W 수익화, 초저가 월 ₩1,100 온라인 패스, StoreKit 2 + JWS 서버 검증, D1 복식부기 원장, ASSN v2 웹훅 상태 머신, App Store 심사 체크리스트
> - **[04-BENCHMARK-AND-FUN-DESIGN.md](./04-BENCHMARK-AND-FUN-DESIGN.md)** — 1983 원작·공식 디지털 앱·Master/Sherlock·Mind MGMT·Whitehall·Chess.com·GeoGuessr 전방위 벤치마킹 & 구독급 6대 킬러 재미 루프 (`Chase Rush`, `Retry My Blunder`, 주간 30인 리그, 12인 보스 AI, 월간 사건 파일, `Detective Sketchpad`)
> - **[05-STRATEGY-AND-ASSET-BIBLE.md](./05-STRATEGY-AND-ASSET-BIBLE.md)** — 원작 100% 보존 정통 전략게임 구조(*Into the Breach* · *Whitechapel* · *Mr. Jack*) & 16-Bit Pixel Noir 전체 그래픽 에셋 바이블
> - **[06-FAN-VOICE-AND-PHASED-RELEASE.md](./06-FAN-VOICE-AND-PHASED-RELEASE.md)** — 오리지널 팬덤 리뷰 종합 반영 & **확정 4단계(5밴드) 상용화 출시 로드맵(Stage 1 무료 → Stage 2 무료+IAP → Stage 3 유료 앱 → Stage 4 월 정액)** + `AppTransaction.originalAppVersion` 파운더 보호
> - **[07-DIFFICULTY-5TIER-PLAYTEST-BIBLE.md](./07-DIFFICULTY-5TIER-PLAYTEST-BIBLE.md)** — 전문가 3인 합동 5단계 치팅 0% AI 설계 & 대구 100노드 1,500판 실전 5×5 튜닝 바이블
> - **[08-REAL-GIS-PIXEL-MAP-PIPELINE.md](./08-REAL-GIS-PIXEL-MAP-PIPELINE.md)** — 실측 지형(DEM)·도로/수계(OSM)·실제 철도(KRIC) 기반 **16-Bit Pixel Noir 전국 도시 지도 에셋 제작 마스터 계획**
> - **[09-FREE-AUDIO-AND-ASSET-SOURCING-PLAN.md](./09-FREE-AUDIO-AND-ASSET-SOURCING-PLAN.md)** — 상용 합법 **무료 사운드(BGM·18종 SFX·`AVAudioEngine` 3-Stem) & 무료 한글 픽셀 폰트·CC0 픽셀 에셋** 소싱·팔레트 통일 적용 계획
> - **[10-FIRST-TIME-TUTORIAL-GAME.md](./10-FIRST-TIME-TUTORIAL-GAME.md)** — 입문자 무설명서 **60초 12역 반월당 3턴 튜토리얼 게임(〈사건 0호〉)** 설계 및 실전 브릿지
> - **[11-PHASE-BY-PHASE-COMPLETE-SPEC.md](./11-PHASE-BY-PHASE-COMPLETE-SPEC.md)** — ⭐ **페이즈별(Phase 0 → Phase 4) 전체 게임 설계 총정리 마스터 블루프린트**
> - **[12-AI-VS-HUMAN-AGENT-ARENA.md](./12-AI-VS-HUMAN-AGENT-ARENA.md)** — 🤖 **〈멀티 AI 아레나〉 — 무료 로컬 알고리즘 vs 유료 BYO-A 전용(본인 API 키·Ollama·커스텀 MCP/Webhook 에이전트) 다중 좌석 연동·실시간감 5법·정보 창 DTO·동료 협동·AI 대리·관전 설계서**
> - **[13-IP-COMPLIANCE-AND-TERMINOLOGY-CLEANUP.md](./13-IP-COMPLIANCE-AND-TERMINOLOGY-CLEANUP.md)** — 🛡️ **IP 컴플라이언스 & 독자 브랜드·용어 일괄 클린업 기준서** (상표/트레이드 드레스 리스크 0% 치환표 & App Store 5.2.1 제출 게이트)
> - **[14-ULTIMATE-EXPERIENCE-APP-AND-AI-MAXIMIZATION.md](./14-ULTIMATE-EXPERIENCE-APP-AND-AI-MAXIMIZATION.md)** — 🔥 **궁극의 4대 기둥 게임 경험 설계서** (오리지널 순수 감성 × 극한·변칙 × iOS 앱 초격차 6대 기능 × 멀티 AI 극대화 7대 킬러 아이디어)
> - **[15-APPLE-WATCH-AND-EXPERT-AUDIT-FIXES.md](./15-APPLE-WATCH-AND-EXPERT-AUDIT-FIXES.md)** — ⌚ **전문가 4인 전수 감사 수정록 · 신규 4단계 출시 순서(`무료→무료+IAP→유료 앱→월정액`) · Apple Watch 연계 아키텍처**
> - **[16-REALTIME-AGENT-AND-DAEGU-DEPTH.md](./16-REALTIME-AGENT-AND-DAEGU-DEPTH.md)** — ⚡ **실시간감 설계(LLM 지연 덮기 5법) · BYO-A 보안·정보 창 원칙 · 대구 지형 규칙(모노레일/지하상가/골목/개방공간/산) · 하이라키 확대 구조 · 마케팅 순서** (2026-12-15 대표 논의 정리)
> - **[../AI-HANDOFF-MASTER-SPEC-FOR-EXTERNAL-REVIEW.md](../AI-HANDOFF-MASTER-SPEC-FOR-EXTERNAL-REVIEW.md)** — 📋 **외부 AI 교차 검증용 초상세 통합 개발 명세서 + 페이즈별 구현 단계표**

---

## 1. 제품 비전 및 포지셔닝

### 1.1 핵심 정체성
**《BOKKI Train》**은 정통 **비대칭 불완전 정보 추리(Hidden Movement Deduction)** 메커니즘을 한국 전국 도시철도·버스·택시·고유 수변 회랑 위에 **16-Bit Pixel Noir** 감성으로 독자 구축하고(단일 앱 내 **`클래식 대구`** + **`대구 커스텀`** 2룰 지원), 이를 **두뇌 스포츠 × 유료 BYO-A 멀티 에이전트 아레나**로 확장하는 iOS / iPadOS / watchOS 유니버설 앱입니다.

| 차원 | 일반 보드게임 앱 | 《BOKKI Train》의 차별화 |
|---|---|---|
| **게임성** | 운과 감에 의존하는 단발성 추격전 | **베이지안 사후확률 · 정보 이득(EIG) · 100% 수학적 확정 검거(Forced Mate-in-N)** 기반 정통 두뇌 추리 |
| **복기/성장** | 승패 결과만 표시 | Chess.com Game Review 수준의 **턴별 정확도(%) · 최선의 수(!!) · 블런더(??) · 6축 두뇌 프로파일** 제공 |
| **경쟁 공정성** | 시작 위치 운빨 + 과금 아이템 | **2레그 Duplicate Mirror 랭크전(운 0%)** + **Classic/Ranked 0% P2W(FairPlaySeal)** + **Zero-Ads** |
| **확장성** | 하드코딩된 단일 맵 | **데이터 주도 `CityPack`** — 대구(무료) → 부산 → 서울 클래식(72) → 수도권(199) → 광주 → 대전 무코드 확장 |
| **비주얼** | 흐릿한 벡터 맵 또는 무거운 3D | **SpriteKit + Metal 정수 픽셀 스냅 16-Bit Pixel Noir** (35MB 이하, 60/120Hz, 배터리 최저 소모) |

### 1.2 타겟 오디언스 & 핵심 가치 루프
1. **매일 5분 두뇌 워밍업 유저 (Daily Ritual)**: 출퇴근길 지하철에서 *"오늘의 3턴 필승 검거(Daily Deduction)"* 1판 해결 → 스트릭 유지 + 전국 백분위 비교.
2. **정통 보드게임·추리 마니아 (Deep Mastery)**: 원작 1983 규칙 100% 그대로 힌트 OFF 솔로/온라인 대전 → 경기 후 엔진 복기로 자신의 추론 F1-Score와 엔트로피 절감 효율 분석.
3. **친구·커뮤니티 파티 플레이어 (Social & Async)**: **월 ₩1,100 온라인 패스** 구독자가 방 코드/딥링크로 즉시 개설. 비구독 친구도 월 3회 게스트 초대권으로 체험 합류 가능. 실시간(15분) 또는 비동기(24시간 턴, APNs + Live Activity) 선택.
4. **철도·지역 덕후 (Korean Rail Aesthetic)**: 대구 신천대로·반월당, 부산 광안대교·서면, 서울 한강 수상택시·2호선 순환 등 한국 도시의 실제 철도·지형 위에서 펼쳐지는 누아르 추격전.

```mermaid
flowchart LR
    A["출퇴근 5분<br/>데일리 3턴 필승 퍼즐"] --> B["실력 측정<br/>6축 두뇌 리포트 & 복기"]
    B --> C["온라인 심리전<br/>실시간/비동기 랭크 & Mirror전"]
    C --> D["전국 도시 확장<br/>대구→부산→서울→광주→대전"]
    D --> E["커뮤니티/리플레이 공유<br/>호스트 맵 공유 & 친구 초대"]
    E --> A
```

---

## 2. 클라이언트 & 전체 시스템 아키텍처

### 2.1 모노레포 & Swift Package 모듈 경계
모든 핵심 도메인 로직을 플랫폼 독립적인 **Pure Swift 6 패키지(`Packages/BOKKIKit`)**로 격리하여, iOS/iPadOS 앱뿐만 아니라 서버 검증용 CLI(`bokki-pack-cli`), 10,000판 자가 밸런스 시뮬레이터, Swift Testing 단위 테스트가 **동일한 규칙 엔진 바이너리**를 공유하도록 설계합니다.

```text
BOKKI Train/
├── Packages/
│   └── BOKKIKit/
│       ├── Package.swift                  # Swift 6.0, strict concurrency enabled
│       ├── Sources/
│       │   ├── BOKKICore/                 # [Zero UI deps] 불변 게임 상태, Classic1983RuleSet, 티켓 보존 법칙
│       │   ├── BOKKIDeduction/            # Exact BeliefSet, HMM Bayesian Posterior, Shannon EIG, Quantum Oracle, 복기 엔진
│       │   ├── BOKKIAI/                   # IS-MCTS + Belief Alpha-Beta + Deception Policy (5단계 난이도)
│       │   ├── BOKKICityData/             # CityPack 스키마, Ed25519 서명 검증, CityGraphLinter, R2 다운로더
│       │   ├── BOKKIPixelRenderer/        # SpriteKit SKScene, 정수 픽셀 스냅 카메라, SKShader(Rain/CRT/LUT), 3분할 배지
│       │   ├── BOKKIMultiplayer/          # WSS/HTTPS 클라이언트, Optimistic UI, 오프라인 큐, Reconnect/Reclaim
│       │   └── BOKKIStore/                # StoreKit 2, JWS 검증 브릿지, EntitlementCache, FairPlaySeal 정책
│       └── Tests/
│           ├── BOKKICoreTests/            # 10,000판 퍼징, 티켓 보존 불변식, 2x 엣지케이스 전수 테스트
│           ├── BOKKIDeductionTests/       # Forced Mate-in-3 증명, HMM 정규화, F1/Brier 채점 검증
│           └── BOKKICityDataTests/        # 그래프 연결성, 이분/차수, 1,000판 승률 밸런스 게이트
├── Apps/
│   └── BOKKIApp/                          # iOS / iPadOS Universal SwiftUI Shell + Live Activity Widget Extension
├── Server/                                # Cloudflare Workers (TypeScript + Wrangler + D1 + DO + R2)
│   ├── src/
│   │   ├── gateway/                       # SIWA Auth, App Attest, Rate Limit, Router
│   │   ├── matchmaker/                    # MatchmakerDO (Glicko-2 Dual-ELO, Duplicate Mirror, Room Code)
│   │   ├── match-room/                    # MatchRoomDO (Authoritative Core, Projection Gate, Alarm, Bot Backfill)
│   │   ├── iap/                           # JWS Verifier, D1 Double-Entry Ledger, ASSN v2 Webhook, Consumption API
│   │   ├── daily-puzzle/                  # 매일 00:00 KST 퍼즐 배포 & 글로벌 리더보드
│   │   └── notifications/                 # APNs HTTP/2 Push & Live Activity Push-to-Update
│   └── migrations/                        # D1 SQLite 스키마 마이그레이션
├── Tools/
│   └── bokki-pack-cli/                    # GeoJSON→픽셀 타일 베이커, 그래프 린터, 밸런스 시뮬레이터, R2 퍼블리셔
└── docs/master-plan/                      # 설계 문서 (본 문서군)
```

### 2.2 기존 `TaptionTrain/` 자산 정리 및 전환 원칙
- **계승(전처리 입력으로만 사용)**: `TaptionTrain/Resources/`의 한국 행정구역 GeoJSON, KRIC 철도 데이터, `Scripts/build-*.py` 좌표 변환 로직.
- **완전 제거(Phase 2 전환 시)**:
  - `TaptionTrain/Integration/` 및 `Unity/` (앱 용량 60~120MB 절감, 콜드스타트 제거)
  - `TaptionTrain/Ads/` (Zero-Ads 정책 위반 요소 및 AdMob SDK 완전 삭제)
  - `TaptionTrain/Map/` (MapKit 의존 제거 → SpriteKit Pixel Noir로 전환)
  - `TaptionTrain/Realtime/`, `Tour/`, `Watch/` (열차 조회 앱 잔재 제거)
- **목표 앱 바이너리 지표**: 초기 설치 용량 **35MB 이하** (대구 팩 번들 포함), 콜드스타트 **0.8초 이하**, 60/120Hz 프레임 드랍 0%.
- **로컬라이제이션 정책 (2개 언어 전용)**: **한국어(`ko`) / 영어(`en`) 2개 언어만 지원** (`Localizable.xcstrings` 2열 고정, 비한국어 기기는 `en` 기본 폴백, 추가 다국어 번역·RTL 레이아웃 배제로 유지보수·심사·번들 용량 최소화). 모든 `CityPack` 역명(`nameKo`/`nameEn`)과 튜토리얼·김 반장 대사·스토어 문구는 `ko`/`en` 1:1 동시 관리.

### 2.3 16-Bit Pixel Noir 렌더링 & Universal UI 원칙
1. **정수 픽셀 스냅 (`Integer Pixel Snapping`)**:
   - 가상 픽셀 캔버스: 대구/광주/대전 `1024×1024`, 부산 `1280×1024`, 서울 199 `1280×1280` (16×16 타일).
   - 모든 텍스처 `.filteringMode = .nearest`. 핀치 줌 종료 시 물리 픽셀 배율 $k \in \{1, 2, 3, 4, 6\}$ 중 최근접 정수로 120ms 스프링 스냅해 도트 찌그러짐(mixels) 원천 차단.
2. **시인성 최우선 역 배지 (3분할 픽셀 컬러 코드)**:
   - 모든 노드는 `edges`로부터 자동 파생된 탑승 수단(🚕/🚌/🚇/🖤)을 **3분할 색상 밴드 + 고유 픽셀 도형(원/사각/다이아몬드)**으로 동시 표기해 색각 이상자도 100% 식별.
3. **실시간 팔레트 LUT 셰이더 (`32×4` 1D LUT)**:
   - `Midnight Rain`(기본) · `Crimson Reveal`(노출 턴 3·8·13·18·24) · `Final 5 Turns`(긴장감 상승) · `Colorblind High-Contrast`(접근성).
4. **Adaptive Universal Shell (iPhone vs iPad)**:
   - **iPhone (Compact)**: 풀스크린 픽셀 맵 + 상단 슬림 HUD(턴/노출 카운트다운/목격 포커싱 배지) + 하단 드래그 가능 Travel Log 드로어 & 티켓 바.
   - **iPad (Regular / Split View / Stage Manager)**: 좌측 70% 픽셀 맵 + 우측 30% 상시 도킹 **Detective Inspector** (24슬롯 Travel Log 도장판 + 실시간 티켓 장부 + 베이지안 마킹 메모장 + 복기 그래프).

---

## 3. 전국 도시철도 확장 팩 (`CityPack`) 마스터 전략

엔진 코드 수정 **0줄**로 전국 도시를 무심사 배포(Cloudflare R2 + Ed25519 서명)하기 위한 5대 거점 로드맵입니다.

| 순서 | 도시 (`cityId`) | 노드 / 엣지 규모 | 핵심 철도·도시 토폴로지 | 괴도 K 전용 회랑 (암행 패스) | 밸런스 목표 (형사 승률) | 출시 시점 |
|---:|---|---|---|---|---:|---|
| 1 | **대구** (`kr-daegu`) | 40(입문) / **100노드(정규)** | 1·2·3호선(모노레일)·대경선 · 반월당/청라언덕/명덕 중앙 삼각축 | **신천대로** (상동교↔수성못↔수성교↔신천교↔칠성↔침산↔엑스코) | 49~53% | 런칭 무료 |
| 2 | **부산** (`kr-busan`) | **128노드** | 1~4호선·동해선·김해경전철 · 산악 병목(만덕/황령) + 해안선 | **광안대교 & 수영강 페리** (자갈치↔이기대↔광안리↔해운대↔센텀) | 48~53% | 런칭 DLC 1 |
| 3 | **서울 클래식** (`kr-seoul-72`) | **72노드** | 도심 4대문·강남·여의도·2호선 순환 핵심 축 (15분 압축 명승부) | **한강 수상택시** (여의도↔노들↔이촌↔반포↔압구정↔뚝섬) | 48~52% | 런칭 DLC 2 |
| 4 | **수도권 마스터** (`kr-seoul-199`) | **199노드 (원작 동급)** | 1~9호선 + 2호선 대순환 + 신분당 + GTX-A 초장거리 급행 | **한강 수상택시 + 올림픽대로 급행 회랑** (마곡↔잠실 12거점) | 47~52% | 시즌 1 플래그십 |
| 5 | **광주** (`kr-gwangju`) | **64노드** | 1호선 직선축 + 2호선 대순환 링 (그리스 문자 $\Theta$ 형 대칭 구조) | **영산강 수변 회랑** (광주송정↔상무↔수완↔첨단) | 49~53% | 시즌 2 DLC |
| 6 | **대전** (`kr-daejeon`) | **64노드** | 1호선 + 2호선 수소트램 순환 + 충청권 광역철도 | **갑천 도심 수변 회랑** (엑스포↔정부청사↔유성온천↔도안) | 49~53% | 시즌 2 DLC |

### `CityPack` 품질 게이트 (`bokki-pack-cli verify`)
모든 도시는 R2 배포 전 CI에서 아래 6개 게이트를 **자동 통과**해야 합니다.
1. **그래프 연결성**: 택시 레이어 단독으로 전체 노드 100% 강연결(Strongly Connected).
2. **차수·병목 상한**: 모든 노드의 `taxiDegree ∈ [2, 6]` (막다른 골목 1차수 노드 원칙 금지, 특수 랜드마크 최대 2개).
3. **Start Pool 분리도**: 18장 시작 카드 풀의 임의 두 카드 간 최소 최단 홉 거리 $d \ge 2$ (199노드 맵 $d \ge 3$).
4. **노드-엣지 자동 일치**: 각 노드의 가용 교통 배지는 `edges` 인접 리스트에서 컴파일 타임 파생(불일치 0건).
5. **1,000판 자가 대전 밸런스**: AI 형사 vs AI 괴도 K 1,000판 시뮬레이션 결과 형사 승률 `47%~55%`, 평균 검거 턴 `14~20턴`, 고립 조기 종료율 `< 3%`.
6. **서명 무결성**: `manifest.json` + 모든 청크 파일 SHA-256 해시 및 Ed25519 서명 검증 통과.

---

## 4. 단계별 마스터 개발 로드맵 (Phase 0 → Phase 5)

```mermaid
gantt
    title BOKKI Train 마스터 개발 로드맵 (14주 출시 목표)
    dateFormat  YYYY-MM-DD
    axisFormat  %m/%d
    section Phase 0 · 기반/스펙 동결
    마스터 스펙·DB·프로토콜 동결      :p0, 2026-12-15, 5d
    section Phase 1 · 코어 & 두뇌 엔진
    BOKKICore (1983 규칙 + 10K 퍼징) :p1a, after p0, 10d
    BOKKIDeduction (Belief/HMM/EIG)  :p1b, after p0, 14d
    대구 v2 100노드 + bokki-pack-cli :p1c, after p1a, 7d
    section Phase 2 · 픽셀 UI & AI
    BOKKIPixelRenderer (SpriteKit)   :p2a, after p1b, 14d
    BOKKIAI (IS-MCTS 5단계)          :p2b, after p1b, 12d
    BOKKIApp Universal + 기존 정리   :p2c, after p2a, 10d
    section Phase 3 · 온라인 서버
    Workers+DO Projection Gate/APNs  :p3a, after p1b, 18d
    MatchmakerDO (Glicko2/Mirror)    :p3b, after p3a, 10d
    section Phase 4 · 결제 & 두뇌모드
    StoreKit2 + D1 원장 + ASSN v2    :p4a, after p3a, 14d
    데일리 퍼즐 & 베이지안 트레이너  :p4b, after p2c, 12d
    section Phase 5 · QA & 출시
    부산/서울72 팩 + TestFlight 베타 :p5a, after p4a, 14d
    App Store 심사 및 정식 런칭      :p5b, after p5a, 7d
```

### Phase 0: 아키텍처·계약 동결 (1주)
- **목표**: 클라이언트·서버·데이터·결제 간 모든 스키마(JSON/Swift/SQL) 동결.
- **산출물**: `docs/master-plan/00~03` 확정, `Packages/BOKKIKit` 빈 패키지 스캐폴드, Cloudflare 개발 환경(`wrangler.toml`, D1 로컬, R2 버킷) 부트스트랩.
- **완료 게이트**: OpenAPI/WebSocket 메시지 계약 및 D1 마이그레이션 v1 리뷰 통과.

### [갱신 안내 — `ISSUE-011`, `014`, `038`, `041`]
> [!IMPORTANT]
> 아래 4~5절의 초기 개발 마일스톤(Phase 1~5)은 최초 아키텍처 수립 당시의 **내부 코어 구현 순서 초안**입니다. 최종 확정된 **5밴드 상용화 출시 로드맵(`Stage 1 무료 1000+ → Stage 2a 무료+IAP 2000+ → Stage 2b 무료+Brain Lab 2500+ → Stage 3 유료 앱 ₩4,400 3000+ → Stage 4 월정액 ₩1,100 4000+`)**, **한국어/영어 2개 언어 전용 정책**, **6단계 무료 로컬 AI(`Lv.1~6 APEX`, 4D/5D 전적 분리)**, **12역 60초 튜토리얼**, **단계별 전환 측정 분모**, 그리고 **41건 외부 레드팀 감사 판정표**는 [11-PHASE-BY-PHASE-COMPLETE-SPEC.md](./11-PHASE-BY-PHASE-COMPLETE-SPEC.md) · [15-APPLE-WATCH-AND-EXPERT-AUDIT-FIXES.md](./15-APPLE-WATCH-AND-EXPERT-AUDIT-FIXES.md) · [AI-HANDOFF-MASTER-SPEC-FOR-EXTERNAL-REVIEW.md](../AI-HANDOFF-MASTER-SPEC-FOR-EXTERNAL-REVIEW.md) · [RECONCILIATION-LOG.md](../external-reviews/RECONCILIATION-LOG.md)를 **단일 정본(SSOT)**으로 따릅니다.

### Phase 1: `BOKKICore` + `BOKKIDeduction` + 대구 v2 (코어 2.5주 · ✅ Phase 0 완료)
- **목표**: 1983 원작 100% 규칙 엔진, 수학적 추리/복기 엔진, 대구 100노드 데이터 완성.
- **산출물**:
  - `Classic1983RuleSet`: 형사/순찰대(2~3인)/괴도 K 티켓 보존, 24슬롯 노출(`3·8·13·18·24`), 급행 2연속 사전 검증, 고립 판정, Fisher-Yates 비편향 시작.
  - `DeductionEngine`: Exact `BeliefSet`, HMM 사후확률 분포, Shannon Entropy / EIG 계산기, `QuantumMrXOracle` (Forced Mate-in-N 솔버), 경기 복기 등급기(`!!`/`!`/`?!`/`??`).
  - `daegu-v2.json` (100노드·신천대로) + `bokki-pack-cli` 6대 검증 게이트.
- **완료 게이트**: 10,000판 무작위 퍼징 테스트 크래시 0건, 티켓 총합 보존 불변식 100% 통과, 대구 100노드 1,000판 승률 49~53% 달성.

### Phase 2: 16-Bit Pixel Noir Universal App & Grandmaster AI (3주)
- **목표**: iPhone/iPad 실기기에서 완벽히 플레이 가능한 오프라인/AI 버전 완성.
- **산출물**:
  - `BOKKIPixelRenderer`: 정수 픽셀 스냅 카메라, 512px 청크 맵, 45° 픽셀 노선, 3분할 역 배지, 4종 LUT 셰이더, 빗방울 파티클, 목격 포커싱 핑.
  - `BOKKIAI`: Lv.1~Lv.5 (Lv.5 = Belief-Space IS-MCTS + Deception Policy, 치팅 0%).
  - `BOKKIApp`: iPhone 풀스크린 / iPad Split Inspector, 기존 Unity/AdMob/MapKit 제거.
- **완료 게이트**: iPhone SE 3세대 & iPad Pro 13" 실기기 60fps 유지, 앱 용량 35MB 이하, 색각 이상 시뮬레이션 식별률 100%.

### Phase 3: Cloudflare Edge 온라인 멀티플레이 서버 (3.5주)
- **목표**: Zero-Knowledge 치팅 방지 실시간·비동기 멀티플레이 및 Duplicate Mirror 랭크전 구축.
- **산출물**:
  - `MatchRoomDO`: Projection Gate(형사 소켓 괴도 K 좌표 타입 레벨 제거), 멱등 액션 처리, 45초 실시간 + 24시간 비동기 `DO Alarm`, 30초 이탈 유예 + 무치팅 봇 백필 + `RECLAIM_SEAT`.
  - `MatchmakerDO`: Dual-ELO(Detective / Phantom) Glicko-2 매칭, 2레그 Duplicate Mirror 오케스트레이션, 룸 코드 & 딥링크 & 호스트 맵 공유.
  - `APNs Worker`: 비동기 턴 푸시 + iOS Live Activity(Dynamic Island) 상태 업데이트.
- **완료 게이트**: 패킷 스니핑 모의 해킹 테스트에서 비공개 턴 괴도 K 좌표 유출 0건, 네트워크 단절/재접속 100회 테스트 상태 불일치 0건, ICN 리전 RTT p95 < 45ms.

### Phase 4: StoreKit 2 결제 고도화 & 두뇌·구독 킬러 모드 완성 (2.5주)
- **목표**: 완벽한 서버 원장 기반 StoreKit 2 결제(월 ₩1,100 온라인 패스)와 구독 유지 핵심 두뇌 모드 완성.
- **산출물**:
  - `BOKKIStore` + 서버 `iap/`: JWS x5c 검증, `appAccountToken`, D1 복식부기 원장, `finish()` 보류 패턴, ASSN v2 전체 이벤트 웹훅, `Consumption API` 자동 응답, `OnlinePassGate` & 월 3회 게스트 초대권.
  - `DailyDeductionPuzzlePlugin` (데일리 3턴 필승) + **`Chase Rush` & `Chase Rush Battle`** (3분 3아웃 타임어택) + `BayesianHeatmapTrainerPlugin` + **픽셀 수사국장 `Retry My Blunder` & `Near-Miss` 리플레이** + **주간 30인 디비전 리그** + **12인 개성 보스 AI 도감**.
- **완료 게이트**: StoreKit Testing in Xcode + App Store Sandbox에서 결제 중단 복구·이중 요청 멱등성·환불 회수·구독 갱신/만료/그레이스피리어드 전 시나리오 100% 통과.

### Phase 5: 전국 확장 팩 1차(부산·서울72) · 베타 · 출시 (3주)
- **목표**: 부산(128노드) + 서울 클래식(72노드) 팩 R2 배포, TestFlight 외부 베타(200명+), App Store 정식 출시.
- **산출물**: 부산·서울72 `CityPack` (밸런스 시뮬 통과), 현지화(**한국어·영어 2개 언어 전용**), App Store 심사 패키징(개인정보 처리방침, EULA, 데모 계정, 공정성 안내).
- **완료 게이트**: 크래시프리 세션 99.7%+, 결제 오류율 < 0.1%, App Store Guideline 3.1.1 / 3.1.2 / 4.8 무결점 심사 통과.

---

## 5. 핵심 성과 지표 (North Star & 운영 KPI)

| 분류 | 지표 | 런칭 3개월 목표 | 측정 근거 |
|---|---|---:|---|
| **리텐션** | D1 / D7 / D30 유지율 | 45% / 22% / 12% | 데일리 3턴 퍼즐 스트릭 + 비동기 친구 대전 |
| **두뇌 몰입** | 데일리 퍼즐 일일 완료율 (DAU 대비) | 60%+ | 5분 완결성 + 공유 카드 |
| **온라인 건강도** | 랭크전 평균 매칭 대기시간 / 이탈률 | < 25초 / < 4% | 1v1 듀얼 중심 설계 + 비동기 풀 분리 |
| **수익화 (Zero-Ads)** | 유료 구독 전환율 (월 ₩1,100 패스) | **15~22%** | App Store 최저가 티어 + 온라인/전 도시/복기 올인원 + 7일 무료체험 |
| **수익화 (구독)** | BOKKI 온라인 패스 3개월 유지율 | 65%+ | 비동기 대전 + 데일리 아레나 + 월 ₩1,100 초저가 해지 저항 |
| **기술/신뢰** | 결제 원장 불일치율 / 치팅 유출 건수 | **0.00% / 0건** | 서버 멱등 원장 + DO Projection Gate |

---

## 6. 핵심 리스크 레지스터 및 대응 전략

| 리스크 | 영향도 | 선제적 대응 설계 |
|---|---|---|
| **초기 온라인 유료 유저 풀 부족 → 매칭 지연** | 높음 | 1) **월 ₩1,100 최저가 + 7일 무료체험**으로 구독 풀 3~5배 확대. 2) **1v1 지휘관 듀얼**(2명 즉시 개시) + **비동기 24시간 대전** 주력화. 3) 매일 21:00 KST **데일리 아레나** 집중 매칭 운영. |
| **소모품 결제 후 앱 강제종료 → 아이템 미지급/중복 지급** | 치명 | 클라이언트 `finish()` 보류 패턴 + 서버 `iap_transactions(transaction_id UNIQUE)` 멱등 적립 + 앱 재실행 시 `Transaction.updates` 자동 재동기화. |
| **괴도 K 위치 패킷 탈취·메모리 변조 치팅** | 치명 | 서버 `MatchRoomDO` 내부에서만 `SecretMrXState` 유지. 형사 클라이언트에는 애초에 괴도 K 좌표 필드가 존재하지 않는 DTO(`DetectiveTurnWindowDTO` / `PublicGameSnapshot`)만 송신. |
| **고난도 두뇌게임 진입 장벽 (초보자 이탈)** | 중상 | 1) 대구 40노드 튜토리얼(3분 인터랙티브) 제공. 2) 솔로 모드에서 `후보역 레이더(BeliefSet 표시)` 토글을 무료 기본 지원해 직관적 학습 유도, 이후 힌트 OFF 마스터 모드로 자연 승격. |
| **대형 맵(수도권 199노드) 모바일 가독성 저하** | 중 | 512px 타일 LOD(줌아웃 시 주요 환승역·노선만 강조, 줌인 시 전체 택시/버스망 및 역명 표시) + 목격 배지 1-Tap 자동 포커싱. |
