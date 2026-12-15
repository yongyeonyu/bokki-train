# Antigravity 반영 명세 · 2026-12-15

경로는 저장소 루트 기준이며 숫자는 감사 당시 1부터 센 줄이다. P0은 해당 기능을 출하하기 전에 해결한다. 001–004·010은 기본 게임 또는 기기 통합, 005–006은 랭크, 007은 가격 전환, 008–009는 IAP 적용 시점의 차단 조건이다. 후속 분석의 세 자리 번호는 아래 ISSUE 번호와 같다. 숫자로 제시한 새 제한은 검증용 초기 제안이다.

### [ISSUE-001] 공개 시드 약속값의 비밀성
- **심각도**: P0 (출시 차단)
- **영역**: Code/Security
- **대상 파일**: `Packages/BOKKIKit/Sources/BOKKICore/Classic1983RuleSet.swift` (L19–26,64) · `Packages/BOKKIKit/Sources/BOKKICore/GameModels.swift` (L135,235–244,289–300) · `docs/master-plan/01-BRAIN-GAME-DESIGN.md` (L24,48)
- **현재 문제 & 근거**: newGame의 공개 약속값은 고정 상수와 시드의 가역 연산이다. 기본 시드도 1983으로 반복된다.
- **제안 수정안 (Before → After)**: 운영용 비밀 난수와 테스트용 시드 분리 → 매치·규칙 해시·난수·별도 256비트 nonce의 정규 인코딩을 SHA-256으로 커밋하고 종료 후 검증. 셔플은 균등 추출.
- **검증 방법 (Test / DoD)**: 동일 설정 반복 시 약속값 다양성, 종료 검증 성공과 변조 실패, 공개 DTO 내 시드 부재
- **Antigravity 판정 (비워둘 것)**: [ ] 채택 / [ ] 부분채택 / [ ] 기각 — 사유:

### [ISSUE-002] 자유 순서에서 막힌 말의 해당 라운드 기회 소실
- **심각도**: P0 (출시 차단)
- **영역**: Gameplay
- **대상 파일**: `Packages/BOKKIKit/Sources/BOKKICore/Classic1983RuleSet.swift` (L287–291,335–347,422–448) · `Packages/BOKKIKit/Sources/BOKKIPlaytestCLI/main.swift` (L146–153)
- **현재 문제 & 근거**: D1의 유일 출구 B에 D2가 있고 D2는 C로 이동 가능하다. movable에 D2만 보관해 C 이동 뒤 D1을 건너뛴다.
- **제안 수정안 (Before → After)**: 미이동 전체와 현재 합법 집합 분리 → 매 이동 후 전체 미이동분 재평가. 계획·CLI도 현재 가능분에서만 선택.
- **검증 방법 (Test / DoD)**: A→B→C 연쇄와 세 말 연쇄 모두 완료, 완전 순환 거부, 전원 정지 1회 종결
- **Antigravity 판정 (비워둘 것)**: [ ] 채택 / [ ] 부분채택 / [ ] 기각 — 사유:

### [ISSUE-003] 급행 중간 역이 형사 HUD에 노출
- **심각도**: P0 (출시 차단)
- **영역**: Code/Security
- **대상 파일**: `preview/bokki-train-playable.html` (L1331–1336,2318–2323) · `Packages/BOKKIKit/Sources/BOKKICore/Classic1983RuleSet.swift` (L234–246)
- **현재 문제 & 근거**: 형사 플레이 중 AI가 비노출 첫 걸음으로 급행을 쓰면 다음 호출까지 380ms 동안 상태 문구에 실제 역이 들어간다.
- **제안 수정안 (Before → After)**: 공통 문자열에 비밀 좌표 삽입 → 공개 로그의 해당 슬롯 revealedNode만 허용하고 미공개 시 ‘급행 이동 중’ 표시.
- **검증 방법 (Test / DoD)**: 1→2→3과 2→3→4에서 두 언어의 매 프레임·낭독 트리 검사
- **Antigravity 판정 (비워둘 것)**: [ ] 채택 / [ ] 부분채택 / [ ] 기각 — 사유:

### [ISSUE-004] iPad 바이저 통신 전제 불성립
- **심각도**: P0 (출시 차단)
- **영역**: UX/Watch
- **대상 파일**: `docs/master-plan/15-APPLE-WATCH-AND-EXPERT-AUDIT-FIXES.md` (L18,50–53) · `docs/AI-HANDOFF-MASTER-SPEC-FOR-EXTERNAL-REVIEW.md` (L77,114,122)
- **현재 문제 & 근거**: 일반 게임 Watch가 직접 Bonjour 탐색 또는 WebSocket을 쓴다는 전제는 Apple TN3135의 제한에 걸린다. 공개 전용 iPad 외에 오프라인 판정 주체도 없다.
- **제안 수정안 (Before → After)**: 직결 → v1은 페어링된 iPhone이 비밀 판정하고 WCSession으로 Watch 연결. iPad에는 인증된 iPhone 중계로 공개 투영만 전달. v3은 HTTPS 턴 요청 가능.
- **검증 방법 (Test / DoD)**: 출시용 실기기에서 iPhone 유무·잠금·Wi-Fi 변경·중계 종료 확인. 중계 없이 공개 전용 세션은 일시정지
- **Antigravity 판정 (비워둘 것)**: [ ] 채택 / [ ] 부분채택 / [ ] 기각 — 사유:

### [ISSUE-005] 사람 랭크에 로컬 AI 통과
- **심각도**: P0 (출시 차단)
- **영역**: Code/Security
- **대상 파일**: `Packages/BOKKIKit/Sources/BOKKICore/SeatController.swift` (L151–175) · `Packages/BOKKIKit/Tests/BOKKIKitTests/SeatControllerTests.swift` (L8–16) · `docs/master-plan/12-AI-VS-HUMAN-AGENT-ARENA.md` (L203–206)
- **현재 문제 & 근거**: isAllowedInHumanRanked가 유료 여부만 본다. 무료 봇 포함 테스트도 true를 기대한다.
- **제안 수정안 (Before → After)**: 무료 여부 → 전 좌석 사람 인증 및 랭크 모드 고정. 서버에서 교체·힌트 요청도 재검사하고 대행 승격 불허.
- **검증 방법 (Test / DoD)**: 무료 APEX·유료 AI·중도 대행 모두 거부, 정상 사람전 허용
- **Antigravity 판정 (비워둘 것)**: [ ] 채택 / [ ] 부분채택 / [ ] 기각 — 사유:

### [ISSUE-006] Mirror 동일 배치로 반대편 시작점 노출
- **심각도**: P0 (출시 차단)
- **영역**: Gameplay
- **대상 파일**: `docs/master-plan/02-ONLINE-ARCHITECTURE.md` (L112–126,194–203) · `docs/master-plan/15-APPLE-WATCH-AND-EXPERT-AUDIT-FIXES.md` (L66)
- **현재 문제 & 근거**: 양 레그에서 같은 배치를 쓰면 본인이 아는 K 출발점이 상대 레그의 정답이다. 순차 진행도 마찬가지다.
- **제안 수정안 (Before → After)**: 동일 배치 → 경찰 배치와 난도 구간을 맞춘 독립 비밀 추첨. 레그별 커밋, 양쪽 종료 후 일괄 복기.
- **검증 방법 (Test / DoD)**: 한 레그의 비밀을 알아도 다른 레그 후보가 단일 역으로 줄지 않고 선종료 복기 금지
- **Antigravity 판정 (비워둘 것)**: [ ] 채택 / [ ] 부분채택 / [ ] 기각 — 사유:

### [ISSUE-007] 유료 앱 획득과 빌드 대역 혼동
- **심각도**: P0 (출시 차단)
- **영역**: Monetization/AppStore
- **대상 파일**: `Packages/BOKKIKit/Sources/BOKKICore/ReleasePhasePolicy.swift` (L43–57,90–105,145–151) · `docs/AI-HANDOFF-MASTER-SPEC-FOR-EXTERNAL-REVIEW.md` (L121–122) · `docs/master-plan/15-APPLE-WATCH-AND-EXPERT-AUDIT-FIXES.md` (L12,34–35)
- **현재 문제 & 근거**: 2999가 유료 전환 직후 배포 중이거나 3000이 무료일 때 원결제와 권한이 달라진다. nil은 신규, 1.0은 파운더로 분류된다.
- **제안 수정안 (Before → After)**: 빌드 단독 추정 → 검증된 최초 거래와 스토어별 전환 기록, 예외 구제 원장 결합. 미확인은 pending, 기존 검증 권리 보존.
- **검증 방법 (Test / DoD)**: 999·1000·1999·2000·2499·2500·2999·3000·3999·4000·nil·비정상 및 전환 경계 재설치 표 대조
- **Antigravity 판정 (비워둘 것)**: [ ] 채택 / [ ] 부분채택 / [ ] 기각 — 사유:

### [ISSUE-008] 업그레이드 SKU 복원 누락
- **심각도**: P0 (출시 차단)
- **영역**: Monetization/AppStore
- **대상 파일**: `Packages/BOKKIKit/Sources/BOKKICore/ReleasePhasePolicy.swift` (L28–31,107–141) · `Packages/BOKKIKit/Tests/BOKKIKitTests/FanFeaturesAndReleaseTests.swift` (L54–116)
- **현재 문제 & 근거**: 올코리아 업그레이드는 소유 검사에서 빠진다. Brain Lab 할인도 부산+기타로 우연히 통과하며 후기 코호트에서는 빠진다.
- **제안 수정안 (Before → After)**: 기본 SKU만 확인 → 기본·업그레이드 각각 동일 영구 기능으로 정규화 후 증정과 구매 가능 여부 재계산.
- **검증 방법 (Test / DoD)**: 4000+ 부산+Brain Lab 할인, 3000+전국 할인 복원, 재구매 CTA 0개
- **Antigravity 판정 (비워둘 것)**: [ ] 채택 / [ ] 부분채택 / [ ] 기각 — 사유:

### [ISSUE-009] 환불 소비정보 무조건 전송 지시
- **심각도**: P0 (출시 차단)
- **영역**: Monetization/AppStore
- **대상 파일**: `docs/master-plan/03-MONETIZATION-PAYMENT-SYSTEM.md` (L210–214) · `docs/master-plan/11-PHASE-BY-PHASE-COMPLETE-SPEC.md` (L145)
- **현재 문제 & 근거**: 동의 없이 이용 이력 자동 전송을 지시하고 환불 거절을 확정한다.
- **제안 수정안 (Before → After)**: 자동 응답 → 목적별 유효 동의가 있는 경우에만 현행 API로 12시간 이내 소비정보 제공. 거절·철회 시 제공 생략, 알림 수신 ACK와 구분.
- **검증 방법 (Test / DoD)**: 미동의·철회 요청에서 소비 API 호출 0, 동의 건 중복 1회, 심사 결과 별도 반영
- **Antigravity 판정 (비워둘 것)**: [ ] 채택 / [ ] 부분채택 / [ ] 기각 — 사유:

### [ISSUE-010] 실제 노출 문자열이 IP 검사를 우회
- **심각도**: P0 (출시 차단)
- **영역**: IP/Legal
- **대상 파일**: `docs/master-plan/13-IP-COMPLIANCE-AND-TERMINOLOGY-CLEANUP.md` (L21–43,58–76) · `Packages/BOKKIKit/Sources/BOKKICore/TutorialScenario.swift` (L243,258–271,294–295) · `preview/bokki-train-playable.html` (L248,565–588,880–883) · `docs/master-plan/05-STRATEGY-AND-ASSET-BIBLE.md` (L66–72)
- **현재 문제 & 근거**: 첫 코치·역할 선택·커튼에서 폐기한 명칭이 보인다. 예시 CI는 Swift·HTML·한국어를 빠뜨린다.
- **제안 수정안 (Before → After)**: 일부 경로 영문 검색 → 6개 표준 쌍을 리소스화하고 Swift 리터럴·HTML·스토어·OCR·접근성 라벨까지 한영 검사.
- **검증 방법 (Test / DoD)**: ko/en 모든 역할 플레이에서 잔재 0, 입력 파일 누락도 CI 실패
- **Antigravity 판정 (비워둘 것)**: [ ] 채택 / [ ] 부분채택 / [ ] 기각 — 사유:

