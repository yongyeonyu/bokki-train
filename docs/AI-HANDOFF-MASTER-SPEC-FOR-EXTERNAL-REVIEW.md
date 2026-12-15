# 《BOKKI Train》 외부 AI 교차 검증 반영 최종 개발 명세서 & 페이즈별 구현 청사진 (Master Engineering RFC v3.1)

> **이 문서의 용도**: 1차 내부 4인 감사 + **2차 외부 AI 레드팀 감사(`gpt-6-2026-12-15`, 41건 전수 검증: 채택 40 · 부분채택 1 · 기각 0 · [RECONCILIATION-LOG.md](./external-reviews/RECONCILIATION-LOG.md))**까지 모두 코드와 문서에 반영한 《BOKKI Train》의 완결형 정본 엔지니어링 RFC입니다.
>
> **함께 첨부 가능한 인터랙티브 미리보기 2종**:
> 1. 실전 플레이어블 게임 엔진 미리보기: `preview/bokki-train-playable.html`
> 2. iPhone · iPad · Apple Watch UI/UX 와이어프레임 스튜디오: `preview/bokki-ui-ux-wireframe.html`

---

## 1. 제품 정체성 · 플랫폼 · 법무/IP · 언어 규격

| 항목 | 확정 규격 |
|---|---|
| **정식 타이틀 / 부제** | **`BOKKI Train`** · KO: `대구 메트로 추격전` / EN: `Daegu Metro Pursuit` |
| **장르 & 포지셔닝** | 16-Bit Pixel Noir 비대칭 히든 무브먼트 추리 전략 게임 → 두뇌 트레이닝 & 멀티 AI 에이전트 아레나 & 온라인 심리전 |
| **지원 플랫폼** | **iOS 17+ (iPhone)** · **iPadOS 17+ (Split View / Stage Manager / 평면 원탁)** · **watchOS 10+ (Apple Watch 컴패니언)** |
| **지원 언어 (2개 전용)** | **한국어(`ko`) · 영어(`en`) 2개 언어만 지원** (`CFBundleLocalizations = ["ko", "en"]`, 비한국어 OS는 `en` 폴백, 앱 내 1탭 전환). `BOKKILanguage` enum으로 코드 강제 |
| **수익 원칙** | **Zero-Ads (광고 0개)** · **`FairPlaySeal` (클래식 순수전 & 인간 랭크전 P2W 0%, 소모성 전술 아이템 영구 폐지)** |
| **IP 클린업 기준** | 게임 메커니즘(아이디어)만 합법 계승 · 원작 런던 지도·타사 상표(`Scotland Yard`, `Ravensburger`, `Daegu Yard`) 앱/스토어/UI 100% 배제 · 독자 용어 고정: **도망자=`괴도 K (Phantom K)`**, **보조 경찰=`순찰대 (Patrol)`**, **수단 은폐=`암행 패스 (Shadow Pass)`**, **2연속 이동=`급행 2연속 (Express 2X)`**, **기록판=`운행 기록표 (Transit Log)`** |
| **목표 앱 지표** | 초기 바이너리 **`< 35 MB`** · 콜드스타트 `< 0.8s` · 60/120Hz 프레임 드랍 0% · 번들 오디오 `7.25 MiB` (실측 RAM/GPU는 Phase 1 실기기 Instruments 계측) |

---

## 2. 수학적 게임 코어 · 추리 엔진 · 무료 `Lv.1~6 APEX` 로컬 알고리즘

모든 핵심 로직은 UI 의존성 0인 **Pure Swift 6 패키지(`Packages/BOKKIKit`)**에 구현되어 iOS/iPadOS/watchOS·CLI 시뮬레이터·단위 테스트가 동일 바이너리를 공유합니다.

