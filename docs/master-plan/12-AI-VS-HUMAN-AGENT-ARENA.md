# 12. 〈멀티 AI 아레나〉 — 무료 로컬 알고리즘 vs 유료 BYO-A(본인 AI·에이전트) 좌석 연동 마스터 설계서

> **상위 문서**: [11-PHASE-BY-PHASE-COMPLETE-SPEC.md](./11-PHASE-BY-PHASE-COMPLETE-SPEC.md) · [13-IP-COMPLIANCE-AND-TERMINOLOGY-CLEANUP.md](./13-IP-COMPLIANCE-AND-TERMINOLOGY-CLEANUP.md) · [03-MONETIZATION-PAYMENT-SYSTEM.md](./03-MONETIZATION-PAYMENT-SYSTEM.md) · [16-REALTIME-AGENT-AND-DAEGU-DEPTH.md](./16-REALTIME-AGENT-AND-DAEGU-DEPTH.md)  
> **확정 전략 원칙 (2026-12-15 대표 확정 — BYO-A 전용 · 유료 해금)**: 《BOKKI Train》의 핵심 차별화 포인트이자 가장 명확한 가치 경계선은 **“무료 = 정해진 6단계 로컬 알고리즘 AI (`Lv.1~6 APEX`) / 유료 = BYO-A(Bring Your Own Agent: 본인 API 키·로컬 Ollama·커스텀 MCP/Webhook 에이전트 다중 좌석 연동)”**입니다. 앱 서버가 외부 LLM API 토큰을 대신 결제·재판매하는 **관리형 클라우드 AI 크레딧 방식은 채택하지 않으며(서버 LLM 원가 ₩0)**, 오직 **BYO-A만 유료 기능으로 제공**합니다. AI는 단순 상대를 넘어 플레이어를 대신해 좌석을 맡는 팀원·대리인이 되며, 여러 외부 에이전트를 한 판에 동시 연결하는 **멀티 AI 추리 아레나**를 구현합니다.

---

## 1. 무료 vs 유료의 가장 직관적인 가치 경계

유저가 결제 버튼을 누를 때 복잡한 설명 없이 **1초 만에 납득하는 구조**입니다.

| 구분 | **무료 버전 (Free Tier)** | **유료 BYO-A 연동 (Paid BYO-A Arena)** |
|---|---|---|
| **구동 엔진** | **정해진 6단계 로컬 알고리즘 AI (`Lv.1 ~ Lv.6 APEX 초고난도` 전원 무료!)** — 에이전트가 없는 유저의 기본 상대 | **BYO-A 전용: 유저 본인 AI API & 외부 AI Agents 다중 연동** (Gemini · Claude · GPT · Grok · DeepSeek · 로컬 Ollama · 커스텀 MCP/Webhook) |
| **플레이 성격** | 빠르고 공정한 100% 결정론적 수학적 수읽기 | **심리전 · 블러핑 · 실시간 무전 토론 · 경기 후 AI 속마음(`secretThought`) 전면 공개 · 사투리 내레이터** |
| **좌석 구성** | 인간 + 로컬 알고리즘 봇 | **모든 좌석(`괴도 K`, `D1~D4`, `P1~P2`)에 서로 다른 본인 AI/에이전트 자유 배정!** |
| **네트워크/원가** | 오프라인 100% (서버비 ₩0) | **BYO-A 전용(본인 키 / 로컬 Ollama / 외부 MCP — 앱 서버 LLM 토큰 원가 ₩0, 관리형 크레딧 미운영)** |

---

## 2. 핵심 재미 혁신: 좌석 기반 멀티 AI 4대 플레이 모드 (`Seat-Based Multi-Agent`)

게임의 **모든 좌석(`괴도 K`, `D1`, `D2`, `D3`, `D4`)**에 `인간 / 무료 알고리즘 / 유료 AI API / 외부 AI Agent` 중 원하는 컨트롤러를 자유롭게 꽂을 수 있습니다.

| 모드 | 좌석 구성 예시 | 왜 미치도록 재밌는가? |
|---|---|---|
| **① 인간 vs AI (1v1 심리전)** | `인간(수사대)` vs **`괴도 K = Gemini 2.5 Pro`** *(또는 역진영)* | 매 턴 AI가 느와르 도발 무전을 날리고, 경기 후 **AI의 비밀 속마음 리플레이**를 보며 *"내가 제미나이를 완벽히 속였구나!"* 카타르시스 폭발 |
| **② 인간 + 멀티 AI 협동 수사 (AI가 동료 플레이어를 대신!)** | **`D1 = 나(인간)`** + **`D2 = Gemini`** + **`D3 = Claude`** + **`D4 = GPT`** vs `괴도 K` | 혼자 플레이해도 외롭지 않음! **AI 형사들이 자기 좌석을 맡아 경찰 전용 무전 채널에서 서로 전략을 토론하고 반장(나)에게 협동 포위를 제안**함 |
| **③ AI 대리 운전 (AI Seat Takeover / Autopilot)** | 게임 도중 내 좌석(또는 4형사 중 일부)을 **`내 AI 대리인`**에게 1턴 또는 잔여 경기 위임 | 4명을 일일이 옮기기 번거로울 때 핵심 형사 1명만 내가 지휘하고 나머지 3명은 AI 동료에게 맡기거나, 지하철 환승 중 잠시 AI에게 대리 위임 가능 *(인간 랭크전은 제외)* |
| **④ 멀티 AI 배틀 로얄 (AI vs AI 다중 에이전트 관전 & 벤치마크!)** | **`괴도 K = Gemini 2.5 Pro`** vs **`D1 Claude · D2 GPT · D3 Gemini Flash · D4 커스텀 에이전트`** | 인간은 **감독관/관전자**로 팝콘을 먹으며 **실시간 AI 팀 무전 토론 + 각 모델의 속마음 대결**을 감상하고 승자를 예측! 유튜브·X·레딧 바이럴 최강 콘텐츠! |

