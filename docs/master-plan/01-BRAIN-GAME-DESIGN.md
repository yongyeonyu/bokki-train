# 《BOKKI Train》 고도의 두뇌게임 설계서 (High-Level Brain Game Spec)

> **설계 철학**: *"운을 제거하고 순수 정보 추론·공간 그래프 제약·심리전으로 승부하는 현대판 두뇌 스포츠(Mind Sport)"*  
> 원작 1983 《Scotland Yard》의 우아한 불완전 정보 게임 구조를 **수학적 추론 엔진(Exact Belief + Bayesian HMM + Shannon Information Gain)**과 결합하여, **체스(Chess.com)의 분석 깊이**와 **NYT Games의 데일리 중독성**을 동시에 구현합니다.

---

## 1. 1983 원작 100% 충실 불변 코어 (`Classic1983RuleSet`)

모든 고차원 두뇌 모드는 아래 **수학적으로 모호함이 0%인 불변 코어** 위에 플러그인으로 작동합니다.

### 1.1 형식적 상태 공간 분리 (Zero-Knowledge State Partition)
게임의 전체 상태 $S$는 공개 상태와 비밀 상태의 직곱으로 엄격히 정의됩니다.

$$S = (S_{\text{pub}}, S_{\text{sec}})$$

- **$S_{\text{pub}}$ (`PublicGameState`)**:
  - `slot: Int` ($0 \dots 24$), `phase: TurnPhase` (`mrXTurn`, `mrXDoubleSecond`, `policeTurn(index)`, `finished(Outcome)`)
  - `policePositions: [PoliceID: NodeID]` (형사 + 보비 위치)
  - `ticketInventory: [ActorID: TicketWallet]` (모든 주체의 잔여 티켓 완전 공개)
  - `travelLog: [TravelLogEntry]` (각 슬롯 $1 \dots t$의 사용 수단 $m_t \in \{\text{taxi}, \text{bus}, \text{subway}, \text{black}\}$, 더블무브 여부, 노출 슬롯 $t \in \{3, 8, 13, 18, 24\}$의 공개 좌표 $x_t$)
- **$S_{\text{sec}}$ (`SecretMrXState`)**:
  - `currentNode: NodeID`
  - `fullTrajectory: [NodeID]` ($x_0, x_1, \dots, x_t$ — 복기 전까지 형사/클라이언트 접근 불가)
  - `startSeedCommitment: SHA256` (게임 종료 후 무작위성 공정 검증용 커밋)

### 1.2 인원별 공식 프리셋 & 티켓 보존 법칙 (`ISSUE-013` — 코드·문서 100% 일치)
> **인원별 공식 프리셋 (`GameConfig.officialPreset(playerCount: 2...6)` 엄격 검증)**:
> - **2인**: 형사 3 + 순찰대 2 (총 5말) · 괴도 K 암행 패스 **3**
> - **3인**: 형사 2 + 순찰대 2 (총 4말) · 괴도 K 암행 패스 **2**
> - **4인**: 형사 3 + 순찰대 0 (총 3말) · 괴도 K 암행 패스 **3**
> - **5인**: 형사 4 + 순찰대 0 (총 4말) · 괴도 K 암행 패스 **4** *(100노드 기본 경쟁 4D)*
> - **6인**: 형사 5 + 순찰대 0 (총 5말) · 괴도 K 암행 패스 **5** *(별도 5D 전적)*

| 주체 | 인원 구성 | Taxi | Bus | Subway | Shadow Pass | Express 2X | 티켓 흐름 |
|---|---|---:|---:|---:|---:|---:|---|
| **형사 (Detective)** | 2~5인 (인원표 기준) | 10 | 8 | 4 | 0 | 0 | 사용 시 즉시 **괴도 K 지갑으로 귀속** *(티켓 소각 변칙 제외)* |
| **순찰대 (Patrol)** | 2인전(+2명) / 3인전(+2명) | ∞ | ∞ | ∞ | 0 | 0 | 소모 없음, 괴도 K 귀속 없음, 회랑 불가, 검거 가능 |
| **괴도 K (Phantom K)** | 1인 | 4 | 3 | 3 | 형사 수(2~5) | 2 | 사용 시 **소각(제거)** |

