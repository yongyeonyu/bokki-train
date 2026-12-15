# 11. 《BOKKI Train》 페이즈별 초상세 통합 게임 설계 명세서 (Phase 0 → Stage 4 Canonical SSOT)

> **문서 목적**: 외부 AI 레드팀 감사(41건 교차 검증 완료 · [RECONCILIATION-LOG.md](../external-reviews/RECONCILIATION-LOG.md))까지 모두 반영한 《BOKKI Train》의 **단일 정본(SSOT)** 페이즈별 구현·출시 명세서입니다.  
> **확정 출시 순서 (전 문서 통일)**: **Stage 1 무료(`1000–1999`) → Stage 2a 무료+IAP(`2000–2499`) → Stage 2b 무료+Brain Lab(`2500–2999`) → Stage 3 유료 앱 ₩4,400(`3000–3999`) → Stage 4 월정액 구독 ₩1,100(`4000+`, 기본 ₩0 복귀)**.
>
> **세부 참고 정본**: [00-MASTER-PLAN](./00-MASTER-PLAN.md) · [01-BRAIN-GAME](./01-BRAIN-GAME-DESIGN.md) · [02-ONLINE](./02-ONLINE-ARCHITECTURE.md) · [03-MONETIZATION](./03-MONETIZATION-PAYMENT-SYSTEM.md) · [04-BENCHMARK](./04-BENCHMARK-AND-FUN-DESIGN.md) · [05-STRATEGY-ASSET](./05-STRATEGY-AND-ASSET-BIBLE.md) · [06-FAN-PHASED-RELEASE](./06-FAN-VOICE-AND-PHASED-RELEASE.md) · [07-DIFFICULTY-5TIER](./07-DIFFICULTY-5TIER-PLAYTEST-BIBLE.md) · [08-REAL-GIS-MAP](./08-REAL-GIS-PIXEL-MAP-PIPELINE.md) · [09-FREE-AUDIO-ASSET](./09-FREE-AUDIO-AND-ASSET-SOURCING-PLAN.md) · [10-TUTORIAL](./10-FIRST-TIME-TUTORIAL-GAME.md) · [12-AI-VS-HUMAN](./12-AI-VS-HUMAN-AGENT-ARENA.md) · [13-IP-CLEANUP](./13-IP-COMPLIANCE-AND-TERMINOLOGY-CLEANUP.md) · [14-ULTIMATE-EXPERIENCE](./14-ULTIMATE-EXPERIENCE-APP-AND-AI-MAXIMIZATION.md) · [15-WATCH-AND-AUDIT](./15-APPLE-WATCH-AND-EXPERT-AUDIT-FIXES.md) · [16-REALTIME-AGENT-DAEGU](./16-REALTIME-AGENT-AND-DAEGU-DEPTH.md)

---

## 0. 전 페이즈 불변 대원칙 (Non-Negotiable Pillars)

