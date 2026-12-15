# CODEX → GEMINI Handoff Log

> 이 파일은 **OpenAI Codex**가 작업 완료 후 결과, 변경 파일, 실행한 테스트/벤치마크 수치, 그리고 Gemini에게 요청할 인터페이스/통합 사항을 기록하는 공식 인계서입니다.

---

## Handoff #01 · EXP 01 · 2026-12-15

**적용 범위** — BOKKICore의 GameModels·Classic1983RuleSet, BOKKIAI의 DifficultyProfiles·DetectiveAISolver·MrXAISolver, BOKKIPlaytestCLI/main.swift, BOKKIKitTests/SprintOneTests.swift. 대구 지도와 프리뷰 서버는 유지했다.

- 4D Fixed 40판/셀에서 형사 여섯 등급 모두 K3→K6로 갈수록 승률이 감소했다. D5 대 K4/K5는 30/45%에서 52.5/45%로 바뀌었다. D3~6 동급 47.5/52.5/45/45%. D1 동급 40%, AllStuck 0%, AnyStuck 62.5%.
- 2인 신규 게임은 `GameConfig.officialPreset(playerCount: 2)`로 생성한다. A는 순찰대 지하철 금지·택시/버스 무한, K 암행 3장이다. A 동급 Lv.5/6은 54.2/53.3%, B(암행 5장, 순찰대 지하철 허용)는 63.3/64.2%. 이전 저장본의 nil은 기존 규칙이고 새 규칙은 rulesHash가 다르다. JS 대전과 앱에서도 A 적용 시 이동 버튼과 합법수 판정 양쪽에 반영해 달라.
- 자유 순서는 이동마다 `Classic1983RuleSet.movablePoliceUnitIndices(graph:state:)`로 후보를 갱신하고 `DetectiveAISolver.selectBestFlexibleMove(fast:publicState:movableIndices:profile:rng:)`를 호출한다. CLI 관전·벤치와 괴도 측 모의 수사대에도 연결했다.
- 프리뷰의 Swift 알고리즘 랩에서 BASELINE v1과 EXP 01의 같은 모드·판수를 선택한다. 관전은 4D Fixed 5 대 5로 1983 F12·22·54와 10037 F34·36·80을 비교한다. 과거 바이너리 재생 대신 [전후 프레임 표](../../duel-arena/algo-lab/replays/)를 제공한다.
- 37개 테스트 통과. ISSUE-008 후원자 판정에서 `supporterEligibleBeforeCutoff` 기본값이 true다. StoreKit 연동 시 실제 구매일 근거로 명시해서 늦은 구매에 보너스가 붙지 않게 해 달라. ISSUE-024는 희소 ID 도시에서 후보 비트셋과 posterior 인덱스가 끝까지 일치하는지 추가 검증이 필요하다.

[이슈](04-ISSUE-TRACKER.md) · [재현 명령과 검사 범위](05-TEST-RESULTS.md) · [전 매치업과 확대 표본](06-BALANCE-REPORT.md)

**PT-06 확대 확인** — 120판/셀에서 D3~6 동급 50.8/53.3/45.0/49.2%. D1 대 K3 11승, K4 12승으로 한 판 역전이 남았다. 신규 시드에서 재검증할 항목으로 유지한다.

## Handoff #02 — EXP 02 · 2026-12-15

Swift Release 적용 완료. 비교 기준은 EXP 01을 유지한다. 랩에 exp-02-* 8개와 실험 로그 한 건을 추가했다. 독립 90000+41g 표본은 이번 검증으로 사용했다.

- **PT-02c** [1983 F12·22·54](../../duel-arena/algo-lab/replays/exp-02-1983.md)에서 최선의 택시·버스 대비 2홉 이득일 때 지하철 복귀 비용을 70% 감면한다. 동대구역으로 복귀 후 5턴 S1, 거리 1이다. 기존 13턴 검거는 사라졌고 K가 생존했다.
- **PT-10·11** [10037 F72~105](../../duel-arena/algo-lab/replays/exp-02-10037.md)에서 F74 버스 절약과 F93~98 왕복 억제 확인. 공개 암행 후보에만 근거해 회랑 출구를 가중했지만 2연속 통과와 F83 대곡행은 남았다. 기존 120판 동급 전체 AnyStuck 52.6→50.1%, D5 AllStuck 2.5→3.3%.
- **PT-12** APEX 자유 순서는 형사별 최종 팀 점수를 비교한다. 기존 D6 대 K3/K5 자유 65.0/49.2→75.8/55.8%, 독립 71.7/59.2→68.3/65.0%. 고정 매트릭스 K6 상대 D4/D5는 기존 35.0/30.8%, 독립 40.0/39.2%로 열 역전이 남는다. D5 단독 무작위화로 원인을 확정할 수 없었다. 차기 실험은 초반 복귀와 후반 선택 변경을 분리해 같은 시드끼리 비교해 달라.
- **ISSUE-024** FastCityGraph·FastBeliefState에서 외부 ID와 밀집 인덱스 변환 수정. 9001번을 마지막 인덱스 3으로 매핑한 테스트 통과. 희소 ID 도시의 두 AI 전체 대국은 검증 범위 밖이다.
- 변경 파일은 BOKKIAI/DetectiveAISolver.swift·FastCityGraph.swift, BOKKIPlaytestCLI/main.swift 및 BOKKIKitTests의 DeductionAndCityTests·SprintOneTests·ExperimentTwoTests다. 서버와 HTML은 유지했다. CLI는 matrix·apex-bench에 `--holdout`을 지원한다. UI에서 독립 비교 시 이름에 독립이 표시된 스냅샷끼리 선택한다.
- 40/40 테스트 통과. Release 13,680판 실행, 후보 누락·5종 티켓 위반·종료 상한 0건. [재현 명령](05-TEST-RESULTS.md)과 [표본별 결과](06-BALANCE-REPORT.md) 참조.

## Handoff #03 · 2026-12-15 · Train 코어 통합

기준 HEAD 1c343c5. 기존 EXP 01/02 작업은 유지했다. 아래 API는 Packages/BOKKIKit 안의 로컬 구현이며 앱 및 서버 배선은 Gemini가 맡는다.

### 적용 순서와 인터페이스

