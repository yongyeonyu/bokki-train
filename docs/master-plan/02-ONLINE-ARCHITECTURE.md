# 《BOKKI Train》 온라인 멀티플레이 & LiveOps 고도화 설계서

> **목표**: 패킷 탈취·메모리 변조로도 괴도 X의 위치를 절대 알 수 없는 **Zero-Knowledge 서버 권한(Server-Authoritative)** 멀티플레이, **실시간(45s) + 비동기(24h) 단일 엔진**, **운 0% Duplicate Mirror 랭크전**, 그리고 인디/소규모 팀이 월 수만 원대로 10만 DAU까지 무중단 확장 가능한 **Cloudflare Edge 네이티브 아키텍처**를 설계합니다.

---

## 1. 서버 토폴로지 & 컴포넌트 책임

```mermaid
flowchart TB
    subgraph iOS["iOS / iPadOS Clients"]
        C1["형사 지휘관 / 형사 팀<br/>(PublicGameSnapshot만 수신)"]
        C2["괴도 X 플레이어<br/>(Public + MrXPrivateView 수신)"]
        LA["iOS Live Activity<br/>(Dynamic Island 턴 카운트다운)"]
    end

    subgraph CF["Cloudflare Global Edge (ICN · PUS · NRT · 10~25ms)"]
        WAF["WAF + Rate Limiter<br/>(IP/User Token Bucket)"]
        GW["API Gateway Worker<br/>(SIWA Auth · App Attest · JWT · Router)"]
        MM["MatchmakerDO (Region Sharded)<br/>(Glicko-2 Dual-ELO · Mirror Pairing · Room Code)"]
        ROOM["MatchRoomDO (1 매치 = 1 SQLite Actor)<br/>Authoritative Core · Projection Gate · Alarm · Bot Backfill"]
        DAILY["DailyPuzzleWorker + Cron<br/>(00:00 KST 퍼즐 발행 · 글로벌 리더보드)"]
        Q["Cloudflare Queues<br/>(APNs 발송 · ELO 정산 · 리플레이 R2 아카이브)"]
        D1[("D1 Global SQLite<br/>users · ratings · matches · iap_ledger")]
        R2[("R2 Object Storage (Egress $0)<br/>CityPack CDN · Replays (.bokkirep)")]
    end

    APNS["Apple Push Notification Service<br/>(HTTP/2 · Alert + Live Activity Push)"]

    C1 & C2 <-->|"WSS / HTTPS (TLS 1.3)"| WAF
    WAF --> GW
    GW --> MM
    GW <--> ROOM
    GW --> DAILY
    GW <--> D1
    ROOM --> Q
    Q --> D1
    Q --> R2
    Q --> APNS
    APNS --> C1 & C2 & LA
    C1 & C2 -.->|"HTTPS CDN (Ed25519 검증)"| R2
```

### 왜 Cloudflare Workers + SQLite Durable Objects인가?
1. **1 매치 = 1 싱글스레드 액터 (`MatchRoomDO`)**: 턴제/히든 무브먼트 게임에서 분산 락(Redis Redlock)이나 DB 경합 없이 **완벽한 직렬화(Serializability)** 보장.
2. **WebSocket Hibernation API**: 상대가 24시간 비동기 턴을 고민하는 동안 DO가 메모리에서 절전되어 **유휴 컴퓨팅 비용 ≈ \$0**.
3. **내장 SQLite 스토리지 + `DO Alarm`**: 별도 타이머 워커 없이 실시간 45초 피셔 시계와 비동기 24시간 타임아웃을 **단일 알람 API**로 정확히 처리.
4. **R2 Egress 무료**: 전국 도시 `CityPack`(10~16MB) 및 경기 리플레이를 수십만 회 다운로드해도 트래픽 과금 **\$0**.

---

## 2. 인증 · 기기 무결성 · 보안 파이프라인

### 2.1 무마찰 인증 + 계정 승격 (Guest → Sign in with Apple)
1. **최초 실행 (Zero-Friction Guest)**: 서버가 `guest_device_id` 기반 익명 계정 발급 (솔로·데일리 퍼즐·캐주얼 즉시 플레이 가능).
2. **온라인 랭크·결제·멀티기기 연동 시 Sign in with Apple (SIWA)**:
   - Apple ID Token (`identityToken` JWS)을 Cloudflare Worker가 Apple JWKS 공개키로 검증 → `apple_sub`와 기존 게스트 계정을 **원자적 병합(Account Upgrade)**.
   - 기존 전적·데일리 스트릭·구매 내역 100% 무손실 승계.