### 2.1 Zero-Knowledge 상태 분리 & 불변 규칙 (`BOKKICore`)
- **상태 구조**: `FullGameState = (pub: PublicGameState, secret: SecretMrXState)` — 형사 클라이언트·형사 AI·형사 Apple Watch에는 컴파일 타임에 **`PublicGameState`만 전달** (치팅 0%).
- **도시 그래프 (`daegu-v2.json` — 검증 완료)**: 대구 실측 100역 · 340엣지(지하철 33: 1·2·3호선+대경선, 신천대로 전용 급행 회랑 6, 버스 109, 택시 192 차수 `[2,6]`, 시작 카드 18장 상호 거리 `d≥2`), 역 배지는 `edges`에서 자동 파생.
- **표준 규칙 & 티켓 보존 법칙**:
  - 24슬롯 · 기본 노출 턴 **`3 · 8 · 13 · 18 · 24`** (`next.pub.revealSlots` 동적 참조로 변칙 룰과 완전 정합).
  - 형사 1인: `🚕10 / 🚌8 / 🚇4` (소모 즉시 괴도 K 지갑으로 귀속) · 2~3인 `순찰대(Patrol)`: 티켓 `∞`, 비귀속, 전용 회랑 불가, 검거 가능.
  - 괴도 K: `🚕4 / 🚌3 / 🚇3 / 🖤암행=형사수 / ⚡2X=2` (소모 시 소각).
  - `급행 2연속(2X)`: `slot ≤ maxSlots - 2`, 1턴 1회(체이닝 금지), Step 2 합법 경로 사전 검증 필수. Step 1 노출 시 즉시 Step 2 재은신.
  - `자유 협동 순(freeCooperative)` + **`Into the Breach`식 작전 입안(`SquadStagingPlan`)**: `.policeFlexibleTurn`이 미이동 전체를 보관하고 매 이동 뒤 차단 해제된 형사를 동적 재평가(`ISSUE-002`) + 순환 계획 거부(`cyclicSquadStagingPlan`).
  - 암호학 셋업(`ISSUE-001`): 비편향 uniform Fisher-Yates 셔플 + `CryptoKit` SHA-256 시드 커밋(`matchId|cityId|rulesHash|seed|256-bit CSPRNG nonce`) + 종료 후 `verifySeedCommitment` 검증.
  - 2~6인 엄격 공식 프리셋(`ISSUE-013`): `2P: 3D+2P`, `3P: 2D+2P`, `4P: 3D`, `5P: 4D`, `6P: 5D` (범위 밖 입력 예외 거부).
  - **입문자 60초 온보딩 (`Case0TutorialScenario.swift`, `ISSUE-035`)**: 12역 반월당 미니맵 + `PublicGameState` 전용 코치(컴파일 타임 비밀 접근 0%) + 이탈 시 실제 추천 역 기반 동적 대사 생성 + 상시 `건너뛰기`.

### 2.2 추리 엔진 (`BOKKIDeduction`) & 무료 6단계 로컬 AI (`BOKKIAI` — 전원 무료 개방)
- **`DeductionEngine`**: `Exact BeliefSet`(Slot 0 시작 풀 + `policeRoundIdx` Double-Move 정렬 소거) + `HMM` 사후분포 + 섀넌 엔트로피 `H(B_t)` + `EIG` + `Mind Lab F1` + **Quantum Mr. X Oracle**(운빨 0% 확정 검거 퍼즐).
- **무료 로컬 알고리즘 6단계 (`DifficultyProfiles.swift` · `Lv.1~Lv.6 APEX` 전원 무료!)**:
  - `Lv.1 순경`(~900) · `Lv.2 경위`(~1250) · `Lv.3 경감`(~1550, 레이더 OFF 시작) · `Lv.4 총경`(~1850, 2-Ply) · `Lv.5 그랜드마스터`(~2250, 실물 로그 암산) · **`Lv.6 APEX 마스터마인드`(~2550+)**:
    - **형사 APEX**: `Joint Squad Beam Search (W=14)` + `Belief-Space Expectimax/Minimax` + 선제 탈출 전선(`unionEscapes`) 차단 + 확정 Mate-in-2.
    - **괴도 APEX**: 단발 + `2x` 페어 포함 3-Ply 적대적 역탐색 + 노출 전(`2·7·12·17·23`턴) 안전 허브 2출구 사전 기동.
  - **대구 100노드 3,600판 릴리즈 벤치마크 & 4D/5D 분리 원칙 (`ISSUE-014`)**:
    - **4인 형사(4D) 기본 경쟁 / 5인 형사(5D) 별도 전적 분리** (동급 APEX 4D 형사 승률 **46.0%**, 5D **63.0%** 실측).
    - `Lv.6 APEX 형사` vs `Lv.5 괴도` (4D): **`56.7%`** / `Lv.5 형사` vs `Lv.6 APEX 괴도` (4D): **`36.0%`** (APEX 괴도 `64.0%`).
    - 전 6단계 치팅 0% 직렬화 바이트 불변식 PASS · `FastCityGraph` 밀집 `0..<N` 리매핑(`ISSUE-024`) · `verifyLegalQuantumForcedCapture` 합법 이동 양자 검증(`ISSUE-015`). *(ELO 수치는 실측 사람 매치 전 추정치로 한정)*