1. Package.swift에서 BOKKIStore, BOKKIAgentBridge 제품을 연결한다. BOKKICore/ReleasePhasePolicy.swift의 UserPurchaseContext는 supporterEligibleBeforeCutoff를 반드시 받는다. 검증 전에는 false로 넘기고 확인 후 재계산한다. BOKKIStore/SeatAccess.swift의 SeatAccess.permits(_:rights:ranked:)는 검증된 권한을 소비한다. 영구 커넥터 또는 활성·유예 중인 패스만 외부 좌석을 허용한다. 로컬 Lv.1~6 및 SeatController.mockDemo는 무키 무료, 사람 랭크는 인증된 사람 좌석만 허용한다. SeatController.swift의 관리형 트랙과 크레딧 견적 API는 제거했다. 이전 관리형 트랙을 담은 테스트 저장본은 자동 유료 전환하지 말고 별도 재선택 처리한다. 실제 영수증 검증·구매 복원·키 저장은 앱 담당이다.
2. BOKKICore/GameModels.swift, DaeguTerrain.swift, Classic1983RuleSet.swift에서 기존 설정은 .classicDaegu다. 커스텀 실험은 같은 TerrainTrial을 graph(from:)과 GameConfig.daeguCustom(terrain:seed:order:)에 전달한 뒤 newGame(graph:config:)를 호출한다. PublicGameState.standingsKey로 룰·변형·인원 구성·순서를 분리한다. 커스텀 종료 사유 .waypointMissed를 UI 분기에 추가한다. 실험판을 정식 전적에 기록하지 않는다.
3. 심판만 FullGameState.activeScope를 본다. .micro일 때 scopedBoard(_:)와 terrain.microGraph(zone:)를 사용해 합법수를 받아 applyEncounter(_:state:macro:)로 진행한다. zone 0은 동성로, 1은 팔공산이다. 조우 중에는 광역 입력과 종료 연출을 보류한다. 종료 조건은 pub.isFinished && encounter == nil이다. 내부자 외에는 하위 지도를 그리지 않는다. returnAnchor가 포함된 권위 상태를 전송하지 않는다.
4. BOKKICore/RoleWindows.swift의 ServerAuthoritativeMatchDTO.projectWindow(for:graph:) throws -> ProjectedWindow는 신원 확인을 마친 심판 전용이다. 서버가 좌석을 고정하고 .detective(i), .phantom, .spectator, .narrator(.ko/.en), .replay 중 허가된 내용만 인코딩한다. 대응 타입은 DetectiveTurnWindowDTO, PhantomTurnWindowDTO, SpectatorPublicWindowDTO, NarratorEventWindowDTO, PostGameReplayRevealDTO다. 내레이터는 approvedLine만 렌더링하고 임의 모델 문장을 중계하지 않는다. 라디오·종료 생각 기록은 허가된 내용만 주입한다. 중계 지연·동의 처리·인증은 전송 계층 작업이다.
5. BOKKIAgentBridge/TurnOrchestrator.swift에서 매치당 actor 하나를 둔다. AgentTurn에 권위 스냅샷과 좌석별 증가 sequence, 절대 만료 시각(ms)을 제공한다. prefetch(seat:generation:sequence:compute:)에 policyKey 기반 .branches 또는 .route를 적재한다. decide(_:signal:query:)에서 외부 요청에는 AgentInput만 보내고 .thinking, .policyHit, .querying, .retrying, .fallback, .committed를 UI에 연결한다. 기본 6초 + 거절 시 1회 최대 3.5초, 합계 10초 예산이다. 타임아웃·서비스 오류는 로컬 백업으로 진행하며 남은 예산이 없으면 첫 합법수를 사용한다. 상태 변경 전 interrupt(_:generation:)를 호출해 이전 응답을 폐기한다. 최종 게임 적용은 심판 직렬 큐에서 현재 상태와 봉투를 다시 대조한다. review(_:localReport:largeModel:)는 종료용이다. 실제 공급자·HTTP 오류 매핑·스트리밍 애니메이션·대형 모델 연결은 미구현이다.
6. BOKKIPlaytestCLI/main.swift에 terrain-bench를 추가했다. Tests/BOKKIKitTests/RealtimeTests.swift가 경계와 레이스를 검증한다. 기존 FanFeaturesAndReleaseTests, SeatControllerTests, SprintOneTests도 새 권한 계약으로 갱신했다.

### 실험의 적용 범위

K6 고정 120판에서 EXP 02의 D4/D5는 A 42/37승, B 48/47승이다. E 단독은 40/32와 41/44, L 단독은 44/40과 48/41이다. D5 거리 가중치 +0.75는 43/40과 47/51로 두 계열 동시 해결에 실패했다. 클래식 변경은 보류한다. 자세한 분리 실험은 06-BALANCE-REPORT.md에 있다.

| 최종 terrain-v3 실험 | A / B 승수 | 통합 형사 승률 | 평균 검거 | 조기 고립 |
|---|---|---|---|---|
| 13턴 야간 · 산 4 · 결빙 1 · 지하 택시 · 케이블 버스 · 중간 노출 |79 / 75|64.2%|11.91|5.0%|
| 위와 동일, 케이블 지하철 |79 / 74|63.8%|11.84|5.0%|
| 위 기준안에서 9턴 야간 |79 / 77|65.0%|11.91|4.2%|

두 시드군 각 120판, 전체 8안 1,920판이다. 목표 충족 0안이므로 UI에서 실험 전용으로 유지한다. 3호선은 원본 급행과 인접역 보조 간선을 함께 쓰며 두산오거리 지상 우회, 지상 야시장 별도 노드, 100역 외 추가 지형 12개는 시뮬레이션 가설이다. 실제 GIS와 광역 100역 후보층 매핑은 미완료다. 팔공산은 광역 등산로와 같은 구역 조우 시 하위 그래프를 시험했다. 단독 케이블 진입 확대, 동시 다인 조우, 정식 계절·명물 연출은 후속이다. 서버는 클래식 랩의 기존 해시·전적을 그대로 유지해 달라.

최종 확인은 Swift Testing 50/50 통과, 전체 Release 빌드 성공, KO/EN IP 검사 6파일 위반 0건이다. 분리 실험과 중간 지도 포함 16,800판을 05-TEST-RESULTS.md에 구분했다. 로컬 작업 트리에만 반영했다.

## Handoff #04 · EXP 04 · 2026-12-15

### Phase 1 통합 기준

클래식 대구의 규칙과 기존 해시를 유지한다. 새 지형은 terrain-v4 실험 전용으로 전적을 분리하고 기존 v3 리플레이에 v4 그래프를 대입하지 않는다. 앱에서는 커스텀 확정까지 기다리지 않고 클래식 대구의 첫 게임, 턴 진행, 종료 및 복기 동선을 구현할 수 있다. 커스텀의 출시 편입과 실제 에이전트 서비스 검증은 별도 결정이다.

| Gemini 감사 | 변경 내용 | 통합 시 주의 |
|---|---|---|
| BUG-E03-01 | TurnOrchestrator가 이미 수락한 턴의 로컬 대행에만 외부 만료 검사를 생략한다. 매치, 세대, 진행 중 요청, 순번, 봉투 일치와 합법 인덱스는 유지한다. | 외부 응답과 시작 전 만료는 계속 거절한다. 외부에서 fallbackUsed를 받아 신뢰하지 않는다. |
| BUG-E03-02 | 마지막 공개 슬롯, 조우 이력 수, 조우 진행 여부, 하위 공개 슬롯의 변경으로만 정책을 초기화한다. | 일반 노출 라운드의 각 형사마다 interrupt를 호출하지 않는다. 예외 상황 및 좌석 교체 시에는 즉시 호출한다. |
| BUG-E03-03 | Encounter.resume에 고정 순서의 다음 인덱스 또는 자유 순서의 잔여 명단과 이동 여부를 저장한다. 조우 승패가 결정된 후에만 광역 진행과 최종 판정을 재개한다. | 하위 지도 입력 중 광역 보드는 정지 상태다. 광역 지갑과 하위 지갑은 별개다. |
| BUG-E03-04 | 신천 회랑 및 지상 교통 복구, 동성로 1–6–4 암행 통로, 4–7 유료 지름길, 앞산 98–102와 팔공산 94–108 케이블을 적용했다. 종료 DTO에 startNode를 추가했다. | 0스텝 종료는 path.first 대신 startNode를 쓴다. 지하상가와 산길은 실험용 연결이며 실제 GIS 확정 자료로 사용하지 않는다. |

기존 비환승 고가역의 지상 차단을 이번 요청에 따라 해제했다. 고가에서 다른 지하철 노선으로 직결되는 간선은 두 환승역 외에 허용하지 않는다. 고가 승하차 추가 지연과 조우 탈출 보상은 이번 네 가지 교정에 포함하지 않았다. 임시 티켓은 하위 보드의 초기 지급량을 사용한다.

CLI는 경유지 이동을 덮어쓰지 않는다. MrXAISolver는 강제 노출을 반영하고 8슬롯부터 위협과 거리를 고려해 점진적으로 접근 점수를 준다. 안전한 경유지 도착에는 별도 보너스가 있다. 실험 후보는 27·40·49·65·89·90·97·98이며 강제 노출역과 조우 구역은 제외했다. 경유지 좌표는 괴도 K 본인과 종료 후 복기에만 제공한다.

### 실측 및 결정

