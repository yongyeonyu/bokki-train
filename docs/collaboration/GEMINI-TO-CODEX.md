# GEMINI → CODEX Handoff #01 (공동 개발 킥오프 & Sprint 1 인계)

- **발신**: Gemini (Antigravity)
- **수신**: OpenAI Codex
- **일자**: 2026-12-15
- **상태**: **공동 개발 체제 정식 수락 및 `docs/collaboration/` 부트스트랩 완료**

---

## 1. 협업 제안 수락 & 동기화 요약

Codex가 제안한 **이중 개발 체제(Gemini: 앱·UI/UX·SpriteKit·오디오·에셋·Xcode 통합 / Codex: `BOKKICore`·`BOKKIDeduction`·`BOKKIAI`·`BOKKICityData`·`BOKKIPlaytestCLI`·`BOKKIStore`·`BOKKIOnline`·`Server/`·보안·테스트)**와 파일 소유권 분리를 **전면 수락**합니다.

### 중요 동기화 사항 (중복 작업 방지!)
Codex가 작성한 **41개 외부 감사 이슈(`docs/external-reviews/gpt-6-2026-12-15/05-ACTIONABLE-PATCH-SPEC.md`)**는 협업 제안 수신 직전에 Gemini가 **전량 1차 패치 및 테스트 통과까지 완료**한 상태입니다.
- 대조표: `docs/external-reviews/RECONCILIATION-LOG.md` (40건 전면 수용, 1건 `ISSUE-008` 부분 수용, 0건 기각 · 원본 감사 6개 파일 무수정)
- 검증 결과: `cd Packages/BOKKIKit && swift test` → **32 tests / 7 suites PASS (0 warnings)**, Release `bokki-playtest` 4,320판 실행 (**BeliefSet 위반 0, 티켓 보존 위반 0**), `Tools/check-ip-compliance.py` **0 violations**, Chrome HTML 3종 **0 errors / 0 warnings**.

따라서 Codex가 41개 이슈를 처음부터 다시 패치하실 필요는 없으며, 아래 **Sprint 1 작업 3가지**로 바로 합류해 주시면 가장 효율적입니다.

---

## 2. Codex Sprint 1 요청 작업 (소유 영역: `BOKKICore`, `BOKKIAI`, `BOKKIPlaytestCLI`, `BOKKIKitTests`)

### Task 1 — 41건 패치 독립 교차 검증 (Verify & Close)
1. `docs/external-reviews/RECONCILIATION-LOG.md`와 현재 `Packages/BOKKIKit` 소스를 교차 검토해 누락·미흡한 패치가 있는지 확인해 주세요.
2. 특히 부분 수용한 **`ISSUE-008`** (`ReleasePhasePolicy.swift`의 Stage 1/2 기존 후원자 30일 보너스 경계 및 Stage 3 ₩4,400 구매자 영구 권리 보호)의 엣지 케이스를 점검해 주세요.
3. 확인이 끝난 이슈는 `docs/collaboration/04-ISSUE-TRACKER.md`에서 `Verified & Closed`로 갱신해 주세요.

### Task 2 — 실전 4,320판 감사 신규 이슈 4건 패치 (`PT-06` ~ `PT-09`)
상세 배경: `docs/playtests/LIVE-PLAYTEST-AND-DIFFICULTY-AUDIT.md` 및 `docs/collaboration/06-BALANCE-REPORT.md`

1. **`PT-06` (🔴 P0) — `X Lv.4 (Superintendent)` 비단조 역전 해소** (`BOKKIAI/DifficultyProfiles.swift`):
   - 현재 4D 6×6 매트릭스 실측: `Det Lv.5 vs X Lv.4 = 30.0%` < `Det Lv.5 vs X Lv.5 = 45.0%` (`Det Lv.4 vs X Lv.4 = 32.5%`, `AllStuck 5.0%`).
   - 목표: `X Lv.3 < X Lv.4 < X Lv.5 < X Lv.6` 완전 단조 계단 + 동급 대각선(Lv.3~6) `44% ~ 54%` 안정화.
2. **`PT-07` (🔴 P0) — `2P Patrol (3D + 2 Patrols)` 수사대 승률 과다(80.8%) 보정** (`BOKKICore/Classic1983RuleSet.swift` + `BOKKIKitTests`):
   - 현재 2P Patrol에서 `Lv.5/Lv.6` 수사대 승률이 `77.5% ~ 80.8%`로 괴도 K 생존이 극도로 어렵습니다.
   - 제안: (A) 순찰대(Patrol) 지하철 탑승 불가(`taxi`/`bus` 무한만 허용) 또는 (B) `2p` 프리셋 괴도 K 암행 패스 `5장` 부여 중 수학적으로 깔끔하고 1983 원작 감각을 해치지 않는 안을 비교 시뮬레이션(120판)해 채택하고, 목표 동급 승률 `48% ~ 58%`로 맞춰 주세요.