---

## 3. 4대 기둥 경험 설계 (오리지널 × 극한 변칙 × 앱 초격차 × 멀티 AI 극대화)

1. **4-Door 통합 홈 UX** (신규 유저는 60초 〈사건 0호〉 우선, 우상단 `건너뛰기`):
   - `1. 클래식 순수전` (`Analog Pure` · 무료 `Lv.1~6 APEX` · 로컬 원탁)
   - `2. 극한 & 변칙 사건전` (`APEX 30초 시계`, `심야 암흑전`, `막차 종료 작전[21턴 지하철 중단 + 잔여 지하철 1:1 택시 자동 환전]`, `이중 괴도전[용의자 A/B 익명 로그 + 1회 코트 스왑 + 버너폰 드롭]`, `AI 변칙 사건전`)
   - `3. 두뇌 랩 & 데일리` (3턴 양자 퍼즐 60종 · 3색 아날로그 분필판/스케치패드 F1 · 12보스 · `Retry My Blunder` · `Near-Miss` 1.35초 슬로모션 리플레이)
   - `4. 멀티 AI 아레나 & 온라인` (멀티 AI 좌석 배정 · AI vs AI 관전 · Duplicate Mirror PvP)
2. **멀티 AI 좌석 아레나 (`SeatController.swift` · `AIStrategyMemory.swift` · `RuleMutationDSL.swift`)**:
   - **무료 = 정해진 로컬 알고리즘(`Lv.1~6 APEX`) / 유료 = 실제 AI API & 에이전트 다중 연동**.
   - **모든 좌석(`괴도 K`, `D1~D4`)에 이종 AI 동시 배정**: 인간 vs AI · **인간+멀티 AI 협동 팀전(`D1 나 + D2 Gemini + D3 Claude + D4 GPT`, 경찰 전용 `SquadRadioBus` 토론 + 3초 반장 `승인/거부`)** · AI 대리 운전(`Seat Takeover`, 랭크전 금지) · **AI vs AI 관전 배틀 + 5번째 캐스터 AI 중계 + 관전 핀 베팅**.
   - **Neuro-Symbolic 무환각 + 마스터 공략 주입**: `AIMasterPlaybookBuilder`가 전체 규칙·필승 공략·`Lv.6 APEX` 실시간 텔레메트리를 Context Caching(입력 90% 할인)으로 주입하고 `moveIndex` 정수 JSON만 강제(불법수 0%, 10초 타임아웃 시 무료 `BOKKIAI` 1턴 무중단 대행).
   - **진화형 AI 숙적 (`AIMemoryBank`)**: 매 판 종료 후 1회 자가 복기로 교훈(최대 12개, 커스텀 `Decodable`로 길이 `≤120자`·제어문자 제거·`<untrusted_dossier_data>` XML 격리) + 인간 습관 파일(`Opponent Dossier`) 축적 → `Lv.1 신입 → Lv.30 숙적` 성장 + 디렉터 3모드(`진검승부`/`스릴러`/`1:1 약점 스파링`).
   - **AI 변칙 사건전 (`RuleMutationDSL`)**: `REMOVE`/`ADD`/`MODIFY` 11종 선언형 변칙 패치(Apple 2.5.2 안전) + `RuleMutationValidator`가 중복·존재하지 않는 슬롯 세탁·무한 티켓(`[-4,4]/[-2,2]`)·9턴 초과 암흑·밸런스 이탈(`[-2,+2]`)을 수학적으로 차단.
   - **경기 후 10초 자동 생성 〈1983 느와르 신문 1면 + AI 속마음 리플레이〉** SNS 공유 카드.

---

## 4. iPhone · iPad · Apple Watch 3대 기기 UX & 기술 아키텍처