### 킬러 연출: 경찰 무전 토론 & 경기 후 `AI 속마음 공개 리플레이`
- **경기 중 (수사대 협동 무전 예시 — 인간 `D1` + AI `D2 Gemini` + `D3 Claude`)**:
  - `D2 (Gemini)`: *"반장님, 방금 1호선 지하철 단서로 후보가 3곳으로 줄었습니다. 제가 동성로 북쪽을 틀어막겠습니다!"*
  - `D3 (Claude)`: *"동의합니다. 저는 수성교로 내려가서 신천대로 암행 패스 탈출로를 미리 끊어두겠습니다."*
  - `괴도 K (GPT)`: *(전체 무전 도발)* *"신천대로엔 아무도 없는데 헛걸음하시네요? 밤비가 참 차갑군요..."*
- **경기 종료 후 (`AI Inner Monologue Reveal`)**:
  - 24턴 동기화 리플레이에서 **모든 좌석 AI의 비공개 `secretThought`가 타임라인별로 전면 해금!**
  - 원탭 **SNS 하이라이트 카드** 자동 생성 (*"괴도 K(Gemini) vs 연합 수사대(인간+Claude+GPT) — 14턴 결정적 속마음 컷"*).

---

## 3. 멀티 AI 연결 아키텍처 (`SeatController` + `BOKKIAgentBridge`)

### 3.1 좌석 컨트롤러 추상화 (`Packages/BOKKIKit/Sources/BOKKICore/SeatController.swift`)
모든 좌석은 단 하나의 통합 프로토콜로 제어되며, 규칙 엔진(`Classic1983RuleSet`)은 좌석에 누가 앉아 있는지 전혀 알 필요가 없습니다.

```swift
public enum SeatController: Codable, Sendable, Equatable, Hashable {
    case human(playerId: String)                              // 인간 플레이어
    case localAlgorithm(tier: Int)                            // 무료: 정해진 로컬 알고리즘 AI (Lv.1~6 APEX)
    case llmAPI(config: LLMAgentSeatConfig)                   // 유료 BYO-A: 본인 키 Gemini / Claude / GPT / OpenAI-Compat / Ollama
    case externalAgent(endpoint: ExternalAgentEndpoint)       // 유료 BYO-A: 커스텀 AI Agent (MCP / Webhook)
}
```

### 3.2 다중 프로바이더 동시 연결 (`Agent Roster` — BYO-A 전용)
유저는 유료 BYO-A 커넥터 해금 후, 설정의 **AI 에이전트 보관함(Agent Roster)**에 원하는 만큼 본인 API 프로필·로컬 모델·MCP 에이전트를 등록해 두고 로비에서 각 좌석에 다른 AI를 배정할 수 있습니다.

| 프로바이더 어댑터 | 지원 모델 예시 | 키 보관 / 호출 경로 | 비고 |
|---|---|---|---|
| **Google Gemini** | `gemini-2.5-flash`, `gemini-2.5-pro` | **BYO-A (iOS Keychain 직접 호출)** | 무료 티어 키 접근성 최고 · Context Caching으로 유저 토큰 절감 |
| **Anthropic Claude** | `claude-sonnet`, `claude-haiku` | **BYO-A (iOS Keychain 직접 호출)** | 추리·팀 무전 대사 품질 최상급 |
| **OpenAI** | `gpt-4o`, `gpt-4o-mini`, `o3-mini` | **BYO-A (iOS Keychain 직접 호출)** | JSON Structured Output 안정성 최상 |
| **OpenAI-Compatible** | **xAI Grok · DeepSeek · OpenRouter · 로컬 Ollama / LM Studio** | Base URL + Key(또는 사용자 승인 LAN/루프백) | 단 1개 어댑터로 전 세계 수백 개 모델·로컬 LLM 즉시 연결 |
| **External Agent SDK** | **Antigravity · Claude Code · Python/Node 커스텀 에이전트** | **MCP Tool Spec / 승인 HTTP Webhook** | 개발자·에이전트 커뮤니티 자체 봇 참전 및 벤치마크 리그 |

### 3.3 역할별 정보 창 DTO 정의서 (서버 권위 필터링 · 치팅 0% 경계)

> **16번 §3.1~3.2 핵심 원칙**: 규칙 엔진과 정보 필터는 권위 심판(온라인 서버 DO / 로컬 싱글플레이 `GameAuthority`)에만 존재하며, **금지 필드는 DTO 타입 정의 자체에 포함하지 않아** 컴파일 타임·직렬화 경계에서 누출을 원천 차단합니다.