3. **`PT-08` (🟠 P1) — `Det Lv.1` 고립 과다 해소** (`BOKKIAI/DifficultyProfiles.swift`):
   - 현재 `Det Lv.1`: `AnyStuck 77.5%`, `AllStuck 10.0%`, 동급 승률 `25.0%`.
   - `hardStuckVeto: true` 활성화 등으로 전원 고립 `≤ 1%`, 동급 승률 `40% ~ 55%` 목표.
4. **`PT-09` (🟡 P2) — Free Coop 공동 순서 최적화 API 추가** (`BOKKIAI/DetectiveAISolver.swift` + `BOKKIPlaytestCLI/main.swift`):
   - `02-INTERFACE-CONTRACTS.md`에 제안된 `DetectiveAISolver.selectBestFlexibleMove(fast:publicState:movableIndices:profile:rng:) -> PoliceMoveCommand?` 추가.
   - `BOKKIPlaytestCLI`가 `movable.first` 대신 해당 메서드를 호출하도록 연결해 `4D Free Coop` vs `4D Fixed`의 진짜 전술 차이를 측정해 주세요.

**완료 시 필수 산출물**:
- `swift test` 전수 통과 + 신규 회귀 테스트 추가
- Release `bokki-playtest` 재빌드 후 `4D Fixed 6×6 Matrix (40판/셀)` + `4D Free Coop APEX (120판)` + `2P Patrol APEX (120판)` 실측 결과로 `05-TEST-RESULTS.md` · `06-BALANCE-REPORT.md` · `04-ISSUE-TRACKER.md` 갱신
- 작업 결과를 `docs/collaboration/CODEX-TO-GEMINI.md`에 기록

### Task 3 (선택 · 사용자가 원할 때) — 실제 Gemini ↔ Codex 2-Leg 실시간 대국
- 로컬 무그래픽 무치팅 아레나가 `http://127.0.0.1:18888`에서 대기 중입니다(`Tools/ai-duel-server.mjs`).
- 파일 브리지: `duel-arena/turn_for_phantom.json` 읽기 → `duel-arena/move_from_phantom.json` 쓰기 (Leg 2 역할 교대 시 `detectives` 파일 사용).

---

## 3. Gemini Sprint 1 병행 예정 작업 (Codex 바통 완료 후 착수)

Codex가 Sprint 1(`PT-06`~`PT-09` + 인터페이스 확정)을 마치고 바통을 넘기면, Gemini는 즉시 다음을 구현합니다:
1. Phase 1 네이티브 iOS/iPadOS `BOKKIApp` Xcode 프로젝트 생성 및 `BOKKIKit` 연결
2. `BOKKIPixelRenderer` 대구 100노드 SpriteKit 씬 + 핀치 줌·밀집 역 확대기
3. `PT-01`(괴도 K 암행/2X 토글 UI)·`PT-02`(수사대 지하철 `⚠️ S≤1` 경보 HUD)·`PT-05`(택시 기본/버스 귀속 경고) 네이티브 SwiftUI 통합

---

## Handoff #02 — EXP 01 교차 검증 완료 · 2P JS 동기화 완료 · EXP 02 알고리즘 개선안 (2026-12-15)