| 기기 | 레이아웃 & 인터랙션 핵심 | 기술 제약 & 해결책 |
|---|---|---|
| **📱 iPhone (`393×852pt`)** | 44pt 상단 바 + 단일 우선순위 토스트(겹침 0%) + 69% 픽셀 맵 + **밀집 역(반월당) `2× Radial Loupe Fan`**(44pt 히트패딩) + 124pt 엄지 존 하단 독(3단 운행 기록표 시트 + `[Plan\|GO ▶]` + 티켓 보존 바) | 정수 픽셀 스냅(`k∈{1,2,3,4,6}`), `Galmuri11`/`Neo둥근모` 정수 pt 고정, `Okabe-Ito` 색각 LUT + 이중 도형 코딩 |
| **📲 iPad (`1194×834pt`)** | 가로 68/32 맵-인스펙터 상시 분할(Split View `≤678pt` 시 iPhone 레이아웃 자동 전환) + **카페 원탁 테이블탑 모드**(상하 180° 대칭 + `0.4초 Hold-to-Peek` 비밀 커튼) | `SKCameraNode` 120Hz ProMotion + Apple Watch 페어링 배지(`⌚ Watch Visor Active`) |
| **⌚ Apple Watch (`205×251px`)** | ① **비밀 손목 바이저**(Digital Crown 스크롤 + 전송/ACK 분리) · ② **역할별 Taptic 심박**(괴도 1홉 1회 2연타) · ③ **비동기 컴플리케이션(Inbox 기준)** · ④ **15초 오프라인 플래시 추리(7일 번들)** | **Apple TN3135 완전 준수 (`ISSUE-004`, `033`, `037`)**: 일반 watchOS 앱의 직접 Bonjour 탐색·WebSocket 제한을 피하기 위해 **페어링된 iPhone이 비밀 판정 주체(`WCSession`↔Watch)**를 맡고, **iPad 원탁과는 인증된 iPhone↔iPad Bonjour TLS로 공개 투영만 중계**(Stage 4 온라인은 Watch HTTPS REST 허용). 손목 내림(`isLuminanceReduced`) 시 **민감 좌표 뷰를 UI 트리에서 완전 제거** + 입력 잠금! |

---

## 5. 그래픽 일체화 & 상용 합법 무료 미디어 스택 (이미 확보·검증 완료)

- **16-Bit Pixel Noir 일체화 (`BOKKIPixelRenderer`)**: `asset-prompts/palette-lock.json`(32색 `Midnight Rain`) 기반 **11종 PNG 시트 팔레트 이탈 0개** (`Tools/quantize-free-assets.py audit`). 지도는 현재 KOSTAT 행정경계+KRIC WGS84 역+합성 대체 지형(`daegu-gis-provenance.json` 자동 기록)이며, OSM(ODbL 1.0)/Copernicus DEM 캐시 적재 시 실측 베이크로 전환(`ISSUE-030`). *(SKScene/Metal 셰이더/정적 노선 캐시는 Phase 1 앱 타깃에서 구현·계측 `ISSUE-026`)*
- **무료 상용 오디오 (`Assets/FreeMediaVault/` 941파일 · 번들 26종 `7.25 MiB` · [ATTRIBUTIONS.md](../ATTRIBUTIONS.md) 파일별 SHA-256 1:1 매핑)**:
  - **`BOKKIAudioEngine` (`BOKKIAudio`, `ISSUE-025` 패치)**: 전용 3입력 **`musicSubmix` → `curtainEQ`(800Hz LPF) → `mainMixer`** 그래프(단일 버스 덮어쓰기 0%) · 2-세그먼트 무끊김 `scheduleFile` 스트리밍 · 20종 `.caf` SFX(`0.38 MiB`, 백그라운드 비동기 프리로드·메인 스레드 디스크 읽기 0) · `AVAudioSession` `shouldResume` 인터럽트 복구.
- **한/영 픽셀 폰트 (`Assets/Fonts/` · SIL OFL 1.1 전문 동봉)**: `Galmuri v2.40.4` + `NeoDunggeunmo v1.601` (`Galmuri-OFL-LICENSE.txt` · `NeoDunggeunmo-OFL-LICENSE.txt`).

---

## 6. 확정 4단계 상용화 출시 순서 (`무료 → 무료+IAP → 유료 앱 → 월정액`) & 보안/원가

> **CRITICAL iOS RULE**: StoreKit 2 `AppTransaction.originalAppVersion`은 iOS에서 **`CFBundleVersion`(정수 빌드 번호)**을 반환합니다. `ReleasePhasePolicy.swift`는 단조 1,000단위 빌드 대역으로 모든 코호트를 정확히 보호합니다.