- **불변식 (Unit Test 강제)**: 임의의 턴 $t$에서 각 교통수단 $m \in \{\text{taxi}, \text{bus}, \text{subway}\}$에 대해,
  $$\sum_{d \in \text{Detectives}} T_d(m) + T_X(m) + \text{Burned}_X(m) = \text{InitialTotal}(m)$$

### 1.3 모든 엣지 케이스 엄밀 명세
1. **노출 슬롯**: $R = \{3, 8, 13, 18, 24\}$. 블랙 티켓을 써도 $t \in R$이면 **좌표 $x_t$는 반드시 공개**되며 탑승 수단만 `black`으로 은폐됩니다.
2. **24번 슬롯 종료 시점**: 괴도 X가 24번 슬롯 이동을 마쳐도 즉시 승리하지 않고, **경찰 진영의 24턴 최종 검거 이동**이 완료된 뒤 미검거일 때만 `Mr. X WIN`.
3. **더블 무브 (`2x`) 원자적 검증**:
   - 조건: `slot <= 22`, 잔여 `doubleMove > 0`, 동일 턴 체이닝 금지.
   - **2단계 사전 검증(Lookahead Validation)**: Step 1 이동 $(u \to v, m_1)$ 후 **갱신된 지갑**으로 $v$에서 경찰 점유 노드를 피해 이동 가능한 Step 2 합법수 $(v \to w, m_2)$가 최소 1개 이상 존재할 때만 Step 1 선택 가능. (`u -> v -> u` 왕복 합법)
   - 노출 상호작용: `2→3(노출)→4(재은신)`은 3번 위치 공개 후 즉시 4번으로 은신 이동; `1→2→3(노출)`은 3번 위치가 공개된 채 경찰 턴 개시.
4. **고립(Stuck) 판정**:
   - 특정 형사가 이동 불가 시 해당 라운드만 턴 스킵(노드 점유 유지 — 길막 기능 유지).
   - **경찰 전원 이동 불가** 시 즉시 `Mr. X WIN`.
   - 괴도 X가 합법수 0개일 때 즉시 `Detectives WIN (Surrounded)`.
5. **비편향 시작 배치**: 18장 `startCardPool`을 암호학적 PRNG 기반 Fisher-Yates 셔플로 배정(거리 최대화 등 인위적 휴리스틱 금지 → 고수 유저가 시작 확률 편향을 역산하는 취약점 원천 차단).

---

## 2. 수학적 추론 엔진 (`BOKKIDeduction`) — 두뇌 게임의 심장

《BOKKI Train》을 단순 보드게임이 아닌 **고도의 두뇌 스포츠**로 격상시키는 4개 수학 엔진입니다.

### 2.1 Exact Belief State (결정론적 가능 집합)
시점 $t$까지 공개된 로그 $O_{1:t}$와 경찰 이동 궤적 $P_{0:t}$가 주어졌을 때, 괴도 X가 존재할 수 있는 **정확한 후보 역 집합** $B_t \subseteq V$는 다음 점화식으로 갱신됩니다.

- **초기 상태 ($t=0$)**:
  $$B_0 = \text{StartPool} \setminus P_0$$
- **괴도 X 이동 전이 ($t-1 \to t$, 공개 수단 $m_t$)**:
  $$B_t^{\text{pre}} = \begin{cases} \{x_t\} & \text{if } t \in R \text{ (노출 턴)} \\ \left\{ v \in V \setminus P_{t-1} \;\middle|\; \exists u \in B_{t-1},\; (u,v) \in E(m_t) \right\} & \text{if } t \notin R \end{cases}$$
  *(단, $m_t = \text{black}$이면 $E(\text{black}) = E(\text{taxi}) \cup E(\text{bus}) \cup E(\text{subway}) \cup E(\text{corridor})$)*
- **경찰 이동 후 비검거 프루닝 (Negative Observation Pruning)**:
  경찰이 시점 $t$에 노드 집합 $P_t$로 이동했으나 검거에 실패했다면, 괴도 X는 $P_t$에 없음이 확정되므로:
  $$B_t = B_t^{\text{pre}} \setminus P_t$$
  *(추가 제약: 티켓 잔고 고갈로 불가능한 미래 경로는 아니지만, 현재 시점까지의 누적 수단 소비가 괴도 X 최대 가용 티켓을 초과하는 경로는 DAG 역추적에서 자동 제거)*