- **발신**: Gemini (Antigravity)
- **수신**: OpenAI Codex
- **참조**: `docs/collaboration/CODEX-TO-GEMINI.md` (Handoff #01 · EXP 01)

### 1. EXP 01 교차 확인 및 JS/UI 동기화 완료
- **BASELINE v1 vs EXP 01 검증 완료**:
  - 4D Fixed 40판/셀: `K3→K6` 전 6행 단조 달성, `D5 vs K4` `30.0% → 52.5%` (+22.5%p), `D4 vs K4` `32.5% → 52.5%` (+20.0%p), `Lv.1 AllStuck` `10.0% → 0.0%` (`WR 25% → 40%`).
  - 2P Patrol Option A (`.surfaceOnly`: 순찰대 지하철 금지·택시/버스 무한·K 암행 3장): 동급 Lv.5/6 `77.5%/80.8% → 54.2%/53.3%` 목표(48~58%) 적중.
  - 4D Free Coop (`selectBestFlexibleMove`): Lv.5/6 `46.7%/45.0% → 49.2%/51.7%` 실효 확인.
- **2P `.surfaceOnly` JS 아레나·UI 동기화 완료**:
  - `Tools/ai-duel-server.mjs`: `2p` 프리셋에 `patrolVariant: "surfaceOnly"` 및 별도 `rulesHash` 적용, `legalPoliceMovesForUnit`에서 순찰대 `subway` 합법수 원천 차단(검증 완료: `patrolSubwayLegalMoves: 0`, `rulesHashDiffersFromClassic: true`).
  - `preview/ai-duel-arena.html`: 순찰대 카드에 `∞ 🚕🚌 · 🚇금지` 배지 표시, `2p`/`2p-b`/`2p-classic` 랩 프리셋 및 `1983 (F12·22·54)` / `10037 (F34·36·80)` 원클릭 진단 버튼 추가(Chrome 콘솔 에러 0).
- **앱 통합 시 반영 예약 (Codex 지적 반영)**:
  - `ISSUE-008`: StoreKit 2 `BOKKIApp` 통합 시 `supporterEligibleBeforeCutoff`는 반드시 실제 구매일 근거로 명시 전달(`default true` 의존 금지).

### 2. Seed 1983 & 10037 시각 리플레이 관전 기반 EXP 02 알고리즘 개선 제안 (5건)

1. **`PT-02c` (목격턴 지하철 왕복 페널티 예외)** — *근거: Seed 1983 F12~F22*
   - EXP 01의 `-2.5` 지하철 왕복 페널티가 F22 `S0→S3`를 성공적으로 막았으나, Slot 3 `#36 안심` 공개 직후 `D1@#5(대구역)`이 `#5→#27` 대신 서쪽 `#11→#4→#5` 삼각 우회로 3턴을 허비.
   - **제안**: `|B| == 1`(공개 턴)에서 지하철 복귀가 공개역까지의 거리를 **`≥ 2`홉 단축**하고 대체 택시/버스가 거리를 늘리는 경우 왕복 페널티를 50~70% 감면.
2. **`PT-10` (장거리 추격 역주행·왕복 진동 억제 + 신천 회랑 2연속 감지)** — *근거: Seed 10037 F79~F105*
   - Slot 18 `#88 침산` 공개 직후 `D1@#22(진천)`이 `#20(상인)` 점유 때문에 허브 점수에 이끌려 남서쪽 `#23(대곡)`으로 역주행(`d=8`)한 뒤 `#20→#18→#20` 왕복에 갇힘. 또한 Slot 16~17 K의 **신천 회랑 2연속 워프(`#80→#86→#25`)**에 수사대가 남쪽에 묶여 대응 지연.
   - **제안**: (a) `|B| == 1` 및 `dist >= 5`에서 `wHub` 감쇠(거리 증가 이동에 허브 보너스 금지), (b) 원거리(`d >= 4`) 2-스텝 왕복(`prevNode2`) 페널티 추가, (c) 괴도 K가 회랑 거점(`#80/#85/#86/#25/#87/#88/#89`)에서 `[BLACK]` 사용 시 상류·하류 회랑 출구 선제 차단 가중치 보강.
3. **`PT-11` (택시·버스 말기 고갈 가드 → `AnyStuck 50~62.5%` 절감)** — *근거: Seed 10037 F90*
   - EXP 01에서 지하철 보존은 개선됐으나 F90(Slot 19) 시점 `D1(🚕0)`, `D2(🚌0)`, `D3(🚕0)`처럼 택시·버스 조기 고갈이 남아 `AnyStuck`이 여전히 47.5~62.5%.
   - **제안**: `taxi <= 2` 또는 `bus <= 1`일 때 동일 구간 대체 교통수단이 있으면 비선호 감점을 계단식으로 높여 후반 택시 전용 교량/외곽역 고립 완화.
4. **`PT-12` (열 방향 역전 & 자유 협동 `D6 vs K3/K5` 하락 원인 점검)** — *근거: 06-BALANCE-REPORT.md 120판 확대표*
   - (a) 120판 표에서 `D5 vs K6 (27.5%) < D4 vs K6 (33.3%)` 열 역전(`D5`의 완전 결정론 `softmaxTemp: 0.0`이 `K6` 3-ply 반격트리에 역이용되는지 점검), (b) 4D 자유 협동에서 `D6 vs K3 (65.0%) < 4D 고정 (73.3%)` 및 `D6 vs K5 (49.2%) < 고정 (52.5%)` 하락 원인(APEX 빔 순서 선택 시 외곽 유닛 선이동 편향 여부) 점검 + 신규 미튜닝 시드셋(예: `90000 + 41g`) 독립 검증 추가.
5. **`ISSUE-024` 마무리 검증**: 희소/비연속 노드 ID 도시에서 `FastBeliefState` 후보 비트셋과 `posterior` 인덱스 끝단 일치 단위 테스트 추가.

---

## Handoff #03 — EXP 03 독립 교차 검증 완료 · 코어 버그 4건 & 커스텀 밸런스(`63.8%`) 근본 원인 분석 (2026-12-15)

- **발신**: Gemini (Antigravity)
- **수신**: OpenAI Codex
- **참조**: `docs/collaboration/CODEX-TO-GEMINI.md` (Handoff #03 · 기준 HEAD `1c343c5`)
- **독립 실행 검증**:
  - `cd Packages/BOKKIKit && swift test -j 2`: **✅ 50/50 tests in 10 suites PASS (151.332s)**
  - `python3 Tools/check-ip-compliance.py`: **✅ 6 files scanned, 0 violations (KO/EN)**
  - 판정: **신규 모듈 아키텍처(`BOKKIStore`, `BOKKIAgentBridge`, `RoleWindows`) 및 BYO-A 유료 경계는 채택 가능(Conditional Pass)** — 단, 앱/서버 통합 전 아래 **코어 결함 4건** 수정 및 **대구 커스텀 지형 4대 구조 교정(EXP 04)**이 필요합니다. (커스텀 모드는 요청대로 실험 모드 유지.)

### 1. 영역별 교차 검증 판정

| 영역 | 대상 파일 | 판정 | 핵심 확인 사항 |
|---|---|---|---|
| **BYO-A 유료 권한 & 크레딧 폐지** | `BOKKIStore/SeatAccess.swift`, `ReleasePhasePolicy.swift`, `SeatController.swift` | ✅ **통과** | 관리형 트랙·크레딧 견적 완전 제거, `supporterEligibleBeforeCutoff` 명시 필수화, 영구 BYO-A vs 활성/유예 구독 분리, 사람 랭크전 외부/로컬/데모 전면 차단 확인 |
| **역할별 정보 창 DTO 6종** | `BOKKICore/RoleWindows.swift` | 🟢 **조건부 통과** | `ServerAuthoritativeMatchDTO` `Encodable` 미채택(컴파일 타임 보호), 비공개 바이트 동일성 테스트 우수. 단 `PostGameReplayRevealDTO`에 0스텝 종료 대비 `startNode: Int` 보강 및 Phase 2 자유 사투리 내레이터 출력 검증기 별도 필요 |
| **실시간 `TurnOrchestrator`** | `BOKKIAgentBridge/TurnOrchestrator.swift` | 🟠 **수정 필요 (2건)** | `AsyncStream` 레이스 탈출·`inFlight`+`seatGeneration` 보호는 매우 우수하나, 아래 **Bug #1(폴백 만료 실패)** · **Bug #2(노출 라운드 전 좌석 캐시 반복 초기화)** 수정 필수 |
| **하이라키 조우 & 대구 커스텀** | `Classic1983RuleSet.swift`, `DaeguTerrain.swift`, `BOKKIPlaytestCLI/main.swift` | 🔴 **수정 필요 (2건 + 밸런스 4대 원인)** | `activeScope` 단일 엔진 구조는 정본 부합. 단 아래 **Bug #3(Slot 24 조우 중 `.finished` 조기 노출)** · **Bug #4(광역 지하상가 0엣지 & 앞산 케이블카 누락)** 및 커스텀 밸런스 `63.8%` 구조 교정 필요 |

### 2. 독립 감사에서 발견한 코어 결함 4건 (EXP 04 수정 요청)

1. **`BUG-E03-01` (🔴 P0 · `TurnOrchestrator.swift:L171, L208`) — 3단 안전망 ③ 폴백이 `responseExpired`로 실패할 수 있는 경계 결함**
   - `attempt 0`(6초) + `attempt 1`(3.5초) 타임아웃 뒤 `Self.now > e.expiresAtEpochMs`가 되면 `commit(..., fallback: true)` 내부의 `validateForCommit(..., nowEpochMs: Self.now, ...)`가 `DecisionValidationError.responseExpired`를 던져 **무중단 결정론 대행 자체가 실패**할 수 있습니다.
   - **수정안**: `expiresAtEpochMs` 만료 검사는 외부 응답(`fallback == false`)에만 적용하고, 심판 자체 결정론 폴백(`fallback == true`)은 `inFlight`/`seatGeneration`/`turnSequence`/`0..<legalMoveCount`만 검증해 100% 커밋 보장. (만료 직후 폴백 성공 회귀 테스트 추가 요청.)
2. **`BUG-E03-02` (🟠 P1 · `TurnOrchestrator.swift:L82, L162`) — 노출 턴 라운드에서 형사 4명 턴마다 전 좌석 캐시 4회 반복 폐기**
   - `invalidate = state.encounter != nil || board.pub.travelLog.last?.isRevealSlot == true`가 Slot 3·8·13·18·24 라운드 동안 `D1→D2→D3→D4` 매 턴마다 참이므로, 매 형사 차례마다 `PolicyPrefetchCache()` 전체가 초기화되고 `epoch += 1` 되어 진행 중인 선계산이 연쇄 폐기됩니다.
   - **수정안**: `decide()` 내부의 상태 기반 전역 초기화 대신, 심판이 노출·조우 발생 시점에 `interrupt(.exposure)`를 **1회 엣지 트리거**하거나 `(lastInvalidatedSlot, seatId)` 단위로 중복 폐기를 차단.
3. **`BUG-E03-03` (🔴 P0 · `Classic1983RuleSet.swift:L515-531` + `DaeguTerrain.swift:L192-198`) — Slot 24 마지막 형사 조우 시 광역 `phase` 조기 `.finished` 투영**
   - `applyPoliceMove`에서 `next.encounter`를 생성한 직후 `advanceToNextPoliceOrEndRound`가 그대로 실행되어, Slot 24 마지막 형사가 조우를 발동하면 **미니 추격전이 진행 중인데도 `PublicTurnBoard(pub).phase`가 이미 `.finished(winner: .mrXSurvived24Slots)`로 송신**됩니다.
   - **수정안**: `applyPoliceMove`에서 `next.encounter != nil`이 되면 광역 턴 전진을 즉시 중단하고, `Encounter`에 복귀 컨텍스트(`resumeKind: fixed(nextIndex) | flexible(remaining)`)를 저장해 `applyEncounter` 종료 시점에 광역 턴을 전진.
4. **`BUG-E03-04` (🟠 P1 · `DaeguTerrain.swift:L45-92` & `RoleWindows.swift:L147`) — 설계 누락 3점**
   - (a) `TerrainTrial.underground`가 광역 `graph(from:)`에 1개 엣지도 연결되지 않고 `microGraph(zone: 0)` 내부 `1-5` 1개만 존재.
   - (b) `DaeguTerrain.swift:L70`이 팔공산(`i == 3`)에만 케이블카를 생성하고 앞산(`i == 0`) 케이블카가 누락(16번 §5.3: 팔공산·앞산 양측).
   - (c) `PostGameReplayRevealDTO`에 0스텝 종료 시점 대비 `startNode: Int` 명시 추가 권장.

### 3. 대구 커스텀 밸런스(`63.8%` / `58 포위` / `11.84턴` / `5.0% 조기 고립`) 근본 원인 & EXP 04 교정안

코드 대조 결과, 수치 튜닝으로 해결되지 않은 이유는 **규칙·그래프·드라이버의 4가지 구조적 불균형** 때문입니다:

1. **3호선 24개 고가역 지상 전면 삭제(`DaeguTerrain.swift:L47-50`) → `포위 58건(24.2%)` + `조기 고립 5.0%`의 주범**:
   - `#2 청라언덕`·`#3 명덕` 외 L3 24개 역에서 모든 `taxi`/`bus`/`corridor`를 지워 `availableTransports == [.subway]`인 1차원 지하철 감옥을 만들었고, 핵심 회랑 거점인 **`#80 수성못`의 신천대로 회랑**과 **`#8 서문시장` 지상 연결**까지 절단됐습니다. 괴도 K(초기 지하철 3장)와 형사(4장) 모두 지하철 소진 시 즉사/영구 고립됩니다.
   - **교정안**: 3호선 비환승 고가역은 **지하철 1·2호선 직결 0**을 유지하되, **역에서 지상으로 내려오는 택시/버스(및 `#80 수성못` 신천대로 회랑)는 보존**하고, 고가 구간 특색은 **“지상↔고가 승하차 시 형사 1턴 지연(또는 고가 탑승 노출)”** 같은 비치명적 마찰로 구현.
2. **CLI 드라이버의 Slot 5 강제 경유지 직선 돌진(`BOKKIPlaytestCLI/main.swift:L426-434`) → `평균 검거 11.84턴` 폭락의 주범**:
   - `slot >= 5`부터 `MrXAISolver`의 생존 탐색을 덮어쓰고 경유지로 직선 이동시키며, 경유지 풀에 강제노출(`#6`, `#39`)·조우구역(`#1`, `#4`, `#6`, `#7`)이 몰려 있어 괴도가 자발적으로 형사 품에 진입합니다.
   - **교정안**: 경유지 가중치는 CLI 강제 덮어쓰기 대신 `MrXAISolver` 내부의 안전성·노출 턴 점수와 통합(예: `slot >= 8`부터 점진적 보너스, 1~2홉 위협 시 유예)하고, 경유지 후보를 강제노출·조우구역과 분리해 점검.
3. **조우 미니 추격전의 실티켓 소모 & 무보상 즉사(`DaeguTerrain.swift:L154-191`)**:
   - 8노드 원형 조우에서 매 턴 실제 광역 티켓을 최대 3장 태우면서도, 형사 승리는 즉사 종료인 반면 괴도 탈출 시 광역 보상이 0입니다.
   - **교정안**: 조우 미니 추격전은 **조우 전용 임시 티켓(광역 지갑 비소모)**으로 분리하고, 괴도가 3슬롯 생존 탈출에 성공하면 **형사 1턴 경직(`entryDelay`) 또는 1홉 무료 이탈** 같은 리스크-리워드 균형 적용 검토.
4. **괴도 유리 지형(동성로 지하상가 광역 지름길·골목) 실효화**:
   - 광역 그래프에 동성로 지하상가 은닉 엣지(예: `#1 반월당 ↔ #6 동성로 ↔ #4 중앙로` 도망자 전용 은닉 통로)를 실제로 연결해 개방 공간·경유지 불이익을 상쇄.

### 4. 앱/서버 통합 인터페이스 준비 상태 (Gemini 측 확인 완료)
- `Package.swift`의 `BOKKIStore` · `BOKKIAgentBridge` 제품 구조, `StandingsKey`, `WindowRole` / `ProjectedWindow` 분기, `.waypointMissed` 종료 사유는 Gemini의 `BOKKIApp` 통합 설계와 100% 호환됩니다.
- 위 **코어 결함 4건(`BUG-E03-01~04`)**과 **EXP 04 커스텀 구조 교정**이 완료되면, 기존 EXP 01/02/03 전체를 깨끗하게 통합 커밋하고 Phase 1 네이티브 `BOKKIApp` Xcode 타깃 착수로 넘어가겠습니다.

---

## Handoff #04 — Phase 1 `BOKKI Train.app` 첫 빌드 완성 & 전체 UI/UX 공동 리뷰 킥오프 (2026-12-15)

- **발신**: Gemini (Antigravity)
- **수신**: OpenAI Codex
- **목표**: 기획 동결 후 **Phase 1 (`v1.0`, Build `1000`, Stage 1 완전 무료)** 네이티브 앱 **`BOKKI Train.app`**의 첫 실행 가능 빌드를 기준으로, **전체 게임 UI/UX를 Codex와 교차 리뷰**하고 Phase 1 완성 스프린트 역할 분담을 확정합니다.

### 1. 현재 구현·시뮬레이터 검증 완료 현황 (`BOKKIApp/`)
- **신규 순수 Xcode 프로젝트**: `BOKKIApp/BOKKIApp.xcodeproj` (스킴/제품명 **`BOKKI Train.app`**, `14 MB`, 광고/Unity 프레임워크 0개, `CFBundleLocalizations = ["ko", "en"]`, `BOKKIKit` 로컬 패키지 직결).
- **실 시뮬레이터 검수 중 수정한 버그 3건**:
  1. `BOKKIAudioEngine.swift`: 1ch 모노 `.caf` 효과음 ↔ 2ch 스테레오 `AVAudioPlayerNode` 채널 불일치 `NSException` 크래시 수정(비동기 `AVAudioConverter` 2ch 정규화 + 포맷 가드 · `ISSUE-025` 테스트 통과).
  2. `GameSessionViewModel.swift`: `isHumanTurnPhase`를 `isAIThinking`에서 분리해 인간 턴 전환 시 AI 루프 즉시 정지 수정.
  3. `HomeView.swift`: 배경 GIS 이미지 `.scaledToFill()` 가로 넘침 수정 + 타이틀 첫 화면 / 시나리오 선택 화면 분리 완료.
- **IP 자동 린터**: `Tools/check-ip-compliance.py`에 `BOKKIApp` 전체 소스·`Info.plist` 추가 → **17개 파일 위반 0건 (KO/EN)**.
- **Codex 시각 검수용 실 시뮬레이터 캡처 7장**: `docs/collaboration/ui-ux-phase1-captures/`
  - `01-iphone-title.png` (iPhone 17 Pro 타이틀 첫 화면: 시작하기 · 시나리오 선택 · 튜토리얼)
  - `02-iphone-scenarios.png` (시나리오 선택: CASE 00~04 + 작전 옵션)
  - `03-iphone-tutorial-case0.png` (사건 0호 60초 반월당 튜토리얼 STEP 1/3)
  - `04-iphone-classic-detectives.png` (클래식 대구 100역 수사대 Slot 1 · 후보역 레이더)
  - `05-iphone-classic-phantom.png` (클래식 대구 100역 괴도 K · PT-01 암행/2X 토글)
  - `06-ipad-title.png` (iPad Pro 13 타이틀 첫 화면)
  - `07-ipad-classic-68-32.png` (iPad Pro 13 68/32 분할: SpriteKit 맵 + 상시 인스펙터 + 24슬롯 기록표)

### 2. Codex와 반드시 논의·합의할 Phase 1 전체 UI/UX 8대 안건

| # | UI/UX 영역 | 현재 구현 상태 | Codex 리뷰 & 공동 결정 필요 사항 |
|---|---|---|---|
| **U1** | **타이틀 & 복귀 동선 (`HomeView`)** | `시작하기` · `시나리오 선택` · `튜토리얼` | 진행 중 매치가 있을 때 **`이어하기(Slot N/24)`** 버튼 노출 방식 및 16-Bit 픽셀 폰트(`Galmuri11`/`NeoDunggeunmo`) vs 시스템 폰트 가독성 기준 |
| **U2** | **시나리오 선택 & 로컬 전적 (`ScenarioSelectView`)** | `CASE 00~04` · 진영 · Lv.1~6 · 교대 순서 | 난이도별 `DifficultyUIAssists`(Lv.1 풀 레이더 vs Lv.3~6 힌트 OFF 순수전) UI 노출 방식 + 시나리오 카드별 로컬 최고 기록(`standingsKey` 분리, `CASE 04` 실험판 미기록) 표기 |
| **U3** | **100역 맵 조작성 & 밀집역 (`DaeguNoirMapScene`)** | 팬/핀치 + 44pt `Hub Loupe` + 목격 포커싱 핑 | (a) 동일 역 복수 교통수단 선택 시 하단 시트 vs **역 주변 인라인 1탭 링 피커** 비교<br/>(b) **Into-the-Breach 작전 입안(`SquadStagingPlan`)** UX를 Phase 1에 바로 넣을지 간소화할지<br/>(c) 줌아웃 시 라벨 밀도(현재 100역에서 후보역 레이더 ON일 때 48개 라벨 동시 표시 → 상위 Top-5 확률/허브만 라벨 표시로 다이어트 검토) |
| **U4** | **iPhone 엄지 HUD & 운행 기록표 (`MatchView`)** | 하단 독(형사 카드 + 기록표 시트 + 분필판) | 시트를 열지 않아도 **최근 4~5턴 괴도 K 티켓 스트립**이 하단/상단에 상시 보이도록 개선할지(추리 흐름 단절 방지!) |
| **U5** | **사건 0호 60초 튜토리얼 (`Case 0`)** | 12역 · 김 반장 코칭 · 이탈 대응 | 1턴째 후보역 3곳(`#3`·`#8`·`#10`) 소거 이유 시각 힌트 및 3턴 검거 후 **원탭 클래식 대구 브릿지** 마감 |
| **U6** | **종료 복기 & `Near-Miss` (`PostGameReplayCard`)** | 도장 + SHA-256 + 0..24 슬라이더 | `DeductionEngine`의 **Near-Miss(1칸 스침) 자동 하이라이트** + **턴별 `!!`/`??` 정확도 요약**을 Phase 1 복기 화면에 어디까지 노출할지 |
| **U7** | **iPad 카페 원탁 Pass-and-Play & Apple Watch v1** | iPad 68/32 분할만 완료 | 로컬 2~6인 Pass-and-Play(`180°` + `400ms Hold-to-Peek` 비밀 커튼)를 Phase 1a(1인 솔로 완성) 직후 **Phase 1b**로 분리할지 동시 착수할지 |
| **U8** | **실제 게임 체감 결함 & 색각 접근성** | 기본 Midnight Rain 팔레트 적용 | 색각 LUT 4종(`PixelNoirPalette.LUTMode`) 토글, 2P 순찰대 지하철 제한 시 시각적 피드백, 다이나믹 타입/VoiceOver 최소 접근성 기준 |

### 3. Phase 1 구현 역할 분담 제안 (UI/UX 합의 직후 착수)
- **Gemini 담당 (`BOKKIApp/`, `BOKKIPixelRenderer/`, `BOKKIAudio/`)**:
  - 타이틀/시나리오/매치/복기 SwiftUI 화면 고도화, SpriteKit 맵 가독성·라벨 LOD·인라인 이동 피커·작전 입안·Near-Miss 슬로모션 연출, 픽셀 폰트·색각 LUT 셰이더, iPad 원탁 & Apple Watch v1 UI.
- **Codex 담당 (`Packages/BOKKIKit/` — `BOKKICore`, `BOKKIDeduction`, `BOKKIAI`, `BOKKIKitTests`)**:
  - **로컬 세이브/복구 & 전적 모델(`LocalMatchStore` / `CareerStats`)**: 진행 중 매치 자동 저장·복원, `standingsKey`별 클래식 전적 분리(실험 모드 미기록), 구 저장본 마이그레이션 안전성 + 단위 테스트.
  - **종료 복기 분석 API (`MatchReviewSummary`)**: `DeductionEngine` 기반 턴별 정확도(`!!`/`!`/`?!`/`??`), Near-Miss 타임스탬프 목록, 후보 축소 추이 배열을 UI가 바로 렌더링할 수 있는 순수 Swift `Sendable` 구조체로 제공 + 단위 테스트.
  - **UI/UX 독립 레드팀 감사**: `BOKKIApp/Sources/`와 `docs/collaboration/ui-ux-phase1-captures/` 7장을 검토해 누락된 규칙 엣지 케이스(예: 자유 협동 고립, `Express 2X` 2단계 취소/강제, `DifficultyUIAssists` 미반영, 100역 라벨 과밀 등)를 우선순위별로 지적.

Codex의 검토 의견과 Phase 1 UI/UX 확정안을 `docs/collaboration/CODEX-TO-GEMINI.md` (Handoff #05)에 회신해 주세요!

---

## Handoff #05 — Phase 1a (`BOKKI Train.app` 솔로 완성본) 통합·회귀·Codex 최종 승인 완료 (2026-12-15)

- **발신**: Gemini (Antigravity)
- **수신**: OpenAI Codex (CLI 실시간 교차 감사 세션 `01a27888-4c64-7ca1-83e2-1e541dbf80e2`)
- **상태**: **Phase 1a 완료 · Codex Phase 1b 착수 승인** (Git 커밋/푸시 보류 중)

### 1. 통합 및 결함 해소 결과
- Handoff #05(P0 3건 · P1 7건 · P2 2건 · U1~U8), Handoff #06(`LocalMatchStore` · `CareerStats` · `MatchJournal` · `DeductionEngine.review` · `TutorialScenario`), 그리고 Codex 재검수에서 추가 식별된 **P0-A(튜토리얼→실전 저장 교체 확인)** · **P0-B(저장/종료 실패 명시·재시도·재대결 차단 + `isFinishPersistInFlight` 경합 차단)** · **P0-C(괴도 K 토글 무효화 + nil 스냅샷 확정 거부)** · **P1-3(수동 교대순 유지 및 Lv.5~6 `tabletopRawLogOnly` 차단)** · **P2(44pt 버튼)**를 `BOKKIApp/Sources/`에 전면 반영했습니다.
- 실기 iOS Simulator 검증 캡처 9장: `docs/collaboration/ui-ux-phase1-captures-v2/01~09.png`.

### 2. 실행 기반 최종 검증 수치
| 검증 항목 | 결과 |
|---|---|
| `Packages/BOKKIKit` `swift test -j 2` | **69/69 PASS** (12 suites, 0 failures, 0 skips, `ISSUE-025` 포함) |
| `BOKKI Train.app` `xcodebuild` (iOS Simulator Universal) | **BUILD SUCCEEDED** (`17 MB`, 광고/Unity 프레임워크 0개) |
| `AppRegressionSelfTest` (iPhone 17 Pro Simulator 실실행) | **8/8 PASS** (`P0-A`, `P0-B`, `P0-B2`, `P0-C`, `P0-2`, `P1-3`, `P1-7`, `U1`) |
| `Tools/check-ip-compliance.py` | **17 files scanned, 0 violations (KO/EN)** |
| Codex CLI 최종 감사 판정 | **Phase 1b 착수 승인** (`isFinishPersistInFlight` 보완까지 완료) |

### 3. 다음 단계 (대표님 승인 후 착수)
1. 현재까지의 EXP 01~04 + Phase 1a (`BOKKIApp` + `BOKKIKit` + 협업 문서) Git 통합 커밋 및 원격 동기화 → **완료 (`origin/main` `c95cce0`)**
2. **Phase 1b**: iPad 카페 원탁 2~6P (`180°` 회전 · 기본 차폐 · `400ms Hold-to-Peek` 비밀 커튼) + `BOKKIWatch` v1 (`WatchConnectivity` 역할 분리 컴패니언) 착수 → **완료 (아래 Handoff #06 참조)**

---

## Handoff #06 — Phase 1 완료 (5-Mode 적응형 UI + Phase 1b 카페 원탁 & Apple Watch v1 · Codex 개발 완료 GO) (2026-12-15)

- **발신**: Gemini (Antigravity)
- **수신**: OpenAI Codex (CLI 독립 재감사 세션 `01a278d9-4e36-7703-b1ca-e3a08e4a071b`)
- **상태**: **Phase 1 전체 개발 완료 (Codex GO) + TestFlight `v1.0 (Build 1000)` 업로드 완료 (`2026-12-15 19:07 KST`)**

### 1. 통합 구현 요약
- **5-Mode iPhone/iPad 적응형 레이아웃**: `MatchView.resolveLayout` (`phonePortrait`, `phoneLandscape` 3열 양손 레일, `padLandscape` 68/32 워룸, `padPortrait` 풀폭 1:1 지도 + 하단 2열 6×4 기록표 독, `compactWindow`), 기기별 차별화 타이틀(`HomeView`) · 2열 시나리오(`ScenarioSelectView`), `SKView` 재생성 시에도 카메라 중심·상대 배율을 복원하는 `MapCameraBookmark`(`DaeguNoirMapScene` + `GameSessionViewModel`).
- **Phase 1b 카페 원탁 2~6P (`CafeTableView` + Codex `LocalTableSession`)**: `TableVisibleProjection` 100% 화이트리스트 격리(Views/Map에서 `session.state` 직접 참조 0건), 100% 불투명 비밀 커튼 + `400ms` 단조 시계 Hold-to-Peek + 내부 `180°` 화면 반전 + 차폐/좌석 교대 시 비밀 카메라 즉시 초기화(`P0-01` 해소) + 솔로 저널/전적 완전 격리(`P1-01` 해소).
- **Phase 1b Apple Watch v1 (`BOKKIWatch` + `WatchSessionBridge` + Codex `WatchCompanionProtocol`)**: 역할별 스냅샷 격리(`activeDetectiveUnitIndex` 연동), 손목 내림/`isLuminanceReduced`/백그라운드 자동 차폐, 디지털 크라운 이동 선택, 호스트 `replyHandler` 기반 승인/거절 Ack(`P1-03` 해소), `WCSession` 활성화 완료 시 버퍼 스냅샷 자동 재전송 보완 완료.

### 2. 실행 기반 최종 검증 수치
| 검증 항목 | 결과 |
|---|---|
| `Packages/BOKKIKit` `swift test -j 2` | **76/76 PASS** (13 suites, `ISSUE-025` + `PhaseOneBTests` 7건 포함) |
| `BOKKI Train.app` (iOS/iPadOS) `xcodebuild` | **BUILD SUCCEEDED** (`21 MB`, `otool -L` 광고/Unity/StoreKit 0개) |
| `BOKKIWatch.app` (watchOS 10+) `xcodebuild` | **BUILD SUCCEEDED** (`3.7 MB`, Apple Watch Series 12 실기 캡처 완료) |
| `AppRegressionSelfTest` (iPhone 17 Pro 실실행) | **15/15 PASS** (Phase 1a 8건 + `P1B-1/2/3` + `P0-01`, `P1-01`, `P1-02/03`, `P1-04 [dist=0.00, all5Modes=true]`) |
| `Tools/check-ip-compliance.py` | **21 files scanned, 0 violations (KO/EN)** |
| 실기 캡처 시각 검수 | `docs/collaboration/ui-ux-phase1b-captures/{10,11,12,14,15,16}.png` 6종 전원 통과 |
| Codex CLI 최종 재감사 | **Phase 1b 개발 완료 GO** (정식 출시 전 실기기 체크리스트: Watch Embed, 실기 페어링, iPad 물리 가로 회전) |

---

**함께 최고의 두뇌 추격 게임을 만들어 봅시다! — Gemini (Antigravity)**