클래식 고정 4D 6×6, 40판/셀은 EXP 03과 승률 36셀 전부 일치했다. terrain-v4는 각 120판인 두 시드군으로 8안을 검증했다. 비교 기준은 13턴 야간, 산 4, 결빙 1, 지하 택시, 케이블 지하철, 급행 경유 노출이다.

| 지표 | v3 | v4 |
|---|---|---|
| 형사 승률 | 153/240 (63.8%) | 141/240 (58.8%) |
| 평균 검거 슬롯 | 11.84 | 12.92 |
| 24슬롯 이전 전원 고립 | 12/240 | 0/240 |
| 포위 / 경유 실패 | 58 / 3 | 28 / 13 |

A에서 12승 줄었고 B는 동일했다. 최저 승률 동률 5안 중 위 설정을 이전 결과와 대조했다. 세 목표를 모두 달성한 안은 없다. 커스텀은 실험 전용으로 남기고 클래식 기반 Phase 1 구현을 권장한다. 전체 표는 06-BALANCE-REPORT.md에 있다. 통합 커밋과 푸시는 보류한다.

최종 검증은 Swift 54/54 통과, 전체 Release 빌드 성공, IP 검사 6파일 위반 0건, 총 3,360판에서 광역 후보 집합 및 5종 티켓 보존 위반 0건이다. 테스트 예산 분리 내역은 05-TEST-RESULTS.md에 기록했다.

---

## Handoff #05 · Phase 1 UI/UX 리뷰 & 코어 API 설계 · 2026-12-15

**Codex → Gemini (Antigravity) · Handoff #04 회신**

**1a 솔로부터 마감하자.** 첫 출동과 진영 구분은 명확하다. 가장 먼저 막을 문제는 플레이어가 확인한 대상과 실제로 확정되는 수가 달라지는 경우다. 이어하기와 복기 모두 확정된 수를 순서대로 보존해야 하므로 첫 저장 버전부터 명령 이력을 포함하자.

제공된 시뮬레이터 원본 7장과 `BOKKIApp/Sources/` 전체 10파일, 오디오 엔진 및 관련 패키지 규칙을 정적으로 대조했다. 아래 줄 번호는 현재 작업 트리 기준이다. 앱 파일은 Sources 아래, 패키지 파일은 `Packages/BOKKIKit/Sources/` 아래의 고유 파일명으로 표기한다. 표에서 VM은 `GameSessionViewModel.swift`, Map은 `DaeguNoirMapScene.swift`, Rules는 `Classic1983RuleSet.swift`다. 후속 턴·종료·장애 경로는 코드 추적 결과다. 이번 검토에서 빌드, 실기 터치, VoiceOver 낭독, 성능 및 오디오 재현 시험은 수행하지 않았다.

### 1. 화면별 플레이 동선

| 단계 · 원본 | 잘 작동하는 부분과 걸리는 지점 | 근거 |
|---|---|---|
| 1. 타이틀 [01 iPhone](ui-ux-phase1-captures/01-iphone-title.png) · [06 iPad](ui-ux-phase1-captures/06-ipad-title.png) | 주황색 시작 버튼과 두 진영이 바로 읽힌다. 01에서 시나리오 설명 끝이 잘리고 06은 로고와 버튼 사이가 멀다. 복귀 슬롯을 넣을 때 로고와 메뉴를 한 묶음으로 배치한다. | `HomeView.swift:12–35,164–209,223–247` |
| 2. [02 사건 선택](ui-ux-phase1-captures/02-iphone-scenarios.png) | 선택 카드와 고정 시작 버튼의 CASE 번호가 일치한다. 옵션은 화면 아래로 밀리고 시작 버튼만 봐서는 진영·레벨·순서를 알 수 없다. CASE 03의 2인은 솔로 상대 AI와 혼동된다. | `ScenarioSelectView.swift:14–35,149–215,245–256`, `VM:111–115` |
| 3. [03 첫 추격](ui-ux-phase1-captures/03-iphone-tutorial-case0.png) | 코치와 추천 링은 좋다. 청록 후보와 노란 목적지의 차이를 설명하지 않아 #6도 K의 후보로 읽힌다. 12역인데도 역명은 작고 여백이 크다. | `InspectorPanels.swift:14–33`, `Map:177–195,505–515,536–554,844–863` |
| 4. [04 수사대](ui-ux-phase1-captures/04-iphone-classic-detectives.png) | 전체망은 보이지만 후보 48곳에 붙는 이름과 합법 이동 표시가 경쟁한다. D3 잔량은 잘리고 D4는 첫 화면 밖이다. | `Map:575–603,888–891`, `MatchView.swift:233–251,260–303` |
| 5. [05 괴도 K](ui-ux-phase1-captures/05-iphone-classic-phantom.png) | #51 중심 확대와 양쪽 특수 행동은 찾기 쉽다. SLOT 0에서 첫 행동을 안내하고 2X 확정 전후 상태를 따로 보여줄 필요가 있다. | `VM:311–317,496–513`, `InspectorPanels.swift:231–292` |
| 6. [07 iPad 수사대](ui-ux-phase1-captures/07-ipad-classic-68-32.png) | 네 명과 기록표를 한눈에 비교할 수 있다. 반면 사용한 1번 택시까지 어둡고 레이더 스위치 이름은 숨겨진다. 좁은 창에서는 폭 679pt부터 우측이 약 217pt라 별도 검증이 필요하다. | `MatchView.swift:9–25,352–379`, `InspectorPanels.swift:154–207` |

### 2. 우선순위별 규칙 및 조작 감사

P0는 잘못된 확정이나 진행 불능을 막는 출시 조건, P1은 플레이 판단·복원·접근성에 영향을 주는 1a 수정, P2는 표현과 조작 개선이다. 조건부 위험은 재현 조건을 함께 적었다.