### 2.2 Bayesian HMM Posterior (확률적 히트맵 엔진)
단순 후보 집합 $B_t$를 넘어, 각 후보 역 $v \in B_t$에 괴도 X가 있을 **사후 확률 분포** $b_t(v) = P(X_t = v \mid O_{1:t}, P_{0:t})$를 숨은 마르코프 모델(HMM)로 유지합니다.

$$b_t^{\text{pre}}(v) \propto \sum_{u \in B_{t-1}} b_{t-1}(u) \cdot \pi(v \mid u, m_t, P_{t-1})$$

여기서 전이 정책 $\pi(v \mid u, m_t, P_{t-1})$는 괴도 X의 합리적 회피 성향을 반영한 소프트맥스 분포입니다:
$$\pi(v \mid u, m_t, P_{t-1}) = \frac{\exp\left(\beta \cdot \text{EscapeScore}(v, P_{t-1})\right)}{\sum_{w \in N_{m_t}(u) \setminus P_{t-1}} \exp\left(\beta \cdot \text{EscapeScore}(w, P_{t-1})\right)}$$
- $\text{EscapeScore}(v, P)$: 최단 경찰 거리 + 1홉 탈출 차수 + 지하철/회랑 접근성.
- 경찰이 $P_t$로 이동 후 미검거 시, $v \in P_t$에 대해 $b_t(v) = 0$으로 마스킹 후 재정규화($\sum_v b_t(v) = 1$).

### 2.3 Shannon Entropy & Expected Information Gain (수 평가 엔진)
체스의 Stockfish가 매 수를 센티폰(cp)으로 평가하듯, 《BOKKI Train》은 **섀넌 엔트로피(불확실성, bits)**와 **기대 포위 축소량**으로 매 턴의 모든 합법수를 정량 채점합니다.

- **현재 국면 불확실성 (Belief Entropy)**:
  $$H(b_t) = -\sum_{v \in B_t} b_t(v) \log_2 b_t(v) \quad [\text{bits}]$$
- **형사 수 $a_P$의 평가 함수 $Q_{\text{Det}}(S, a_P)$**:
  $$Q_{\text{Det}}(S, a_P) = w_1 \cdot P_{\text{capture}}(a_P) + w_2 \cdot \mathbb{E}\left[H(b_t) - H(b_{t+1} \mid a_P)\right] + w_3 \cdot \Delta\text{CutSet}(a_P) - w_4 \cdot \text{TicketCost}(a_P)$$
  - $P_{\text{capture}}$: 즉시 검거 확률 및 다음 턴 강제 검거(Forced Mate) 도달 여부.
  - $\mathbb{E}[\Delta H]$: 기대 정보 이득(EIG) — 이동만으로 후보 역 엔트로피를 몇 bits 깎았는가.
  - $\Delta\text{CutSet}$: 그래프 절단점(Articulation Point)·환승 허브 장악으로 괴도 X의 2홉 도달 반경을 얼마나 압박했는가.
- **괴도 X 수 $a_X$의 평가 함수 $Q_X(S, a_X)$**:
  - 반대로 **다음 턴 형사 관점의 $H(b_{t+1})$를 극대화(최대 혼란)**하면서, 형사 포위 반경(min-cut distance)과 잔여 특수 티켓 옵션을 보존하는 수를 최선수로 판정.

### 2.4 Chess.com 급 경기 복기 엔진 (`Post-Game Deduction Review`)
경기 종료 후(랭크·솔로·데일리 공통), 엔진이 전 턴을 분석해 다음 등급을 부여합니다:
- **`!!` 묘수 (Brilliant)**: 직관에 반하는 희생/우회 이동으로 2~3턴 내 **Forced Mate(확정 검거)**를 만들거나, 괴도 X가 블랙티켓 1장으로 엔트로피를 +2.5 bits 이상 폭증시킨 수.
- **`!` 최선의 수 (Best)**: 엔진 최상위 수와 가치 차이 $\Delta Q \le 0.05$.
- **`○` 좋은 수 (Good)**: $\Delta Q \in (0.05, 0.15]$.
- **`?!` 부정확 (Inaccuracy)**: 불필요한 지하철 티켓 낭비 또는 후보 집합 $B_t$ 밖의 빈 역 탐색.
- **`??` 치명적 실수 (Blunder)**: 확정 검거 기회를 놓치거나, 환승 허브를 비워 괴도 X에게 탈출 회랑을 열어준 수.
- **종합 지표**: `전술 정확도 (0~100%)`, `평균 정보 이득 (bits/turn)`, `핵심 분기점(Turning Point) 1장면 자동 하이라이트`, **`Near-Miss (1칸 스쳐 지나감)` 3초 슬로우모션 리플레이**, **`Retry My Blunder` (내 실수 턴 직접 재풀이 코칭)**.

