# 15. 전문가 감사 + 외부 AI 레드팀 감사(41건) 최종 수정록 · 5밴드 출시 전략 · Apple 생태계 아키텍처

> **상위 정본**: [00-MASTER-PLAN.md](./00-MASTER-PLAN.md) · [11-PHASE-BY-PHASE-COMPLETE-SPEC.md](./11-PHASE-BY-PHASE-COMPLETE-SPEC.md) · [RECONCILIATION-LOG.md](../external-reviews/RECONCILIATION-LOG.md)  
> **이력**: 1차 내부 전문가 4인 감사(10건 패치) + **2차 외부 AI 레드팀 감사(`gpt-6-2026-12-15`, 41건 전수 교차 검증: 채택 40 · 부분채택 1 · 기각 0)** 반영 완료.

---

## 1. 핵심 결함 & 악용 버그 패치 총괄 (1차 10건 + 2차 외부 감사 핵심 15건)

| # | 영역 | 적발된 헛점 / 악용 버그 | 확정 수정안 & 코드/문서 적용 상태 |
|---:|---|---|---|
| **1** | **암호학 시드 커밋 (`ISSUE-001`)** | `seed ^ 0xA5A5...` 가역 XOR로 0턴에 괴도 K 출발역 복원 가능 | **✅ `Classic1983RuleSet.swift` + `GameModels.swift`**: `CryptoKit` SHA-256(`matchId\|cityId\|rulesHash\|seed\|256-bit CSPRNG nonce`) + 사후 `verifySeedCommitment` + 운영용 `randomOperationalSeed()` 분리 |
| **2** | **자유 순서 기회 소실 (`ISSUE-002`)** | `policeFlexibleTurn`이 초기 `movable`만 저장해 D2 이동 후 열리는 D1 차례 소실 | **✅ `Classic1983RuleSet.swift`**: 미이동 전체(`unmoved`) 보관 + 매 이동 후 동적 재평가(`movablePoliceUnitIndices`) + 위상 정렬 연쇄 및 순환 계획 거부(`cyclicSquadStagingPlan`) |
| **3** | **급행 2연속 HUD 유출 (`ISSUE-003`)** | HTML 프로토타입이 비노출 급행 1스텝 후 380ms간 형사 HUD에 비밀 역 노출 | **✅ `bokki-train-playable.html` + `Classic1983RuleSet.publicTurnBanner`**: 공개 `travelLog`의 `revealedNode`만 허용, 비노출 시 `'급행 2연속 이동 중'` 고정 |
| **4** | **Apple Watch TN3135 제약 (`ISSUE-004`)** | 일반 watchOS 앱의 직접 Bonjour 탐색·WebSocket은 Apple TN3135 제한에 저촉 | **✅ §3 아키텍처 개정 + `Package.swift` `.watchOS(.v10)`**: **페어링 iPhone 비밀 판정기(`WCSession`↔Watch) + 인증 iPhone→iPad Bonjour TLS 공개 투영** (Stage 4 온라인은 Watch HTTPS REST 허용) |
| **5** | **사람 랭크 봇 통과 (`ISSUE-005`)** | `isAllowedInHumanRanked`가 무료 로컬 APEX 봇을 통과시킴 | **✅ `SeatController.swift`**: 전 좌석 인증 `.human` + 진영 간 다른 `playerId` 필수 + 랭크 중도 AI 대행 차단 |
| **6** | **Mirror 시작점 노출 (`ISSUE-006`)** | 양 Leg 동일 괴도 시작점은 Leg 1 괴도 유저에게 Leg 2 정답을 미리 노출 | **✅ `02-ONLINE-ARCHITECTURE.md` §5.2**: 동일 경찰 배치 + 동급 난도 밴드, **Leg별 독립 비밀 괴도 시드 & 개별 SHA-256 커밋**, 양 Leg 완료 후 일괄 복기 공개 |
| **7** | **StoreKit 2 경계·복원 (`ISSUE-007/008/027`)** | `nil`/Sandbox `"1.0"`/가격 전환 경계 오분류, 구독 권리의 영구 소유 오염, Stage 4 부산 단독 30일 오지급 | **✅ `ReleasePhasePolicy.swift`**: `AppAcquisitionStatus`(`verifiedBuild`/`sandbox`/`pending`/`invalid`), `verifiedPaidAppLedgerOverride`, `PermanentFeatureOwnership` 정규화, 영구 vs 기간 권리 분리, 30일 보상은 컷오프 이전 S1~S2 적격 서포터 한정 |
| **8** | **환불 소비정보 동의 (`ISSUE-009`)** | 사용자 동의 없는 `CONSUMPTION_REQUEST` 자동 전송 및 거절 확정 문구 | **✅ `03-MONETIZATION` §5.1**: ATT와 분리된 목적별 명시적 동의 시에만 12시간 내 제공, 미동의·철회 시 API 미호출 |
| **9** | **IP 노출 문자열 (`ISSUE-010`)** | 튜토리얼·HTML에 `Mr. X`/`괴도 X`/`블랙티켓`/`보비` 잔존 | **✅ 전수 제거 + `Tools/check-ip-compliance.py`**: 한/영 금지어 자동 CI 스캔 **0건** 달성 |
| **10** | **오디오 3-스템 버스 덮어쓰기 (`ISSUE-025`)** | 3개 `AVAudioPlayerNode`를 단일 입력 `AVAudioUnitEQ`에 연결해 앞 2개 단절 + 메인 스레드 SFX 읽기 | **✅ `BOKKIAudioEngine.swift`**: 전용 `musicSubmix = AVAudioMixerNode()` 삽입(`3입력→EQ→mainMixer`), 2-세그먼트 무끊김 스트리밍, 메인 디스크 읽기 0, `shouldResume` 인터럽트 복구 |
| **11** | **변칙 룰 암흑 간격 & 미연결 (`ISSUE-017/018`)** | `removeRevealSlot(8)`(3→13 간격 10) 통과, `corridor(1)+(2)` 중복 채점, 엔진 미실행 | **✅ `RuleMutationDSL.swift` + `Classic1983RuleSet.swift`**: 정규 파이프라인(길이→일정→개별→최종 간격 `≤9` & 과다노출 차단→효과 키별 채점→`rulesHash`) + 엔진·AI 프롬프트 직접 실행 연결 |
| **12** | **양자 퍼즐·APEX·비트셋 (`ISSUE-015/016/024`)** | 양자 오라클 순간이동 허용, APEX `mate2` `2x`/단일유닛 충돌 미검증, `FastCityGraph` ID≥256 손실 | **✅ `DeductionEngine` / `DetectiveAISolver` / `MrXAISolver` / `FastCityGraph`**: 합법 이동 재생 양자 검증, `doubleMove==0`+이분 매칭 Mate-2, 동적 `pub.revealSlots`, 밀집 `0..<N` 리매핑 |
| **13** | **AI 메모리·레이스·Egress (`ISSUE-019/020/021/039`)** | 무제한 JSON·`Int.max` 오버플로우·동일 리플레이 파밍·10초 대행 후 늦은 `moveIndex` 오적용 | **✅ `AIStrategyMemory` + `SeatController` + Doc `12`**: `64 KiB`/12건 스트리밍 디코딩·포화 카운터·`matchId` 중복 차단·외부 기억 태그화 + `TurnDecisionEnvelope` + 승인 목적지 전용 Egress 프록시 |