### [ISSUE-011] 가격표와 스프린트 역전
- **심각도**: P1 (핵심 보완)
- **영역**: Doc-Drift
- **대상 파일**: `docs/master-plan/00-MASTER-PLAN.md` (L10,19,179–205) · `docs/master-plan/03-MONETIZATION-PAYMENT-SYSTEM.md` (L4–7) · `docs/master-plan/06-FAN-VOICE-AND-PHASED-RELEASE.md` (L4,42–48,99–106) · `docs/master-plan/09-FREE-AUDIO-AND-ASSET-SOURCING-PLAN.md` (L115–117,186–189) · `docs/master-plan/11-PHASE-BY-PHASE-COMPLETE-SPEC.md` (L17–27,52–53,86–123,178–181) · `docs/master-plan/12-AI-VS-HUMAN-AGENT-ARENA.md` (L193–196,217–220) · `docs/master-plan/14-ULTIMATE-EXPERIENCE-APP-AND-AI-MAXIMIZATION.md` (L110–113) · `docs/master-plan/15-APPLE-WATCH-AND-EXPERT-AUDIT-FIXES.md` (L31–35)
- **현재 문제 & 근거**: 11의 표지대로 진행하면 본문에서 v1.5를 유료로 심사 제출하게 된다. 06은 폐기 안내가 있지만 옛 도표가 남았다.
- **제안 수정안 (Before → After)**: 중복 일정 → 15 §2와 H 98–102를 기준으로 2a·2b까지 한 표로 생성하고 이전 예시는 참조 제외.
- **검증 방법 (Test / DoD)**: 모든 현행 도표에서 2000 무료 IAP, 2500 Brain Lab, 3000 유료, 4000 무료+구독 일치
- **Antigravity 판정 (비워둘 것)**: [ ] 채택 / [ ] 부분채택 / [ ] 기각 — 사유:

### [ISSUE-012] 전술 상품과 구 프로젝트 광고 연결
- **심각도**: P1 (핵심 보완)
- **영역**: Doc-Drift
- **대상 파일**: `docs/bokki-train-architecture.md` (L158–168,176–179) · `docs/master-plan/03-MONETIZATION-PAYMENT-SYSTEM.md` (L19–25,71–80,161–170,212) · `docs/master-plan/02-ONLINE-ARCHITECTURE.md` (L95) · `TaptionTrain.xcodeproj/project.pbxproj` (L12–22,44) · `docs/AI-HANDOFF-MASTER-SPEC-FOR-EXTERNAL-REVIEW.md` (L111)
- **현재 문제 & 근거**: 옛 타깃에 GoogleMobileAds가 연결되고 전술 지갑과 허용 플래그도 설계에 남았다. 신규 타깃 오염 위험이다.
- **제안 수정안 (Before → After)**: 기존 타깃 재사용 → 별도 BOKKIApp에 필요한 모듈만 연결. 전술 SKU·서버 필드 폐기, 관리형 AI 좌석 원장 분리.
- **검증 방법 (Test / DoD)**: v1 아카이브 광고 SDK·광고 요청·상점 진입 0, 모든 버전 전술 상품 0
- **Antigravity 판정 (비워둘 것)**: [ ] 채택 / [ ] 부분채택 / [ ] 기각 — 사유:

### [ISSUE-013] 인원표와 판본 증빙 불일치
- **심각도**: P1 (핵심 보완)
- **영역**: Gameplay
- **대상 파일**: `docs/master-plan/01-BRAIN-GAME-DESIGN.md` (L26–35) · `docs/master-plan/04-BENCHMARK-AND-FUN-DESIGN.md` (L10–15) · `Packages/BOKKIKit/Sources/BOKKICore/GameModels.swift` (L230–266) · `Packages/BOKKIKit/Sources/BOKKICore/Classic1983RuleSet.swift` (L11–16,58)
- **현재 문제 & 근거**: 3인 프리셋의 형사와 암행은 각각 2인데 표에는 3~5로 기재된다. 7인 입력도 6인 구성이 된다.
- **제안 수정안 (Before → After)**: 범용 clamp → 공식 생성기 2…6만 허용하고 교육·실험 별도 생성. 판본·페이지와 승인한 인원표 연결.
- **검증 방법 (Test / DoD)**: 인원별 말·지갑 스냅샷 5개, 1·7 거부, 판본 근거 검수
- **Antigravity 판정 (비워둘 것)**: [ ] 채택 / [ ] 부분채택 / [ ] 기각 — 사유:

### [ISSUE-014] 형사 수별 난도 분리 필요
- **심각도**: P1 (핵심 보완)
- **영역**: Gameplay
- **대상 파일**: `preview/bokki-train-playable.html` (L238–248) · `docs/master-plan/01-BRAIN-GAME-DESIGN.md` (L175) · `docs/master-plan/04-BENCHMARK-AND-FUN-DESIGN.md` (L24) · `docs/master-plan/07-DIFFICULTY-5TIER-PLAYTEST-BIBLE.md` (L39–56,84–94) · `Packages/BOKKIKit/Sources/BOKKIPlaytestCLI/main.swift` (L48–53,207–231) · `Packages/BOKKIKit/Sources/BOKKIAI/DifficultyProfiles.swift` (L89–112)
- **현재 문제 & 근거**: 300판씩 고정 순서 APEX 동급에서 4D 46%, 5D 63%다. 낮은 단계에서는 레이더와 순서도 동시에 바뀐다.
- **제안 수정안 (Before → After)**: 단일 승률 → 4D 기본 경쟁, 5D는 별도 전적. 동일 시드에서 조력과 순서를 따로 변화시키고 6단계 양측 평가.
- **검증 방법 (Test / DoD)**: 새 빌드 4D·5D 각 1000시드, 승률 구간·첫 노출 검거·고립률·역할별 재도전 기록
- **Antigravity 판정 (비워둘 것)**: [ ] 채택 / [ ] 부분채택 / [ ] 기각 — 사유:

### [ISSUE-015] 양자 퍼즐이 불법 포위도 인증
- **심각도**: P1 (핵심 보완)
- **영역**: Gameplay
- **대상 파일**: `Packages/BOKKIKit/Sources/BOKKIDeduction/DeductionEngine.swift` (L301–332) · `Packages/BOKKIKit/Tests/BOKKIKitTests/DeductionAndCityTests.swift` (L59–87) · `preview/bokki-train-playable.html` (L887–897)
- **현재 문제 & 근거**: 초기 경찰이 빈 집합이고 경로 길이는 min으로 잘린다. 테스트는 모든 이웃을 동시에 점유한 집합만 준다.
- **제안 수정안 (Before → After)**: 위치 집합 소거 → 초기 점유·지갑·순서가 있는 합법 명령 재생 뒤 분기 소거. 길이 불일치 거부.
- **검증 방법 (Test / DoD)**: 첫 턴 기존 점유 진입 불가, 순간이동 거부, 60문제 모두 1·2턴 불가 및 3턴 해법 증명
- **Antigravity 판정 (비워둘 것)**: [ ] 채택 / [ ] 부분채택 / [ ] 기각 — 사유:

### [ISSUE-016] APEX 확정 검거 과대평가
- **심각도**: P1 (핵심 보완)
- **영역**: Gameplay
- **대상 파일**: `Packages/BOKKIKit/Sources/BOKKIAI/DetectiveAISolver.swift` (L553–608) · `Packages/BOKKIKit/Sources/BOKKIAI/MrXAISolver.swift` (L30,92,167,234,361,394) · `docs/master-plan/15-APPLE-WATCH-AND-EXPERT-AUDIT-FIXES.md` (L21)
- **현재 문제 & 근거**: 한 홉 출구 커버 보너스가 남은 급행과 숨은 목적지별 상충 응수를 증명하지 않는다. 양 솔버가 기본 그래프 노출표를 본다.
- **제안 수정안 (Before → After)**: 65점 확정 보너스 → 정보 집합별 공통 합법 응수 증명 때만 적용. 나머지는 범위 점수로 제한하고 유효 노출표 참조.
- **검증 방법 (Test / DoD)**: 한 홉 전부 커버·두 홉 탈출 가능 보드에서 확정 표시 0, 이동한 노출표에 일치
- **Antigravity 판정 (비워둘 것)**: [ ] 채택 / [ ] 부분채택 / [ ] 기각 — 사유:

### [ISSUE-017] 변칙 합성 후 암흑 간격 위반
- **심각도**: P1 (핵심 보완)
- **영역**: Gameplay
- **대상 파일**: `Packages/BOKKIKit/Sources/BOKKICore/RuleMutationDSL.swift` (L148–157,189–232,251–254,274–285) · `Packages/BOKKIKit/Tests/BOKKIKitTests/SeatControllerTests.swift` (L122–206)
- **현재 문제 & 근거**: 기본 8번 노출만 제거하면 -2라 통과하지만 3→13 사이 간격은 10이다. 회랑 허용 1·2도 결과는 max인데 점수는 누적된다.
- **제안 수정안 (Before → After)**: 중간 검사 → 길이 확정 후 일정·증감 정규화, 양 끝 포함 최종 간격 ≤9, 효과 키별 1회 채점.
- **검증 방법 (Test / DoD)**: 8 제거 거부, 중복 의미 거부, 순열별 동일 결과, 24회 전부 노출 같은 극단 별도 반려
- **Antigravity 판정 (비워둘 것)**: [ ] 채택 / [ ] 부분채택 / [ ] 기각 — 사유:

### [ISSUE-018] 변칙 규칙이 실행기에 미연결
- **심각도**: P1 (핵심 보완)
- **영역**: Code/Security
- **대상 파일**: `Packages/BOKKIKit/Sources/BOKKICore/RuleMutationDSL.swift` (L286–299) · `Packages/BOKKIKit/Sources/BOKKICore/Classic1983RuleSet.swift` (L50–59,126,295–316) · `Packages/BOKKIKit/Sources/BOKKICore/AIStrategyMemory.swift` (L298–310)
- **현재 문제 & 근거**: 전달 제거를 컴파일해도 applyPoliceMove는 항상 지갑에 더한다. 회랑·급행·프롬프트도 별도 기준이다.
- **제안 수정안 (Before → After)**: 독립 반환값 → 유효 규칙 해시를 매치에 고정해 명령 생성·검증·AI·리플레이·프롬프트에 주입. 클래식은 고정 정책.
- **검증 방법 (Test / DoD)**: 전달 제거 시 별도 소각 계정으로 보존, 같은 이벤트 재생 해시 일치
- **Antigravity 판정 (비워둘 것)**: [ ] 채택 / [ ] 부분채택 / [ ] 기각 — 사유:

### [ISSUE-019] 숙적 저장소의 수치·문장 신뢰
- **심각도**: P1 (핵심 보완)
- **영역**: Code/Security
- **대상 파일**: `Packages/BOKKIKit/Sources/BOKKICore/AIStrategyMemory.swift` (L54–63,178–199,219–244,310–321) · `docs/master-plan/15-APPLE-WATCH-AND-EXPERT-AUDIT-FIXES.md` (L15)
- **현재 문제 & 근거**: 배열 전체 디코드 후 절단하며 횟수 상한이 없어 masteryLevel 덧셈 경계 오류가 가능하다. XML 안에 자유 문장이 남는다.
- **제안 수정안 (Before → After)**: 무제한 입력 → 64KiB·12건 선검사, 횟수 0…100만 포화, 승수≤판수. 외부 기억은 검토한 태그로만 변환해 데이터 채널에 둔다.
- **검증 방법 (Test / DoD)**: 경계값·초과 배열·제어문자·자연어 지시 표본이 시스템 지침과 로컬 전적을 변경하지 못함
- **Antigravity 판정 (비워둘 것)**: [ ] 채택 / [ ] 부분채택 / [ ] 기각 — 사유:

### [ISSUE-020] 늦은 AI 응답의 잘못된 수 적용
- **심각도**: P1 (핵심 보완)
- **영역**: Code/Security
- **대상 파일**: `Packages/BOKKIKit/Sources/BOKKICore/SeatController.swift` (L169–174,189–203) · `docs/master-plan/12-AI-VS-HUMAN-AGENT-ARENA.md` (L89–95) · `docs/AI-HANDOFF-MASTER-SPEC-FOR-EXTERNAL-REVIEW.md` (L65)
- **현재 문제 & 근거**: 대행 후 새 합법수 배열 길이가 같으면 이전 moveIndex도 범위 검사를 통과한다.
- **제안 수정안 (Before → After)**: 인덱스 단독 → match·seat·세대·seq·정렬 목록 해시·만료에 묶고 한 턴 한 번만 승인.
- **검증 방법 (Test / DoD)**: 10초 경계에서 응답과 대행 순서 교환, 커밋 1회, 공개 무전은 허용 코드만
- **Antigravity 판정 (비워둘 것)**: [ ] 채택 / [ ] 부분채택 / [ ] 기각 — 사유:

### [ISSUE-021] 외부 에이전트 통신 경계 미정
- **심각도**: P1 (핵심 보완)
- **영역**: Code/Security
- **대상 파일**: `docs/master-plan/12-AI-VS-HUMAN-AGENT-ARENA.md` (L43–60,207–212) · `docs/master-plan/15-APPLE-WATCH-AND-EXPERT-AUDIT-FIXES.md` (L19)
- **현재 문제 & 근거**: HTTPS와 사설 IP 검사만으로 재지정·주소 변경·도구 권한·로컬 Ollama 경계를 설명하지 못한다.
- **제안 수정안 (Before → After)**: 서버 자유 URL → 승인 목적지 전용 송신 프록시, 매 연결 공인 주소 확인·리디렉션 차단·응답 크기 제한. 로컬은 사용자 승인 기기 내부 연결만.
- **검증 방법 (Test / DoD)**: 격리 모의 서버에서 비승인 목적지 및 MCP 쓰기 도구 호출 0, 로그 키 0
- **Antigravity 판정 (비워둘 것)**: [ ] 채택 / [ ] 부분채택 / [ ] 기각 — 사유:

### [ISSUE-022] 재접속과 중복 ACK의 권한 혼선
- **심각도**: P1 (핵심 보완)
- **영역**: Code/Security
- **대상 파일**: `docs/master-plan/02-ONLINE-ARCHITECTURE.md` (L134–157,164–168) · `docs/master-plan/15-APPLE-WATCH-AND-EXPERT-AUDIT-FIXES.md` (L52)
- **현재 문제 & 근거**: 문서 순서대로면 발신자 권한 검사 전 중복 ACK를 반환한다. 저장 커밋과 소켓 전달을 하나로 간주한다.
- **제안 수정안 (Before → After)**: 인증 → 좌석 세대와 액션 ID·본문 해시 확인 → 상태·결과·발송 대기열 동시 저장 → 현재 권한으로 재투영. 오프라인 기록은 별도 분기.
- **검증 방법 (Test / DoD)**: ACK 소실·역할 교체·역순 패치·재접속 100회에서 중복 0, 최종 공개 해시 일치
- **Antigravity 판정 (비워둘 것)**: [ ] 채택 / [ ] 부분채택 / [ ] 기각 — 사유:

### [ISSUE-023] 알림·리플레이 비용 한도 부재
- **심각도**: P1 (핵심 보완)
- **영역**: Code/Security
- **대상 파일**: `docs/master-plan/02-ONLINE-ARCHITECTURE.md` (L167–174,206–212,229–245,295–304) · `docs/master-plan/15-APPLE-WATCH-AND-EXPERT-AUDIT-FIXES.md` (L19)
- **현재 문제 & 근거**: 20개 비동기 방에 매 상태 변경 푸시와 재시도가 겹친다. D1 조회와 DO 차감 주체도 다르다.
- **제안 수정안 (Before → After)**: 판당 평균 → 계정별 활성 20판, 방·턴·수신자별 알림 병합, 재시도 3회 후 격리, R2 만료 서명·수명주기, 게스트 월 3회 원자 예약.
- **검증 방법 (Test / DoD)**: 모의 20방 중복 이벤트에서 동일 턴 알림 1건, 만료 토큰 중지, 비용 경보와 차단 실험
- **Antigravity 판정 (비워둘 것)**: [ ] 채택 / [ ] 부분채택 / [ ] 기각 — 사유:

### [ISSUE-024] 도시 ID와 비트셋 표현 범위 불일치
- **심각도**: P1 (핵심 보완)
- **영역**: Code/Security
- **대상 파일**: `Packages/BOKKIKit/Sources/BOKKIAI/FastCityGraph.swift` (L17–19,140–155) · `Packages/BOKKIKit/Sources/BOKKICityData/CityGraphLinter.swift` (L30–50,73–90)
- **현재 문제 & 근거**: ID 256은 마스크에 들어가지 않는다. 배열은 최대 ID에 비례하고 린터는 카드 19장도 허용한다.
- **제안 수정안 (Before → After)**: 외부 ID 직접 인덱싱 → 서명·해시·스키마 확인 후 0…255 밀집 인덱스로 매핑. 클래식 카드 정확히 18장.
- **검증 방법 (Test / DoD)**: 희소 ID·음수·초과 노드·19장 거부 또는 안전 매핑 후 일반/고속 이웃 전수 일치
- **Antigravity 판정 (비워둘 것)**: [ ] 채택 / [ ] 부분채택 / [ ] 기각 — 사유:

### [ISSUE-025] 오디오 세 입력과 루프 복구
- **심각도**: P1 (핵심 보완)
- **영역**: Code/Security
- **대상 파일**: `Packages/BOKKIKit/Sources/BOKKIAudio/BOKKIAudioEngine.swift` (L106–125,143–168,226–243,257–284) · `docs/master-plan/15-APPLE-WATCH-AND-EXPERT-AUDIT-FIXES.md` (L13)
- **현재 문제 & 근거**: 세 플레이어를 단일 EQ 입력에 연속 연결한다. 재생 완료 뒤 메인에서 파일을 다시 열고 SFX 캐시 실패도 동기 읽기다.
- **제안 수정안 (Before → After)**: 공유 입력 → 3개 믹서 버스→EQ→메인. 다음 구간 선예약, 캐시 준비 전 짧은 효과 생략, 복구 시 세대 갱신과 재개 옵션 확인.
- **검증 방법 (Test / DoD)**: 각 stem 독립 RMS·동시 출력, 20회 루프·통화·이어폰 전환에서 중복/무음과 메인 읽기 0
- **Antigravity 판정 (비워둘 것)**: [ ] 채택 / [ ] 부분채택 / [ ] 기각 — 사유:

### [ISSUE-026] 카탈로그와 실제 렌더러 구분
- **심각도**: P1 (핵심 보완)
- **영역**: Code/Security
- **대상 파일**: `Packages/BOKKIKit/Sources/BOKKIPixelRenderer/PixelNoirCatalog.swift` (L51–64,94–124) · `docs/master-plan/05-STRATEGY-AND-ASSET-BIBLE.md` (L56–74) · `docs/master-plan/11-PHASE-BY-PHASE-COMPLETE-SPEC.md` (L14,73) · `Packages/BOKKIKit/Tests/BOKKIKitTests/MediaBundleTests.swift` (L9–36)
- **현재 문제 & 근거**: 시트와 배율 함수가 있어도 SKScene·Metal 셰이더·프레임 예산은 미검증이다. 18 SFX와 20개, 4.1MB와 테스트 10MiB도 다르다.
- **제안 수정안 (Before → After)**: 파일 존재 검사 → 장면별 아틀라스 지연 로드·정적 노선 캐시·카메라 원점 스냅·배경 정지. 출하 목록 하나로 크기 검사.
- **검증 방법 (Test / DoD)**: 저사양 기기 10분 100역 이동·열 상태·피크 RSS·콜드 시작·아카이브 측정, 60fps 목표와 비교
- **Antigravity 판정 (비워둘 것)**: [ ] 채택 / [ ] 부분채택 / [ ] 기각 — 사유:

### [ISSUE-027] 서포터 증정과 구독 권리 혼합
- **심각도**: P1 (핵심 보완)
- **영역**: Monetization/AppStore
- **대상 파일**: `Packages/BOKKIKit/Sources/BOKKICore/ReleasePhasePolicy.swift` (L103–153) · `docs/master-plan/15-APPLE-WATCH-AND-EXPERT-AUDIT-FIXES.md` (L32–35) · `docs/AI-HANDOFF-MASTER-SPEC-FOR-EXTERNAL-REVIEW.md` (L100–102)
- **현재 문제 & 근거**: 4000 이후 부산만 구매해도 30일이 산출된다. 구독 중 전 도시가 offlineCities에 섞이며 supporter는 추가 상품 종류와 시점 검사가 없다.
- **제안 수정안 (Before → After)**: 현재 보유 집합 → 영구·기간·출시 보상 원장 분리. 전환 전 적격 구매 목록과 기준일 고정. 90/30 중 큰 값 1회.
- **검증 방법 (Test / DoD)**: 구독 만료 후 영구 도시만 잔존, 부산 단독 후기 구매 보상 0, 계정 전환·가족 해제·환불 재계산
- **Antigravity 판정 (비워둘 것)**: [ ] 채택 / [ ] 부분채택 / [ ] 기각 — 사유:

### [ISSUE-028] 크레딧 복구와 연간 마진 과신
- **심각도**: P1 (핵심 보완)
- **영역**: Monetization/AppStore
- **대상 파일**: `docs/master-plan/03-MONETIZATION-PAYMENT-SYSTEM.md` (L77–122,186–213) · `docs/master-plan/12-AI-VS-HUMAN-AGENT-ARENA.md` (L181–196) · `docs/master-plan/11-PHASE-BY-PHASE-COMPLETE-SPEC.md` (L160) · `Packages/BOKKIKit/Sources/BOKKICore/SeatController.swift` (L130–145)
- **현재 문제 & 근거**: 20판 광고는 다좌석 차감과 다르다. 월간 가정으로 연간 수익률을 설명하고 Pro 4크레딧의 원가가 더 높다.
- **제안 수정안 (Before → After)**: 판 → 좌석별 사전 견적과 동의. 구매분 무기한, 체험·패스 별도 원장, 거래 ID 적립 후 finish, 대행 실패 정산 규칙 명시.
- **검증 방법 (Test / DoD)**: 결제 직후 종료·재설치·동시 좌석·환불 역순에서 잔액 대사, 연간·Pro 원가 민감도 산출
- **Antigravity 판정 (비워둘 것)**: [ ] 채택 / [ ] 부분채택 / [ ] 기각 — 사유:

### [ISSUE-029] BYOK 심사와 제3자 전송 동의
- **심각도**: P1 (핵심 보완)
- **영역**: Monetization/AppStore
- **대상 파일**: `docs/master-plan/12-AI-VS-HUMAN-AGENT-ARENA.md` (L207–212) · `docs/AI-HANDOFF-MASTER-SPEC-FOR-EXTERNAL-REVIEW.md` (L99) · `docs/master-plan/11-PHASE-BY-PHASE-COMPLETE-SPEC.md` (L141–145)
- **현재 문제 & 근거**: 무료 3크레딧은 Pro 1석도 부족하다. 키 없이는 유료 기능 심사가 막히고 숙적·팀 대화의 제3자 전송 범위가 불명확하다.
- **제안 수정안 (Before → After)**: 키로 기능 해제처럼 보이는 흐름 → StoreKit 권리 후 연결 설정. 반복 가능한 무키 데모와 제공자별 전송 미리보기·명시 동의·철회·삭제.
- **검증 방법 (Test / DoD)**: 새 설치 및 체험 소진 계정에서 전 기능 심사 가능, 거절 시 외부 AI 전송 0, 로컬 전 단계 유지
- **Antigravity 판정 (비워둘 것)**: [ ] 채택 / [ ] 부분채택 / [ ] 기각 — 사유:

### [ISSUE-030] GIS 출처와 실제 베이크 불일치
- **심각도**: P1 (핵심 보완)
- **영역**: IP/Legal
- **대상 파일**: `docs/master-plan/08-REAL-GIS-PIXEL-MAP-PIPELINE.md` (L87–94,109–113) · `docs/AI-HANDOFF-MASTER-SPEC-FOR-EXTERNAL-REVIEW.md` (L84) · `ATTRIBUTIONS.md` (L21–23) · `Tools/gis/bake-real-daegu-map.py` (L79–103,121–136,160–201)
- **현재 문제 & 근거**: 현재 OSM 캐시가 없으며 고도는 산 중심 거리 함수다. 이 경로만으로 DEM 사용과 완성 PNG 출처를 입증할 수 없다.
- **제안 수정안 (Before → After)**: 일괄 귀속 → 입력별 URL·판본·해시·변환·실제 사용 여부 저장. 대체 지형 표시, 파생 DB 별도 제공 여부 판정.
- **검증 방법 (Test / DoD)**: 캐시 유무 두 빌드의 manifest 대조, ODbL 표시와 필요한 DB 제공 링크 확인
- **Antigravity 판정 (비워둘 것)**: [ ] 채택 / [ ] 부분채택 / [ ] 기각 — 사유:

### [ISSUE-031] 곡별 권리와 가공 내역 누락
- **심각도**: P1 (핵심 보완)
- **영역**: IP/Legal
- **대상 파일**: `ATTRIBUTIONS.md` (L26–34) · `docs/master-plan/09-FREE-AUDIO-AND-ASSET-SOURCING-PLAN.md` (L193–206) · `Packages/BOKKIKit/Sources/BOKKIAudio/BOKKIAudioEngine.swift` (L6–21) · `Packages/BOKKIKit/Tests/BOKKIKitTests/MediaBundleTests.swift` (L19–36)
- **현재 문제 & 근거**: 7곡 일괄 표기만으로 번들 stem과 원본·편집·라이선스 버전 연결을 검증할 수 없다.
- **제안 수정안 (Before → After)**: 목록 → 파일 해시별 제목·저작자·원문 링크·라이선스·편집 이력·증빙 보관. 배포 폰트별 OFL 동봉.
- **검증 방법 (Test / DoD)**: 배포 파일에서 크레딧으로 역조회 100%, 오프라인 열람, 증빙 누락 시 해당 트랙 배포 보류
- **Antigravity 판정 (비워둘 것)**: [ ] 채택 / [ ] 부분채택 / [ ] 기각 — 사유:

### [ISSUE-032] 원탁 커튼이 클릭 후 계속 열림
- **심각도**: P1 (핵심 보완)
- **영역**: UX/Watch
- **대상 파일**: `preview/bokki-ui-ux-wireframe.html` (L703–731) · `preview/bokki-train-playable.html` (L785–807,1839–1853,2400–2406) · `docs/master-plan/15-APPLE-WATCH-AND-EXPERT-AUDIT-FIXES.md` (L47–53)
- **현재 문제 & 근거**: Watch 끄고 한 번 탭하면 손을 떼도 peek=true다. 플레이어블도 커튼 뒤 경로 계산과 이전 역 라벨 보관이 계속된다.
- **제안 수정안 (Before → After)**: 클릭 토글 → 단일 접촉 400ms 후만 표시. 해제·취소·추가 손가락·회전·비활성 시 즉시 가림, 지도 중심·레이어·낭독 초기화.
- **검증 방법 (Test / DoD)**: 399/400ms와 180° 양쪽 인계, 앱 전환 스냅샷과 재진입에서 이전 역 단서 0
- **Antigravity 판정 (비워둘 것)**: [ ] 채택 / [ ] 부분채택 / [ ] 기각 — 사유:

### [ISSUE-033] Watch 가림과 전송 성공 모의 처리
- **심각도**: P1 (핵심 보완)
- **영역**: UX/Watch
- **대상 파일**: `preview/bokki-ui-ux-wireframe.html` (L191,750–779) · `docs/master-plan/15-APPLE-WATCH-AND-EXPERT-AUDIT-FIXES.md` (L53–61)
- **현재 문제 & 근거**: dimmed는 CSS 블러만 걸며 버튼 한 번으로 전송 성공을 표시한다. 시각 가림과 ACK가 독립되지 않았다.
- **제안 수정안 (Before → After)**: 블러 → 민감 뷰 제거와 입력 잠금. 전송 대기·확인·만료 구분, 전경 재인증 후 복구, 촉각은 역할별 1회.
- **검증 방법 (Test / DoD)**: 손목 내림·화면 꺼짐·Crown·중복 탭·응답 유실에서 오확정 0, 24시간 대조군 배터리 측정
- **Antigravity 판정 (비워둘 것)**: [ ] 채택 / [ ] 부분채택 / [ ] 기각 — 사유:

### [ISSUE-034] 밀집 역과 축소 분할 오탭
- **심각도**: P1 (핵심 보완)
- **영역**: UX/Watch
- **대상 파일**: `preview/bokki-ui-ux-wireframe.html` (L116–120,159,488–506) · `preview/bokki-train-playable.html` (L221–225,2085–2092) · `docs/master-plan/00-MASTER-PLAN.md` (L112) · `docs/master-plan/11-PHASE-BY-PHASE-COMPLETE-SPEC.md` (L70) · `docs/master-plan/15-APPLE-WATCH-AND-EXPERT-AUDIT-FIXES.md` (L43–47) · `Packages/BOKKIKit/Sources/BOKKICityData/Resources/daegu-v2.json` (L6–7,39–1624)
- **현재 문제 & 근거**: 393pt 맞춤에서 #20의 목적지 #21·23 간격 약 15.1pt다. 최근접 선택과 고정 루페로는 구별이 어렵다.
- **제안 수정안 (Before → After)**: 전체 최근접 → 합법 후보 기준 44pt 영역 충돌 시 2배 선택창과 하단 목록. 68/32, 가용폭 ≤678은 단일 열.
- **검증 방법 (Test / DoD)**: SE·393pt·678/679 경계에서 두 역 각각 선택, 동일 역 복수 수단 선택 전 오확정 0
- **Antigravity 판정 (비워둘 것)**: [ ] 채택 / [ ] 부분채택 / [ ] 기각 — 사유:

### [ISSUE-035] 교육 이탈 시 코치와 실제 행동 불일치
- **심각도**: P1 (핵심 보완)
- **영역**: UX/Watch
- **대상 파일**: `Packages/BOKKIKit/Sources/BOKKICore/TutorialScenario.swift` (L235–249,276–305) · `preview/bokki-train-playable.html` (L1039–1047) · `docs/master-plan/10-FIRST-TIME-TUTORIAL-GAME.md` (L58–66) · `docs/master-plan/04-BENCHMARK-AND-FUN-DESIGN.md` (L105) · `Packages/BOKKIKit/Tests/BOKKIKitTests/TutorialScenarioTests.swift` (L30–113)
- **현재 문제 & 근거**: 다른 길로 가 #2가 불가능해도 rec만 바뀌고 문구는 그대로다. HTML 보조 추천은 비밀 위치를 읽는다.
- **제안 수정안 (Before → After)**: 고정 대사 → 공개 후보·실제 추천에서 한 문장 생성. Swift 목격 분기도 공개값만 입력. 12역 60초와 상시 건너뛰기 통일.
- **검증 방법 (Test / DoD)**: 모든 1턴 합법 이탈 후 텍스트와 대상 일치, 숨은 좌표만 바꿔 같은 코치, 패배 재도전
- **Antigravity 판정 (비워둘 것)**: [ ] 채택 / [ ] 부분채택 / [ ] 기각 — 사유:

### [ISSUE-036] 영문 잔류 한국어와 접근성
- **심각도**: P1 (핵심 보완)
- **영역**: UX/Watch
- **대상 파일**: `preview/bokki-train-playable.html` (L5,59,880–883,2405–2415,2510–2537) · `preview/bokki-ui-ux-wireframe.html` (L460–468,497–503) · `Packages/BOKKIKit/Sources/BOKKICore/TutorialScenario.swift` (L242–244)
- **현재 문제 & 근거**: EN에서 원탁·특수 이동·종료 통계가 한국어로 남는다. 확대 제한과 캔버스가 대체 탐색을 어렵게 한다.
- **제안 수정안 (Before → After)**: 직접 문자열 → ko/en 키·지역화 역명·수단 도형·VoiceOver 합법수 목록·시스템 글꼴 확대 대체. 웹 확대 허용.
- **검증 방법 (Test / DoD)**: 영어 전 과정 한국어 잔류 0, 200%·고대비·색각 모의에서 자름 및 색 단독 단서 0
- **Antigravity 판정 (비워둘 것)**: [ ] 채택 / [ ] 부분채택 / [ ] 기각 — 사유:

### [ISSUE-037] 24시간 턴과 Live Activity 수명 차이
- **심각도**: P1 (핵심 보완)
- **영역**: UX/Watch
- **대상 파일**: `docs/master-plan/02-ONLINE-ARCHITECTURE.md` (L167–174) · `docs/master-plan/15-APPLE-WATCH-AND-EXPERT-AUDIT-FIXES.md` (L58–61)
- **현재 문제 & 근거**: 24시간 턴을 하나의 활동으로 계속 갱신할 수 없다. 워치 일 50회와 1%도 보장 근거가 없다.
- **제안 수정안 (Before → After)**: 상시 표시 → 기한 기반 타임라인, 선택한 경기만 활동, 종료 뒤 일반 알림과 받은편지함. 서버 시각으로 복귀 검증.
- **검증 방법 (Test / DoD)**: 8·12·20·24시간 및 푸시 거부·시간대 변경에서 오래된 행동 차단, 비밀 필드 0
- **Antigravity 판정 (비워둘 것)**: [ ] 채택 / [ ] 부분채택 / [ ] 기각 — 사유:

### [ISSUE-038] 검증 완료 수치와 테스트 범위 불일치
- **심각도**: P1 (핵심 보완)
- **영역**: Doc-Drift
- **대상 파일**: `docs/master-plan/00-MASTER-PLAN.md` (L179) · `docs/master-plan/11-PHASE-BY-PHASE-COMPLETE-SPEC.md` (L38) · `Packages/BOKKIKit/Tests/BOKKIKitTests/Classic1983RuleSetTests.swift` (L8–62) · `Packages/BOKKIKit/Tests/BOKKIKitTests/BOKKIAITests.swift` (L12–37) · `Packages/BOKKIKit/Sources/BOKKIPlaytestCLI/main.swift` (L173–184) · `Packages/BOKKIKit/Tests/BOKKIKitTests/SeatControllerTests.swift` (L8–16)
- **현재 문제 & 근거**: 19개 통과 표기와 달리 현재 7파일 26개 선언이다. 200판 퍼징이며 비밀 교체 테스트는 같은 공개값만 비교한다.
- **제안 수정안 (Before → After)**: 고정 성공 문구 → 커밋·도구 버전별 결과 자동 생성. 1만 판 양 순서, 공개 직렬화·이벤트별 검증과 종료 단언 추가.
- **검증 방법 (Test / DoD)**: 새 소스 CI에서 테스트 수·실패 시드·리플레이 보관, 생략 구간 없는 소거 검증
- **Antigravity 판정 (비워둘 것)**: [ ] 채택 / [ ] 부분채택 / [ ] 기각 — 사유:

### [ISSUE-039] 팀 승인과 숙적 반복의 단조로움
- **심각도**: P2 (품질/재미 향상)
- **영역**: Gameplay
- **대상 파일**: `docs/master-plan/14-ULTIMATE-EXPERIENCE-APP-AND-AI-MAXIMIZATION.md` (L71–105) · `docs/master-plan/15-APPLE-WATCH-AND-EXPERT-AUDIT-FIXES.md` (L70) · `Packages/BOKKIKit/Sources/BOKKICore/AIStrategyMemory.swift` (L211–249) · `docs/master-plan/12-AI-VS-HUMAN-AGENT-ARENA.md` (L132–138)
- **현재 문제 & 근거**: 동일 교훈 ID는 반복할수록 신뢰도가 올라가며 3초 승인만으로는 선택 근거를 배우기 어렵다.
- **제안 수정안 (Before → After)**: 반복 강화 → 새 경기 근거가 있는 태그만 갱신, 최근 10판 반증 시 감쇠. 후보 차단과 회랑 차단 두 선택의 결과를 종료 후 비교.
- **검증 방법 (Test / DoD)**: 동일 리플레이 중복 학습 0, 3초 무응답 기본안 표시, 재도전율과 대기 이탈 동시 비교
- **Antigravity 판정 (비워둘 것)**: [ ] 채택 / [ ] 부분채택 / [ ] 기각 — 사유:

### [ISSUE-040] 막차와 이중 괴도 경계 불명확
- **심각도**: P2 (품질/재미 향상)
- **영역**: Gameplay
- **대상 파일**: `docs/master-plan/15-APPLE-WATCH-AND-EXPERT-AUDIT-FIXES.md` (L21,68–69) · `docs/master-plan/14-ULTIMATE-EXPERIENCE-APP-AND-AI-MAXIMIZATION.md` (L40–54) · `Packages/BOKKIKit/Sources/BOKKICore/Classic1983RuleSet.swift` (L213–222)
- **현재 문제 & 근거**: 1턴부터와 1턴 전 예고가 섞인다. 급행 두 걸음 사이 운행 종료와 같은 역 동시 검거의 우선순위가 없다.
- **제안 수정안 (Before → After)**: 시작 예고+20슬롯 재알림 → 21 진입 전 환전 후 합법수 재검사. 공범 중첩은 본체 검거 우선, 교환은 비점유 시 1회.
- **검증 방법 (Test / DoD)**: 19→20→21·20→21→22 선검증과 실행 일치, 동시 검거에서 버너폰 중복 발동 0
- **Antigravity 판정 (비워둘 것)**: [ ] 채택 / [ ] 부분채택 / [ ] 기각 — 사유:

### [ISSUE-041] 단계별 구매 전환 측정 부재
- **심각도**: P2 (품질/재미 향상)
- **영역**: Monetization/AppStore
- **대상 파일**: `docs/master-plan/00-MASTER-PLAN.md` (L218–219,228) · `docs/master-plan/04-BENCHMARK-AND-FUN-DESIGN.md` (L103–108) · `preview/bokki-ui-ux-wireframe.html` (L425–453,603–621) · `docs/AI-HANDOFF-MASTER-SPEC-FOR-EXTERNAL-REVIEW.md` (L98–102)
- **현재 문제 & 근거**: 첫 화면의 상점·미출시 모드가 v1 무결제 약속과 충돌하며 전환율 분모가 없다.
- **제안 수정안 (Before → After)**: 단계별 노출 → v1 재대결, 2a 도시 미리보기, 2b 실패 복기 체험, 3 포함 목록, 4 주간 비동기 리그로 연결.
- **검증 방법 (Test / DoD)**: 코호트별 노출→시작→구매→30일 유지와 환불률 비교, 기존 보유자 중복 판매 0
- **Antigravity 판정 (비워둘 것)**: [ ] 채택 / [ ] 부분채택 / [ ] 기각 — 사유:
