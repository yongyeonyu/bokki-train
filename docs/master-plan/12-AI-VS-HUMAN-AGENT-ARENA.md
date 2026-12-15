# 12. 〈멀티 AI 아레나〉 — 무료 알고리즘 vs 유료 멀티 AI(API·에이전트) 좌석 연동 마스터 설계서

> **상위 문서**: [11-PHASE-BY-PHASE-COMPLETE-SPEC.md](./11-PHASE-BY-PHASE-COMPLETE-SPEC.md) · [13-IP-COMPLIANCE-AND-TERMINOLOGY-CLEANUP.md](./13-IP-COMPLIANCE-AND-TERMINOLOGY-CLEANUP.md) · [03-MONETIZATION-PAYMENT-SYSTEM.md](./03-MONETIZATION-PAYMENT-SYSTEM.md)  
> **핵심 전략 전환**: 《BOKKI Train》의 가장 명확하고 강력한 무료/유료 가치 경계선은 **“무료 = 정해진 로컬 알고리즘 AI / 유료 = 실제 AI(Gemini·Claude·GPT·로컬·커스텀 에이전트) 다중 좌석 연동”**입니다. AI는 단순히 상대방 역할을 넘어 **플레이어를 대신해 형사·괴도 K 좌석을 맡는 팀원·대리인**이 되며, **여러 AI API/에이전트를 한 판에 동시 연결**할 수 있는 세계 최초의 **멀티 AI 추리 아레나**로 진화합니다.

---

## 1. 무료 vs 유료의 가장 직관적인 가치 경계

유저가 결제 버튼을 누를 때 복잡한 설명 없이 **1초 만에 납득하는 구조**입니다.

| 구분 | **무료 버전 (Free Tier)** | **유료 AI 연동 (Paid AI Arena)** |
|---|---|---|
| **구동 엔진** | **정해진 6단계 로컬 알고리즘 AI (`Lv.1 ~ Lv.6 APEX 초고난도` 전원 무료!)** | **실제 생성형 AI API & 외부 AI Agents 다중 연동** (Gemini · Claude · GPT · Grok · DeepSeek · Ollama · 커스텀 MCP/Webhook) |
| **플레이 성격** | 빠르고 공정한 100% 오프라인 수학적 수읽기 | **심리전 · 블러핑 · 실시간 무전 토론 · 경기 후 AI 속마음(`secretThought`) 전면 공개** |
| **좌석 구성** | 인간 + 로컬 알고리즘 봇 | **모든 좌석(`괴도 K`, `D1~D4`, `P1~P2`)에 서로 다른 AI 자유 배정!** |
| **네트워크/원가** | 오프라인 100% (서버비 ₩0) | BYOK(본인 API 키 = 서버비 ₩0) + 원탭 공식 클라우드 AI(크레딧/구독) |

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
    case localAlgorithm(tier: Int)                            // 무료: 정해진 로컬 알고리즘 AI (Lv.1~5)
    case llmAPI(config: LLMAgentSeatConfig)                   // 유료: Gemini / Claude / GPT / OpenAI-Compat
    case externalAgent(endpoint: ExternalAgentEndpoint)       // 유료: 커스텀 AI Agent (MCP / Webhook)
}
```

### 3.2 다중 프로바이더 동시 연결 (`Agent Roster`)
유저는 설정의 **AI 에이전트 보관함(Agent Roster)**에 원하는 만큼 여러 API 프로필을 등록해 두고, 로비에서 각 좌석에 다른 AI를 배정할 수 있습니다.

| 프로바이더 어댑터 | 지원 모델 예시 | 키 보관 / 호출 경로 | 비고 |
|---|---|---|---|
| **Google Gemini** | `gemini-2.5-flash`, `gemini-2.5-pro` | BYOK(iOS Keychain 직접 호출) 또는 원탭 Cloudflare 프록시 | 무료 티어 키 접근성 최고 · Context Caching 90% 할인 |
| **Anthropic Claude** | `claude-sonnet`, `claude-haiku` | BYOK(Keychain) 또는 관리형 프록시 | 추리·팀 무전 대사 품질 최상급 |
| **OpenAI** | `gpt-4o`, `gpt-4o-mini`, `o3-mini` | BYOK(Keychain) 또는 관리형 프록시 | JSON Structured Output 안정성 최상 |
| **OpenAI-Compatible** | **xAI Grok · DeepSeek · OpenRouter · 로컬 Ollama / LM Studio** | Base URL + Key(또는 로컬 LAN IP) | 단 1개 어댑터로 전 세계 수백 개 모델·로컬 LLM 즉시 연결! |
| **External Agent SDK** | **Antigravity · Claude Code · Python/Node 커스텀 에이전트** | **HTTP Webhook / MCP Tool Spec** | 개발자·에이전트 커뮤니티 자체 봇 참전 및 벤치마크 리그! |

### 3.3 Neuro-Symbolic 무환각 · 치팅 0% · 팀 무전 격리 파이프라인

```mermaid
sequenceDiagram
    participant Core as BOKKICore (불변 규칙 엔진)
    participant Staff as BOKKIAI (합법수 + 객관 보드 텔레메트리)
    participant Bus as SquadRadioBus (형사 전용 무전 / 공개 도발 분리)
    participant Bridge as BOKKIAgentBridge (다중 프로바이더 라우터)
    participant Seats as Seat AI들 (Gemini · Claude · GPT · Custom)

    Core->>Staff: 현재 차례 좌석의 시야만 전달 (형사면 PublicGameState만!)
    Staff->>Bus: 합법수 번호표 [0..N-1] + 최근 형사 팀 무전 + 상대 도발
    Bus->>Bridge: 해당 좌석의 SeatController로 비동기 요청 (10초 타임아웃)
    Bridge->>Seats: Structured Output JSON Schema 호출
    Seats-->>Bridge: { "moveIndex": k, "teamNote": "...", "publicTaunt": "...", "secretThought": "..." }
    Bridge->>Core: moveIndex 정수 검증 → 오류/타임아웃 시 무료 로컬 BOKKIAI 1턴 무중단 대행
    Core-->>Bus: 합법 이동 반영 + teamNote는 형사 AI들만 공유 / secretThought는 리플레이 보관