| 축 | 확정 원칙 |
|---|---|
| **게임 코어 (`BOKKI Classic` + `대구 커스텀`)** | 단일 앱·단일 빌드 내 **2갈래 룰 선택**: ① **`클래식 대구`(오리지널 룰)**: 24슬롯 · 노출 `3·8·13·18·24`턴 · 형사 `🚕10/🚌8/🚇4` · 괴도 K `🚕4/🚌3/🚇3/🖤=형사수/⚡2X=2` · 티켓 이관 ON · 2~3인 순찰대(`∞`·비귀속·검거 가능) · 2~6인 프리셋 · 급행 2연속 사전검증 · SHA-256 시드 커밋-리빌 · 4D 기본/5D 분리 전적 ② **`대구 커스텀`(지형·명물 기믹)**: 동일 24슬롯·티켓 이관 ON 기반 위에 대구 지형 물리(3호선 고가 고립·동성로 지하상가·골목 2턴·개방 공간 강제노출·야시장·겨울 산/케이블카/정상 노출/강제 하산·은밀 경유지) + 하이라키 확대(A+B 단일 엔진) 적용 *(코드 단일 · 밸런스/리더보드 2룰 분리 · 미검증 외부 초판 판본 보증 문구 배제 `ISSUE-013`)* |
| **플랫폼 & 엔진** | **신규 순수 타깃 `BOKKIApp` (iOS 17 · iPadOS 17 · watchOS 10)** — 레거시 `TaptionTrain.xcodeproj`(AdMob/Unity)와 완전 분리(`ISSUE-012`) · **Swift 6 + SpriteKit + Metal** (`Packages/BOKKIKit`) · 정수 픽셀 스냅 · Apple TN3135 준수 Watch 연동(**페어링 iPhone 비밀 판정 `WCSession`↔Watch + 인증 iPhone→iPad Bonjour TLS 공개 투영**) |
| **지원 언어 (2개 전용)** | **한국어(`ko`) · 영어(`en`) 정확히 2개 언어만 지원** (`CFBundleLocalizations = ["ko", "en"]`, 비한국어 OS는 `en` 폴백, 앱 내 1탭 즉시 전환) |
| **공정성 & 무광고** | **Zero-Ads (광고 SDK 0개)** · **`FairPlaySeal` (소모성 전술 아이템 영구 폐지 · 사람 랭크전 전 좌석 인증 인간 강제 · 로컬/외부 AI 대행 0%)** · **치팅 0% AI (컴파일 타임 `DetectiveTurnWindowDTO` / `PublicGameState` 격리)** |
| **무료 vs 유료 경계** | **무료 = 결정론적 로컬 알고리즘 AI (`Lv.1 ~ Lv.6 APEX` 전 단계 무료)** + 대구 100역(`클래식 대구` / `대구 커스텀`) + 사건 0호 1분 튜토리얼 · **유료 = BYO-A 전용(본인 API 키·로컬 Ollama·커스텀 MCP/Webhook 멀티 AI 연동 — 관리형 클라우드 크레딧 미운영, 서버 LLM 원가 ₩0)** + 전국 도시팩 + 스킨/8-Bit OST + Brain Lab + 온라인 패스 |
| **IP · 라이선스 법무** | **원작 상표·런던 지도·금지어 0%** (`Tools/check-ip-compliance.py` 한/영 CI 0건 통과) · 표준 6쌍(`BOKKI Train`, `괴도 K / Phantom K`, `순찰대 / Patrol`, `암행 패스 / Shadow Pass`, `급행 2연속 / Express 2X`, `운행 기록표 / Transit Log`) · [ATTRIBUTIONS.md](../../ATTRIBUTIONS.md) 26개 음원 SHA-256 1:1 대장 & GIS 합성/실측 투명 구분 |

```mermaid
flowchart LR
    P0["Phase 0 (완료)<br/>BOKKIKit Swift 6 + 41건 외부 감사 패치<br/>32+ 테스트 · 11 시트 · 26 음원(7.25 MiB)"] --> S1["Stage 1 · v1.0 (Build 1000–1999)<br/>완전 무료 (광고0 · IAP0)<br/>신규 BOKKIApp · 대구100 · Lv.1~6 · Watch v1"]
    S1 --> S2a["Stage 2a · v1.5 (Build 2000–2499)<br/>무료 + IAP (전국도시 · 스킨/OST<br/>유료 BYO-A 커넥터 · 변칙룰)"]
    S2a --> S2b["Stage 2b · v1.6 (Build 2500–2999)<br/>무료 + Brain Lab 선출시<br/>(₩3,300 / 부산보유자 ₩2,200)"]
    S2b --> S3["Stage 3 · v2.0 (Build 3000–3999)<br/>유료 앱 ₩4,400 (대구+부산+Brain Lab)<br/>S1~S2 적격 서포터 자동 보호"]
    S3 --> S4["Stage 4 · v3.0 (Build 4000+)<br/>기본 ₩0 복귀 + 월 ₩1,100 구독<br/>Cloudflare DO PvP · 독립시드 Mirror · 리그"]
```

---

## 1. Phase 0 — 검증 완료 기반 자산 (`Packages/BOKKIKit` · ✅ 완료)