3. **토큰 정책**:
   - `Access Token (JWT, Ed25519 서명)`: 만료 **15분** (유저 ID, 티어, 보유 Entitlement 스냅샷 해시 포함).
   - `Refresh Token (Opaque 256-bit)`: 만료 **30일**, D1에 해시 저장 + **Refresh Rotation & Reuse Detection**(탈취 재사용 감지 시 해당 패밀리 전체 세션 즉시 폐기).

### 2.2 Apple App Attest (API 위변조 · 자동화 봇 방지)
- 랭크전 매칭, 데일리 퍼즐 기록 제출, 결제 검증 API에 **iOS DeviceCheck `DCAppAttestService`** 적용:
  1. 최초 1회 하드웨어 키 생성 및 Apple Attestation 증명서 검증 → 공개키를 D1 `user_devices`에 등록.
  2. 중요 요청마다 `X-App-Attest-Assertion` 헤더(요청 바디 SHA-256 + 서버 발급 Nonce 서명) 첨부 → 탈옥/프록시 스크립트 자동 제출 차단.

---

## 3. 치팅 원천 차단: Zero-Knowledge Projection Gate 프로토콜

### 3.1 핵심 불변 원칙
> **비공개 턴(`slot ∉ {3,8,13,18,24}`)에는 그 어떤 네트워크 패킷에도 괴도 X의 현재 좌표(`currentNode`)나 경로가 직렬화되지 않는다.**  
> 따라서 클라이언트를 리버스 엔지니어링하거나 Charles/mitmproxy로 TLS 패킷을 뜯어도 형사는 괴도 X의 위치를 **물리적으로 알 수 없습니다.**

### 3.2 `MatchRoomDO` 내부 스토리지 vs 송신 DTO 엄격 분리

```typescript
// [1] MatchRoomDO 내부 SQLite에만 영속화 (절대 외부 직렬화 금지)
interface AuthoritativeRoomState {
  matchId: string;
  seq: number;                      // 단조 증가 상태 버전 (낙관적 동시성 & 리플레이 기준)
  cityId: string;
  cityVersion: string;
  ruleProfile: "classic1983" | "mirror_ranked" | "casual_tactical";
  tempo: "realtime_45_10" | "async_24h" | "bullet_15_3";
  seedHex: string;                  // CSPRNG 256-bit, 경기 종료 후 공정 검증용 공개
  seedCommitment: string;           // SHA-256(seedHex), 경기 시작 시 공개
  publicState: PublicGameState;     // 모든 참가자 공유
  secretMrX: {                      // <--- Projection Gate 절대 격리 영역
    currentNode: number;
    trajectory: Array<{ slot: number; node: number; transport: Transport; usedBlack: boolean }>;
  };
  clocks: Record<SeatID, { remainingMs: number; turnStartedAtMs: number }>;
  fairPlaySeal: { isHumanRanked: boolean; rulesHash: string; hostSharedCityId?: string }; // ISSUE-012: tactical items permanently removed!
}

// [2] 소켓별 투영 함수 (Compile-Time Type Safety)
function projectForSeat(state: AuthoritativeRoomState, seat: SeatInfo): ServerStatePatch {
  const base: PublicGameSnapshot = {
    matchId: state.matchId,
    seq: state.seq,
    phase: state.publicState.phase,
    slot: state.publicState.slot,
    policePositions: state.publicState.policePositions,
    ticketInventory: state.publicState.ticketInventory,
    travelLog: state.publicState.travelLog, // 노출 슬롯(3,8,13,18,24)만 revealedNode 포함
    clocks: state.clocks,
    seedCommitment: state.seedCommitment,
  };

  if (state.publicState.phase === "finished") {
    // 경기 종료 시에만 복기·검증용 전체 경로 및 원본 시드 공개
    return { kind: "FULL_REVEAL", public: base, fullMrXTrajectory: state.secretMrX.trajectory, seedHex: state.seedHex };
  }
  if (seat.role === "mrX") {
    return {
      kind: "MRX_PRIVATE",
      public: base,
      myNode: state.secretMrX.currentNode,
      myTrajectory: state.secretMrX.trajectory,
      legalMoves: computeLegalMovesForMrX(state), // 서버 사전 검증 합법수(2x 포함)
    };
  }
  // 형사 / 관전자 소켓: secretMrX 필드 자체가 타입에 존재하지 않음
  return {
    kind: "PUBLIC_ONLY",
    public: base,
    legalMoves: seat.isActiveTurn ? computeLegalMovesForPolice(state, seat.activePoliceId) : [],
  };
}
```