---

## 2. 확정 4단계(5밴드) 상용화 출시 로드맵 (`무료 → 무료+IAP → 유료 앱 → 월정액`)

| 단계 | 버전 · **`CFBundleVersion`** | 앱 기본가 | 핵심 신규 콘텐츠 & 과금 구조 | 기존 유저 보호 (`ReleasePhasePolicy`) |
|---|---|---:|---|---|
| **Stage 1** | **`v1.0`** (`1000–1999`) | **무료 (₩0)** | **Zero-Ads · IAP 0 · 상점 비노출** · 대구 100역 + 사건 0호 1분 튜토리얼 + **무료 `Lv.1~6 APEX`** + 로컬 원탁/Watch v1 + 한/영 | 대구 무료 영구 보존 (신규 순수 `BOKKIApp` 타깃) |
| **Stage 2a** | **`v1.5`** (`2000–2499`) | **무료 (₩0)** | **무료 + IAP**: 전국 도시팩 · 스킨/8-Bit OST · **유료 BYO-A 전용 커넥터 (`₩3,300`, 무키 심사 데모 포함 · 관리형 크레딧 미운영)** + AI 변칙 사건전 *(소모성 전술 아이템 영구 폐지!)* | 무료 업데이트 · 모든 영구 구매 정규화 복원 |
| **Stage 2b** | **`v1.6`** (`2500–2999`) | **무료 (₩0)** | **Brain Lab 선출시** (`pack.brainlab ₩3,300` / 부산 보유자 업그레이드 `₩2,200`) | 컷오프 이전 적격 서포터(`부산+지정 확장팩` 또는 `올-코리아`)에게 Brain Lab 자동 무료 |
| **Stage 3** | **`v2.0`** (`3000–3999`) | **유료 앱 ₩4,400** *(Manual Release)* | 신규 유료 구매 시 **대구 + 부산 + Brain Lab + 12보스** 영구 포함 *(선택 확장팩·BYO-A 커넥터는 별도 고지)* | Stage 1~2 무료 업데이트 + 경계 전환 구제 원장(`verifiedPaidAppLedgerOverride`) 병행 |
| **Stage 4** | **`v3.0`** (`4000+`) | **무료 복귀 (₩0)** + **월 ₩1,100** | **온라인 패스 (`₩1,100/월 · ₩9,900/연 · 7일 체험`)**: Cloudflare DO 치팅 0% PvP · 독립시드 Mirror 랭크 · 비동기 24h(Inbox+선택 Live Activity) · 주간 30인 리그 · 구독 중 전 도시+**BYO-A 무제한** *(서버 LLM 원가 ₩0)* | Stage 3 구매자 오프라인 영구 보존 + **서버 검증 90일 무료 패스** · 적격 S1~S2 서포터 **30일 무료** (`max` 1회) |