| 산출물 | 구현 위치 | 검증 상태 |
|---|---|---|
| **Pure Swift 6 코어 패키지 (`iOS/macOS/watchOS`)** | `Packages/BOKKIKit/` (`BOKKICityData`, `BOKKICore`, `BOKKIDeduction`, `BOKKIAI`, `BOKKIPixelRenderer`, `BOKKIAudio`, `BOKKIPlaytestCLI`) | **7개 스위트 전 테스트 통과** (SHA-256 커밋·자유순서 연쇄·변칙 실행·밀집 비트셋·3-스템 오디오·StoreKit 경계 포함) |
| **대구 100노드 v2 정규 그래프** | `BOKKICityData/Resources/daegu-v2.json` (100역·340엣지·신천대로 6회랑·18시작카드) | `CityGraphLinter` 6대 게이트 에러 0 |
| **6단계 치팅 0% AI (`Lv.1~Lv.6 APEX`)** | `BOKKIAI` (`DetectiveAISolver`, `MrXAISolver`, `FastCityGraph`) | 4D vs 5D 분리 벤치마크 완료 (APEX 동급 4D ~46% / 5D ~63%), 공개 바이트 동일성 검증 PASS |
| **사건 0호 12역 튜토리얼 + 한/영 엔진** | `TutorialScenario.swift` (`PublicGameState` 전용 코치) + `BOKKILanguage.swift` | 정석/이탈/IP-클린/한영 전수 통과 |
| **16-Bit 픽셀 카탈로그 & 26종 상용 무료 오디오** | `BOKKIPixelRenderer` 11시트 (`palette-lock` 오차 0) + `BOKKIAudio` 6 BGM + 20 SFX (**`7.25 MiB` = 7,597,839 B**) | 번들 무결성 & 3-스템 `musicSubmix` 테스트 PASS *(SKScene/Metal 60fps 및 실제 RAM은 Phase 1 Xcode Instruments로 계측)* |
| **IP 클린업 자동 CI & 3기기 HTML 프로토타입** | `Tools/check-ip-compliance.py` · `preview/bokki-ui-ux-wireframe.html` · `preview/bokki-train-playable.html` | 한/영 금지어 **0건** · 헤드리스 Chrome 콘솔 에러 0 |

---

## 2. Stage 1 — `v1.0` 완전 무료 출시 (`Build 1000–1999`)

### 2.1 수익화 · 제품 정책
- **가격**: **₩0 완전 무료 (광고 0 · IAP 0 · 구독 0 · 상점 탭/미출시 유료 카드 미노출 `ISSUE-041`)**.
- **신규 순수 Xcode 프로젝트 (`BOKKIApp`)**: 기존 `TaptionTrain.xcodeproj`(GoogleMobileAds/Unity 포함) 절대 재사용 금지! `BOKKIApp` + `BOKKIWatch` 타깃만 깨끗하게 구성.

### 2.2 구현 범위 & UX
1. **첫 60초 〈사건 0호: 반월당 튜토리얼〉**: 12역 미니맵 · 6슬롯(3·6턴 목격) · 상시 건너뛰기 · 이탈 시에도 공개 상태 기반 동적 코치(`PublicGameState` 전용) · 패배 시 동일 배치 즉시 재도전.
2. **대구 100역 정규전 (`클래식 대구` / `대구 커스텀`)**: 4D 기본 경쟁(5D 별도 전적, 2~6인 공식 프리셋) · 고정 순 / 자유 협동 순(바통터치 연쇄 지원) · 작전 입안 · 무료 **`Lv.1~Lv.6 APEX`** 전 단계 · 3색 분필판 수동 추리 · 대구 커스텀 지형 물리(3호선 고가·지하상가·골목·개방공간·야시장·겨울 산/케이블카·하이라키 A+B).
3. **SpriteKit + Metal 16-Bit 픽셀 렌더러 (Phase 1 신규 구현)**: 정적 노선 캐시 레이어 + 동적 말/조명 레이어 분리, 카메라 원점 정수 스냅, 합법 목적지 우선 44pt 충돌 `2× Hub Loupe` + 하단 후보 목록, `Galmuri11`/`NeoDunggeunmo` + `BOKKIAudioEngine` (`musicSubmix` 3-스템).
4. **iPhone · iPad 원탁 & Apple Watch v1 (`TN3135` 준수)**:
   - iPhone 로컬: `WCSession` 직접 비밀 바이저 + 1홉 Taptic 심박(K 전용 1회 2연타).
   - iPad 카페 원탁: **페어링된 iPhone이 비밀 판정기(`WCSession`↔Watch)** 역할을 수행하고, 인증된 **iPhone↔iPad 로컬 Bonjour TLS**로 공개 투영만 전달. (iPhone 미연결 로컬 원탁은 사전 고지 후 단일 포인터 `400ms Hold-to-Peek` 커튼 + 손 떼면 즉시 잠금·초점 초기화).
   - 손목 내림(`isLuminanceReduced`) 시 민감 뷰 DOM/SwiftUI 계층 완전 제거 + 전송/ACK 상태 분리.

### 2.3 Stage 1 완료 게이트 (DoD) & 측정 분모
- **기술 게이트**: 아카이브 내 광고 SDK/요청 0, `check-ip-compliance.py` 0건, 저사양 실기기 10분 100역 이동 Instruments 60fps(p95/p99)·피크 RSS·열 상태·콜드 스타트 측정 완료, Watch 실기기 iPhone 중계·잠금·Wi-Fi 전환 검증 완료.
- **분리된 완주 지표 (`ISSUE-038`, `ISSUE-041`)**: 내부 회귀 시나리오 완주율 **100%** (QA) vs 출시 후 일반 유저 튜토리얼 완주율 **≥ 75%** · 첫 판 재대결/역할 교대 선택률 추적(무수집 원칙하 옵트인 테스트/집계만 사용).

