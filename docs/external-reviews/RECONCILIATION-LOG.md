# 《BOKKI Train》 외부 AI 감사 교차 검증 및 판정표 (Reconciliation Log)

- **감사 대상 리포트**: `docs/external-reviews/gpt-6-2026-12-15/` (6개 파일, 총 **41건**: `P0 10건 · P1 28건 · P2 3건`)
- **검증 주체**: Antigravity (실제 Swift 6 소스 18개 + 테스트 7개 + 마스터 문서 16개 + HTML 2개 + `ATTRIBUTIONS.md` + `Package.swift` + `TaptionTrain.xcodeproj` 전수 대조)
- **원본 리뷰 보존**: `docs/external-reviews/gpt-6-2026-12-15/*.md` 6개 파일은 감사 증거 보존을 위해 무수정 유지.
- **최종 판정 집계**: **총 41건 중 `채택 40건 · 부분채택 1건 (ISSUE-008) · 기각 0건`**

---

## 1. P0 출시 차단 10건 판정 및 반영 내역

| ID | 제목 | 판정 | 교차 검증 근거 & 반영 내역 |
|---|---|---|---|
| **ISSUE-001** | 공개 시드 약속값의 비밀성 | **채택** | `Classic1983RuleSet.swift:64`의 `seed ^ 0xA5A5...`는 가역 XOR로 0턴에 시드·출발역이 복원됨(치명적). `CryptoKit` SHA-256 기반 `SeedCommitment.make(matchId:cityId:rulesHash:seed:nonceHex:)` + 256비트 `SecRandom`/시스템 난수 `nonce` + 사후 검증 `verify(...)` + 운영용 `GameConfig.randomOperationalSeed()` 분리 적용. |
| **ISSUE-002** | 자유 순서에서 막힌 말의 해당 라운드 기회 소실 | **채택** | `Classic1983RuleSet.swift:342-344`에서 `movable`만 `remainingUnitIndices`에 저장해, D2 이동 후 열리게 되는 D1의 턴이 영구 소실됨 확인. `policeFlexibleTurn`은 **미이동 전체(`unmoved`)**를 보관하고, 매 이동 뒤 전체 미이동분에서 합법수 유무를 재평가하며, `movablePoliceUnitIndices(graph:state:)` 헬퍼를 추가. `validateAndCommitSquadPlan` 및 `BOKKIPlaytestCLI` 동시 수정 + `A→B→C` 연쇄/순환 테스트 추가. |
| **ISSUE-003** | 급행 중간 역이 형사 HUD에 노출 | **채택** | `preview/bokki-train-playable.html:2318-2319`에서 형사 플레이 중 AI 급행 1스텝 후 380ms 동안 `G.mrX.node`가 `stPill`에 노출됨 확인! 형사 시점에서는 공개 `travelLog` 마지막 항목의 `revealedNode`만 허용하고 비노출 시 `'⚡ 급행 2연속 이동 중...'`만 표시. Swift `Classic1983RuleSet.publicTurnBanner(...)` 공개 전용 계약 추가. |
| **ISSUE-004** | iPad 바이저 통신 전제 불성립 (Apple TN3135) | **채택** | Apple TN3135에 따라 일반 watchOS 앱의 직접 Bonjour 탐색·WebSocket 사용이 제한됨을 확인. 아키텍처를 **페어링 iPhone 비밀 판정 주체(`WCSession` ↔ Watch) + 인증된 iPhone↔iPad 로컬 Bonjour TLS(공개 투영 전용)**로 전면 교정하고 `Package.swift`에 `.watchOS(.v10)` 추가. (Stage 4 온라인 시 Watch HTTPS REST 허용). |
| **ISSUE-005** | 사람 랭크에 로컬 AI 통과 | **채택** | `SeatController.swift:153-155`가 `!requiresPaidAIEntitlement`만 검사해 무료 APEX 봇이 통과함 확인! `isAllowedInHumanRanked`를 **전 좌석 `.human` + 중복 없는 인증 플레이어 ID + 랭크 중도 AI 대행(`replacingPoliceSeat`) 차단**으로 강화하고 테스트 갱신. |
| **ISSUE-006** | Mirror 동일 배치로 반대편 시작점 노출 | **채택** | `02-ONLINE-ARCHITECTURE.md`의 동일 시드/동일 배치 Mirror는 Leg 1 괴도 K 플레이어가 Leg 2의 상대 시작점을 즉시 아는 구조적 결함 확인. **동일 경찰 배치 + 동급 난도 밴드 유지하되 Leg별 독립 비밀 괴도 K 시작 시드 추첨 + 개별 SHA-256 커밋 + 양 Leg 완료 후 일괄 복기 공개**로 전면 수정. |
| **ISSUE-007** | 유료 앱 획득과 빌드 대역 혼동 | **채택** | `ReleasePhasePolicy.swift:90-100`에서 `nil`이 Stage 4로, 샌드박스 `"1.0"`·음수가 Stage 1로 오분류됨 확인. `AppAcquisitionStatus`(`.verifiedBuild`, `.sandbox`, `.pendingVerification`, `.invalid`) 도입, 가격 전환 경계(`2999/3000`) 예외 구제용 `verifiedPaidAppLedgerOverride: Bool` 지원, 미확인(`pending`) 시 기존 로컬 검증 권리 보존 및 경계값 12종 회귀 테스트 추가. |
| **ISSUE-008** | 업그레이드 SKU 복원 누락 | **부분채택** | 교차 확인 결과 `ReleasePhasePolicy.swift:108-112`는 이미 `passAllKoreaUpgrade`·`brainLabUpgrade`를 검사하고 있었음. **그러나** `otherNonConsumables`에서 `brainLabPack/brainLabUpgrade`가 제외되지 않아 서포터 판정이 오염되는 결함과 구독 중 영구권/기간권 혼재, 그리고 업그레이드 SKU 단독 복원 테스트 부재가 실제로 확인되어 **영구 기능 정규화(`PermanentEntitlementSet`) + `4000+ 부산+BrainLab할인` 및 `3000+ 올코리아할인` 복원 회귀 테스트**를 채택 반영. |
| **ISSUE-009** | 환불 소비정보 무조건 전송 지시 | **채택** | `03-MONETIZATION-PAYMENT-SYSTEM.md:210-214` 및 `11:145`에서 사용자 동의 없는 자동 전송 및 "환불 거절 확정" 문구 확인. Apple Send Consumption Information 지침에 맞춰 **ATT와 분리된 목적별 명시적 동의가 있을 때만 12시간 이내 소비정보 전송, 미동의·철회 시 API 미호출(알림 ACK와 분리), 자동 거절 보장 문구 삭제**로 전면 개정. |
| **ISSUE-010** | 실제 노출 문자열이 IP 검사를 우회 | **채택** | `TutorialScenario.swift:243,258-271,294-295`와 `preview/bokki-train-playable.html`에 `"Mr. X"`, `"괴도 X"`, `"블랙 티켓"`, `"더블 무브"`, `"트래블 로그"` 등 노출 잔재 확인! 모든 사용자 노출 문자열을 표준 6쌍(`BOKKI Train`, `괴도 K / Phantom K`, `순찰대 / Patrol`, `암행 패스 / Shadow Pass`, `급행 2연속 / Express 2X`, `운행 기록표 / Transit Log`)으로 일괄 교체하고 **한·영 전수 검사 CI 스크립트 `Tools/check-ip-compliance.py`** 신설·통과 검증. |