---

## 3. iPhone · iPad · Apple Watch 3대 Apple 생태계 연계 아키텍처 (`TN3135` & `ActivityKit` 준수)

### 3.1 기기별 레이아웃 & 조작 기준
- **📱 iPhone (`393×852pt`)**: 상단 44pt 슬림 HUD + 단일 우선순위 토스트 + **합법 후보 우선 44pt 충돌 시 `2× Radial Loupe` & 하단 목록**(`#20→#21/#23`, `#49→#7/#86` 회귀 검증) + 엄지 존 하단 124pt 독 + Stage 1 순수 무료 홈(상점 0).
- **📲 iPad (`1194×834pt` 가로 · Split View · 평면 원탁)**:
  - `≥679pt`: 68% 픽셀 맵 / 32% 상시 인스펙터 (`≤678pt` 가용폭 시 단일 열 자동 전환).
  - **카페 원탁 모드 (2~6인)**: 180° 대칭 UI. **Watch 연동 시 페어링된 iPhone이 비밀 판정 주체**이며 iPad는 오직 공개 투영만 수신(연결 끊김 시 iPad 비밀 화면 자동 개방 금지!). Watch/iPhone 미연결 단독 원탁은 사전 한계 고지 후 **단일 손가락 400ms Hold-to-Peek**(손 떼기·취소·멀티터치·회전·백그라운드 즉시 잠금 + 지도 중심/선택/VoiceOver 초점 초기화).