| 대상 역할 / 경계 | DTO 이름 (기존 타입 매핑) | ✅ 전달 허용 필드 (Allowed) | 🚫 절대 금지 필드 (Strictly Forbidden) |
|---|---|---|---|
| **권위 심판 (내부 전용)** | `ServerAuthoritativeMatchDTO`<br/>*(기존 `FullGameState` + `AuthoritativeRoomState`)* | `matchId`, `ruleProfile`, `rulesHash`, `seedCommitHash`, `serverSecretSalt`, `activeScope`(`macro`/`micro`), `publicState`, `secretPhantomState`, `seatRoster`, `turnEnvelopes`, `policyCacheBySeat`, `secretThoughtArchive` | 클라이언트·외부 에이전트·MCP로 **직접 직렬화 송신 전면 금지** (`projectWindow(for:)` 경유 필수) |
| **형사 / 순찰대 좌석**<br/>*(인간 · 로컬 AI · BYO-A · MCP)* | `DetectiveTurnWindowDTO`<br/>*(기존 `PublicGameState` + `PublicGameSnapshot` + `TurnDecisionEnvelope`)* | `envelope`, `slotIndex`, `maxSlots`, `revealSlots`, `phase`, `dayNightPhase`(커스텀), `season`(커스텀), `policeUnits`(전 위치·잔여 티켓·`entryDelayRemaining`), `transitLog`(공개 교통수단·노출/강제노출 역만), `phantomRemainingWallet`, `activeMicroView`(**본인 조우 구역 진입 시 한정**), `squadRadioFeed`(`teamNote`+`publicTauntCode`), `legalMoves`, 선택적 `beliefOverlay` | `secretPhantomState.currentNodeId`(비노출 턴), `nodeHistory`, `actualTransports`(`shadow` 실수단), `secretWaypointId`, `prePlannedRoute`, 타 구역/비노출 `microBlockId`, `phantomSecretThought`, `serverSecretSalt`/`rawRngSeed` |
| **괴도 K 좌석**<br/>*(인간 · 로컬 AI · BYO-A · MCP)* | `PhantomTurnWindowDTO`<br/>*(기존 `PublicGameState` + `SecretMrXState` 투영 + `TurnDecisionEnvelope`)* | `envelope`, `publicState`, `myCurrentNodeId`, `myNodeHistory`, `myWallet`, `myMicroBlockId`, `myMountainStayTurns`(커스텀), `mySecretWaypointId`·`waypointCleared`(커스텀), `legalMoves`(단일+검증된 `Express 2X`), `horizonHint`(5턴 선계획 요청) | `squadRadioFeed`(**형사 팀 내부 무전 `teamNote` 절대 차단**), `detectivePolicyCache`, `detectiveSecretThoughts`, `detectiveSketchpadMarks`, `serverSecretSalt`/`rawRngSeed` |
| **실시간 관전자** | `SpectatorPublicWindowDTO` | `publicState`, `publicTauntFeed`, 공개 추리 스트리밍 *(지연방송 옵션 시에만 3턴 지연 괴도 위치 해금)* | 실시간 진행 중 괴도 현재 좌표·은닉 경로·실제 `shadow` 수단·은밀 경유지 · 사용자 API 키 |
| **진행자 / 내레이터 에이전트** | `NarratorEventWindowDTO`<br/>*(읽기 전용 · 규칙 권한 0)* | `eventType`(`reveal`/`forcedExposure`/`alleyEnter`/`matchEnd`/`headline`), **확정 공개 역/구역명만**, `transportIcon`, `dayNightPhase`, `season`, `locale`(`ko`/`en`), `daeguDialectEnabled`, `forbiddenTopics: ["2003_subway_disaster"]` | **비노출 턴 괴도 실제 좌표 및 인접 힌트 일체**, `legalMoves` 및 게임 상태 변경 도구 권한 |
| **경기 종료 후 리플레이** | `PostGameReplayRevealDTO` | 경기 종료(`phase == .finished`) 후에만 발급: 24슬롯 전체 경로·실제 수단·은밀 경유지·전 좌석 `secretThoughtArchive`·`squadRadioArchive`·`rngSeedReveal`·대구 음식 마무리 대사 | 타 유저 API 키, 미동의 타 유저 사적 `AIMemoryBank` |

### 3.4 실시간감 5법 × `SeatController` 상태 전이도 & 3단 안전망 (`TurnOrchestrator`)

16번 §2의 **실시간감 5법**(① 조건부 정책 사전 수령 · ② 투기적 실행 · ③ 비대칭 적용[괴도 5턴 선계획] · ④ 스트리밍 연출 · ⑤ 빠른/느린 모델 분리)과 §3.3의 **3단 안전망**을 `SeatController` 위 `TurnOrchestrator` 상태 머신으로 통합합니다. *(LLM 한계상 1초 미만 순수 실시간은 불가능하므로 **“빠른 비동기 + 스트리밍 연출”**을 정본으로 합니다.)*

