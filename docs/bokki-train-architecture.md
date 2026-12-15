# 《BOKKI Train》 마스터 아키텍처 & 상세 구현 계획서 (요약 인덱스)

> **상세 마스터 플랜 v2.0 (정본 문서군)** — 아래 16개 상세 설계서가 구현 기준 정본입니다. *(외부 AI 통합 검토용 단일본: **[AI-HANDOFF-MASTER-SPEC-FOR-EXTERNAL-REVIEW.md](./AI-HANDOFF-MASTER-SPEC-FOR-EXTERNAL-REVIEW.md)**)*
> 1. **[00-MASTER-PLAN.md](./master-plan/00-MASTER-PLAN.md)** — 제품 비전, 코어 루프, Swift 6 / SpriteKit 모듈 구조, 전국 도시 팩, Phase 0~5 상세 WBS·KPI·리스크 관리
> 2. **[01-BRAIN-GAME-DESIGN.md](./master-plan/01-BRAIN-GAME-DESIGN.md)** — 1983 원작 수학적 정형화, Exact Belief + HMM + Shannon EIG 추리/복기 엔진, 데일리 3턴 필승 퍼즐(Quantum Oracle), 6축 두뇌 프로파일, Duplicate Mirror 랭크전, IS-MCTS 그랜드마스터 AI
> 3. **[02-ONLINE-ARCHITECTURE.md](./master-plan/02-ONLINE-ARCHITECTURE.md)** — Cloudflare Edge(Workers + SQLite DO + D1 + R2 + APNs) 치팅 방지 Zero-Knowledge 투영 게이트, 실시간/비동기 듀얼 템포, Live Activity, Glicko-2 Dual-ELO, 호스트 맵 공유, 리플레이 및 인프라 원가
> 4. **[03-MONETIZATION-PAYMENT-SYSTEM.md](./master-plan/03-MONETIZATION-PAYMENT-SYSTEM.md)** — Zero-Ads + FairPlaySeal(0% P2W), 초저가 월 ₩1,100 온라인 패스, StoreKit 2 카탈로그, JWS 검증 + `finish()` 보류 + D1 복식부기 원장 + ASSN v2 상태 머신 + App Store 심사 체크리스트
> 5. **[04-BENCHMARK-AND-FUN-DESIGN.md](./master-plan/04-BENCHMARK-AND-FUN-DESIGN.md)** — 1983 원작·공식 디지털 앱·Master/Sherlock·Mind MGMT·Whitehall·Fury of Dracula·Chess.com·GeoGuessr 완전 벤치마킹 & 구독급 6대 킬러 재미 루프
> 6. **[05-STRATEGY-AND-ASSET-BIBLE.md](./master-plan/05-STRATEGY-AND-ASSET-BIBLE.md)** — 원작 100% 보존 정통 전략게임 구조(*Into the Breach* · *Whitechapel* · *Mr. Jack*) & 16-Bit Pixel Noir 전체 그래픽 에셋 바이블(팔레트·LUT·레이어·스프라이트 규격)
> 7. **[06-FAN-VOICE-AND-PHASED-RELEASE.md](./master-plan/06-FAN-VOICE-AND-PHASED-RELEASE.md)** — 오리지널 팬덤 리뷰(Reddit·BGG·Steam·iOS) 반영표 & **4단계 상용화 출시 로드맵(v1.0 무료 → v1.5 유료 앱 → v2.0 IAP → v3.0 월 ₩1,100 정액)** + `AppTransaction` 기존 구매자 영구 보호
> 8. **[07-DIFFICULTY-5TIER-PLAYTEST-BIBLE.md](./master-plan/07-DIFFICULTY-5TIER-PLAYTEST-BIBLE.md)** — 전문가 3인 합동 5단계 치팅 0% AI 설계 & 대구 100노드 **1,500판 5×5 토너먼트 실측 튜닝 바이블**
> 9. **[08-REAL-GIS-PIXEL-MAP-PIPELINE.md](./master-plan/08-REAL-GIS-PIXEL-MAP-PIPELINE.md)** — 실측 대구(→전국 5대 도시) 지형(DEM)·도로/수계(OSM ODbL)·실제 역 좌표(KRIC) 기반 **6레이어 16-Bit Pixel Noir 지도 에셋 베이킹 마스터 계획** (Google Maps 약관 회피 & 100% 합법 상용 파이프라인)
> 10. **[09-FREE-AUDIO-AND-ASSET-SOURCING-PLAN.md](./master-plan/09-FREE-AUDIO-AND-ASSET-SOURCING-PLAN.md)** — 100% 상용 합법 **무료 BGM·18종 SFX(`AVAudioEngine` 3-Stem)·한글 픽셀 폰트(`Galmuri`·`Neo둥근모`)·CC0 픽셀 에셋** 소싱 및 32색 팔레트 통일 적용 계획
> 11. **[10-FIRST-TIME-TUTORIAL-GAME.md](./master-plan/10-FIRST-TIME-TUTORIAL-GAME.md)** — 입문자 무설명서 **60초 12역 반월당 3턴 튜토리얼 게임(〈사건 0호〉)** 설계 및 실전 브릿지
> 12. **[11-PHASE-BY-PHASE-COMPLETE-SPEC.md](./master-plan/11-PHASE-BY-PHASE-COMPLETE-SPEC.md)** — ⭐ **페이즈별(Phase 0 → Phase 4) 전체 게임 설계 총정리 마스터 블루프린트** (기능·튜토리얼·한/영 2개 언어·그래픽·사운드·수익화·DoD 통합본)
> 13. **[12-AI-VS-HUMAN-AGENT-ARENA.md](./master-plan/12-AI-VS-HUMAN-AGENT-ARENA.md)** — 🤖 **〈멀티 AI 아레나〉 — 무료 알고리즘 vs 유료 멀티 AI(API·에이전트) 좌석 연동 마스터 설계서** (Gemini·Claude·GPT·Ollama·MCP/Webhook 다중 동시 연결, AI 동료 협동/대리 운전/AI vs AI 관전, 무전 토론+속마음 공개, 실측 원가·마진, 심사 전략)
> 14. **[13-IP-COMPLIANCE-AND-TERMINOLOGY-CLEANUP.md](./master-plan/13-IP-COMPLIANCE-AND-TERMINOLOGY-CLEANUP.md)** — 🛡️ **IP 컴플라이언스 & 독자 브랜드·용어 일괄 클린업 기준서** (런던 지도·타사 상표 100% 배제, 한/영 독자 용어 치환 표준표, Phase 1 제출 전 CI 금지어 스캔 게이트)
> 15. **[14-ULTIMATE-EXPERIENCE-APP-AND-AI-MAXIMIZATION.md](./master-plan/14-ULTIMATE-EXPERIENCE-APP-AND-AI-MAXIMIZATION.md)** — 🔥 **궁극의 4대 기둥 게임 경험 설계서** (4-Door 홈 구조 · 아날로그 순수 감성 × 극한/막차/이중괴도/AI 변칙 × 앱 초격차 6대 기능 × 멀티 AI 극대화 7대 킬러 아이디어)
> 16. **[15-APPLE-WATCH-AND-EXPERT-AUDIT-FIXES.md](./master-plan/15-APPLE-WATCH-AND-EXPERT-AUDIT-FIXES.md)** — ⌚ **전문가 4인 전수 감사 수정록 · 신규 4단계 출시 전략(`무료→무료+IAP→유료→월정액`) · Apple Watch 연계 아키텍처**