- **⌚ Apple Watch (`205×251px` 컴패니언 — Apple TN3135 완전 준수)**:
  1. **🕵️ 비밀 손목 바이저 (`Secret Wrist Visor`)**:
     - **Stage 1–3 오프라인/로컬**: watchOS의 직접 Bonjour 탐색·WebSocket 제한(Apple TN3135)을 준수해, **페어링된 iPhone이 비밀 판정 주체**로서 Watch와는 **`WCSession`**으로 통신하고, iPad 원탁과는 **인증된 iPhone↔iPad 로컬 Bonjour TLS(일회 확인 코드)**로 공개 투영만 중계합니다.
     - **Stage 4 온라인**: Watch에서 표준 **HTTPS REST (`URLSession`)** 턴 제출 또는 iPhone 중계 선택 지원.
     - **절대 프라이버시 (`ISSUE-033`)**: 손목 내림(`@Environment(\.isLuminanceReduced)`)·비활성·백그라운드 시 CSS 블러가 아니라 **민감 좌표 뷰를 UI 트리에서 즉시 완전 제거**하고 Crown/확정 입력 잠금. 전송 시 `대기(Sending) → iPhone ACK 확인 / 재시도` 상태 명확 분리.
  2. **💓 역할별 Taptic 심박 레이더**: 괴도 K 1홉 초근접 시 선택형 2연타 진동 1회(좌표 미노출); 형사 Watch는 오직 공개 이벤트(목격·열감지)만 수신.
  3. **⏱️ 비동기 턴 컴플리케이션 & 받은편지함 (`ISSUE-037`)**: Apple ActivityKit 8시간 수명 한계를 준수해 **24시간 비동기 턴은 앱 내 Inbox + 기한 타임라인**을 기준으로 두고, 마감 구간/선택 경기에만 Live Activity 활성화. 컴플리케이션은 로컬 기한·공개 슬롯만 표시(미검증 배터리/일 50회 보장 문구 삭제).
  4. **⚡ 오프라인 15초 플래시 추리**: 7일치 퍼즐(버전·갱신일 표기)을 `updateApplicationContext`로 캐싱해 지하철에서도 1탭 스트릭 유지.

---

## 4. 게임성 고도화 & 극한 모드 경계 규칙 확정 (`ISSUE-039`, `ISSUE-040`)

1. **독립 시드 `Duplicate Mirror` 검거 턴 타이브레이커**: 동일 경찰 배치·동급 난도 밴드에서 더 빠른 턴에 검거한 쪽 승리(양 Leg 완료 후 일괄 복기).
2. **아날로그 3색 분필판 (`Suspect / Cut-Off / Corridor Watch`)**: `Lv.3~6` 레이더 OFF에서 수동 마킹 → 경기 후 F1 채점 연계.
3. **`막차 종료(21턴 지하철 중단)` 경계 규칙 (`ISSUE-040`)**: 1턴 시작 예고 + **20슬롯 재알림** + 21슬롯 진입 직전 잔여 지하철 티켓 `1:1 택시` 자동 환전. **급행 2연속 2스텝 사전검증 시에도 19→20→21 및 20→21→22 구간에 환전·지하철 중단을 선반영**해 검증과 실행 100% 일치.
4. **`이중 괴도전` 충돌 우선순위 (`ISSUE-040`)**: `용의자 A/B` 익명 로그 ID와 실제 역할 이력 분리. **같은 역에 본체·공범이 겹친 상태에서 검거 시 본체 검거 최우선**, `코트 스왑(정체 교환)`은 비점유 역에서 1회 한정, 동시 검거 시 `버너폰` 중복 발동 0%.
5. **멀티 AI 협동 3초 대조안 회의 (`ISSUE-039`)**: 동일 목적지 중복 대신 **`환승 허브 봉쇄` vs `회랑/다음 목격 대비`** 두 대조안을 제시하고, 3초 무응답 시 기본 추천안 하이라이트 자동 실행 후 경기 종료 시 두 선택의 결과 비교 리포트 제공. 숙적 메모리는 `matchId` 중복 학습 차단 + 최근 10판 반증 감쇠 적용.