```mermaid
stateDiagram-v2
    [*] --> S0_TURN_OPEN

    state "S0. TURN_OPEN (Envelope 발급 · 합법수 해시 · <=0.5s 첫 반응)" as S0_TURN_OPEN
    state "S1. POLICY_LOOKUP (사전 조건부 정책 / 괴도 5턴 경로 캐시 조회)" as S1_POLICY_LOOKUP
    state "S2. CACHE_HIT_COMMIT (<=0.2s 즉답 확정 · 5법 ①②③)" as S2_CACHE_HIT_COMMIT
    state "S3. LIVE_QUERY_STREAM (예외·미적중 재질의 + 2~3s 스트리밍 · 5법 ④⑤)" as S3_LIVE_QUERY_STREAM
    state "S4. VALIDATE_MOVE (서버 권위 검증: Envelope + 합법수 · 안전망 ①)" as S4_VALIDATE_MOVE
    state "S5. RETRY_ONCE (거절 사유 + 합법수 1회 재질의 · 안전망 ②)" as S5_RETRY_ONCE
    state "S6. LOCAL_FALLBACK (내장 결정론 BOKKIAI 무중단 대행 · 안전망 ③)" as S6_LOCAL_FALLBACK
    state "S7. COMMIT_AND_PREFETCH (상태 확정 + 다음 턴 백그라운드 투기 선계산)" as S7_COMMIT_AND_PREFETCH
    state "S8. POST_MATCH_LARGE (판 종료 시 대형 모델 복기·해설·기억 갱신 · 5법 ⑤)" as S8_POST_MATCH_LARGE

    S0_TURN_OPEN --> S6_LOCAL_FALLBACK: "Seat == .localAlgorithm"
    S0_TURN_OPEN --> S1_POLICY_LOOKUP: "Seat == .llmAPI | .externalAgent"

    S1_POLICY_LOOKUP --> S2_CACHE_HIT_COMMIT: "사전 정책 적중 & 예외 없음 (<= 0.2s)"
    S1_POLICY_LOOKUP --> S3_LIVE_QUERY_STREAM: "미적중 / 예상 밖의 수 / CCTV·강제노출"

    S2_CACHE_HIT_COMMIT --> S4_VALIDATE_MOVE: "캐시 moveIndex 검증"
    S3_LIVE_QUERY_STREAM --> S4_VALIDATE_MOVE: "소형 빠른 모델 응답 수신"
    S3_LIVE_QUERY_STREAM --> S6_LOCAL_FALLBACK: "1차 6.0s 타임아웃 / 429·오류"

    S4_VALIDATE_MOVE --> S7_COMMIT_AND_PREFETCH: "합법수 & Envelope 유효"
    S4_VALIDATE_MOVE --> S5_RETRY_ONCE: "불법수 / 파싱 실패 (재시도 0회)"
    S4_VALIDATE_MOVE --> S6_LOCAL_FALLBACK: "재시도 후 실패 / 10s 하드 만료"

    S5_RETRY_ONCE --> S4_VALIDATE_MOVE: "수정 응답 수신"
    S5_RETRY_ONCE --> S6_LOCAL_FALLBACK: "잔여 3.5s 초과"

    S6_LOCAL_FALLBACK --> S7_COMMIT_AND_PREFETCH: "결정론 AI 합법수 확정"

    S7_COMMIT_AND_PREFETCH --> [*]: "다음 좌석 턴 진행"
    S7_COMMIT_AND_PREFETCH --> S8_POST_MATCH_LARGE: "검거 또는 최종 턴 종료"
    S8_POST_MATCH_LARGE --> [*]
```

| 단계 | 실시간감 5법 / 안전망 | 타임아웃 / 목표 지연 | 폴백 및 예외 조건 |
|---|---|---|---|
| **S0. 첫 반응** | **④ 스트리밍 연출** | **≤ 0.5초** *(확정)* | 턴 개시 즉시 후보역 축소 애니메이션 + *“수사관이 노선도를 살피는 중…”* 표시 |
| **S1→S2. 정책 적중** | **① 조건부 정책 · ② 투기 실행 · ③ 괴도 5턴 선계획** | **≤ 0.2초** *(확정)* | 상대의 **예상 밖의 수**(16번 §2.4 “놀라는 연출”), CCTV/강제노출/조우 인터럽트, 경로 차단 시 캐시 폐기 후 `S3` |
| **S3. 실시간 재질의** | **④ 스트리밍(2~3초) · ⑤ 소형 빠른 모델** | 체감 **2~3초** *(확정)* / 1차 타임아웃 **6.0초** *(제안값 · 실측 검증 필요)* | 6.0초 초과·429/5xx·Egress 차단 시 즉시 `S6_LOCAL_FALLBACK` |
| **S4→S5. 검증·재질의** | **3단 안전망 ① 거절 → ② 1회 재질의** | 재질의 **≤ 3.5초** *(제안값)* · 전체 하드 상한 **10.0초** *(확정)* | `TurnDecisionEnvelope` 불일치·불법수 1회만 재질의, 재실패 또는 10초 만료 시 `S6_LOCAL_FALLBACK` |
| **S6. 결정론 폴백** | **3단 안전망 ③ 내장 결정론 AI 대행** | **≤ 0.2초** *(제안값)* | `BOKKIAI`가 1턴 무중단 대행(`fallbackUsed = true`), 다음 턴 정상 복귀 |
| **S7→S8. 선계산·복기** | **①②③ 백그라운드 선계산 · ⑤ 대형 모델 복기** | 상대 턴 중 비동기(0초 체감) / 종료 복기 **10~20초** *(제안값)* | 구 세대 선계산 응답은 `turnSequence`로 폐기; 복기 타임아웃 시 `BOKKIDeduction` 결정론 리포트만 표시 |