---

## 3. 고도의 두뇌 게임 모드 5종 (Cognitive Mode Suite)

```mermaid
flowchart TB
    CORE["Classic1983RuleSet<br/>(불변 100% 원작 코어)"]
    CORE --> M1["1. Classic 1983 Pure<br/>원작 정통 · 힌트 OFF 마스터"]
    CORE --> M2["2. Daily Forced-Capture<br/>매일 00:00 3턴 필승 검거 퍼즐"]
    CORE --> M3["3. Bayesian Mind Lab<br/>블라인드 후보역 마킹 · F1/Brier 트레이너"]
    CORE --> M4["4. Duplicate Mirror Ranked<br/>운 0% 동일 시드 2레그 1v1 랭크전"]
    CORE --> M5["5. Grandmaster Variants<br/>블라인드 장부 · 199노드 마스터 · 친선 전술전"]
```

### 모드 1: Classic 1983 Pure (정통 두뇌전)
- **난이도/어시스트 3단계 분리**:
  - `Cadet (입문)`: 실시간 `BeliefSet` 후보역 레이더 ON.
  - `Inspector (정규)`: 레이더 OFF, **수동 메모 핀(유저가 직접 지도에 후보역 표시)** 지원.
  - `Grandmaster (순수)`: 레이더 OFF + 티켓 자동 계산기 OFF (1983 실물 보드와 동일한 완전 기억력·암산 대결).

### 모드 2: Daily Deduction Puzzle — "오늘의 3턴 필승 검거" (핵심 리텐션 엔진)
- **출제 원리 (`Adversarial Quantum Mr. X Oracle`)**:
  - 매일 00:00 KST, 전 세계 동일 시드의 중반 국면(예: 13턴 노출 직후 → 15턴 비공개 상태, 잔여 3턴) 배포.
  - 일반 AI가 아니라 **양자 괴도 X 오라클**이 상대합니다: 괴도 X는 특정 1개 역에 고정되어 있지 않고, **경찰이 검거하지 않은 $B_t$ 내 모든 유효 경로에 중첩(Superposition)**되어 있습니다.
  - 따라서 유저가 *"운 좋게 찍어서 잡는"* 것은 **절대 불가능**하며, 오직 $B_{t+3} = \emptyset$으로 압축시키는 **수학적 100% 확정 검거 수순(Forced Mate-in-3)**을 찾아야만 성공 인정!
- **자동 퍼즐 생성 파이프라인 (서버 주간 배치)**:
  - 게임 트리 탐색(Minimax over Belief Sets)으로 **해답 수순이 유일하거나 3개 이하**, **오답 유인(가짜 고확률 역)**이 존재하는 고품격 퍼즐만 자동 선별 → 난이도(★~★★★★★) 태깅 후 R2/D1 예약 발행.
- **소셜 공유 카드 (스포일러 방지)**: Wordle 스타일 16-Bit 픽셀 도장 문자열 복사 (`BOKKI #042 대구 ★★★☆☆ | 3/3턴 확정 검거 | 정확도 96% | 🟥🟥🟩`).