**프로젝트명**: BOKKI Train (부제: *대구 메트로 추격전 / Daegu Metro Pursuit*)  
**플랫폼**: iOS / iPadOS Universal + Apple Watch Companion (iPhone SE ~ iPad Pro 13" Split View/Tabletop + Watch 비밀 손목 바이저/심박/컴플리케이션)  
**지원 언어**: **한국어(`ko`) · 영어(`en`) 2개 언어 전용** (`CFBundleLocalizations = ["ko", "en"]`, 그 외 OS 로케일은 영어 `en` 폴백, 앱 내 즉시 전환 지원)  
**장르**: 16-Bit Pixel Noir 히든 무브먼트 추리 보드게임 → 두뇌 추리 트레이닝 & 온라인 심리전 확장  
**원작 기준**: 1983 Ravensburger 《Scotland Yard》 초판 100% 충실 코어  
**수익 모델**: Zero-Ads(무광고) · **초저가 월 ₩1,100 온라인 패스(온라인 전용+전 도시+두뇌 복기)** + 오프라인 단품 도시팩/코스메틱/비경쟁 전술아이템 (`StoreKit 2`)

---

## 1. 전체 시스템 아키텍처 (Client + Server + CityPack)

```mermaid
flowchart TB
    subgraph Client["iOS / iPadOS Universal App (BOKKIApp)"]
        UI["SwiftUI Adaptive Shell<br/>(iPhone Fullscreen / iPad Split Inspector)"]
        GFX["BOKKIPixelRenderer<br/>(SpriteKit + SKCameraNode + SKShader)"]
        CORE["BOKKICore (Pure Swift 6)<br/>Classic1983RuleSet + BrainModePlugin + DeductionEngine"]
        DATA["BOKKICityData<br/>(CityPack Loader + Linter)"]
        NET["BOKKIMultiplayer<br/>(Local / Bot / WebSocket / REST)"]
        IAP["BOKKIStore<br/>(StoreKit 2 + JWS Verify)"]
        UI --> GFX
        UI --> CORE
        UI --> NET
        UI --> IAP
        GFX --> DATA
        CORE --> DATA
        NET --> CORE
    end

    subgraph Edge["Cloudflare Edge (ICN / PUS · 10~25ms)"]
        GW["API Gateway Worker<br/>(SIWA JWT + App Attest)"]
        MM["MatchmakerDO<br/>(Dual-ELO 1v1 / 룸코드)"]
        ROOM["MatchRoomDO (1매치=1액터)<br/>Authoritative State + Projection Gate + Alarm"]
        D1["D1 Global SQLite<br/>(유저·ELO·IAP 멱등 원장)"]
        R2["R2 Asset CDN (Egress $0)<br/>(전국 CityPack 타일/아틀라스)"]
        APNS["APNs Worker<br/>(비동기 턴 푸시 · Live Activity)"]
        GW --> MM
        GW --> ROOM
        GW --> D1
        GW --> R2
        ROOM --> APNS
    end

    NET <-->|WSS / HTTPS| GW
    DATA <-->|HTTPS CDN| R2
    IAP <-->|JWS 영수증 검증| GW
```

---

## 2. 그래픽 엔진 선정 & 16-Bit Pixel Noir 파이프라인

### 2.1 렌더링 엔진 비교 및 최종 결정

| 엔진 | 정수 픽셀 선명도 | 199노드 줌/팬 성능 | Noir 셰이더(비/CRT/안개) | 앱 용량/배터리 | 결론 |
|---|---|---|---|---|---|
| **SpriteKit (`SKView`+`SKCameraNode`+`SKShader`)** | **최상** (`.nearest` 네이티브) | **최상 (60/120Hz Metal)** | **최상** (`SKShader`+`SKEmitterNode`) | **0 MB 추가 / 최저 전력** | **✅ 최종 채택** |
| SwiftUI `Canvas` | 보통 (Retina 서브픽셀 번짐) | 중하 (CPU 즉시모드 스파이크) | 하 (멀티패스 한계) | 0 MB | 탈락 |
| Custom Metal (`MTKView`) | 최상 | 최상 | 최상 | 0 MB | 과잉 공수 (4~6주 추가) |
| Unity 2D (UAAL) | 상 | 상 (iPad 리사이즈 글리치) | 상 | **+60~120MB / 콜드스타트 지연** | 기존 `Integration/` 제거 |

### 2.2 픽셀 아트 제작 & 스케일링 규칙
- **가상 픽셀 캔버스**: 도시별 `1024×1024` (대형 수도권 `1280×1280`), 16×16 타일 기준.
- **오프라인 맵 베이킹**: 기존 `korea-municipalities.geojson` / `seoul-neighborhoods.geojson` 좌표를 투영해 Bayer 4×4 디더링 픽셀 지형 PNG(512px 청크) + 45°/직교 픽셀 노선 생성.
- **정수 픽셀 줌 스냅**: `@2x` / `@3x` 화면에서 핀치 줌 종료 시 가장 가까운 정수 물리 픽셀 배율($k \in \{1, 2, 3, 4, 6\}$)로 120ms 스프링 스냅 → 도트 찌그러짐(mixels) 0%.
- **실시간 팔레트 LUT (`32×4` 텍스처)**: `Midnight Rain(기본)` · `Reveal Alert(노출 턴 크림슨)` · `Final Chase(잔여 5턴)` · `Colorblind-Safe(색각 이상 보정)`.
- **기존 `TaptionTrain/` 정리**: `Resources/`의 GeoJSON·KRIC 데이터만 전처리 입력으로 계승하고, `Integration/(Unity)`, `Map/(MapKit)`, `Ads/(AdMob)`, `Realtime/`, `Tour/`, `Watch/`는 완전 제거해 앱 용량을 35MB 이하로 경량화.

---

## 3. 원작(1983 Scotland Yard) 100% 충실 규칙 명세 (`Classic1983RuleSet`)

### 3.1 박스 카운트 1:1 일치 티켓 경제 (Global Conservation)
- **형사(Detective) 1인**: `Taxi 10 · Bus 8 · Subway 4`
- **보비(Bobby, 2~3인 플레이 전용)**: 티켓 **무제한** (소모 없음, 괴도 X 귀속 없음, `secretCorridor` 불가, 검거 가능)
- **괴도 X (Mr. X)**: `Taxi 4 · Bus 3 · Subway 3 · Double Move 2 · Black Ticket = 형사 수(3/4/5장)`
- **보존 법칙**: 형사가 쓴 `Taxi/Bus/Subway` 티켓은 즉시 괴도 X 손으로 귀속. 괴도 X가 쓴 티켓은 소각.

### 3.2 24-Slot Travel Log & 모든 엣지 케이스
- **선공/후공**: 매 라운드 **Mr. X 선공 → 형사(`D1..Dk`) → 보비(`B1..Bm`) 고정 순**.
- **노출 슬롯**: 정확히 **`3 · 8 · 13 · 18 · 24`** (블랙 티켓을 써도 노출 슬롯에서는 위치가 반드시 공개되고 수단만 은폐).
- **Slot 24 최종 턴**: 괴도 X가 24번 슬롯에 도달·공개되어도 게임은 즉시 끝나지 않으며, **경찰 진영의 최종 24턴 검거 이동**까지 마친 뒤 미검거 시 괴도 X 승리.
- **더블 무브(`2x`)**: `currentSlot <= 22`일 때만 사용, 1턴 1회(체이닝 불가), **Step 2까지 유효 경로 사전 검증 필수**, `A → B → A` 왕복 합법.
  - Step 1이 노출 슬롯(`2→3→4` 등): Step 1에서 위치 공개 후 **즉시 Step 2로 재은신**.
  - Step 2가 노출 슬롯(`1→2→3`, `22→23→24` 등): Step 2 도착 시 **공개 상태로 경찰 턴 개시**.
- **고립 처리**: 이동 불가 형사는 해당 라운드만 스킵(노드 점유 유지). 경찰 전원 이동 불가 시 `Mr. X WIN`. 괴도 X 턴(또는 2x Step 2) 합법수 0이면 즉시 `Detectives WIN`.
- **비편향 셋업**: 18장 Start Card Pool(최소 홉 간격 `d≥2`, 199노드 `d≥3`)을 **Fisher-Yates 비편향 셔플**로 배정(거리 최대화 휴리스틱 금지 → 시작 위치 역산 정보 유출 방지).

### 3.3 `preview/daegu-chase.html` 감사에서 발견한 핵심 교정 사항 (iOS 코어 구현 시 반영)
1. `advanceDetectiveTurn()` 다중 랩어라운드 버그 → 단일 패스 `allPoliceStuck` 판정으로 교체.
2. 인간/AI 괴도 X 포위 및 더블무브 Step 2 사전 검증 보강.
3. `START_POOL` 거리 최대화 편향 제거 → 비편향 셔플 적용.
4. `DeductionEngine`: Slot 0 초기집합을 `START_POOL \ Police_0`로 제한 + 경찰 미검거 방문 노드 즉시 프루닝.
5. 노드 배지(`taxi/bus/subway`)를 수동 플래그 대신 실제 `edges`에서 자동 파생 + `CityGraphLinter` 빌드 게이트 강제.

---

## 4. 두뇌 게임 확장 아키텍처 (`GameRuleSet` + `BrainModePlugin`)

`Classic1983RuleSet`을 **불변 코어**로 동결하고, `FullGameState = (pub: PublicGameState, secret: SecretMrXState)`의 제로-지식 분리 위에 플러그인을 얹어 추후 두뇌 게임으로 무리 없이 진화시킵니다.

1. **`DailyDeductionPuzzlePlugin` (데일리 3턴 확정 검거 퍼즐)**
   - 매일 00:00 KST 동일 시드 중반 국면 배포.
   - **Adversarial Quantum Mr. X Oracle**: 운이 아니라 `BeliefSet`을 공집합으로 압축하는 **100% 수학적 확정 검거(Forced Mate-in-3)**만 정답 인정.
2. **`BayesianHeatmapTrainerPlugin` (추론 정확도 트레이너)**
   - 힌트 OFF 상태에서 매 비공개 턴 직접 후보 역 마킹 → 실제 `BeliefSet` 대비 **F1-Score(0~100)** 및 HMM 사후분포 대비 **Brier Skill Score** 채점 + 4축 두뇌 프로필(작업기억·블랙티켓 대응·회랑 감지·정보획득량).
3. **`RankedMindDuelPlugin` (공정 경쟁 랭크전)**
   - 1v1 듀얼(형사 지휘관 1인 vs 괴도 X 1인) 기반 **진영 보정 Glicko-2 Dual-ELO** + 동일 시드 2레그 **미러전(Duplicate Mirror)** + Fischer 체스 시계(`45s + 10s/턴`).
4. **`AsymmetricTacticalPlugin` (전술 카드 변형전)**
   - Classic과 완전 분리된 캐주얼/친선 전용 모드(CCTV 조회, 임시 검문, 긴급 급파 vs 미끼 신고, 도시 특화 회랑).

---

## 5. 전국 도시철도 확장 팩 (`CityPack`) & 서버 아키텍처

### 5.1 전국 5대 도시철도 마스터 블루프린트 (엔진 코드 수정 0줄)

| 단계 | 도시 (`cityId`) | 노드 규모 | 철도 토폴로지 | **괴도 X 전용 회랑 (블랙티켓)** |
|---|---|---:|---|---|
| **1 (무료)** | **대구** (`kr-daegu`) | 40 → **100노드 (v2)** | 1·2·3호선(모노레일)·대경선 · 반월당/청라언덕/명덕 삼각축 | **신천대로** (상동교↔수성못↔수성교↔신천교↔칠성↔침산↔엑스코) |
| **2 (DLC 1)** | **부산** (`kr-busan`) | **128노드** | 1~4호선 + 동해선 + 김해경전철 · 서면/연산/덕천/수영 | **광안대교 & 수영강 페리** (자갈치↔이기대↔광안리↔해운대↔센텀) |
| **3 (Flagship)** | **서울·수도권** (`kr-seoul`) | **72(클래식) / 199노드** | 1~9호선 + 2호선 순환 + 신분당 + GTX-A | **한강 수상택시 & 올림픽대로** (마곡↔여의도↔이촌↔반포↔뚝섬↔잠실) |
| **4 (DLC 2)** | **광주** (`kr-gwangju`) | **40~60노드** | 1호선 + 2호선 대순환 링 (Θ 구조) | **영산강 수변 회랑** (광주송정↔상무↔수완↔첨단) |
| **5 (DLC 3)** | **대전** (`kr-daejeon`) | **40~60노드** | 1호선 + 2호선 수소트램 순환 + 충청권 광역철도 | **갑천 도심 수변 회랑** (엑스포↔정부청사↔유성온천↔도안) |

- **무심사 배포**: `CityPack` 번들(`manifest.json` + `graph.json` + 512px 픽셀 타일 + 랜드마크 아틀라스, 도시당 8~16MB)을 **Cloudflare R2 CDN(Egress \$0)**으로 배포 + Ed25519 서명 검증.
- **자동 밸런스 CI (`bokki-pack-cli`)**: 그래프 무결성 검증 + 1,000판 자가 대전 시뮬레이션(형사 승률 47~55% 통과 필수).

### 5.2 멀티플레이 서버 스택: **Cloudflare Workers + SQLite Durable Objects + D1 + R2 + APNs**
- **치팅 원천 차단 (Projection Gate)**: 매치 1판 = `MatchRoomDO` Actor 1개. 비공개 턴에 Mr. X 좌표는 DO 내부 프라이빗 SQLite에만 존재하며 형사 소켓(`PublicGameSnapshot`)에는 타입 레벨에서 배제.
- **실시간 + 비동기 통합**: WebSocket Hibernation(유휴 비용 ≈ \$0) + `DO Alarm`으로 **실시간 45초 타이머**와 **비동기 24시간 턴(APNs 푸시 & Live Activity)**을 단일 코드로 운영.
- **이탈 복구**: 30초 유예 후 `PublicGameSnapshot`만 보는 무치팅 AI 봇 백필 + 재접속 시 `RECLAIM_SEAT` 원복.

---

## 6. Zero-Ads · StoreKit 2 수익화 (`FairPlaySeal` — 소모성 전술 아이템 영구 폐지 `ISSUE-012`)

### 6.1 공정성 절대 가드레일 (`FairPlaySeal`)
- **전 모드 P2W 0%**: 소모성 전술 아이템은 영구 폐지했습니다. 사람 랭크전은 전 좌석 인증 인간만 허용(로컬 봇·외부 AI 대행 0%).
- **호스트 맵 공유**: Stage 4 구독 방장이 유료 도시를 열면 비구독 친구도 월 3회 게스트 초대권(`UserQuotaDO` 원자 예약)으로 동일 도시 체험 가능.
- **신규 순수 타깃 분리 (`ISSUE-012`)**: 기존 `TaptionTrain.xcodeproj`(GoogleMobileAds/Unity)를 절대 재사용하지 않고, 신규 `BOKKIApp`(iOS/iPadOS) + `BOKKIWatch`(watchOS 10) 타깃에 `Packages/BOKKIKit`만 깨끗하게 링크합니다.

### 6.2 StoreKit 2 5밴드 출시 & 카탈로그 요약 (단일 정본: `11-PHASE-BY-PHASE-COMPLETE-SPEC.md` · `15-APPLE-WATCH-AND-EXPERT-AUDIT-FIXES.md`)
1. **Stage 1 (`v1.0`, Build `1000–1999`)**: 완전 무료 (`₩0`, 광고 0 · IAP 0 · 무료 `Lv.1~6 APEX` + Watch v1).
2. **Stage 2a/2b (`v1.5→1.6`, Build `2000–2999`)**: 무료 + IAP — 전국 도시팩(`₩1,500~3,300`, 올-코리아 `₩7,700`) · 16-Bit 스킨/8-Bit OST(`₩1,500~2,200`) · 멀티 AI BYOK(`₩3,300`) & 관리형 크레딧(`₩1,500/₩5,500`, 최초 4크레딧 무료 + 무키 심사 데모) · `v1.6` Brain Lab(`₩3,300` / 업그레이드 `₩2,200`).
3. **Stage 3 (`v2.0`, Build `3000–3999`)**: 유료 앱 **`₩4,400`** (대구+부산+Brain Lab+12보스 영구 포함 · S1~S2 적격 서포터 자동 보호 · 가격 전환 구제 원장).
4. **Stage 4 (`v3.0`, Build `4000+`)**: 기본 `₩0` 복귀 + **BOKKI 온라인 패스 (`월 ₩1,100 / 연 ₩9,900 · 7일 체험`)** — 치팅 0% DO PvP · 독립시드 Duplicate Mirror · 비동기 24h Inbox/Live Activity · 구독 중 전 도시+BYOK+월 Flash 전용 10크레딧 *(S3 구매자 90일 / 적격 서포터 30일 서버 검증 패스)*.

---

## 7. 단계별 마스터 개발 로드맵 (상세 정본은 `docs/AI-HANDOFF-MASTER-SPEC-FOR-EXTERNAL-REVIEW.md` §7 참조)

| 단계 | 버전 / 빌드 | 핵심 산출물 |
|---|---|---|
| **Phase 0 (✅ 완료)** | `BOKKIKit` | Swift 6 패키지(`iOS/macOS/watchOS`) · 6단계 AI(`Lv.1~6 APEX`) · 11 픽셀 시트 · 26 오디오(`7.25 MiB`) · 41건 외부 감사 패치 |
| **Stage 1 (5주)** | `v1.0` (`1000+`) | 신규 `BOKKIApp`+`BOKKIWatch`, SpriteKit+Metal 픽셀 보드, 사건 0호 1분 튜토리얼, TN3135 Watch v1, IP CI 0건 |
| **Stage 2a/2b (6주)** | `v1.5→1.6` (`2000+`) | StoreKit 2 + R2 전국 도시팩, 멀티 AI 아레나(BYOK/크레딧/변칙), `v1.6` Brain Lab 선출시 |
| **Stage 3 (2주)** | `v2.0` (`3000+`) | 유료 앱 `₩4,400` 전환(Manual Release), 코호트·업그레이드 복원·경계 구제 검증 |
| **Stage 4 (6주)** | `v3.0` (`4000+`) | Cloudflare DO PvP, 독립시드 Duplicate Mirror, 비동기 24h Inbox + Live Activity, 오픈 MCP/Webhook AI 리그 |