### 3.3 WebSocket 메시지 계약 & 멱등성 (`clientActionId`)
모바일 지하철 터널 등 불안정한 네트워크에서 중복 탭이나 재전송으로 2번 이동되는 사고를 막기 위해 모든 액션은 **멱등 키 + 시퀀스 번호**를 필수로 포함합니다.

```json
// Client → Server (WSS or HTTPS fallback for Async)
{
  "type": "SUBMIT_MOVE",
  "matchId": "m_01JFX9...",
  "expectedSeq": 14,
  "clientActionId": "550e8400-e29b-41d4-a716-446655440000",
  "payload": {
    "actorId": "detective_1",
    "toNode": 42,
    "transport": "subway",
    "useDoubleMove": false
  }
}
```
- **서버 처리 규칙 (`ISSUE-022` 권한-멱등 원자 순서 확정)**:
  1. **인증 및 좌석 세대(`seatGeneration`) 우선 검증**: 발신자가 유효한 인증 주체이며 현재 좌석 세대와 일치하는지 먼저 검사 (권한 검사 전 중복 ACK 반환 금지!).
  2. **멱등성 + 본문 해시 대조**: `(seatGeneration, clientActionId)`가 DO SQLite `applied_actions`에 이미 존재하면 **요청 본문 SHA-256(`payloadHash`) 일치 여부를 대조** — 일치 시 기존 적용 순번·결과 코드만 재전송(현재 권한으로 재투영), 불일치 시 `ERR_IDEMPOTENCY_CONFLICT` 거부.
  3. `expectedSeq !== state.seq` → `ERR_STALE_SEQ` + 최신 현재 권한 투영 스냅샷 강제 동기화.
  4. 합법수 검증 실패 시 `ERR_ILLEGAL_MOVE` + 안티치트 카운터 기록. (오프라인 연습 기록은 온라인 방에 절대 자동 병합하지 않음.)
  5. 통과 시 **단일 SQLite 트랜잭션**으로 상태 갱신 · 적용 결과 기록 · 발송 대기열(아웃박스) 저장 · `seq++` · `DO Alarm` 재설정을 원자 커밋한 뒤 각 소켓의 **현재 권한**으로 재투영 브로드캐스트. 급행 2연속 중 단절돼도 첫걸음 비용은 되돌리지 않음.

---

## 4. 실시간 + 비동기 듀얼 템포 & Live Activity

### 4.1 3가지 공식 템포 프리셋
| 모드 | 턴 시간 규칙 | 통신 방식 | 타임아웃 처리 |
|---|---|---|---|
| **블리츠 (Blitz)** | 15초 기본 + 턴당 3초 증분 (Fischer) | WSS 상시 연결 | 타임아웃 즉시 패배 (또는 안전수 자동 대행 1회) |
| **스탠다드 실시간 (Standard)** | **45초 + 10초/턴** (총 12~18분 완결) | WSS Hibernation | 30초 단절 유예 → 무치팅 AI 봇 대행 (재접속 복구 가능) |
| **비동기 서신전 (Async 24h)** | **턴당 24시간** (최대 20판 동시 진행 가능) | HTTPS REST + APNs (앱 오픈 시 WSS 업그레이드) | 20시간 경과 리마인드 푸시 → 24시간 초과 시 기권 처리(휴가권 옵션) |

### 4.2 iOS Live Activity & Dynamic Island 연동 (`ISSUE-037` — Apple ActivityKit 수명 준수)
- **Apple 공식 ActivityKit 수명 제약 반영**: Live Activity는 활성 상태 **최대 8시간**(+ 종료 후 잠금 화면 최대 4시간 stale 표시)으로 제한되므로, **24시간 비동기 턴 전체를 단일 Live Activity로 상시 유지하지 않습니다.**
- **24시간 비동기 정본 UX**:
  - 모든 활성 경기(계정당 최대 20판)는 **앱 내 받은편지함(Inbox) + 로컬 기한 타임라인**을 단일 기준으로 표시.
  - 사용자가 직접 "집중 추적"으로 선택한 경기 또는 **마감 임박 구간(잔여 8시간 이내)**·실시간 매치에 한해 Live Activity(`Push-to-Update`)를 시작하고, 종료 시 일반 APNs 알림으로 자동 전환.
  - **Dynamic Island / 잠금 화면**: 오직 공개 필드(`도시명`, `슬롯`, `공개 수단`, `기한`)만 포함(비밀 좌표 필드 0개), 복귀 시 항상 서버 시각 기준으로 만료·순번 재검증.