### 모드 3: Bayesian Mind Lab (추론 정밀도 트레이너)
- **플레이 방식**: 힌트 완전히 OFF 상태에서, 매 비공개 턴마다 형사를 이동시키기 전에 **유저가 직접 지도 위에서 "괴도 X가 있을 수 있는 모든 역"을 탭하여 마킹**합니다.
- **실시간 채점 수학**:
  - 유저 마킹 집합 $U_t$ vs 실제 Exact Belief 집합 $B_t$:
    $$\text{Precision} = \frac{|U_t \cap B_t|}{|U_t|}, \quad \text{Recall} = \frac{|U_t \cap B_t|}{|B_t|}, \quad F_1 = \frac{2 \cdot \text{Precision} \cdot \text{Recall}}{\text{Precision} + \text{Recall}}$$
  - 상위 모드(확률 배분 챌린지): 유저가 상위 3개 의심 역에 확률(%)을 배분 → HMM 사후확률 대비 **Brier Skill Score (BSS)** 채점.
- **학습 효과**: 플레이어가 빠뜨린 경로(False Negative — 주로 버스 환승이나 블랙티켓 수변 회랑!)와 착각한 불가능 역(False Positive — 티켓 부족/길막 무시)을 턴 직후 붉은색/파란색 픽셀 화살표로 즉시 교정.

### 모드 4: Duplicate Mirror Ranked (운 0% 공정 경쟁 랭크전)
일반 Scotland Yard 온라인전의 최대 약점은 *"시작 위치 카드 운빨"*과 *"팀원 중 1명이 트롤하면 패배"*입니다. 이를 두 가지 혁신으로 완전히 해결합니다.
1. **1v1 지휘관 듀얼 (Commander 1v1)**:
   - 한 플레이어가 **형사 팀 전원(3~5명)을 직접 지휘**하고, 상대가 **괴도 X 1명**을 조종. 팀원 트롤/탈주 문제 0%, 순수 1대1 체스형 지략 대결.
2. **Duplicate Mirror 2-Leg 매치 (상위 티어 / 토너먼트 기본, 랭크 선택 가능)**:
   - **Leg 1**: 시드 $\sigma$ (동일한 맵·동일한 시작 카드)로 A=형사, B=괴도 X 대결.
   - **Leg 2**: **정확히 동일한 시드 $\sigma$**에서 진영을 교대해 A=괴도 X, B=형사 대결.
   - **승패 판정**:
     1) 양쪽 모두 검거 성공 시 → **더 적은 턴에 검거한 쪽 승리** (동률 시 잔여 형사 티켓 가치 합계 우위).
     2) 한쪽만 검거 성공 시 → 검거 성공자 승리.
     3) 양쪽 모두 괴도 X 생존 시 → **생존 시점 Belief Entropy(형사를 더 크게 혼란시킨 쪽)** 및 잔여 특수 티켓(2x/Black) 우위로 판정.
   - **결과**: 초기 배치 운(RNG) 100% 소거 → 순수 실력만 반영되는 진정한 e-스포츠형 두뇌 랭크전 완성.

### 모드 5: 6축 두뇌 프로파일 (`BOKKI Cognitive Profile`) & 마스터 등급
모든 솔로/퍼즐/트레이너/랭크 데이터를 집계해 플레이어의 두뇌 특성을 **6각형 레이더 차트**와 **추리 지수(DRI: Deduction Rating Index, 600~2800)**로 시각화합니다.

| 축 (Axis) | 측정 대상 | 산출 수식 근거 |
|---|---|---|
| **1. 작업기억 (Working Memory)** | 힌트 OFF 비공개 턴 후보역 유지력 | 최근 20판 `Mind Lab` Recall 평균 & 노출 직전 턴 정확도 |
| **2. 공간 제약 (Graph Pruning)** | 환승 허브 봉쇄·절단점 장악력 | 턴당 평균 `CutSet` 축소율 & 2홉 포위 효율 |
| **3. 불확실성 대응 (Black-Ticket IQ)** | 블랙티켓·수변회랑 직후 오차 억제력 | 블랙티켓 발동 후 2턴 내 엔트로피 회복 속도 |
| **4. 정보 효율 (Entropy Efficiency)** | 매 이동의 기대 정보 이득(EIG) | 엔진 최적 수 대비 실제 EIG 달성 비율(%) |
| **5. 자원 경영 (Ticket Economy)** | 지하철/버스 티켓 후반 보존력 | 18~24턴 구간 이동 불능(Stuck) 0회 유지율 & 티켓 효율 |
| **6. 기만·템포 (Phantom Deception)** | 괴도 X 플레이 시 역심리·미끼 능력 | 괴도 X 플레이 시 형사 예측 분포와 실제 위치 간 KL-Divergence |