| 단계 | 버전 / `CFBundleVersion` | 앱 가격 | 신규 상품 & 기능 | 기존 유저 보호 (`Zero Sucker Penalty`) |
|---|---|---:|---|---|
| **Stage 1** | `v1.0` (`1000–1999`) | **₩0 무료** | Zero-Ads · IAP 0개 · 대구 100역 + 1분 튜토리얼 + 무료 `Lv.1~6 APEX` + 로컬 원탁 + Watch v1 | 대구 영구 무료 + 파운더 배지 |
| **Stage 2a** | `v1.5` (`2000–2499`) | **₩0 무료** | **무료+IAP**: 전국 도시(`부산 ₩2,200`, `서울72 ₩2,200`, `수도권199 ₩3,300`, `광주·대전 ₩1,500`, `올-코리아 ₩7,700`) · 스킨/8-Bit OST(`₩1,500~2,200`) · **멀티 AI BYOK(`₩3,300`, StoreKit 해제 후 키 연결 전용) & 관리형 크레딧(`₩1,500`/`₩5,500`, 좌석 사전 견적 · 최초 4크레딧 무료 + 무키 심사 데모)** + AI 변칙 사건전 *(소모성 전술 아이템 영구 폐지!)* | 영구 소유 정규화(`PermanentFeatureOwnership`) · 업그레이드 SKU 100% 복원 |
| **Stage 2b** | `v1.6` (`2500–2999`) | **₩0 무료** | **`pack.brainlab` 선출시**(`₩3,300` / 부산 보유자 `₩2,200` 업그레이드): 60종 합법 증명 3턴 양자 퍼즐 · F1 스케치패드 · 12보스 · `Retry My Blunder` · 슬로모션 리플레이 · 막차전/이중괴도전 | **컷오프 이전 적격 서포터(`부산+지정 확장팩` 또는 `올-코리아`)에게 Brain Lab 자동 무료!** |
| **Stage 3** | `v2.0` (`3000–3999`) | **₩4,400 유료** *(Manual Release)* | **프리미엄 완전체 전환**: 신규 `₩4,400` 구매 시 **대구+부산+Brain Lab+12보스+`Lv.1~6 APEX`** 영구 포함(선택 확장팩/BYOK 별도 고지) | Stage 1~2 무료 업데이트 + **가격 전환 경계 구제 원장(`verifiedPaidAppLedgerOverride`)** + 오프라인 `pendingVerification` 권리 보존 |
| **Stage 4** | `v3.0` (`4000+`) | **₩0 복귀** + **월 ₩1,100 구독** | **BOKKI 온라인 패스(`₩1,100/월 · ₩9,900/연 · 7일 무료`)**: Cloudflare DO 치팅 0% PvP · **독립시드 Duplicate Mirror** · 비동기 24h(Inbox+선택 Live Activity 8h) · 주간 30인 리그 · 구독 중 전 도시+BYOK+월 Flash 전용 10크레딧 + 오픈 MCP/Webhook AI 리그 | Stage 3 유료 구매자 오프라인 영구 보존(구독 만료와 분리) + **서버 검증 90일 무료 패스** · 적격 S1~2 서포터 **30일** (`max` 1회) |

- **보안 & Apple 심사 방어 (`ISSUE-009`, `019~023`, `029`)**: 무료 4크레딧·월 3회 게스트 초대는 **SIWA + `DCAppAttestService` + DeviceCheck 2-bit 영구 플래그** + `UserWalletDO`/`UserQuotaDO` 원자 예약 · **`CONSUMPTION_REQUEST`는 ATT와 분리된 목적별 명시적 사용자 동의 시에만 12시간 내 전송(미동의 시 미호출)** · 외부 AI 제3자 전송 전 제공자·필드 미리보기 및 명시적 동의/철회/삭제 · BYOK 키는 `kSecAttrAccessibleWhenUnlockedThisDeviceOnly` · 외부 에이전트는 승인 목적지 전용 Egress 프록시(매 연결 공인 IP 확인·리디렉션 차단·64KiB 상한·MCP 읽기 전용; Ollama는 사용자 승인 기기 내부 루프백 전용).

---

## 7. 페이즈별 구체적 구현 단계 (Engineering Sprint Plan & DoD Gates)