1. **불법수 0% (`moveIndex` 강제)**: 어떤 모델·커스텀 에이전트든 `0 <= moveIndex < legalMoves.count` 정수만 반환하도록 스키마 강제.
2. **치팅 0% 시야 격리**: 형사 좌석 AI(`D1~D4`)에는 `DetectiveTurnWindowDTO`만 전달, 괴도 K의 `secret` 좌표는 물리적으로 차단.
3. **2가지 지능 모드**:
   - **순수 모델 모드 (Pure LLM + Tactical Telemetry)**: 객관적 지도 수치(거리·후보 수 `|B|`)만 제공해 모델 고유의 추리 실력을 공정 측정.
   - **사령관-참모 하이브리드 모드**: **`BOKKIAI(Lv.6 APEX)`**가 Joint Beam + 3-Ply 탐색으로 상위 5수 후보를 추천하고, LLM이 팀 협의·블러핑·서사에 맞춰 최종 지휘!
4. **한/영 2개 언어 네이티브 출력**: 시스템 프롬프트에 `BOKKILanguage(.ko / .en)`를 주입해 모든 무전·속마음이 현재 앱 언어(한국어 또는 영어)로 자연스럽게 출력.

---

## 3.5 ⭐ 마스터 공략 주입 · 진화형 AI 기억(`AIMemoryBank`) · AI 난이도 디렉터

단순히 백지 상태의 LLM에 보드만 던져주면 첫 판에 멍청한 수를 두고, 매 판 기억이 리셋돼 단조로워집니다. 《BOKKI Train》은 **3대 지능 고도화 레이어**로 *"할수록 나를 파악하고 똑똑해지는 살아있는 AI 숙적"*을 구현합니다.

### A. 마스터 알고리즘 & 필승 공략 브리핑 자동 주입 (`AIMasterPlaybookBuilder`)
유저가 어떤 AI(Gemini · Claude · GPT · Ollama · 커스텀 에이전트)를 연결하든, 세션 시작 시 **정제된 게임 메커니즘 + 필승 공략 매뉴얼 + 실시간 `Lv.6 APEX` 알고리즘 텔레메트리**를 시스템 프롬프트에 자동 주입합니다 *(정적 공략 블록은 Context Caching으로 입력 단가 90% 절감!)*.
- **주입되는 4대 전략 지식 패키지**:
  1. **완전 규칙 & 경제 법칙**: 24슬롯 · 노출 `3·8·13·18·24`턴 · 티켓 보존 법칙(형사 소모→괴도 귀속) · `순찰대(Patrol)` 무한 티켓 규칙 · `암행 패스(Shadow Pass)` & 수변 회랑(신천대로 등) 2~3홉 급행 · `급행 2연속(Express 2X)` 노출 직후 은신 콤보(`7→8→9`, `12→13→14`, `17→18→19`, `22→24` 필승).
  2. **형사 필승 공략서**: 3턴 노출 전 중앙 허브 선점(반월당·청라언덕·명덕), 3방위 삼각 포위(`d1+d2+d3`), 지하철 티켓 과다 귀속 억제, 암행 패스 시 수변 회랑 6개 선착장 경계, 선제 탈출 전선(`unionEscapes`) 차단 및 확정 Mate-in-2.
  3. **괴도 K 필승 공략서**: 공개 후보 엔트로피 `H(B_t)` 극대화, HMM 미끼 기만(형사 추정 최다 확률 역의 반대편 기동), 노출 직후(`4·9·14·19`턴) 암행 패스 폭발, 노출 직전(`2·7·12·17·23`턴) 안전 허브 2출구 사전 확보, 막다른 골목 회피.
  4. **실시간 `Lv.6 APEX` 참모 텔레메트리**: 매 턴 각 합법수의 수학적 지표(경찰 최단 홉, 이동 후 `|B|`, EIG, 안전 출구 수, APEX 추천 순위)를 함께 제공 → 가벼운 모델(`Gemini Flash`, 로컬 `Ollama`)도 **1판째부터 프로급 전략 사고** 발휘!

### B. 하면 할수록 이해도가 높아지는 진화형 AI (`AIMemoryBank` — 에피소드 기억 & 숙적 육성)
LLM 가중치를 재학습하지 않고도, **경기 종료 직후 1회의 자가 복기(`Post-Game Self-Reflection` · BYO-A 유저 본인 키/로컬 모델 사용, 앱 서버 원가 ₩0)**를 통해 AI의 영구 기억 저장소(`AIMemoryBank`, 기기 SwiftData/JSON 보관)가 매 판 자동으로 축적·진화합니다!

```mermaid
flowchart LR
    M["매치 종료 + 24턴 리플레이<br/>+ Lv.6 APEX 블런더 분석"] --> R["AI 자가 복기 1회 호출<br/>(내가 왜 잡혔나 / 인간 습관은?)"]
    R --> L["전략 교훈 1줄 추출<br/>(최대 12개 중요도 압축 유지)"]
    R --> D["인간 플레이어 습관 파일 갱신<br/>(Opponent Dossier: 회랑 망각·지하철 습관 등)"]
    L --> NEXT["다음 판 시스템 프롬프트에 자동 주입<br/>(+350 tok · 숙적 레벨 Lv.1→Lv.30 성장!)"]
    D --> NEXT
```