---

## 2. P1 핵심 보완 28건 판정 및 반영 내역

| ID | 제목 | 판정 | 교차 검증 근거 & 반영 내역 |
|---|---|---|---|
| **ISSUE-011** | 가격표와 스프린트 역전 | **채택** | `00`, `03`, `06`, `09`, `11`, `12`, `14`, `15`, `AI-HANDOFF` 전체를 단일 기준 5밴드 표(`1:1000–1999 무료` · `2a:2000–2499 무료+IAP` · `2b:2500–2999 무료+BrainLab` · `3:3000–3999 유료₩4,400` · `4:4000+ 무료+구독₩1,100`)로 통일하고 `11:53`의 모든 파운더 부산 증정·옛 v1.5 유료 제출 문구 제거. |
| **ISSUE-012** | 전술 상품과 구 프로젝트 광고 연결 | **채택** | `TaptionTrain.xcodeproj`에 `GoogleMobileAds`·Unity가 연결되어 있음을 확인. 문서 전반(`bokki-train-architecture.md`, `02`, `03`, `AI-HANDOFF`)에서 잔존 `TacticalItem`/`allowTacticalItems` 전술 지갑 설계를 완전 삭제하고 **신규 순수 타깃 `BOKKIApp`** 분리 생성 원칙 명문화. |
| **ISSUE-013** | 인원표와 판본 증빙 불일치 | **채택** | `GameModels.swift`의 `GameConfig.officialPreset`을 `2...6`만 허용(`throws` / 검증 생성기)으로 엄격화하고 교육/실험용 별도 생성자 분리. `01`, `04` 인원표를 실제 코드(`2P:3D+2P/3S`, `3P:2D+2P/2S`, `4P:3D/3S`, `5P:4D/4S`, `6P:5D/5S`)와 일치시키며 마케팅/문서에서 미검증 초판 판본 보증 문구 제거. |
| **ISSUE-014** | 형사 수별 난도 분리 필요 | **채택** | 외부 3,600판 벤치마크(`APEX 4D 46% vs 5D 63%`) 실측 확인. **4D 기본 경쟁 · 5D 별도 전적 분리**, `BOKKIPlaytestCLI` 동일 시드 고정 비교 개선, ELO 수치는 실측 교정 전 추정치로 명시(`01`, `04`, `07`, `CLI`). |
| **ISSUE-015** | 양자 퍼즐이 불법 포위도 인증 | **채택** | `DeductionEngine.swift:301-331`이 임의 좌표 집합과 `min()` 절단으로 순간이동 포위까지 통과시킴 확인. 초기 배치·티켓·합법 이동(`Classic1983RuleSet.legalPoliceMoves`)과 턴 수 일치를 검증하는 `verifyLegalQuantumForcedCapture(...)` 신설 및 순간이동/초기점유 침범 거부 단위 테스트 추가. |
| **ISSUE-016** | APEX 확정 검거 과대평가 & 노출표 하드코딩 | **채택** | `DetectiveAISolver.swift:553,604-609` 및 `MrXAISolver.swift` 전 구간이 `fast.graph.revealSlotSet`을 참조하던 버그 수정(`publicState.revealSlots` 사용). `mate2Bonus = 65.0`은 `mrXWallet.doubleMove == 0`이고 **각 탈출 노드를 서로 다른 경찰이 동시 타격 가능(이분 매칭 확인)**한 경우에만 부여, 그 외는 보수적 범위 점수로 하향 교정. |
| **ISSUE-017** | 변칙 합성 후 암흑 간격 위반 | **채택** | `RuleMutationValidator` 실행 순서를 `1. 길이(modifyMaxSlots) → 2. 전체일정(modifyRevealSchedule) → 3. 개별 증감(remove/addRevealSlot) → 4. 최종 양끝 포함 암흑간격 ≤9 및 과다노출(≤maxSlots/2) 검사 → 5. 효과 키별 1회 채점`으로 고정. `removeRevealSlot(8)`(3→13 간격 10) 및 `corridor(1)+corridor(2)` 중복 채점 차단 + 테스트 추가. |
| **ISSUE-018** | 변칙 규칙이 실행기에 미연결 | **채택** | `EffectiveMutatedRules?`(및 결정론적 `rulesHash`)를 `GameConfig` · `PublicGameState` · `Classic1983RuleSet`에 정식 연결! `removeSubwayLine`, `removeTicketTransfer`(소각 보존), `removeDoubleMove`, `addDetectiveCorridorAccess`(경찰 잔여 회랑권 차감), 초기 티켓 증감이 실제 이동 생성/검증/AI 프롬프트(`AIMasterPlaybookBuilder`)에 반영되며 클래식은 `nil` 불변 유지. |
| **ISSUE-019** | 숙적 저장소의 수치·문장 신뢰 | **채택** | `AIStrategyMemory.swift`에 `64 KiB` 선검사 디코더(`decodeValidated(from:)`), 스트리밍 `unkeyedContainer` 12건 상한 디코딩, `0...1_000_000` 포화 카운터(`Int.max + 1` 오버플로우 차단), `humanWins <= matchesPlayed` 검증, 제어문자/유니코드 서식문자 제거, 결정론적 정수 버킷 정렬 및 외부 기억 태그화 적용. |
| **ISSUE-020** | 늦은 AI 응답의 잘못된 수 적용 | **채택** | `SeatController.swift`에 `TurnDecisionEnvelope(matchId, seatId, seatGeneration, turnSequence, legalMovesHash, expiresAtEpochMs)`와 `RadioTauntCode` 화이트리스트·단일 커밋 검증기(`validateEnvelope`) 추가. 10초 대행 후 뒤늦은 응답이 같은 길이의 새 합법수 배열에 오적용되는 레이스 원천 차단. |
| **ISSUE-021** | 외부 에이전트 통신 경계 미정 | **채택** | `12-AI-VS-HUMAN-AGENT-ARENA.md` 및 `15`에 승인 목적지 전용 송신 프록시, 연결 시점 공인 IP 검증(DNS 리바인딩 차단), HTTP 리디렉션 거부, `64 KiB` 응답 상한, MCP 읽기 전용 게임 도구 화이트리스트, 로컬 Ollama 기기 내부 루프백 전용 경계 명문화. |
| **ISSUE-022** | 재접속과 중복 ACK의 권한 혼선 | **채택** | `02-ONLINE-ARCHITECTURE.md` 및 `15` 상태 머신 순서를 `인증 → 좌석 세대 + (actionId, payloadHash) 멱등 확인 → 상태·결과·아웃박스 원자 저장 → 현재 권한 재투영`으로 교정. 오프라인 연습과 온라인 방 병합 금지 명시. |
| **ISSUE-023** | 알림·리플레이 비용 한도 부재 | **채택** | `02-ONLINE-ARCHITECTURE.md` 및 `15`에서 미검증 `$300/900만 판` 단정 문구 삭제. 계정당 활성 20방 상한, `(roomId, slot, recipientId)` 푸시 병합, 재시도 3회 후 무효 토큰 격리, R2 만료 서명 URL·보존 수명주기, 게스트 월 3회 DO 원자 예약 및 일 예산 70%/90% 서킷브레이커 명문화. |
| **ISSUE-024** | 도시 ID와 비트셋 표현 범위 불일치 | **채택** | `FastCityGraph.swift`에 **밀집 인덱스(`0..<nodeCount`, 최대 256역) 양방향 매핑(`idToDense` / `denseToId`)** 도입 — 희소 ID(예: 1001~1199)에서도 비트셋 손실·메모리 낭비 0%! `CityGraphLinter.swift`에 `nodes.count <= 256`, 음수 ID 금지, `startCardPool` 중복 검사 및 클래식 정확히 18장 검증 추가. |
| **ISSUE-025** | 오디오 세 입력과 루프 복구 | **채택** | `BOKKIAudioEngine.swift:118-121`의 치명적 버스 덮어쓰기 버그 확인! 전용 `musicSubmix = AVAudioMixerNode()`를 신설해 `3개 스템 → musicSubmix → curtainEQ → mainMixer`로 수정, 2-세그먼트 선예약 무끊김 루프, 메인 스레드 동기 디스크 읽기 제거(미프리로드 SFX 생략), 인터럽션 `shouldResume` 분기 및 세대 토큰 갱신 적용. 파일 크기(`7.60 MB`) vs 미측정 RAM 수치 구분 표기. |
| **ISSUE-026** | 카탈로그와 실제 렌더러 구분 | **채택** | `05`, `11`, `PixelNoirCatalog.swift`, `MediaBundleTests.swift`에서 현재 `BOKKIPixelRenderer`가 시트 카탈로그·정수 스냅 수학 모듈임을 명확히 구분하고, `SKScene`/Metal 셰이더/정적 노선 캐시/저사양 Instruments 60fps 계측을 Phase 1 앱 타깃 완료 조건으로 고정. 오디오 수량(`20 SFX`) 및 크기 예산(`<= 8.0 MiB`) 일원화. |
| **ISSUE-027** | 서포터 증정과 구독 권리 혼합 | **채택** | `ReleasePhasePolicy.swift`에서 `permanentlyOwnedOfflineCityIds` vs `effectivePlayableCityIds`, `permanentlyOwnedBrainLab` vs `effectiveHasBrainLab` 분리. Stage 4(4000+) 후기 부산 단독 구매자에게 30일이 지급되던 버그 수정 — 30일 보상은 검증된 Stage 1·2 적격 서포터에게만, Stage 3 유료 구매자는 90일(`max` 1회)만 지급. |
| **ISSUE-028** | 크레딧 복구와 연간 마진 과신 | **채택** | `03`, `11`, `12`, `SeatController.swift` 수정: "20판" 과장 문구 폐기 → **좌석·모델별 사전 크레딧 견적(예: Flash 2석 + Pro 1석 = 6크레딧)** 명시, 구매 크레딧 무기한 vs 체험/패스 Flash 전용 분리, Pro 집중 사용(31.6%)·연간 패스(78.6% 세전/인프라전) 민감도 정직 표기, 대행 실패 정산 규칙 명시. |
| **ISSUE-029** | BYOK 심사와 제3자 전송 동의 | **채택** | `11`, `12`, `AI-HANDOFF` 갱신: 무료 체험 크레딧 `3 → 4`(Pro 1석 테스트 가능) 상향 + **반복 가능한 무키 데모 AI 심사 모드** 추가, BYOK는 StoreKit 결제 해제 후 공급자 연결 전용임을 명시(3.1.1 준수), 외부 AI 전송 필드 미리보기·명시 동의·철회·삭제 절차(5.1.1/5.1.2) 명문화. |
| **ISSUE-030** | GIS 출처와 실제 베이크 불일치 | **채택** | `Tools/gis/bake-real-daegu-map.py`가 실제 입력 출처·OSM 캐시 유무·대체 합성 지형 여부·SHA-256 해시를 담은 `daegu-gis-provenance.json`을 생성하도록 보강하고, `ATTRIBUTIONS.md`와 `08`에서 현재 대체 합성 지형 단계와 실제 OSM/DEM 실측 베이크 단계를 투명하게 구분. |
| **ISSUE-031** | 곡별 권리와 가공 내역 누락 | **채택** | `ATTRIBUTIONS.md` 및 `09`에 번들 26개 음원 파일(BGM 6 + SFX 20) 각각의 실제 SHA-256 해시·원곡 제목·저작자·원문 URL·라이선스 버전(`CC-BY 4.0`/`CC0 1.0`)·ffmpeg 변환/트리밍 편집 이력을 1:1 매핑하고 두 폰트(`Galmuri`, `NeoDunggeunmo`) OFL 원문 동봉 확인. |
| **ISSUE-032** | 원탁 커튼이 클릭 후 계속 열림 | **채택** | `preview/bokki-ui-ux-wireframe.html`과 `preview/bokki-train-playable.html`의 원탁 커튼을 클릭 토글에서 **단일 포인터 400ms Hold-to-Peek**(`pointerdown` 400ms 유지 시에만 표시, `pointerup`/`pointercancel`/`blur`/멀티터치 즉시 잠금 + 후보 경로/이전 역 라벨 초기화)으로 전면 개선. |
| **ISSUE-033** | Watch 가림과 전송 성공 모의 처리 | **채택** | `preview/bokki-ui-ux-wireframe.html`과 Doc `15` 수정: 손목 내림(`isLuminanceReduced`) 시 CSS 블러 대신 **민감 좌표 뷰를 DOM에서 완전 제거하고 Crown/전송 입력 잠금**. 확정 시 `전송 중(Sending) → iPhone ACK 확인 / 재시도` 상태 분리. |
| **ISSUE-034** | 밀집 역과 축소 분할 오탭 | **채택** | `preview/bokki-train-playable.html`의 탭 선택을 **합법 목적지 우선**으로 변경하고 44pt 충돌 시 **동적 2× Hub Loupe 선택창**이 열리도록 개선. `bokki-ui-ux-wireframe.html`에서 교육용 `#5` vs 정규 `#1` 반월당 표기 일치 및 iPad `≤678pt` 단일 열 적응형 반응형 규칙 추가. |
| **ISSUE-035** | 교육 이탈 시 코치와 실제 행동 불일치 | **채택** | `TutorialScenario.coachPrompt` 시그니처를 **`PublicGameState` 전용**으로 전환(컴파일 타임 비밀 접근 0%), 이탈 시 실제 `recommendedTargetNode`와 코치 문구를 단일 소스에서 생성. `preview/bokki-train-playable.html:1039`의 `G.mrX.node` 비밀 참조 제거. `03`, `04`, `10` 모두 12역·60초·상시 건너뛰기로 통일. |
| **ISSUE-036** | 영문 잔류 한국어와 접근성 | **채택** | `preview/bokki-train-playable.html`의 바이저 커튼·특수 이동·종료 통계·역명 EN 번역 완비, `maximum-scale=1.0, user-scalable=no` 제거(확대 허용), `bokki-ui-ux-wireframe.html` 포함 색약/도형 기호 병기 및 VoiceOver/Dynamic Type 요구사항 문서화. |
| **ISSUE-037** | 24시간 턴과 Live Activity 수명 차이 | **채택** | Apple ActivityKit 공식 제한(활성 최대 8시간 + 종료 후 잠금 화면 4시간)을 반영해 `02`와 `15` 전면 수정: 24시간 비동기 턴은 받은편지함·기한 타임라인 기준, 사용자가 선택한 활성 경기에만 마감 구간 Live Activity 적용, 미검증 "일 50회/배터리 1%" 보장 문구 삭제. |
| **ISSUE-038** | 검증 완료 수치와 테스트 범위 불일치 | **채택** | `00`, `11`의 고정 `19/19` 표기를 최신 실행 결과 기준으로 갱신. `BOKKIAITests`의 Zero-Cheating 테스트를 **동일 공개 이력을 갖는 서로 다른 두 비밀 경로에서 투영된 공개 바이트와 AI 출력이 비트 단위로 일치**하는 진짜 투영 검증으로 강화. `BOKKIPlaytestCLI` 400스텝 안전상한 도달 시 실패 처리 + 암행/급행 보존 검증 추가. |

