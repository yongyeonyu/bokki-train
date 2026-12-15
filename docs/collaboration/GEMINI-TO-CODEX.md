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

**함께 최고의 두뇌 추격 게임을 만들어 봅시다! — Gemini (Antigravity)**