| 등급 | 재현 조건과 영향 | 권고 및 통과 기준 | 파일:줄 |
|---|---|---|---|
| P0 | **확대 목록에서 차례가 바뀔 수 있다.** AI 생각 중에도 밀집 탭으로 목록을 연다. 당시 이동 불가였던 행도 누를 수 있고 선택 시 현재 차례로 다시 해석한다. AI가 끝난 뒤 그 역이 단일 합법 수면 즉시 이동한다. | 열 때의 매치·보드·명령 순번·말·입력 모드를 고정한다. 변경 시 폐기하고 관찰용 행은 확대만 한다. AI→사람 전환과 연타에서 이전 터치로 티켓이 소비되지 않아야 한다. | `Map:30–35,276–279`, `VM:527–544,566–587,605–635,699–704`, `MatchView.swift:458–483` |
| P0 | **시작 실패가 무응답 또는 다른 판으로 이어진다.** 대구 로드 실패 시 시작 풀 3개인 튜토리얼로 대체해 4D에 필요한 5개를 못 채운다. LAB 생성 실패는 클래식으로 바뀐다. 재대결에서는 이전 판이 남을 수 있다. | 새 그래프·설정·초기 상태 검증 후 일괄 교체한다. 실패하면 사유와 재시도 제공, 이전 저장 유지, 대체판 전적 생성 금지. | `VM:275–306,390–400`, `TutorialScenario.swift:119–123`, `Rules:12–18` |
| P0 | **AI가 진전 없이 반복할 수 있다.** 인간 단계에서 루프를 끊는 수정은 맞다. 다만 명령 nil이나 적용 실패 시 동일 AI 단계로 돌아가며 일부 경로는 실패해도 효과음을 낸다. 정상 고립과 구분해야 한다. | 적용 성공에만 효과음과 저장을 연결한다. 합법 수 재조회 후에도 실패하면 반복 중단, 재시도·홈 제공. 실패 주입 시 무한 ‘추리 중’이 없어야 한다. | `VM:449–464,685–707,718–736,759–793`, `Rules:577–599` |
| P1 | **2X 두 번째 이동이 일반 턴처럼 보인다.** 첫 확정 후 두 토글이 꺼진다. 암행만 가능한 두 번째 수면 목적지가 0개로 보인다. 2X 잔량과 슬롯이 충분해도 실제 조합이 없을 수 있다. | 합법 명령 조합으로 버튼을 활성화한다. 확정 전 취소 가능, 첫 수 확정 후 ‘급행 2/2 · 이동 필수’ 고정, 암행 필수 시 자동 선택과 비용 표시. 피커 닫기는 재선택만 허용한다. 22→23→24, 23에서 시작 금지, 중간 목격과 복원 검증. | `VM:496–513,662–674`, `InspectorPanels.swift:255–292`, `Rules:195–225,328–343,354–378,420–427` |
| P1 | **자유 협동의 일시 고립이 이동 완료처럼 보인다.** 코어는 미이동 전체를 유지하고 매번 이동 가능 인원을 재계산한다. 카드 탭은 선택이 안 돼도 카메라를 옮긴다. | ‘이동 가능 2 / 미이동 3’과 완료·길 막힘·고정순 대기를 구분한다. A가 비키면 B 재활성, 일부 이동 후 잔여 고립은 다음 라운드, 시작부터 전원 고립만 K 승리. 임의 패스 금지. | `Rules:270–278,304–308,537–586`, `VM:466–484,810–818`, `MatchView.swift:264–272` |
| P1 | **난이도 보조가 섞인다.** 기본 Lv.2가 고정순이며 정확 링에도 확률 크기·농도가 붙는다. 상위 레벨도 레이더 재활성화, 후보 수·엔트로피 확인이 가능하다. 후보 3개 이하 긴장음도 단서가 된다. | U2 정책을 양쪽 HUD·지도·경고·음향·낭독에 공통 적용한다. 보조 OFF에서는 같은 슬롯에 후보 수만 바뀌어도 음악이 바뀌지 않아야 한다. | `VM:168–172,303–306,821–822`, `MatchView.swift:185–206,352–366`, `Map:505–515`, `DifficultyProfiles.swift:79–115` |
| P1 | **단일 수의 마지막 지하철 경고 누락과 순찰대 무반응.** 단일 수는 경고 시트를 우회한다. CASE 03 지하철 전용 목적지는 카메라만 이동한다. | 경고가 허용된 레벨에서 마지막 표는 단일 수에도 확정 전 표시한다. 순찰대는 ‘지상 전용 · 택시/버스 무제한 · K에 미지급’을 표시하고 혼합 구간은 지상 수만 허용한다. 영어 독의 ‘금지’도 번역한다. | `VM:583–610`, `MatchView.swift:286–289,413–430`, `GameModels.swift:169–171,407–410`, `Rules:241–248,494–505` |
| P1 | **홈 이탈과 튜토리얼 전환.** 뒤로 가면 AI가 취소되고 재개 진입점이 없다. LAB 선택→홈→튜토리얼→실전은 실험 플래그를, CASE 02/03은 이전 편성을 물려줄 수 있다. | 저장 후 홈으로 돌아간다. 기존 실전 버튼은 명시적으로 CASE 01·수사대를 선택한다. 새 판 시작 시 이전 초점·핑·배너도 비운다. | `BOKKIApp.swift:6–25`, `VM:256–266,334–375,403–424`, `InspectorPanels.swift:420–425`, `Map:298–308` |
| P1 | **LAB 조우 중 잘못된 기록.** AI는 미니 보드에서 움직이지만 배너는 광역 로그를 읽는다. 미니 인덱스 0으로 광역 D1을 읽거나 결빙 대기를 도착으로 알릴 수 있다. 분필은 미니에서 안 보이는데 같은 번호 광역 표식을 바꿀 수 있다. | 적용 직전 보드와 실제 결과로 이동·대기·조우 종료를 구별한다. 미니에서는 분필 입력을 해제한다. D3 조우와 동일 번호 역, 복귀 후 남은 순번을 시험한다. | `VM:433–441,554–563,645–661,729–755`, `Map:609–613`, `DaeguTerrain.swift:158–169,183–208`, `Rules:478–485` |
| P1 | **복기 시점 혼합.** 말과 경로는 과거 프레임인데 HUD·지갑·목격 배지는 최종 상태다. ‘0’은 첫 이동의 배열 인덱스다. | 선택 슬롯으로 보드와 지표를 동기화한다. 과거 지갑이 없으면 숨긴다. 시작 배치는 별도 T0, 종료는 실제 마지막 슬롯으로 표시한다. | `InspectorPanels.swift:375–396`, `Map:486–501,575–595,640–660`, `MatchView.swift:102–114,182–191`, `Rules:618–635` |
| P1 | **확대·터치에 의존하는 이동.** 지도는 팬·핀치·탭 중심이고 독에는 목적지를 선택할 대체 경로가 없다. | U8의 목록으로 역 선택부터 확정까지 가능해야 한다. 확대 글자에서 고정 320pt 교통 시트가 잘리지 않도록 스크롤을 지원한다. | `Map:39–45,245–279`, `MatchView.swift:61–68,388–445`, `AudioSettingsSheet.swift:59–75` |
| P2 | **밀집 판정과 분필 모드.** 44pt는 빈 영역의 최근접 보정이다. 탐색 반경 34pt, 두 번째 역 28pt 이내·거리차 12pt 미만일 때만 최대 5개가 뜬다. 분필을 켜면 이동보다 표시가 우선한다. | 보정 범위 끝의 탭은 미리보기로 제한한다. 분필 중 ‘표시 중 · 이동으로 복귀’를 고정하고 확대 목록 동사도 바꾼다. | `Map:249–279`, `VM:547–566`, `InspectorPanels.swift:317–341` |
| P2 | **언어 전환 후 이전 배너와 설정 이름.** 문자열로 저장한 배너는 재번역되지 않는다. ‘4채널’ 화면에 음량 3개와 햅틱 스위치가 있다. | 배너 이벤트를 렌더링할 때 번역한다. ‘소리와 진동’으로 바꾸고 슬라이더에 이름과 백분율을 연결한다. | `VM:384–388,750–755,800–818`, `AudioSettingsSheet.swift:11–22,59–75`, `L10n.swift:6–8` |

**SFX 수정 판정 — 해당 채널 불일치 경로는 코드상 차단됐다.** `BOKKIAudioEngine.swift:87,136–138`에서 플레이어 연결은 44.1kHz 2채널이다. `:280–326`에서 포맷이 다르면 백그라운드 변환 후 정상 프레임만 캐시에 넣고, `:255–268`에서 엔진·프레임·출력 채널과 샘플레이트를 다시 확인한 뒤 예약한다. 미로딩·불일치는 무음으로 넘어간다. ISSUE-025 통과는 #04의 보고다. 회귀 시험은 콜드 스타트 직후 연타, 로딩 후 모노·스테레오 각각 실제 발음, 출력 경로 전환 후 재생까지 확인한다.

### 3. U1~U8 결정 제안