---

## 3. P2 품질·재미 향상 3건 판정 및 반영 내역

| ID | 제목 | 판정 | 교차 검증 근거 & 반영 내역 |
|---|---|---|---|
| **ISSUE-039** | 팀 승인과 숙적 반복의 단조로움 | **채택** | `AIStrategyMemory.swift`에 `recordedMatchIds` 중복 학습 차단(동일 리플레이 신뢰도 파밍 방지) 및 최근 10판 반증 감쇠 적용. `14`, `15`에 AI 팀 회의 대조안(`허브 봉쇄` vs `회랑 차단`) 비교·3초 무응답 기본안 하이라이트·종료 후 결과 대조 반영. |
| **ISSUE-040** | 막차와 이중 괴도 경계 불명확 | **채택** | `14`, `15`에 경계 규칙 고정: 막차 모드는 1턴 시작 예고 + 20슬롯 재알림 + 급행 2스텝 검증 시 21슬롯 환전 선반영. 이중 괴도 모드는 동시 검거 시 **본체 검거 최우선**, 버너폰 교환은 비점유 시 1회 한정. |
| **ISSUE-041** | 단계별 구매 전환 측정 부재 | **채택** | `preview/bokki-ui-ux-wireframe.html`에서 Stage 1(`v1.0`) 홈은 상점/미출시 유료 카드를 숨기고 무료 핵심 동선만 노출하도록 시뮬레이션 강화. `00`, `04`, `AI-HANDOFF`에 단계별 코호트 분모(`노출→시작→구매→D30 유지·환불률`) 지표 표 추가. |