```

1. **불법수 0% (`moveIndex` 강제)**: 어떤 모델·커스텀 에이전트든 `0 <= moveIndex < legalMoves.count` 정수만 반환하도록 스키마 강제.
2. **치팅 0% 시야 격리**: 형사 좌석 AI(`D1~D4`)에는 `PublicGameState` + 형사끼리의 `teamNote`만 전달, 괴도 K의 `secret` 좌표는 물리적으로 차단.
3. **2가지 지능 모드**:
   - **순수 모델 모드 (Pure LLM + Tactical Telemetry)**: 객관적 지도 수치(거리·후보 수 `|B|`)만 제공해 모델 고유의 추리 실력을 공정 측정.
   - **사령관-참모 하이브리드 모드**: **`BOKKIAI(Lv.6 APEX)`**가 Joint Beam + 3-Ply 탐색으로 상위 5수 후보를 추천하고, LLM이 팀 협의·블러핑·서사에 맞춰 최종 지휘!
4. **지연 마스킹 & 무중단 폴백**: 한 턴에 여러 AI 형사가 움직일 때 각 형사의 무전과 이동을 1명씩 영화처럼 스트리밍 연출(0.8~1.5초/명), 10초 초과·API 429·파싱 오류 시 로컬 `BOKKIAI`가 1턴 자동 대행해 게임 중단 0%.
5. **한/영 2개 언어 네이티브 출력**: 시스템 프롬프트에 `BOKKILanguage(.ko / .en)`를 주입해 모든 무전·속마음이 현재 앱 언어(한국어 또는 영어)로 자연스럽게 출력.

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
LLM 가중치를 재학습하지 않고도, **경기 종료 직후 1회의 자가 복기(`Post-Game Self-Reflection` · Flash 약 ₩1 / BYOK ₩0)**를 통해 AI의 영구 기억 저장소(`AIMemoryBank`, 기기 SwiftData/JSON 보관)가 매 판 자동으로 축적·진화합니다!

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

## 4. 멀티 AI 실측 토큰 원가 & 마진 방어형 유료화 모델

Google 공식 **Gemini Developer API (`ai.google.dev`)** 실측 단가 기준, **AI 1좌석 × 1판(평균 16턴, Context Caching 적용)** 원가:
- **BYOK (유저 본인 키 — Gemini/Claude/GPT/Ollama/커스텀 에이전트)**: **₩0 / 좌석·판** *(5개 AI 동시 연결해도 우리 서버 원가 ₩0!)*
- **관리형 Gemini 2.5 Flash**: **≈ ₩12~15 / 좌석·판** (입력 \$0.30/1M · 캐시 \$0.03/1M · 출력 \$2.50/1M)
- **관리형 Gemini 2.5 Pro**: **≈ ₩128 / 좌석·판** (입력 \$1.25/1M · 캐시 \$0.125/1M · 출력 \$10.00/1M)

> [!IMPORTANT]
> **멀티 좌석 관리형 과금 투명 원칙**: 관리형(API 키 없는 원탭) AI를 한 판에 여러 좌석(예: `D2 + D3 + 괴도 K = 3좌석`) 배치하면 API 호출이 3배가 됩니다. 따라서 관리형 크레딧은 **“1 AI 좌석 × 1판 = 1크레딧(Flash) / 4크레딧(Pro)”**로 정확히 좌석 수에 비례해 차감하고, 경기 시작 버튼 위에 `예상 소모: 3크레딧`을 투명 표시해 **적자 가능성을 0%로 차단**합니다. 반면 **BYOK 커넥터 보유자는 몇 좌석에 어떤 AI를 꽂든 영구 무제한(₩0)**입니다!

### 유료 상품 라인업 (StoreKit 2 · Zero-Ads · 0% P2W)

| 상품명 | 타입 | 가격 | 제공 내용 | 예상 순마진 *(세금·인프라 전)* | 출시 단계 |
|---|---|---:|---|---:|---|
| **무료 기본 제공** | 무료 | **₩0** | 정해진 6단계 로컬 알고리즘 AI (`Lv.1~6 APEX`) 무제한 + **최초 관리형 체험 4크레딧(Pro 1석 가능)** + **반복 가능 무키 심사 데모** | — | Stage 1 (`v1.0`) / 체험은 Stage 2a (`v1.5`) |
| **⭐ 멀티 AI 커넥터 (BYOK + 커스텀 에이전트)** | Non-Consumable | **₩3,300** (\$2.49) | StoreKit 구매 해제 후 본인 **Gemini·Claude·GPT·Grok·Ollama·MCP/Webhook** 다중 연결 (협동·대리·AI vs AI 관전 포함) | **100%** *(애플 수수료 제외)* | **Stage 2a (`v1.5`, Build 2000)** |
| **원탭 AI 아레나 크레딧 20 / 100** | Consumable | **₩1,500 / ₩5,500** | API 키 없이 원탭으로 관리형 Gemini Flash(1크레딧)/Pro(4크레딧) 좌석 배치 · **구매분 무기한 보존** · 시작 전 좌석 견적 동의 | **Flash 집중 ~76% / Pro 집중 31.6%** | **Stage 2a (`v1.5`, Build 2000)** |
| **BOKKI 온라인 패스 (월 ₩1,100)** | Auto-Renewable Sub | **₩1,100/월** (연 ₩9,900) | 치팅 0% PvP + 전 도시 올-언락 + **BYOK 무제한 포함** + **매월 관리형 Flash 전용 10크레딧** | **월 84.0% / 연 78.6%** *(수수료·토큰 공제 기준)* | **Stage 4 (`v3.0`, Build 4000)** |
| **[선택] BOKKI AI 마스터 패스** | Auto-Renewable Sub | **₩4,400/월** (\$2.99) | 온라인 패스 전체 + **관리형 Flash 일 15크레딧 + Pro/Sonnet 월 15석 + 멀티 AI 팀전 전 턴 심층 코칭** | 계약 시 재산정 | Stage 4.5 |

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
   - **무키 심사 & 체험**: 최초 **4크레딧** 무료 관리형 체험(Pro 1석 포함 테스트 가능) + 크레딧 소진 계정에서도 반복 검증 가능한 **무키 데모 AI 심사 모드** 내장.
   - **3.1.1 준수**: 디지털 기능 해제는 오직 StoreKit IAP로만 수행(API 키 입력은 이미 해제된 커넥터의 공급자 인증 전용, 외부 결제 유도 금지).
   - **5.1.1/5.1.2 제3자 AI 데이터 동의**: BYOK 키는 `kSecAttrAccessibleWhenUnlockedThisDeviceOnly`에만 저장. 외부 AI 전송 전 **제공자명·전송 필드·기억 저장 기간**을 미리보기로 고지하고 명시적 동의·철회·삭제를 지원(거절 시 외부 전송 0, 로컬 6단계 정상 동작).
   - **안전 필터**: 공개 무전은 `RadioTauntCode` 화이트리스트 6종만 허용 + 신고·차단·문의 경로 제공.

---

## 6. 단계별 탑재 계획 (확정 5밴드 정합 `ISSUE-011`)

- **Stage 1 (`v1.0`, Build `1000–1999`, 무료)**: 무료 로컬 알고리즘 AI(`Lv.1~6 APEX`) 완성 + `BOKKICore`에 `SeatController` / `TurnDecisionEnvelope` 소켓 내장.
- **Stage 2a (`v1.5`, Build `2000–2499`, 무료+IAP)**: **〈멀티 AI 아레나 v1〉 출시** — BYOK 다중 프로바이더 + 관리형 크레딧(+4 무료 체험 & 무키 데모) + AI 동료 협동/대리 + 숙적 메모리 + AI 변칙 사건전 + 속마음 리플레이 카드!
- **Stage 2b (`v1.6`, Build `2500–2999`, 무료+Brain Lab)** → **Stage 3 (`v2.0`, Build `3000–3999`, 유료 앱 ₩4,400)**: Brain Lab·60종 양자 퍼즐·12보스 결합(BYOK/크레딧은 선택 확장팩 유지).
- **Stage 4 (`v3.0`, Build `4000+`, 무료 복귀 + 월 ₩1,100 구독)**: 온라인 패스에 BYOK 무제한 & 월 Flash 전용 10크레딧 편입 + **오픈 MCP/Webhook 에이전트 리그** 개설!