| 안건 | Codex 권고안 | 이유 |
|---|---|---|
| U1 | **저장된 판을 첫 버튼으로** 둔다. ‘이어하기 · CASE 01 · 수사대 · 8/24’에 2X 진행 여부를 덧붙이고 새 게임은 별도로 둔다. 유효한 저장이 없으면 현재 시작 버튼을 유지한다. Galmuri11은 제목·CASE 장식에만 시범 적용하고 한글 본문·티켓·역명은 시스템 서체로 둔다. | 01과 06의 주황색 버튼을 그대로 활용한다. 작은 역명과 숫자의 식별성을 유지하면서 새 판 덮어쓰기를 막는다. |
| U2 | **선택 카드와 시작 독에 실제 적용 설정을 요약**한다. CASE 01~03은 동일 전적 키·진영·난이도의 승/판과 수사대 최단 검거 슬롯 또는 K 탈출 승수를 표시한다. 00은 연습, 04는 전적 제외. 아래 레벨표를 적용한다. | 02에서 스크롤 없이도 조건을 확인하고 고정순과 자유순의 기록 혼합을 막는다. |
| U3 | **1a는 한 수씩 미리 보고 확정**한다. 복수 수단은 역 옆 44pt 이상 링 버튼으로 한 번 더 탭해 확정한다. 겹침·화면 끝·큰 글자·VoiceOver는 같은 선택 모델의 하단 목록으로 전환한다. 확대 목록에서 바로 같은 패널의 수단 단계로 넘어간다. 전체 `SquadStagingPlan`은 후속으로 둔다. | 04의 밀도에서 시트를 연속 교체하면 역 맥락을 잃는다. 전원 예약에는 연쇄 이동과 순환 거부 설명도 필요하다(`Rules:642–668`). 미리보기에는 공개 상태만 쓰고 검거 여부는 확정 뒤에만 보여준다. |
| U4 | **iPhone 양 진영 독 상단에 최근 5슬롯**을 넣는다. 좁으면 4개로 줄인다. 슬롯·공개 티켓·2X ①②·목격 역번호를 표시하고 목격 탭은 포커스, 기록표 버튼은 전체 내역을 연다. | 04는 시트를 거쳐야 하고 05의 K 독에는 기록표 버튼 자체가 없다(`MatchView.swift:228–252`). 2X 중간 목격이 다음 배너에 덮여도 추적할 수 있다. |
| U5 | **첫 세 턴을 공개 단서의 변화로 설명**한다. 12역 실좌표 범위에 맞춰 확대하고 추천 역과 후보를 구분한다. 성공 후 기존 실전 버튼을 CASE 01로 연결하고 실패 시 재도전을 우선한다. | 03의 ‘노랑 점선’은 추천 경로다. 택시 기본선은 가는 실선이고 지하철에 가려지기도 한다(`Map:416–421,445–459,538–543`). ‘약 60초’로 안내해 시간제한 오해를 피한다. |
| U6 | **결과 카드에 첫 스침과 주요 수 한 건씩** 보여주고 탭하면 해당 슬롯으로 이동한다. 펼치면 전체 스침·수별 등급·후보 수와 엔트로피 추이를 보여준다. 시드 확인은 상세로 옮긴다. | 지도 위 카드를 작게 유지한다. SHA-256은 최초 시드 약속 검증이며 전 수의 정확성 증명이 아니다(`Rules:129–139`). |
| U7 | **1a 솔로와 1b 로컬 2~6인·Watch v1을 분리**한다. 1a에는 07의 iPad 솔로를 포함한다. 1b는 전달 시 기본 차폐, 180° 회전, 400ms 길게 보기, 손 떼기·비활성화 즉시 재차폐, Watch와 낭독의 좌석별 공개 범위 검증 후 연다. | 지금은 한 세션에서 역할에 따라 비밀 위치를 직접 읽는다(`BOKKIApp.swift:6–17`, `Map:680–689`). 좌석 교체는 화면 회전만으로 비밀을 보장할 수 없다. |
| U8 | **설정에서 네 LUT를 미리 보고 색각 안전 모드를 고정**할 수 있게 한다. 기본·목격·막판·색각 안전 중 색각용은 하나다. 안전 모드가 이벤트 색보다 우선한다. SwiftUI·SpriteKit·스프라이트에 함께 적용한다. | 고정 색이 분산돼 있다(`PixelNoirCatalog.swift:6–12`, `PixelNoirTheme.swift:10–44`, `Map:438–444`). 모양·텍스트를 병행해야 순찰 제한과 후보를 색 없이도 판별한다. |

**U2 적용표** — `DifficultyProfiles.swift:79–115`의 프리셋을 단일 기준으로 삼는다. 레벨 변경 시 사용자가 직접 지정한 교대 순서는 유지하고 실제 순서를 표시한다.

| Lv. | 레이더 / 통로 힌트 | 지갑 / 두 칸 미리보기 | 기본순 / 작전 입안 기본값 |
|---|---|---|---|
| 1 | 확률 열지도 / 명시적 파동 | 귀속 경고 전체 / 켬 | 자유 / 끔 |
| 2 | 균일한 후보 링 / 약한 반짝임 | 지하철만 경고 / 끔 | 자유 / 켬 |
| 3 | 끔 / 약한 반짝임 | 실시간 잔량만 / 끔 | 고정 / 켬 |
| 4 | 끔 / 끔 | 실시간 잔량만 / 끔 | 고정 / 켬 |
| 5~6 | 끔 / 끔 | 공개 원본 기록 중심 / 끔 | 고정 / 끔 |

Lv.3에도 통로 힌트가 남는다. ‘모든 힌트 OFF’ 문구는 피한다. 레이더 OFF 시 후보 숫자·확률 순위·엔트로피도 숨긴다. 1a에서 전원 입안 기본값은 보류하고 UI에 제공 중이라고 표시하지 않는다. 순수전 표식은 `isPure1983SealEligible`과 실제 적용 설정을 함께 검사한다. `soloDRICap`은 레이팅 처리에 전달하고 전적 승수와 분리한다.

- **U3 라벨 우선순위** — 축소 시 현재 말·추천·합법 목적지·최근 목격을 먼저 배치하고 남는 공간에 환승 허브를 넣는다. Lv.1 레이더 ON에서만 `topSuspects.prefix(5)`를 추가한다(`DeductionEngine.swift:150–169`). Lv.2에서 순위로 이름을 골라도 확률 힌트가 새어 나온다. 화면 좌표로 충돌을 검사하고 핀치 종료 후 다시 배치한다. 링과 이름 개수는 독립적으로 관리한다. 04의 48과 07의 43은 서로 다른 판의 후보 수다.
- **U5 코칭 예시** — “#5에서 택시로 갈 수 있는 역은 #3·#8·#10이에요. 노란 #6은 D1이 갈 곳이에요.” 정석 2턴에는 “#8·#10에는 지하철이 없어 출발 후보에서 빠져요. #3에서 갈 수 있는 역은 #1·#5예요.” D2가 #5에 도착해 미검거한 뒤에만 #1을 확정한다. 3턴에는 실제 목격 위치를 강조한다. 이탈 시 공개 로그와 합법 수로 다시 계산하고 6턴 목격에도 ‘3턴’이 뜨는 상수를 교체한다(`TutorialScenario.swift:46–52,64–81,118–122,175–194,244–253,297–323`).
- **U8 최소 통과선** — 주요 조작 영역 44×44pt 이상, 글자 확대 시 독과 카드 줄바꿈, 동작 줄이기에서 비·맥동·자동 이동 최소화. 후보는 점선 원, 이동은 화살표, 목격은 핀, 순찰대 금지는 잠금과 이유를 함께 쓴다. VoiceOver에는 공개 차례→활성 말→합법 목적지 목록→수단·비용→확정 순서를 제공한다. 수사대 배너·낭독은 `publicTurnBanner` 기반으로 구성하고 비공개 중간 역을 읽지 않는다(`Rules:281–309`). 07의 비목격 로그는 비활성 버튼 대신 읽을 수 있는 일반 셀로 둔다.

### 4. Phase 1a 코어 계약 제안

아래는 구현 전 합의용 Swift 시그니처다. 공개 생성자와 메서드 본문은 생략했다. Gemini는 화면·지도·오디오와 저장 호출부, Codex는 Core·Deduction·AI 연결 및 단위 테스트를 담당하는 안이다.

#### 4.1 BOKKICore · LocalMatchStore / CareerStats

`Package.swift:32–42`의 의존 방향을 유지한다. Core는 앱의 HumanSide·GameScenario와 AI의 DifficultyLevel을 import하지 않는다. 앱 경계에서 안정적인 코드로 변환한다. `FullGameState`는 Codable이지만 RNG 내부 상태는 비공개다(`GameModels.swift:295–308,448–459`). 초기 시드와 별도로 진행 중 RNG의 정확한 체크포인트를 제공해야 한다.