- **알림 병합 및 재시도 격리 (`ISSUE-023`)**: `(roomId, slot, recipientId)` 기준으로 동일 턴 알림을 1건으로 병합하고, 실패 푸시는 최대 3회 재시도 후 무효 APNs 토큰을 즉시 격리.

---

## 5. 매치메이킹 · Duplicate Mirror · 소셜 룸 · 이탈 복구

### 5.1 진영 분리 Glicko-2 Dual-ELO (`MatchmakerDO`)
형사 플레이 실력과 괴도 X 플레이 실력은 인지 역량이 다르므로 레이팅을 **이원화**하여 정교하게 매칭합니다.
- `detective_rating (μ_D, φ_D, σ_D)` — 형사 지휘관 레이팅
- `phantom_rating (μ_X, φ_X, σ_X)` — 괴도 X 레이팅
- `composite_dri` — 두 레이팅의 가중 조화평균 + 데일리/트레이너 보정 (시즌 티어 산정: *순경 → 경장 → 경사 → 경위 → 경감 → 경정 → 총경 → 치안감 → 그랜드마스터*)

### 5.2 Duplicate Mirror 2-Leg 오케스트레이션 (`ISSUE-006` — 독립 괴도 시작점 보안 개정!)
> [!IMPORTANT]
> **보안 핵심 개정 (`ISSUE-006`)**: 양 Leg에서 괴도 K까지 완전히 동일한 시작점을 공유하면, Leg 1에서 괴도 K를 맡은 플레이어가 Leg 2의 상대 괴도 K 시작점을 0턴에 알고 시작하는 치명적 정보 유출이 발생합니다. 따라서 **경찰 초기 배치와 난도 구간(출발 거리·허브 밀도 밴드)만 대칭 일치**시키고, **각 Leg의 괴도 K 시작점은 독립 비밀 CSPRNG 시드(`σ₁`, `σ₂`) + 개별 SHA-256 커밋**으로 추첨하며 **양 Leg가 모두 종료된 뒤에만 일괄 복기 공개**합니다.

```mermaid
sequenceDiagram
    participant MM as MatchmakerDO
    participant R1 as MatchRoomDO (Leg 1)
    participant R2 as MatchRoomDO (Leg 2)
    participant P1 as Player A
    participant P2 as Player B

    MM->>MM: 대칭 경찰 배치 + 난도 밴드 고정 · Leg별 독립 괴도 비밀 시드(σ₁, σ₂) & SHA-256 커밋 생성
    MM->>R1: Leg 1 생성 (policeLayout=L, kSeed=σ₁, A=형사, B=괴도K)
    MM->>R2: Leg 2 생성 (policeLayout=L, kSeed=σ₂, A=괴도K, B=형사)
    Note over R1,P2: 실시간(순차) 또는 비동기(병렬) 진행 — 선종료 Leg도 단독 복기·시드 공개 금지!
    R1-->>MM: Leg 1 결과 (예: A가 16턴에 검거)
    R2-->>MM: Leg 2 결과 (예: B가 19턴에 검거)
    MM->>MM: 16턴 < 19턴 → Player A 승리 확정 · 양쪽 Dual-ELO 정산 · 시드(σ₁, σ₂) 일괄 공개
    MM-->>P1: 통합 Mirror 리포트 + 양 Leg 커밋 검증 & 궤적 리플레이
    MM-->>P2: 통합 Mirror 리포트 + 양 Leg 커밋 검증 & 궤적 리플레이
```
- **선종료 복기 잠금**: 비동기 병렬 또는 실시간 순차 진행 시, 한쪽 Leg가 먼저 끝나더라도 양 Leg 완료 전에는 전체 궤적·시드를 공개하지 않아 교차 전략·배치 추론 누출을 0%로 차단합니다.

### 5.3 온라인 구독 게이트 (`OnlinePassGate`) & 친구 초대 정책
모든 온라인 엔드포인트(`/v1/matchmaking/*`, `/v1/rooms/create`, `/v1/rooms/join`)는 **Gateway Worker + `MatchmakerDO`** 이중 레벨에서 활성 구독 권한(`entitlement_key = 'online.pass'`, `status IN ('active', 'grace_period')`)을 강제 검증합니다.