- **실제 플레이 감동 시나리오**:
  - **1판째**: 유저가 신천대로 암행 패스로 제미나이를 완벽히 따돌리고 승리!
  - **경기 후**: 제미나이가 자기 학습 일지에 기록 → *"인간 유저는 8턴 목격 직후 신천대로 북쪽 출구로 빠지는 패턴이 강함. 다음엔 칠성교 길목을 미리 막을 것."*
  - **2판째 (4턴 무전)**: 제미나이 형사: *"지난 판에 신천대로로 빠져나가셨죠? 이번엔 칠성교 출구에 미리 순찰을 깔아뒀습니다."* 😱🔥
- **육성 & 공유 기능**:
  - 프로필별 AI 이해도/경험치 성장(`Lv.1 신입 에이전트` → `Lv.10 베테랑` → `Lv.30 숙적 Nemesis`).
  - 유저가 **`AI 학습 일지(Memory Journal)`**를 직접 열람·초기화하거나, 잘 키운 내 제미나이 전략 기억 JSON을 친구에게 내보내 대결시킬 수 있음!

### C. AI 맞춤형 난이도 디렉터 (`AIDifficultyDirector` — 투명하고 공정한 다이내믹 조절)
유저가 원할 경우, 연결된 AI에게 **실시간 난이도·템포 조율(Game Director) 권한**까지 맡길 수 있습니다 *(단, 1983 규칙 위반이나 숨겨진 좌표 엿보기 같은 치팅은 0% — 철저히 투명한 모드 선택!)*.

| 디렉터 모드 | AI 동작 방식 (APEX 참모 활용도 · 리스크 · 무전 힌트) | 추천 대상 |
|---|---|---|
| **⚔️ 진검승부 (`fullPower`)** | 마스터 공략 + 누적 학습 기억 + `Lv.6 APEX` 참모 100% 가동. 무자비한 최선 플레이 | 고수 · 랭크급 도전 유저 |
| **🎭 스릴러 디렉터 (`adaptiveThriller`)** | 유저의 최근 승률·정확도·블런더 비율을 분석해 **승률 45~60%, 16~24턴 막판 접전(Flow Zone)**이 나오도록 AI 스스로 공격성·블러핑 강도·APEX 참모 의존도(`0.2~1.0`)를 자동 조율! | 매 판 영화 같은 긴장감을 원하는 일반 유저 |
| **🎓 1:1 약점 스파링 (`sparringMentor`)** | `Opponent Dossier`에서 유저의 **최근 3판 핵심 약점**(예: 지하철 티켓 과다 귀속, 노출 전 포위 느슨함)을 집중 공략하는 국면을 연출하고, 경기 후 맞춤 1:1 코칭 리포트 제공 | 실력을 빠르게 끌어올리고 싶은 두뇌 훈련 유저 |

---

## 3.6 🎲 AI 변칙 사건전 — AI가 룰을 삭제·추가·수정하는 샌드박스 (`RuleMutationDSL`)

유료 AI 아레나의 전용 변형 모드인 **〈AI 변칙 사건전 (AI Case Twist Mode)〉**에서는 연결된 AI(Gemini · Claude · GPT)가 **게임 디렉터(Dungeon Master)**가 되어 매 판(또는 8·13턴 중반 이벤트에서) **기존 규칙을 삭제(`REMOVE`)·추가(`ADD`)·수정(`MODIFY`)**한 맞춤형 변칙 사건을 즉석 창조합니다!

> [!IMPORTANT]
> **절대 안전 2대 가드레일**:
> 1. **정통성 100% 격리 (`FairPlaySeal`)**: **클래식 순수전** 및 **인간 랭크전**에서는 룰 변형이 원천 잠금(`0%`)됩니다. 오직 전용 **〈AI 변칙 사건전〉**과 친구 커스텀 방에서만 작동합니다.
> 2. **Apple 심사 2.5.2 준수 · 버그 0% 선언형 DSL**: AI가 임의 코드를 생성·실행하는 것이 아니라, 사전 검증된 **선언형 JSON 패치(`RuleMutationPatch`)**만 선택·조합하고 **`RuleMutationValidator`**가 밸런스·소프트락 가능성을 수학적으로 검증한 뒤 적용합니다.

### AI가 구사하는 3대 룰 변형 카탈로그 (`REMOVE` · `ADD` · `MODIFY`)