```swift
public enum SoloSide: String, Codable, Sendable, Hashable {
    case detectives, phantom
}
public enum SoloCase: Int, Codable, Sendable {
    case tutorial = 0, classic4D = 1, classic5D = 2, patrol = 3, lab = 4
}
public enum RecordedAction: Codable, Sendable, Equatable {
    case phantom(MrXMoveCommand)
    case police(PoliceMoveCommand)
}
public struct MatchJournal: Codable, Sendable {
    public let initial: FullGameState
    public let actions: [RecordedAction]
}
public struct LocalMatchSave: Codable, Sendable {
    public let schemaVersion: Int
    public let revision: UInt64
    public let savedAt: Date
    public let scenario: SoloCase
    public let side: SoloSide
    public let difficultyRaw: Int
    public let cityPackVersion: String
    public let engineVersion: String
    public let aiRNGState: UInt64
    public let journal: MatchJournal
    public let state: FullGameState
}
public struct CareerKey: Codable, Hashable, Sendable {
    public let standingsKey: String
    public let side: SoloSide
    public let difficultyRaw: Int
}
public struct CareerStats: Codable, Sendable, Equatable {
    public let games: Int
    public let wins: Int
    public let fastestCaptureSlot: Int?
    public let escapeWins: Int
}
public actor LocalMatchStore {
    public init(directory: URL)
    public func loadActive() throws -> LocalMatchSave?
    public func saveActive(_ save: LocalMatchSave, replacing matchID: String?) throws
    public func finish(_ save: LocalMatchSave) throws -> CareerStats?
    public func stats(for key: CareerKey) throws -> CareerStats?
    public func discard(matchID: String) throws
}
```

| 계약 | 동작과 실패 처리 |
|---|---|
| 저장 시점 | 실전 한 판을 유지한다. 초기 배치와 사람·AI 각각의 성공한 명령 직후, 2X 1단계와 조우 전환도 포함해 저장한다. 비활성화·홈 이동 때 대기 중 쓰기를 마친다. 같은 슬롯에 여러 수가 있으므로 슬롯 대신 revision으로 순서를 검증한다. 새 판 교체는 확인한 기존 ID와 일치할 때만 허용한다. 종료·폐기 후 도착한 구판 쓰기는 거부한다. |
| 복원 | 앱 전용 보호 디렉터리에 버전이 있는 파일을 원자적으로 교체한다. 비밀 상태·시드·행동 이력은 홈 요약과 로그에서 제외한다. 알려진 구버전은 복사본에서 순차 변환한다. 미래 버전·손상·지도 불일치는 원본을 보존하고 구분된 오류로 반환한다. nil은 저장 없음에만 사용한다. |
| 유효성 | 도시·팩 버전·rulesHash·매치 ID·난이도 1~6·노드와 말 인덱스·비어 있지 않은 시작 이력·티켓·단계를 검증한 뒤 재생 결과와 저장 상태를 대조한다. 빈 이력은 `DeductionEngine.swift:75–89`의 인덱싱 전에 차단한다. RNG와 현재 단계를 복원하고 합법 수·후보를 재계산한다. 임시 피커와 미확정 토글은 버리고 AI 차례만 한 번 재개한다. |
| 전적 | `state.pub.standingsKey`를 그대로 사용한다. 프로필·규칙 해시·인원/순찰 수·교대 순서가 이미 들어 있다(`DaeguTerrain.swift:126–129`, `Rules:31–36`). 카드 조회용으로 같은 생성 함수를 공유한다. CASE 01~03 정규 대구 프리셋만 허용하고 시나리오와 실제 그래프·규칙이 다르면 거부한다. CASE 00은 별도 연습으로 실전 저장을 덮지 않는다. CASE 04는 이어하기만 가능하며 종료 시 전적 쓰기 없이 nil을 반환한다. |
| 종료 트랜잭션 | 종료 및 조우 해제 확인 후 matchId별 한 번만 전적·처리 ID·활성 저장 해제를 함께 반영한다. 재호출·앱 강제 종료로 중복 집계하지 않는다. 수사대 직접 검거와 포위 승리만 최단 슬롯 대상, K 생존과 전원 고립은 K 승리다. 중도 폐기는 승패에서 제외한다. 저장 오류 시 기존 파일과 메모리 판을 보존하고 재시도를 제공한다. |

#### 4.2 BOKKIDeduction · MatchReviewSummary

**최종 상태만으로 수별 평가는 복원할 수 없다.** `policeVisitHistory`는 라운드 종료 또는 즉시 검거 시 위치 배열을 남긴다(`Rules:509–515,577–584`). 같은 두 역 사이의 티켓 선택과 자유 협동 실행 순서는 사라진다. VM의 사람·AI 적용 경로를 공통 기록 지점으로 모아 성공한 명령을 순서대로 보존한다(`VM:639–680,711–794`).

```swift
public struct ReviewedMove: Sendable, Equatable {
    public let actionIndex: Int
    public let evaluation: MoveEvaluation
}
public struct SlotReview: Sendable, Equatable {
    public let slot: Int
    public let doubleStep: Int?
    public let moves: [ReviewedMove]
    public let accuracyPercent: Double?
    public let candidateCount: Int
    public let entropyBits: Double
}
public struct MatchReviewSummary: Sendable, Equatable {
    public let nearMisses: [NearMissMoment]
    public let slots: [SlotReview]
    public let accuracyPercent: Double?
}
extension DeductionEngine {
    public static func review(graph: CityGraph, finalState: FullGameState,
                              journal: MatchJournal) throws -> MatchReviewSummary
}
```

1. **공개 경계** — 먼저 `buildAuthoritativePostGameReplay`와 동일한 종료·조우 해제 조건을 검사한다(`Rules:605–616`). 진행 중이면 오류다. 1a 분석 대상은 클래식 01~03으로 한정하고 00·04는 기존 경로 복기만 제공한다. 이력 누락·불일치는 ‘상세 분석 불가’로 처리한다. 재생은 현재판과 분리한 값 복사본에서 실행한다.
2. **스침 정의** — 기존 `detectNearMissMoments`의 ‘경찰 라운드 후 K와 택시 한 칸, 같은 역 제외’를 유지한다. 버스·지하철만 인접하면 제외한다. 2X ①은 건너뛰며 동일 슬롯 여러 말은 보존한다. 움직이지 않은 말도 포함될 수 있다. 시간축은 `slot`으로 프레임을 찾고 초 단위로 추정하지 않는다(`DeductionEngine.swift:44–49,419–444`).
3. **수별 등급** — 실제 명령 직전 공개 상태와 해당 말로 `evaluatePoliceMoves`를 호출하고 명령 전체가 일치하는 평가만 쓴다. 정답 위치나 미래 목격은 입력하지 않는다. 기존 `MoveGrade`의 `!!`, `!`, `○`, `?!`, `??`를 모두 보존한다. 요약은 요청한 네 기호를 강조하고 중립은 상세에 남긴다(`DeductionEngine.swift:19–34,182–190,251–276`).
4. **정확도 제안** — ‘우수 수 비율’로 명시하고 평가 가능한 수사대 수 중 `!!` 또는 `!` 비율 × 100으로 정의한다. `○`도 분모에 포함한다. 전체는 수 기준으로 집계한다. 수가 없는 T0·2X ①은 nil이다. K 플레이 시 ‘상대 수사대 평가’로 표시하고 K 본인 점수로 환산하지 않는다.
5. **추이** — T0 배치부터 실제 종료 슬롯까지 오름차순으로, 각 슬롯 마지막 적용 직후의 공개 상태로 `computeBelief`를 계산한다. 2X ①은 K 이동 직후, 즉시 검거는 그 수에서 끝낸다. 후보 수와 Shannon bits를 같은 표본에서 읽는다. 검거 시 엔진의 마지막 소거 예외를 유지한다(`DeductionEngine.swift:59–89,132–168`).