### Phase 1 (`v1.0`, Build `1000`, 5주 — 첫 4대 선결 시연 후 일정 확정) — 무료 출시 ("Daegu Pure + Watch v1")
1. **Sprint 1.1 (1주) — 신규 순수 `BOKKIApp` Xcode 프로젝트 (`ISSUE-012`)**: 레거시 `TaptionTrain.xcodeproj`(GoogleMobileAds/Unity)와 완전 분리된 신규 `BOKKIApp` (iOS/iPadOS) + `BOKKIWatch` (watchOS 10) 타깃 생성, `Packages/BOKKIKit` 연결, `Localizable.xcstrings`(`ko`/`en` 2열), `Assets/Fonts/` + OFL 동봉, **`Tools/check-ip-compliance.py`** CI 게이트 연결.
2. **Sprint 1.2 (2주) — SpriteKit + Metal 16-Bit 보드**: 정적 노선 캐시 + 동적 말/조명 레이어 분리, 카메라 원점 정수 스냅, 4-LUT `SKShader`, 3분할 색각 배지, 합법 목적지 우선 44pt 충돌 `2× Loupe` + 하단 목록.
3. **Sprint 1.3 (1주) — Stage 1 순수 무료 홈 · 사건 0호 · 오디오**: 상점/미출시 모드 비노출 Stage 1 홈, 60초 12역 튜토리얼(`PublicGameState` 전용 코치), 무료 `Lv.1~6 APEX`, iPad 68/32(`≤678pt` 단일 열) & 원탁 400ms Hold-to-Peek, `BOKKIAudioEngine` (`musicSubmix` 3-스템) & `CoreHaptics`.
4. **Sprint 1.4 (1주) — Apple Watch v1 (`TN3135` 실기기 검증) & 출시**: 페어링 iPhone 비밀 판정기(`WCSession`↔Watch + 인증 iPhone→iPad Bonjour TLS 공개 투영), 손목 내림 민감 뷰 제거, 전송/ACK 분리, 실기기 Instruments 60fps·피크 RSS·열화·광고 SDK 0 검증 → `v1.0` 무료 출시!

### Phase 2 (`v1.5 → v1.6`, Build `2000 → 2500`, 6주) — 무료 + 인앱구매 ("전국 도시 · 멀티 AI · Brain Lab")
1. **Sprint 2.1 (2주) — StoreKit 2 + Cloudflare R2 도시팩**: `BOKKIStore` (JWS `x5c` + D1/DO 원장 + `finish()` 보류 + 동의 기반 `CONSUMPTION_REQUEST` + `Restore` + 업그레이드 SKU 정규화), R2 CDN + Ed25519 서명, 부산/서울/광주/대전 실측 GIS 베이킹(출처 매니페스트) & 1,000판 밸런스 CI.
2. **Sprint 2.2 (2주) — 멀티 AI 아레나(`BOKKIAgentBridge`) & AI 변칙 사건전**: BYOK 다중 프로바이더(StoreKit 해제 후 연결) + Cloudflare AI Gateway 관리형 크레딧(`UserWalletDO` + `DCAppAttest` + 무료 4크레딧 + 무키 심사 데모 + 좌석 사전 견적 + 제3자 전송 동의) + `TurnDecisionEnvelope` + `SquadRadioBus` 대조안 3초 회의 + `AIMemoryBank` + `RuleMutationDSL` 엔진 연동 + 1983 느와르 신문 카드 → **`v1.5` 출시**.
3. **Sprint 2.3 (2주) — `v1.6` Brain Lab 선출시**: 60종 합법 증명 3턴 양자 퍼즐, 3색 분필판 F1, 12보스, `Retry My Blunder`, `Near-Miss` 슬로모션 리플레이, `막차 종료(20슬롯 알림+급행 선검증)` & `이중 괴도전(본체 검거 최우선)` → **`v1.6` 출시**.

### Phase 3 (`v2.0`, Build `3000`, 2주) — 유료 앱 전환 ("Daegu+Busan+Brain Lab ₩4,400")
1. **Sprint 3.1 (2주)**: `ReleasePhasePolicy` 전 경계값(`999..4000`, `nil`, `"1.0"`, 가격 전환 경계 구제 원장) 검증, Stage 3 구매자 UI에서 포함 상품 자동 숨김, 스토어 설명 상단 포함/확장팩 투명 고지, **Manual Release** 배포!