---

## 3. Stage 2a (`v1.5`, `2000–2499`) & Stage 2b (`v1.6`, `2500–2999`) — 무료 + 인앱구매

### 3.1 StoreKit 2 상품 카탈로그 (소모성 전술 아이템 영구 폐지 · P2W 0%)

| 출시 밴드 | 카테고리 | SKU / 상품명 | 타입 | 가격 | 비고 |
|---|---|---|---|---:|---|
| **2a (`2000`)** | **전국 도시팩** | `city.busan` 부산 128역 (*광안대교·수영강 회랑*) | Non-Consumable | **₩2,200** | 첫 완주 후 고유 회랑 무료 미리보기 제공 |
| **2a (`2000`)** | **전국 도시팩** | `city.seoul72` 서울 72 / `city.seoul199` 수도권 199 / `city.gwangju` / `city.daejeon` | Non-Consumable | **₩1,500~3,300** | R2 CDN Ed25519 서명 배포 · 밀집 인덱스 `FastCityGraph` |
| **2a (`2000`)** | **전국 올인원** | `pass.allkorea` (**₩7,700**) / `pass.allkorea.upgrade` (**₩5,500**) | Non-Consumable | **₩7,700 / ₩5,500** | 업그레이드 SKU도 `PermanentFeatureOwnership` 100% 정규화 복원 |
| **2a (`2000`)** | **코스메틱/OST** | 16-Bit 테마 스킨 3종 / 8-Bit 칩튠 OST | Non-Consumable | **₩1,500~2,200** | 랭크 포함 전 모드 적용 |
| **2a (`2000`)** | **⭐ 멀티 AI 아레나 (BYO-A 전용)** | `ai.byok.connector` (본인 키 Gemini·Claude·GPT·Ollama·MCP/Webhook) | Non-Consumable | **₩3,300** | StoreKit 유료 결제 후 공급자 연결 전용(3.1.1 준수) · 실시간감 5법 · **관리형 크레딧 미운영(서버 LLM 원가 ₩0)** · **반복 가능 무키 심사 데모** 내장 |
| **2b (`2500`)** | **🧠 Brain Lab 선출시** | `pack.brainlab` (**₩3,300**) / `pack.brainlab.upgrade` (**₩2,200**, 부산 보유자) | Non-Consumable | **₩3,300 / ₩2,200** | 60종 법적 증명 3턴 양자 퍼즐 · F1 스케치패드 · 12보스 · `Retry My Blunder` · 1.35초 슬로모션 리플레이 · 막차전/이중괴도전 |

### 3.2 Stage 2 핵심 기술 & Apple 심사 준수 사항
- **멀티 AI 아레나 보안 (`ISSUE-017~021`, `029`)**: `TurnDecisionEnvelope` 레이스 차단 · `AIMemoryBank` 64KiB/12건/matchId 중복 방지 · `RuleMutationValidator` 암흑 간격 `≤9` & 엔진 직접 실행(`rulesHash` 고정) · 승인 목적지 전용 Egress 프록시(공인 IP 검증·리디렉션 차단·MCP 읽기 전용) · 외부 AI 제3자 전송 전 제공자·필드 미리보기 및 **명시적 동의/철회/삭제**(5.1.1/5.1.2).
- **결제 보안 (`ISSUE-009`)**: 거래 JWS 검증 + D1/DO 원장 적립 후 `transaction.finish()`. `CONSUMPTION_REQUEST`는 목적별 유효 동의 시에만 12시간 이내 전송, 미동의·철회 시 미호출.

---

## 4. Stage 3 — `v2.0` 유료 앱 전환 (`Build 3000–3999`, ₩4,400 / \$2.99)