- **100% 구독 전용 영역**: 실시간 1v1 랭크 · Duplicate Mirror 2레그 · 랜덤 매칭 · 비동기 24h 대전 · 친선방 생성(호스트) · 데일리 아레나.
- **바이럴용 제한 게스트 초대 (Guest Pass — 월 3회)**:
  - 구독자 A가 생성한 친선방(`BK-7492` / `https://bokki.app/j/BK7492`)에 비구독 친구 B가 입장할 때, **`UserQuotaDO` 원자 예약(D1은 조회/감사 미러)**으로 해당 월 사용 횟수가 `< 3`인 경우에만 체험 입장 허용 (랭크 ELO 미반영, SIWA + `DCAppAttestService` + DeviceCheck 2-bit 영구 플래그로 재설치 파밍 차단).
  - 구독 중에는 방장·참여자 모두 **전국 모든 출시 도시 맵**을 추가 과금 없이 자유롭게 선택 가능하며, 비구독 게스트도 해당 친선방 세션 한정으로 R2 서명 토큰을 받아 동일 도시를 함께 플레이.
  - 매치 종료 시 비구독 게스트에게 *"월 ₩1,100 (7일 무료 체험)으로 무제한 온라인 & 전국 맵 해금"* 1-Tap 구독 시트 노출.
- **경기 중 구독 만료 보호 (`Graceful Finish`)**:
  - 이미 진행 중인 실시간/비동기 매치는 구독이 만료되더라도 **끝까지 정상 완주 보장** (신규 매치 생성/참가 시점에만 구독 게이트 적용 → 억울한 강제 기권 0건).

### 5.4 초기 매칭 유동성 3중 방어막 (Paid-Only Cold-Start 해결)
1. **초저가 장벽 (월 ₩1,100 + 7일 무료체험)**: 7일 체험 유저와 정식 구독자를 동일 매칭 풀에 합류시켜 초기 유동성 극대화.
2. **1v1 지휘관 듀얼 + 비동기 24h 주력**: 2명만 모여도 즉시 개시되며, 비동기 모드는 시차/동접 제약 없이 상시 매칭 성사.
3. **매일 21:00 KST ‘데일리 아레나’ (1시간 집중 랭크)**: 매일 고정 피크타임에 구독자를 모아 10초 이내 초고속 실시간 매칭 및 시즌 포인트 보너스 제공.

### 5.5 이탈 복구 & 안티어뷰징
- **30초 유예 + 무치팅 봇 백필**: 실시간 다인 협동방(형사 3인 vs 괴도 X 1인)에서 형사 1명이 끊기면 30초 후 **Lv.3 `PublicGameState` 전용 AI**가 해당 형사만 대행. 유저 재접속 시 `RECLAIM_SEAT`로 즉시 제어권 회수.
- **고의 지연(Stalling) 방지**: 연속 2턴 40초 이상 소진 후 종료 직전 이동 패턴 감지 시 경고 및 Fair-Play Trust Score 감점(저신뢰 큐 분리).
- **스머핑/어뷰징 방지**: 동일 상대 간 일일 랭크 ELO 변동 감쇠(3판 이후 50%, 5판 이후 0%), 앱 어테스트 실패 계정 랭크 차단.

---

## 6. 초경량 리플레이 시스템 & D1/R2 데이터 스키마

### 6.1 리플레이 포맷 (`.bokkirep`, 평균 **2.5~4 KB / 매치**)
규칙 엔진이 100% 결정론적이므로 전체 스냅샷을 저장할 필요 없이 `(cityId, cityVersion, seedHex, initialSeats, actions[])`만 gzip 압축해 R2에 저장합니다.
- 클라이언트에서 리플레이를 열면 로컬 `BOKKIDeduction` 엔진이 0.1초 만에 전 턴을 재현하고 **엔트로피 그래프·묘수/블런더 분석·괴도 X 실제 궤적 오버레이**를 즉시 생성.
- 유저는 명장면 리플레이 링크(`https://bokki.app/r/m_01JFX9`)를 커뮤니티에 공유 가능.

### 6.2 D1 핵심 온라인 스키마 요약
```sql
CREATE TABLE users (
  user_id         TEXT PRIMARY KEY,          -- UUIDv7
  apple_sub       TEXT UNIQUE,               -- NULL이면 게스트
  nickname        TEXT NOT NULL,
  trust_score     INTEGER NOT NULL DEFAULT 100,
  created_at      INTEGER NOT NULL
);

CREATE TABLE user_ratings (
  user_id         TEXT PRIMARY KEY REFERENCES users(user_id),
  season_id       TEXT NOT NULL,
  det_mu          REAL NOT NULL DEFAULT 1500.0,
  det_phi         REAL NOT NULL DEFAULT 350.0,
  det_sigma       REAL NOT NULL DEFAULT 0.06,
  mrx_mu          REAL NOT NULL DEFAULT 1500.0,
  mrx_phi         REAL NOT NULL DEFAULT 350.0,
  mrx_sigma       REAL NOT NULL DEFAULT 0.06,
  cognitive_json  TEXT NOT NULL DEFAULT '{}', -- 6축 두뇌 프로파일 EMA 집계
  updated_at      INTEGER NOT NULL
);

CREATE TABLE matches (
  match_id        TEXT PRIMARY KEY,
  mirror_group_id TEXT,                       -- Duplicate Mirror 2-Leg 묶음 ID
  city_id         TEXT NOT NULL,
  rule_profile    TEXT NOT NULL,
  tempo           TEXT NOT NULL,
  status          TEXT NOT NULL,              -- active | finished | aborted
  winner_side     TEXT,                       -- detectives | mrX | draw
  capture_slot    INTEGER,
  replay_r2_key   TEXT,                       -- replays/2026/12/m_xxx.bokkirep.gz
  started_at      INTEGER NOT NULL,
  finished_at     INTEGER
);

CREATE TABLE daily_puzzle_submissions (
  puzzle_date     TEXT NOT NULL,              -- '2026-12-15' (KST)
  user_id         TEXT NOT NULL,
  solved          INTEGER NOT NULL,           -- 0 | 1 (Quantum Oracle 확정 검거 여부)
  turns_used      INTEGER NOT NULL,
  accuracy_pct    REAL NOT NULL,
  used_aid        INTEGER NOT NULL DEFAULT 0, -- 0=적색 순수 도장, 1=청색 장비 도장
  submitted_at    INTEGER NOT NULL,
  PRIMARY KEY (puzzle_date, user_id)
);

CREATE TABLE guest_invite_usage (
  user_id         TEXT NOT NULL REFERENCES users(user_id),
  month_key       TEXT NOT NULL,              -- '2026-12' (UTC/KST 기준 월)
  used_count      INTEGER NOT NULL DEFAULT 0, -- 최대 3회까지 구독자 친선방 체험 허용
  updated_at      INTEGER NOT NULL,
  PRIMARY KEY (user_id, month_key)
);
```

---

## 7. 비용 한도 · 관측 지표 · 서킷브레이커 (`ISSUE-023` — 가정치 단정 배제!)

- **가정치 구분 원칙**: 초기 트래픽 추정치(예: 1,000 / 10,000 DAU 기준 Workers·DO·D1·R2 비용)는 재연결 빈도·비동기 푸시 재시도·리플레이 보존 기간에 크게 변동하므로 확정 단가로 간주하지 않습니다. *(APNs 자체는 무료이나 발송 Worker 연산·Queue 재시도가 과금 대상)*
- **필수 운영 한도 및 비용 서킷브레이커**:
  1. **활성 방 상한**: 계정당 동시 비동기 활성 방 최대 **20개** 하드 캡.
  2. **알림 병합 & 토큰 격리**: `(roomId, slot, recipientId)`당 턴별 1회 병합 발송, 3회 실패 시 무효 토큰 즉시 격리.
  3. **R2 리플레이 수명주기**: 랭크/일반 리플레이는 만료 서명 URL로 배포하며 90일 TTL 자동 정리(유저 즐겨찾기만 영구 보관).
  4. **일 예산 서킷브레이커**: Cloudflare 일 예산 **70% 도달 시 운영 경보**, **90% 도달 시 비필수 관전 브로드캐스트·신규 리플레이 아카이빙 일시 제한** *(진행 중인 매치 판정과 StoreKit 결제 복구는 최우선 상시 유지!)*.
  5. **항목별 실측 계측**: 방당 재연결 수, DO 연산/SQLite 행 수, R2 읽기/쓰기, 푸시 워커 재시도율을 대시보드에서 독립 계측한 뒤 Stage 4 공개 전 부하 테스트로 단위 경제학을 확정.