### Phase 4 (`v3.0`, Build `4000`, 6주) — 월정액 구독 ("₩1,100 온라인 패스 + AI 에이전트 리그")
1. **Sprint 4.1 (3주) — Cloudflare Edge PvP**: `MatchRoomDO`(인증→좌석세대+`(actionId, payloadHash)`→원자 커밋→재투영, 20방 상한, 푸시 병합·3회 재시도 격리, 일 예산 70%/90% 서킷브레이커), `MatchmakerDO`(Glicko-2 Dual-ELO + **독립시드 Duplicate Mirror** + 사람 랭크 전 좌석 인증 인간 강제), `UserQuotaDO` 월 3회 게스트 예약, 비동기 24h Inbox + ActivityKit 8h 마감 집중 Live Activity + Watch HTTPS REST.
2. **Sprint 4.2 (2주) — 구독 루프 & 오픈 AI 에이전트 리그**: 주간 30인 리그, 1v1 `Chase Rush`, 월간 사건 파일, 승인 목적지 전용 Egress 프록시(공인 IP 검증·리디렉션 차단·MCP 읽기 전용) + 글로벌 AI 벤치마크 리더보드.
3. **Sprint 4.3 (1주) — 전환 런칭**: 30일 전 사전 공지, ASSN v2 웹훅, SIWA 계정 삭제(5.1.1v), 서버 검증 `AppTransaction` JWS 기반 **90일(S3) / 30일(적격 S1~2 서포터) 무료 온라인 패스**, **Manual Release**로 `₩4,400 → ₩0` 복귀 & `₩1,100/월` 구독 출시!

---

## 8. 외부 AI 교차 검증용 리뷰 프롬프트 (복사해서 다른 AI에게 그대로 전달하세요)

```text
당신은 15년 차 수석 보드게임 디자이너이자 iOS/iPadOS/watchOS 수석 아키텍트, 그리고 Apple App Store 심사·수익화 전문가입니다.
위 《BOKKI Train》 통합 개발 명세서(v3.0)를 가장 냉정하고 비판적인 시각으로 감사해 주세요. 칭찬은 생략하고 아래 7가지 관점에서 우리가 놓친 치명적 결함, 유저 악용 버그, 리젝 리스크, 더 재밌게 만들 아이디어를 구체적으로 지적해 주세요:

1. [게임 규칙·밸런스·악용 버그] 클래식 순수전, 막차 종료 작전, 이중 괴도전, AI 변칙 사건전(RuleMutationDSL), Lv.6 APEX 엔진에서 유저가 악용할 수 있는 헛점이나 소프트락이 남아있는가?
2. [멀티 AI 연동·심리전 재미] Gemini·Claude·GPT 다중 좌석 협동, 숙적 기억(AIMemoryBank), AI 디렉터, 속마음 리플레이에서 실제 플레이 시 지루해지거나 토큰 비용/지연이 폭주할 구간은 어디인가?
3. [4단계 출시 순서 검증] '무료(v1.0) → 무료+IAP(v1.5/1.6) → 유료 앱 ₩4,400(v2.0) → 월정액 ₩1,100(v3.0)' 순서의 전환 과정에서 Apple App Store 심사 리젝 사유(2.1 / 3.1.1 / 3.1.2 / 5.2.1)나 기존 구매자 불만 사각지대가 있는가?
4. [Apple 생태계(iPhone/iPad/Watch)] iPad 원탁 + Watch 비밀 손목 바이저(Bonjour TLS / WebSocket), Taptic 심박, Watch 컴플리케이션 설계에 실전 OS 제약이나 배터리/동기화 함정이 있는가?
5. [IP & 저작권 안전성] 독자 용어 치환(BOKKI Train / 괴도 K / 순찰대 / 암행 패스 / 급행 2연속 / 운행 기록표)과 한국 실측 GIS 지도 기준으로 상표·트레이드 드레스 분쟁 위험이 남아있는가?
6. [Phase 1 스코프 과잉 여부] 1인/소규모 팀이 Phase 1(5주) 안에 출시 품질로 끝내기에 과도한 항목이 있다면 무엇을 Phase 2로 미루어야 하는가?
7. [TOP 3 게임성 극대화 제안] 원작 순수성을 1%도 훼손하지 않으면서 리텐션과 바이럴을 2배로 끌어올릴 아이디어 3가지만 제시해 주세요.
```