- **신규 유료 구매자 영구 포함 번들**: **대구 100 + 부산 128 + Brain Lab + 12보스 + `Lv.1~6 APEX`** 영구 기본 포함 (스토어 설명 상단에 포함 항목과 선택 확장팩 가격을 투명하게 병기).
- **코호트 영구 보호 & 역차별 0% (`ISSUE-007`, `008`, `027`)**:
  - Stage 1·2 무료 다운로더는 무료 업데이트(재결제 ₩0).
  - **Stage 1·2 적격 서포터**(컷오프 이전 `부산 + 지정 추가 확장팩(서울/광주/대전/BYOK)` 또는 `올-코리아` 보유자)에게 **Brain Lab 자동 무료 영구 증정**!
  - 가격 전환 경계(`2999` 유료 취득 / `3000` 무료 취득)는 빌드 단독 추정에 의존하지 않고 **검증된 최초 거래·전파 시각·고객 지원 구제 원장(`verifiedPaidAppLedgerOverride`)**을 결합해 처리하며, 오프라인 미확인(`pendingVerification`) 시 기존 검증 권리를 절대 강등하지 않음.

---

## 5. Stage 4 — `v3.0` 온라인 월 정액 출시 (`Build 4000+`, 기본 ₩0 복귀 + 월 ₩1,100)

- **주력 구독 — `BOKKI 온라인 패스` (`₩1,100/월 · ₩9,900/연 · 신규 7일 체험`)**:
  1. **치팅 0% 온라인 PvP**: Cloudflare Workers + SQLite Durable Objects (`MatchRoomDO` Zero-Knowledge 투영) · 1v1 지휘관 랭크(전 좌석 인증 인간 강제 `ISSUE-005`) · 2~6인 친선방(비구독 친구 **월 3회 DO 원자 예약 게스트 초대** + 호스트 맵 공유).
  2. **독립 시드 2레그 `Duplicate Mirror` (`ISSUE-006`)**: 동일 경찰 배치 + 동급 난도 밴드 · Leg별 독립 비밀 괴도 K 시드 & SHA-256 커밋 · 양 Leg 종료 후 일괄 복기 공개 · Glicko-2 Dual-ELO 정산.
  3. **실시간(45초) + 비동기(24시간 · Inbox 중심)**: 계정당 최대 20방 · ActivityKit 8시간 수명 준수(선택 경기·마감 구간 집중 추적) · Watch 컴플리케이션 + Stage 4 Watch HTTPS REST 턴 제출.
  4. **구독 기간 혜택 (영구 소유와 완전 분리 `ISSUE-027`)**: 구독 중 전국 도시 올-언락 + Brain Lab + **BYO-A 커넥터 무제한** + 주간 30인 디비전 리그 + 오픈 MCP/Webhook AI 에이전트 리그 *(관리형 클라우드 크레딧 미운영, 서버 LLM 원가 ₩0)*.
- **기존 유료 구매자 & 서포터 보상 (`max` 1회 서버 검증 지급, Promotional Offer 오남용 금지)**:
  - **Stage 3 유료 구매자 (`3000–3999` / 구제 원장)**: 대구+부산+Brain Lab **오프라인 영구 유지** + **서버 검증 90일 무료 온라인 패스**.
  - **Stage 1·2 적격 서포터 (컷오프 이전)**: **서버 검증 30일 무료 온라인 패스** *(Stage 4 후기 부산 단독 구매자는 0일)*.

---

## 6. 단계별 실행 로드맵 · 전환 측정 분모 (`ISSUE-041`)

| 단계 | 버전 / `CFBundleVersion` | 과금 모델 | 예상 기간 | 핵심 전환 실험 & 측정 분모 |
|---|---|---|---:|---|
| **Phase 0** | Prototype | — | **✅ 완료** | 41건 외부 감사 반영 · Swift 6 전 테스트 통과 · IP 0건 |
| **Stage 1** | `v1.0` (`1000–1999`) | **무료 (₩0)** | 5주 *(실기기 Watch 통합 시연 후 재산정)* | 튜토리얼 시작→완주→첫 검거→같은 역할/교대 재대결률 |
| **Stage 2a** | `v1.5` (`2000–2499`) | **무료 + IAP** | 4주 | 도시 회랑 무료 미리보기 완료→도시 구매 · 무키 데모 체험→BYO-A 커넥터 전환 · D7/D30 |
| **Stage 2b** | `v1.6` (`2500–2999`) | **무료 + Brain Lab** | 2~3주 | 패배 판 분기 복기 체험→Brain Lab 구매 전환 · 서포터 무료 증정 만족도 |
| **Stage 3** | `v2.0` (`3000–3999`) | **유료 앱 ₩4,400** | 2주 | 스토어 노출→유료 구매 전환 · 환불률 · 중복 판매 0건 감사 |
| **Stage 4** | `v3.0` (`4000+`) | **무료 + 월 ₩1,100** | 5~6주 | 7일 체험→유료 갱신 · 주간 리그 1주→2주 재참여 · D30 구독 유지율 |