| 동사 | 변칙 룰 예시 (`RuleMutation`) | 게임 내 느와르 연출 | 밸런스 점수 (`+`형사 / `-`괴도) |
|---|---|---|---:|
| **➖ 삭제 (`REMOVE`)** | `removeSubwayLine("L1"\|"L2"\|"L3")` | *"⚡ 1호선 전력 차단! 반월당~동대구 지하철 전면 중단"* | `0` (양측 대칭) |
| **➖ 삭제 (`REMOVE`)** | `removeRevealSlot(13)` | *"🌫️ 짙은 심야 안개! 13턴 위치 공개 삭제(10턴 암흑 추적)"* | `-2` (괴도 유리) |
| **➖ 삭제 (`REMOVE`)** | `removeTicketTransfer` | *"🎟️ 티켓 소각령! 형사가 쓴 티켓이 괴도에게 귀속 안 됨"* | `+2` (형사 유리) |
| **➖ 삭제 (`REMOVE`)** | `removeDoubleMove` | *"🔒 급행 통제령! 괴도 K의 급행 2연속(2X) 삭제"* | `+2` (형사 유리) |
| **➕ 추가 (`ADD`)** | `addExtraRevealSlot(11)` | *"📸 도심 CCTV 복구! 11턴 긴급 추가 목격 발동"* | `+2` (형사 유리) |
| **➕ 추가 (`ADD`)** | `addPhantomDecoyPing` | *"🎭 가짜 목격 제보! 노출 턴에 진짜+가짜 핑 2곳 동시 점등"* | `-2` (괴도 유리) |
| **➕ 추가 (`ADD`)** | `addDetectiveCorridorAccess(uses: 1)` | *"🚤 수상 순찰대 투입! 형사도 신천대로 회랑 1회 사용 가능"* | `+1` (형사 유리) |
| **➕ 추가 (`ADD`)** | `enableNearMissThermalAlert` | *"💓 열감지 경보! 괴도 1칸 옆을 스치면 방향 없이 경고음 발동"* | `+1` (형사 유리) |
| **✏️ 수정 (`MODIFY`)** | `modifyMaxSlots(16 \| 18 \| 28)` | *"⏱️ 16턴 속전속결!"* 또는 *"🌙 28턴 심야 장기전!"* | `±1` |
| **✏️ 수정 (`MODIFY`)** | `modifyRevealSchedule([2,6,10,14,18])` | *"🚨 4턴 초고속 추적 주기!"* | `+1` |
| **✏️ 수정 (`MODIFY`)** | `modifyTicketDelta(detTaxi, detSub, fugBlack)` | *"💸 긴축 수사 예산! 택시 감축 대신 지하철 증액"* | 가변 (`-2~+2`) |

### 자동 밸런스 & 소프트락 차단 검증기 (`RuleMutationValidator`)
- **최대 변칙 수**: 판당 **1~3개** (규칙 과부하 방지 → 5초 안에 한눈에 파악).
- **수학적 가용성 불변식**:
  - 위치 공개 슬롯은 **최소 2회 이상 유지** (완전 무공개 불가).
  - 총 턴 수(`maxSlots`)는 **`12 ~ 28`턴** 범위 강제.
  - 형사/괴도 택시 최소 보유량 보장 (`>= 4장`, 고립 소프트락 0%).
  - 상충 룰 자동 거부 (예: `removeRevealSlot(13)`과 `addExtraRevealSlot(13)` 동시 제안 시 자동 리젝).
- **밸런스 예산 제어 (`netBalanceDelta ∈ [-2, +2]`)**:
  - 예: AI가 *"13턴 목격 삭제(`-2`)"*를 넣으면, 반드시 *"수상 순찰대 신천회랑 허용(`+1`)"* + *"열감지 경보(`+1`)"*처럼 반대급부를 짝지어 **총합 `0`의 공정한 변칙 룰**을 자동 구성합니다!
  - 또한 **`🎭 스릴러 디렉터`** 모드에서는 유저가 최근 연승 중이면 AI가 합법적으로 `-1` 변칙(도전적 사건), 연패 중이면 `+1` 변칙(회복 사건)을 제안해 난이도 조절과 룰 창작을 하나로 결합합니다.
- **변칙 룰 코드 공유**: AI가 만든 변칙 사건은 짧은 룰 코드(예: `FOG24-THERMAL`, 암흑 간격 `≤9` 검증)로 저장·공유해 친구와 같은 변칙 룰로 대결 가능!

---

## 4. BYO-A 전용 유료화 모델 (서버 LLM 원가 ₩0 · 관리형 크레딧 미운영)

**2026-12-15 대표 확정 원칙**:
- **BYO-A(Bring Your Own Agent)만 적용**합니다. 서버가 유저 대신 LLM 토큰을 과금·중계하는 **관리형 AI 크레딧(`ai.credits.*` · `BOKKI AI 마스터 패스`)은 전면 폐지**합니다.
- **서버 원가 ₩0 구조**: 유료 유저가 본인 Gemini·Claude·GPT·Grok·DeepSeek API 키, 로컬 Ollama, 또는 MCP/Webhook 에이전트를 몇 좌석에 동시 연결하든 우리 서버의 LLM 토큰 원가는 **₩0**이며, API 사용료는 유저 본인의 공급자 계정(무료 티어/유료 플랜/로컬 GPU)에서 직접 처리됩니다.

### 유료 상품 라인업 (StoreKit 2 · Zero-Ads · 0% P2W · BYO-A 전용)

| 상품명 | 타입 | 가격 | 제공 내용 | 서버 LLM 원가 | 출시 단계 |
|---|---|---:|---|---:|---|
| **무료 기본 제공** | 무료 | **₩0** | 정해진 6단계 로컬 알고리즘 AI (`Lv.1~6 APEX`) 무제한 + 대구 100역(`클래식 대구` / `대구 커스텀`) + **반복 가능 무키 심사 데모(로컬 모의 에이전트)** | **₩0** | Stage 1 (`v1.0`) |
| **⭐ 멀티 AI 커넥터 (BYO-A 전용)** | Non-Consumable | **₩3,300** (\$2.49) | StoreKit 구매로 영구 해금 후 본인 **Gemini·Claude·GPT·Grok·Ollama·MCP/Webhook** 다중 좌석 무제한 연결 (협동·대리·AI vs AI 관전·사투리 내레이터·숙적 기억·AI 변칙 사건전 포함) | **₩0** *(애플 수수료 외 순마진 ~100%)* | **Stage 2a (`v1.5`, Build 2000)** |
| **BOKKI 온라인 패스 (월 ₩1,100)** | Auto-Renewable Sub | **₩1,100/월** (연 ₩9,900) | 치팅 0% PvP + 전 도시 올-언락 + **구독 기간 중 BYO-A 무제한 포함** + **오픈 MCP/Webhook 에이전트 리그** | **₩0** *(Cloudflare DO 인프라 원가만 발생)* | **Stage 4 (`v3.0`, Build 4000)** |

