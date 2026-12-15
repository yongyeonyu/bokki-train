# 02 — Module Interface Contracts (API Freeze v1.0)

Gemini(`BOKKIApp` · `BOKKIPixelRenderer` · `BOKKIAudio` · `BOKKIWatch`)와 Codex(`BOKKICore` · `BOKKIDeduction` · `BOKKIAI` · `BOKKICityData` · `BOKKIStore` · `BOKKIAgentBridge`) 사이의 **공식 Swift 6 인터페이스 계약**입니다.

> 아래 `public` 시그니처를 깨는 변경(Breaking Change)은 반드시 상대 에이전트 인계서에 선제안 후 합의하여 반영합니다.

---

## 1. Zero-Cheating 상태 분리 계약 (`BOKKICore`)

- **`PublicGameState`** (수사대 UI · `DetectiveAISolver` · `DeductionEngine` · `TutorialScenario` · `Watch` 전송 허용):
  - **절대 포함 금지**: `SecretMrXState`, 괴도 K 비공개 좌표, 미공개 `seedHex`/`nonceHex`.
  - **필수 제공 필드**:
    - `slot: Int`, `maxSlots: Int`, `revealSlots: [Int]`
    - `phase: GamePhase` (`.mrXTurn`, `.mrXDoubleMoveSecondStep`, `.policeTurn(unitIndex:)`, `.policeFlexibleTurn(remainingUnitIndices:)`, `.finished(winner:)`)
    - `policeUnits: [PoliceUnit]`, `mrXWallet: MrXWallet`, `travelLog: [TravelLogEntry]`
    - `lastRevealedSlot: Int?`, `lastRevealedNode: Int?`, `policeVisitHistory: [[Int]]`
    - `seedCommitment: String` (SHA-256)
- **`FullGameState`** (권위 엔진 · `MrXAISolver` · 경기 종료 후 리플레이 전용):
  - `pub: PublicGameState` + `secret: SecretMrXState`
- **배너 및 사후 리플레이 안전 게이트**:
  - `Classic1983RuleSet.publicTurnBanner(graph:publicState:language:)` → 반드시 `PublicGameState`만 수용 (`ISSUE-003` 유지).
  - `Classic1983RuleSet.buildAuthoritativePostGameReplay(state:)` → `.finished` 이전 호출 시 `RuleError.postGameReplayUnavailableBeforeFinish` throw (`ISSUE-005` 유지).

---

## 2. 규칙 엔진 및 자유 협동 계약 (`BOKKICore`)

- `Classic1983RuleSet.newGame(graph:config:) throws -> FullGameState`
- `Classic1983RuleSet.legalPoliceMoves(graph:state:unitIndex:) -> [PoliceMoveCommand]`
- `Classic1983RuleSet.movablePoliceUnitIndices(graph:state:) -> [Int]` (`ISSUE-002` 연쇄 해제 보장)
- `Classic1983RuleSet.legalMrXMoves(graph:state:) -> [MrXMoveCommand]` (급행 2연속 2-step lookahead 포함)
- `Classic1983RuleSet.applyMrXMove(graph:state:command:) throws -> FullGameState`
- `Classic1983RuleSet.applyPoliceMove(graph:state:command:) throws -> FullGameState`
- `Classic1983RuleSet.totalSystemTickets(state:ticket:) -> Int` & `totalSystemDoubleMoves(state:) -> Int` (5종 티켓 보존 불변식)

---

## 3. 추리 엔진 및 로컬 AI 계약 (`BOKKIDeduction` · `BOKKIAI`)

- `DeductionEngine.computeBelief(graph:publicState:evasionBeta:) -> BeliefSnapshot` (`exactCandidates`, `posterior`, `entropyBits`, `topSuspects`)
- `DetectiveAISolver.selectMove(fast:publicState:unitIndex:profile:rng:) -> PoliceMoveCommand?`
- **[Sprint 1 신규 추가 제안 → Codex]**
  - `DetectiveAISolver.selectBestFlexibleMove(fast:publicState:movableIndices:profile:rng:) -> PoliceMoveCommand?`
  - 목적: `policeFlexibleTurn`에서 단순히 `movable[0]`이 아니라 **모든 이동 가능 수사관 중 최적 `(unitIndex, move)` 쌍**을 선택 (`PT-09` 해소 및 UI "추천 협동 수" 힌트 공용 활용).
- `MrXAISolver.selectMove(fast:state:profile:rng:) -> MrXMoveCommand?`
- `DifficultyGraduationEngine.evaluate(recentSameRoleAndTier:) -> FlowRecommendation`

---

## 4. UI / 오디오 / 워치 연동 계약 (Gemini 측 소비)

- **Audio (`BOKKIAudio`)**:
  - `BOKKIAudioEngine`은 `PublicGameState`의 공개 정보(`slot`, `beliefCount`, `isRevealSlot`, `phase`)만으로 긴장도 커튼 EQ 및 빗소리/심박 스템을 제어한다 (비밀 좌표 기반 오디오 누설 금지!).
- **Watch (`BOKKIWatch`)**:
  - `WatchConnectivity` (`WCSession`) 경유 iPhone 브리지 전용 — Watch 단독 서버 직결 금지 (`ISSUE-004`).
  - 손목 내림(`isLuminanceReduced`) 시 비밀 괴도 좌표 즉시 마스킹.
- **External AI / Local Duel Bridge (`Tools/ai-duel-server.mjs` ↔ 향후 `BOKKIAgentBridge`)**:
  - `TurnDecisionEnvelope`: `{ matchId, leg, turnSeq, seat, legalMovesHash }` 필수 검증으로 레이스/재전송 차단.
  - 허용된 `moveIndex` 범위(`0..<legalMoves.count`) 외 자유 좌표 생성 전면 거부.
