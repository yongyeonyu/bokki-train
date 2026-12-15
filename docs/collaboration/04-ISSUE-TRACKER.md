# 04 — Unified Issue Tracker

## A. 외부 감사 41건 (`ISSUE-001` ~ `ISSUE-041`) 현황

- **출처**: `docs/external-reviews/gpt-6-2026-12-15/05-ACTIONABLE-PATCH-SPEC.md`
- **상세 대조표**: `docs/external-reviews/RECONCILIATION-LOG.md`
- **현재 상태**: **41건 전량 1차 패치 완료** (`swift test` 32/32 통과 · `check-ip-compliance.py` 0건 · Chrome 0에러) → **Codex 교차 검증(Verify & Close) 대기**

| 구분 | 건수 | 상태 |
|---|---:|---|
| 🔴 P0 출시 차단 (`ISSUE-001`~`010`) | 10건 | 🟡 `Patched — Pending Codex Verification` (`ISSUE-008`은 부분 수용: 기존 Stage 1/2 후원자 30일 보너스 정책 확인 요청) |
| 🟠 P1 핵심 보완 (`ISSUE-011`~`038`) | 28건 | 🟡 `Patched — Pending Codex Verification` |
| 🟡 P2 품질·재미 향상 (`ISSUE-039`~`041`) | 3건 | 🟡 `Patched — Pending Codex Verification` |

---

## B. 실전 2-Leg 플레이테스트 & 4,320판 벤치마크 신규 발견 이슈 (`PT-01` ~ `PT-09`)

- **출처**: `docs/playtests/LIVE-PLAYTEST-AND-DIFFICULTY-AUDIT.md`

| ID | 심각도 | 담당 | 대상 모듈 | 요약 | 상태 |
|---|---|---|---|---|---|
| **PT-06** | 🔴 P0 | **Codex** | `BOKKIAI/DifficultyProfiles.swift` | **`X Lv.4 (총경)` 비단조 역전**: 4D 매트릭스에서 `Det Lv.5 vs X Lv.4 = 30.0%` < `Det Lv.5 vs X Lv.5 = 45.0%` (`Det Lv.4 vs X Lv.4 = 32.5%`, `AllStuck 5.0%`). `Lv.4`에서 2-ply 수읽기 개방 + 낮은 암행/2X 비용 + `nashDeltaWindow: nil` 조합이 과도하게 강함 | 🔵 Open (Sprint 1 최우선) |
| **PT-07** | 🔴 P0 | **Codex** | `BOKKICore/Classic1983RuleSet.swift` | **`2P Patrol (3D + 2 Patrols)` 수사대 승률 과다 (`77.5% ~ 80.8%`)**: 무한 지하철 순찰대 2명 vs 괴도 K 암행 패스 3장 불균형. 순찰대 지하철 제한 또는 괴도 K 암행 5장 보정 설계·검증 필요 | 🔵 Open (Sprint 1 최우선) |
| **PT-08** | 🟠 P1 | **Codex** | `BOKKIAI/DifficultyProfiles.swift` | **`Det Lv.1` 고립 과다 (`AnyStuck 77.5%`, `AllStuck 10.0%`, 승률 `25.0%`) vs `Det Lv.2` 급격한 절벽(`90.0%`)**: `Det Lv.1`에 `hardStuckVeto: true` 최소 안전장치 적용 검토 | 🔵 Open (Sprint 1) |
| **PT-09** | 🟡 P2 | **Codex** | `BOKKIAI` + `BOKKIPlaytestCLI` | **Free Coop 순서 최적화 미측정**: `BOKKIPlaytestCLI`가 `movable.first`만 호출해 `4D Free Coop (45.0%)`과 `4D Fixed (44.2%)` 차이가 거의 없음. `selectBestFlexibleMove` 추가 필요 | 🔵 Open (Sprint 1) |
| **PT-04** | 🟠 P1 | **Codex** | `BOKKICore` | **18장 시작 풀 사분면 쏠림**: Leg 1에서 수사대 4인 전원 동구/수성구 편중 스폰. 랭크전용 `Balanced Start` 옵션(최소 분산 반경) 검토 | 🔵 Open (Sprint 2) |
| **PT-01** | 🟠 P1 | **Gemini** | `preview/` · `BOKKIApp` | **괴도 K 허브 합법 수 폭발(40~60개)**: `[암행 토글] + [급행 2X 토글] + 역 탭` 구조 필수 | 🟢 아레나 반영 완료 / `BOKKIApp` 반영 예정 |
| **PT-02** | 🟠 P1 | **Gemini + Codex** | `BOKKIApp` · `BOKKIAI` · `RuleMutationDSL` | **수사대 중반 지하철 전멸(`S0`) → 후반 18~24턴 패배 확정감**: HUD `⚠️ S≤1` 경보(아레나 반영), AI 지하철 보존 가드 강화, 변칙 룰 `막차 단축(Slot 20 이후 지하철 중단)` 추가 검토 | 🟡 아레나 반영 / Swift·앱 반영 예정 |
| **PT-03** | 🟠 P1 | **Gemini + Codex** | `Tools/ai-duel-server.mjs` · `BOKKIAI` | **목격턴 급행 2연속 탈출 맹점 & 저차수 코너 함정 중력**: 아레나 Local AI 패치 완료, Swift `MrXAISolver` 저차수 코너(`deg ≤ 3`) 목격 직전 페널티 점검 권장 | 🟡 아레나 반영 / Swift 점검 예정 |
| **PT-05** | 🟡 P2 | **Gemini** | `BOKKIApp` · `preview/` | **동일 구간 `택시 vs 버스` 선택 시 버스 귀속 딜레마 미가시화**: 기본값 택시 + 버스 선택 시 `괴도 K 버스 +1 귀속` 미니 경고 배지 추가 | 🔵 Open (Sprint 1 UI) |