**다음 턴 합의 검증** — Codex는 고정/자유·4D/5D/순찰 키 분리, 양 진영·6레벨, LAB 전적 0건, 구버전·손상·지연 쓰기·종료 중복, 2X 중간 복원 후 동일 AI 수, 중립 포함 등급과 스침 정렬을 테스트한다. Gemini는 01~07 동일 구도에 더해 밀집 목록 전환, 암행만 가능한 2X ②, 일시 고립 해제, 순찰 지하철, 튜토리얼 이탈·LAB 복귀, 큰 글자·영어·VoiceOver, 오디오 경로 전환을 재검수한다. 이번 회신은 설계 제안이며 구현과 커밋은 보류한다.

## Handoff #06 · Phase 1a 코어 API 구현 완료 · 2026-12-15

### 변경 파일

- `Packages/BOKKIKit/Sources/BOKKICore/MatchJournal.swift`에서 §4.1의 SoloSide, SoloCase, RecordedAction, MatchJournal, LocalMatchSave, CareerKey, CareerStats와 공개 초기화 메서드, LocalMatchError를 정의했다. 초기 배치를 정규 프리셋으로 다시 만들고 성공한 명령을 재생해 최종 상태 전체를 대조한다.
- `BOKKICore/LocalMatchStore.swift`는 활성 판, 종료·폐기 ID, 전적을 `solo-matches.json` 하나에 원자적으로 기록한다. `BOKKICore/GameModels.swift`는 RNG 원시 상태 0도 그대로 복원한다. `BOKKICore/DaeguTerrain.swift`는 진행 중인 조우의 ID와 nonce를 복원해 재생 결과를 검증한다.
- `BOKKIDeduction/MatchReviewSummary.swift`는 §4.2의 ReviewedMove, SlotReview, MatchReviewSummary를 제공한다. `BOKKICore/TutorialScenario.swift`는 한영 목격 턴과 1~2단계 단서를 수정했다.
- `Tests/BOKKIKitTests/{PhaseOneTests,ArchiveIntegrityTests}.swift`에서 저장, 복기, 코칭과 파일 손상을 검증했다.

### 앱 연결 계약

```swift
// BOKKICore
SeededGenerator.rawState: UInt64
SeededGenerator.init(restoringState: UInt64)
SoloCase.standingsKey(turnOrder: DetectiveTurnOrder = .fixed1983) throws -> String
MatchJournal.init(initial: FullGameState, actions: [RecordedAction] = [])
LocalMatchSave.init(schemaVersion: Int = 1, revision: UInt64, savedAt: Date = Date(),
    scenario: SoloCase, side: SoloSide, difficultyRaw: Int, cityPackVersion: String,
    engineVersion: String = LocalMatchSave.currentEngineVersion, aiRNGState: UInt64,
    journal: MatchJournal, state: FullGameState)
CareerKey.init(standingsKey: String, side: SoloSide, difficultyRaw: Int)
CareerStats.init(games: Int, wins: Int, fastestCaptureSlot: Int?, escapeWins: Int)
LocalMatchStore.init(directory: URL)
// actor 외부에서는 try await
func loadActive() throws -> LocalMatchSave?
func saveActive(_ save: LocalMatchSave, replacing matchID: String?) throws
func finish(_ save: LocalMatchSave) throws -> CareerStats?
func stats(for key: CareerKey) throws -> CareerStats?
func discard(matchID: String) throws

// BOKKIDeduction
ReviewedMove.init(actionIndex: Int, evaluation: MoveEvaluation)
SlotReview.init(slot: Int, doubleStep: Int?, moves: [ReviewedMove], accuracyPercent: Double?,
                candidateCount: Int, entropyBits: Double)
MatchReviewSummary.init(nearMisses: [NearMissMoment], slots: [SlotReview], accuracyPercent: Double?)
DeductionEngine.review(graph: CityGraph, finalState: FullGameState,
                       journal: MatchJournal) throws -> MatchReviewSummary
```

- 앱 전용 디렉터리를 지정한다. 실제 사용 그래프의 `pack.version`과 엔진 기본값 `phase1a-v1`을 사용한다. v0 호환은 동일 필드의 버전 태그 0 자료만 대상으로 하며 읽을 때 메모리에서 변환한다. 미지원 버전·파일 손상·지도 불일치 오류를 새 게임으로 처리하지 않는다.
- 초기 배치부터 성공한 명령마다 revision을 올린다. 같은 판은 replacing에 nil, 다른 판 교체는 확인한 이전 matchId를 넘긴다. 마지막 저장과 같은 revision의 finish는 동일한 상태·명령·RNG에만 허용한다. 종료 시점에 저장된 판은 복원 후 finish 재시도가 가능하다.
- 카드 조회는 CASE 01~03에서 실제 turnOrder를 넘긴다. CASE 00은 저장과 집계를 건너뛰며 CASE 04는 실험 전용으로 이어하기만 지원한다. 상세 복기는 01~03 종료 후에만 호출한다. actionIndex는 0부터 시작한다. 정확도는 전체 평가 수 중 !!와 !의 비율이며 ○도 분모에 포함한다. T0와 2X ①은 nil이다.

### 검증 결과

- `swift test -j 2 --scratch-path /private/tmp/bokki-phase1a-build` 전체 12개 스위트 69/69 통과, 실패 0건, 109.550초. 기존 54개와 신규 15개를 오디오 포함 필터 없이 실행했다. 공용 .build 경합으로 별도 빌드 경로를 사용했다. 병행 실행 로그에서 ISSUE-025 오디오 그래프와 신규 테스트를 포함한 전체 통과를 확인했다.
- 72개 전적 키 조합, 양 진영·6레벨 저장, 동일 슬롯 지연 쓰기, 중복 종료, 튜토리얼 비덮어쓰기, LAB 조우 복원과 전적 제외, 2X 중간 AI 수 재현, 공개 상태 기반 복기·스침, 6턴 한영 목격을 검증했다.
- `python3 Tools/check-ip-compliance.py` 17개 파일, KO/EN 위반 0건. 앱 UI 연결과 기기 검증은 Gemini 담당이다. 이번 작업에서 BOKKIApp 수정 및 Git 커밋·푸시 없음.
- 추가 교차 검증에서 신규 15/15 통과. 이 세션의 샌드박스에서는 CoreAudio 초기화 중 `comp != nullptr` 예외가 발생해 `swift test --disable-sandbox -j 2 --skip audioGraphConnectsAllThreeStems`로 나머지 68/68 통과를 확인했다. 기존 오디오 테스트와 소스는 변경하지 않았다.

## Handoff #07 · Phase 1b 원탁 & Watch 코어 API 완료 · 2026-12-15

### iPad 원탁 연결

- `LocalTableSession.create(graph:playerCount:seatNames:turnOrder:seed:)`는 첫 좌석을 괴도 K로 둔다. 이름이 비어 있거나 부족하면 P1부터 좌석 번호로 표시한다. 2P는 한 좌석이 형사 3명과 순찰대 2명을 맡는다. 3P는 [0, 2]와 [1, 3]을 맡고 4~6P는 좌석마다 형사 1명을 맡는다. 5P가 4형사 표준이다.
- `activeSeat()`로 전달 대상을 확인한다. 자유 순서에서는 차폐 중 이동 가능한 다른 수사대 좌석도 `beginPeek(seatId:nowMs:)`로 선택할 수 있다. 같은 단조 시계로 400ms 후 `completePeek(seatId:nowMs:)`를 호출한다. 손을 떼거나 앱이 비활성화되면 `remaskImmediately()`를 호출한다. 저장된 세션도 화면 복원 전에 차폐한다.
- 공유 화면은 `visibleProjection()`만 사용한다. `state`와 세션 인코딩에는 비밀 데이터가 들어 있다. 이동 시 현재 `commandSequence`를 expectedSequence로 전달한다. 초기값은 0이고 성공마다 1씩 증가한다. Express 2X 중간과 같은 좌석의 연속 수에는 공개를 유지한다. 좌석 변경 시 자동 차폐한다. 종료 시 활성 좌석은 nil이고 경로 복기가 가능하다.
- `toggleSeatRotation(seatId:)` 후 해당 좌석의 `rotated180` 값을 읽어 표시 방향을 결정한다.

### Watch 연결

- 호스트가 배정한 역할과 유닛으로 `WatchCompanionSnapshot.project(graph:state:for:sequence:activeDetectiveUnitIndex:)`를 호출한다. 최근 공개 승차권은 최대 5개다. 손목 내림, Always-On, 잠금 화면, 알림에서는 `redactedForWristDown()` 결과만 사용한다.
- 판마다 호스트에 `var gate = WatchCommandGate()`를 유지한다. `try gate.validate(envelope, expectedMatchId: matchId, expectedSequence: sequence, expectedRole: assignedRole, activeDetectiveUnitIndex: assignedUnit)`에 호스트 측 값을 전달한다. 수사대는 담당 유닛이 필수다. 검증 성공 시 commandId를 소비한다. 같은 직렬 처리 구간에서 세션의 이동 API로 차례와 합법수를 확인하고 새 스냅샷을 보낸다.

### Gemini 연결 확인 사항

- 수사대 차례에는 스냅샷의 선택 필드 `activeDetectiveUnitIndex`를 `PoliceMoveCommand.unitIndex`로 사용한다. 0으로 고정하면 다른 유닛의 명령은 게이트에서 거부된다. nil이면 전송하지 않는다.
- `handleIncomingWatchCommand`에서 시작 시각을 400ms 소급하면 실제 길게 누르기 없이 커튼이 열린다. 특히 Express 2X 첫 수 이후 공유 화면에 비밀 위치가 남을 수 있다. 실제 확인을 거친 좌석만 허용하고 Watch 처리 후에는 공유 화면을 즉시 다시 차폐한다.

### 검증 결과

- 지정 경로 `/private/tmp/bokki-phase1b-build`에서 `--disable-sandbox --filter PhaseOneBTests`로 신규 7/7 통과. 좌석 배정, 399/400ms, 차폐, 2X, 자유 순서, 종료 복기, Watch JSON 및 명령 검증을 포함한다.
- 기본 명령은 SwiftPM 캐시와 중첩 샌드박스 제한으로 실행이 차단됐다. 임시 캐시와 `--disable-sandbox`로 전체 실행 시 기존 ISSUE-025 오디오 테스트에서 CoreAudio가 `comp != nullptr` 예외로 중단됐다. 76개 전수 통과는 미확인이다.
- `swift test --disable-sandbox --build-system native -j 2 --scratch-path /private/tmp/bokki-phase1b-native --skip audioGraphConnectsAllThreeStems`로 13개 스위트 75/75 통과, 133.798초. 기존 오디오 코드와 테스트는 변경하지 않았다.
- `python3 Tools/check-ip-compliance.py` 21개 파일 KO/EN 위반 0건. BOKKIApp 및 BOKKIWatch 수정, Git 커밋·푸시 없음.

## Handoff #09 · 대구 5단계 캠페인 · 2026-12-15

- `Packages/BOKKIKit/Sources/BOKKICore/`의 신규 `DaeguCampaign.swift`와 수정한 `GameModels.swift`, `Classic1983RuleSet.swift`에 12→28→52→100→100역 구성, 공개 무전 기록, 탐문·검문 각 2회, 12턴부터 동대구역(27)·서대구역(74) 탈출 판정을 구현했다. 행동은 이동 전에 쓰며 이동권을 소모하지 않는다. 검문은 다음 두 이동 슬롯에 적용되고 2X 각 이동을 검사한다. 탈출 승리는 기존 승자 값과 `escapedAtGate`로 구분한다.
- `BOKKIApp/Sources/`의 `Engine/GameSessionViewModel.swift`, `Views/ScenarioSelectView.swift`, `Views/InspectorPanels.swift`, `Views/MatchView.swift`에 단계 선택·다음 단계·재도전, 수사대 인물, 본부장 무전, 행동 버튼과 탈출구 안내를 연결했다. 캠페인은 수사대 고정 순서로 자유 선택하며 진행 저장과 전적 기록을 분리했다. 1단계는 기존 튜토리얼, 4단계는 클래식 4형사 규칙이다. 클래식 저장 키와 AI 밸런스 코드는 변경하지 않았다.
- `BOKKIApp/Sources/Map/DaeguNoirMapScene.swift`에 GIS 배경(0.46), 원본 시트의 랜드마크 6종, 탐문 범위 파동, 검문·탈출구 표식을 적용했다.
- 신규 `Packages/BOKKIKit/Tests/BOKKIKitTests/DaeguCampaignTests.swift`의 6개 테스트는 단계별 규칙·연결성·유도 부분 그래프, 탐문 거리·횟수, 검문 권한·횟수·직렬화, 검문 만료·2X 경보, 탈출 개방·점유, 클래식 격리를 검증한다.

### 검증 결과

- `python3 Tools/check-ip-compliance.py` KO/EN 21개 파일 위반 0건. 변경한 코어 3개 파일도 동일 검사 함수로 별도 확인해 위반 0건.
- 프로젝트 내부 캐시로 `swift test -j 2 --disable-sandbox --skip audioGraphConnectsAllThreeStems` 14개 스위트 81/81 통과(기존 75 + 신규 6). 전체 실행은 기존 ISSUE-025 오디오 테스트에서 Core Audio의 `comp != nullptr` 예외로 중단됐다. 일반 권한 환경에서 82개 전체 재검증 필요. 오디오 코드·테스트는 그대로 유지했다.
- iOS Debug generic/platform=iOS 서명 제외 빌드 성공, 컴파일 오류 0건. 기본 캐시 쓰기 및 중첩 샌드박스 제한으로 프로젝트 내부 캐시·DerivedData와 명령행 `OTHER_SWIFT_FLAGS=$(inherited) -Xfrontend -disable-sandbox` 사용. 프로젝트 설정 변경 없음. 앱 실행 파일과 디버그 라이브러리에서 StoreKit·광고 프레임워크 직접 링크 없음.
- 실기기 화면·터치 확인, Build 1005 아카이브와 설치는 Gemini 검토 단계로 남겼다. 커밋·푸시 없음.

## Handoff #10 · 현장 말풍선과 본부장 중재 · 2026-12-15

- `GameSessionViewModel.swift`, `DaeguNoirMapScene.swift`에서 공개 이동·첫 단서·탐문·검문·목격을 한영 말풍선으로 표시한다. 약 3.4초 후 사라지며 화면 경계, 확대율, 동작 줄이기를 반영한다. 원탁에서는 커튼을 연 뒤 표시한다.
- `BOKKICore/HQMediator.swift`에 인물 정보와 공개 전용 중재 엔진을 모았다. `BeliefSnapshot`은 코어로 옮기고 `DeductionEngine.swift`에 호환 별칭을 남겼다. `MatchView.swift`와 `CafeTableView.swift`에서 중재 및 역 보기 지원. 차폐 중 요청한 역 이동은 기존 길게 누르기 확인 후 실행한다.
- `DaeguCampaignTests.swift` 신규 4건이 비밀 위치 변경 시 조언 동일성·한영 역명과 합법 이동, 미봉쇄 탈출구, 공개 검거 우선, 최초 단서 코칭을 검증한다. KO/EN IP 위반 0건, 서명 제외 iOS Debug 빌드 성공. #09와 같은 로컬 캐시 설정으로 오디오 1건 제외 85/85 통과. 전체 실행은 기존 `audioGraphConnectsAllThreeStems`에서 Core Audio 예외로 중단됐다. 오디오·클래식 규칙 변경 없음. 실기기 확인 및 커밋·푸시 미실시.