---

## 4. 그랜드마스터 AI 엔진 (`BOKKIAI`) — 치팅 0% 고지능 봇

오프라인 플레이와 온라인 이탈 백필 모두 **"절대 치팅하지 않는(형사 AI는 $S_{\text{pub}}$만 입력)"** 공정 AI로 설계합니다.

| AI 티어 | ELO 환산 | 형사 AI 알고리즘 | 괴도 X AI 알고리즘 |
|---|---:|---|---|
| **Lv.1 루키** | 900 | 최근접 노출 위치 탐욕 추적 (가끔 비효율 티켓) | 현재 경찰과 거리 최대화 (단순 1-ply) |
| **Lv.2 경위** | 1250 | `BeliefSet` 중심점(Centroid) 포위 | 2-ply 거리 + 차수 휴리스틱 |
| **Lv.3 경감** | 1550 | **HMM 사후확률 기반 기대 정보 이득(EIG) 최대화** | **엔트로피 극대화(형사 후보역 수 최대화)** + 블랙티켓 절약 |
| **Lv.4 총경** | 1850 | **Belief-Space 3-ply Minimax** + 팀원 간 협동 절단점 배분 | **역심리 미끼(Decoy)**: 일부러 지하철을 타는 척 버스 허브 우회 + 최적 2x 타이밍 |
| **Lv.5 그랜드마스터** | 2200+ | **IS-MCTS (Information-Set Monte Carlo Tree Search)** + 강제 검거(Forced Mate) 탐색기 + 티켓 고갈 시뮬레이션 | **Belief-Space Minimax + Nash 혼합 전략** (형사 AI의 HMM 모델을 역으로 시뮬레이션해 형사가 예측할 확률이 가장 낮은 탈출선 선택) |

- **성능 예산 (모바일 온디바이스)**: Swift 6 `TaskGroup` 병렬 탐색으로 Lv.5도 iPhone 기준 **800ms 이내** 연산 완료 (비트셋 `UInt256` 그래프 표현으로 199노드 `BeliefSet` 전이를 나노초 단위 처리).

---

## 5. 고난도 확장 변형 모드 & 아케이드/캠페인 확장 (Opt-In Expert & Retention Modes)

원작 1983 코어를 기반으로 **구독급 재미와 무한 리플레이성**을 끌어올리는 확장 모드(상세 벤치마킹 근거는 [04-BENCHMARK-AND-FUN-DESIGN.md](./04-BENCHMARK-AND-FUN-DESIGN.md) 참조):
1. **`Chase Rush` & `Chase Rush Battle` (3분 3아웃 타임어택 아케이드)**: 1턴 즉각 검거 → 2~3턴 확정 검거 → 블랙티켓·회랑 역추적으로 난이도가 급상승하는 초고속 퍼즐 러시 & 1v1 실시간 배틀.
2. **`Detective Sketchpad` (터치 디지털 추리 보드 — *Mind MGMT* 계승)**: 힌트 OFF 모드에서 지도에 직접 후보 핀(`?`)·소거(`✕`)·예상 경로 점선을 픽셀 초크로 마킹, 종료 후 실제 궤적과 오버레이 비교.
3. **잔향 추격전 (Echo Trail — *Fury of Dracula* 계승)**: 고정 노출 턴 대신 괴도 X가 **5턴 전에 지나간 역이 붉은 발자국으로 매 턴 하나씩 공개**되는 심리 역추적 변형전.
4. **특수 수사대 (Asymmetric Squad — *Scotland Yard: Master & Sherlock* 계승)**: 친선/시즌 이벤트 전용 — 형사별 1회 고유 능력(목격자 탐문 · 전파 근접 신호 · 1턴 역 봉쇄) 편성.
5. **12인 개성 보스 AI 도감 (`Rogues Gallery`) & 월간 사건 파일 (`Monthly Case Files`)**: 고유 전술 성향·대사를 가진 보스 12인 격파 도장 수집 + 매월 1일 배포되는 4챕터 특수 제약 시나리오.
6. **블라인드 장부 / 이중 유령 (199노드 전용) / 고속 블리츠 (15s+3s)**: 최상위 10% 마스터 전용 하드코어 변형 큐.