---

## 5. 공정성 (`FairPlaySeal`) · 보안 · 외부 에이전트 Egress 경계 · App Store 심사 방어

1. **랭크전 완전 분리 (`3중 리더보드` · `ISSUE-005`)**:
   - `Human vs Human Ranked`: **전 좌석 인증 인간 강제 — 무료 로컬 APEX 봇·유료 AI·중도 AI 대행·힌트 100% 원천 차단** (`MatchSeatRoster.isAllowedInHumanRanked`).
   - `Human + AI Arena`: 인간 vs AI 및 인간+AI 협동 전적·모델별 승률.
   - `Multi-AI Benchmark League`: AI vs AI(Gemini vs Claude vs GPT vs 커스텀 에이전트) 공식 승률표 & 리플레이 공유.
2. **외부 에이전트 통신 경계 & 레이스 방어 (`ISSUE-020`, `ISSUE-021`)**:
   - **TurnDecisionEnvelope**: 모든 AI 응답은 `(matchId, seatId, seatGeneration, turnSequence, legalMovesHash, expiresAtEpochMs)`에 바인딩되어 10초 대행 후 뒤늦은 응답이나 좌석 교체 후 구 세대 응답을 100% 거부합니다.
   - **승인 목적지 전용 Egress 프록시**: Cloudflare 서버에서 외부 Webhook/MCP 호출 시 승인된 HTTPS 목적지만 허용, **매 연결 DNS 해석 결과 공인 IP 재검증(DNS 리바인딩·RFC1918·메타데이터 IP 차단)**, HTTP 리디렉션 거부(`redirect: 'error'`), 응답 본문 `64 KiB` 상한, MCP는 **명시적 읽기 전용 게임 도구 화이트리스트**만 허용. 로컬 Ollama는 서버를 거치지 않고 사용자 승인 기기 내부 루프백으로만 연결.
3. **Apple App Store 심사 대응 (`ISSUE-029` · Guideline 2.1 / 3.1.1 / 3.1.2 / 4.2 / 5.1.1 / 5.1.2 / 1.2)**:
   - **무키 심사 데모 (서버 원가 ₩0)**: 외부 API 키나 유료 클라우드 크레딧 없이도 심사관이 BYO-A 좌석 배정·실시간 스트리밍 연출·속마음 리플레이 흐름을 반복 검증할 수 있는 **내장 무키 데모 에이전트 심사 모드**(로컬 스크립트+결정론 기반) 제공.
   - **3.1.1 준수**: BYO-A 기능 해제는 오직 StoreKit IAP(`ai.byok.connector` 또는 온라인 패스)로만 수행(API 키·MCP 엔드포인트 입력은 이미 유료 해제된 커넥터의 공급자 연결 전용이며, 앱 내 외부 결제 유도 0%).
   - **5.1.1/5.1.2 제3자 AI 데이터 동의**: BYO-A 키는 `kSecAttrAccessibleWhenUnlockedThisDeviceOnly`에만 저장. 외부 AI 전송 전 **제공자명·전송 필드·기억 저장 기간**을 미리보기로 고지하고 명시적 동의·철회·삭제를 지원(거절 시 외부 전송 0, 로컬 6단계 정상 동작).
   - **안전 필터**: 공개 무전은 `RadioTauntCode` 화이트리스트 6종만 허용 + 내레이터 2003년 금지 소재 하드 필터 + 신고·차단·문의 경로 제공.

---

## 6. 단계별 탑재 계획 (확정 5밴드 정합 `ISSUE-011`)

- **Stage 1 (`v1.0`, Build `1000–1999`, 무료)**: 무료 로컬 알고리즘 AI(`Lv.1~6 APEX`) 완성 + `BOKKICore`에 `SeatController` / `TurnDecisionEnvelope` / `PolicyPrefetchCache` 소켓 내장.
- **Stage 2a (`v1.5`, Build `2000–2499`, 무료+IAP)**: **〈멀티 AI 아레나 v1 — BYO-A 전용〉 유료 출시** — `ai.byok.connector`(₩3,300) 해금 시 다중 프로바이더(Gemini·Claude·GPT·Grok·Ollama·MCP/Webhook) + 실시간감 5법 + AI 동료 협동/대리 + 숙적 메모리 + 사투리 내레이터 + AI 변칙 사건전 + 속마음 리플레이 카드! *(관리형 크레딧 미운영, 무키 심사 데모 내장)*
- **Stage 2b (`v1.6`, Build `2500–2999`, 무료+Brain Lab)** → **Stage 3 (`v2.0`, Build `3000–3999`, 유료 앱 ₩4,400)**: Brain Lab·60종 양자 퍼즐·12보스 결합(BYO-A 커넥터는 선택 확장팩 투명 고지 유지).
- **Stage 4 (`v3.0`, Build `4000+`, 무료 복귀 + 월 ₩1,100 구독)**: 온라인 패스에 **BYO-A 무제한** 편입 + **오픈 MCP/Webhook 에이전트 리그** 개설!
