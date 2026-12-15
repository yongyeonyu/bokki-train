# 05 — Verified Test & Build Results Log

실제 명령어로 실행하여 확인한 결과만 기록합니다. (추정치 기재 금지)

---

## Run #1 — 2026-12-15 (Gemini / Antigravity · 41건 감사 패치 직후)

| 검사 항목 | 실행 명령어 | 결과 | 비고 |
|---|---|---|---|
| **Swift 6 단위 테스트** | `cd Packages/BOKKIKit && swift test` | ✅ **32 tests / 7 suites PASS** | 컴파일 경고 0, 실패 0 |
| **Release CLI 빌드** | `cd Packages/BOKKIKit && swift build -c release --product bokki-playtest` | ✅ **PASS (52.73s)** | 최적화 바이너리 생성 완료 |
| **4,320판 밸런스·불변식 검증** | `bokki-playtest apex-bench (4D fixed/flex, 5D, 2P × 120) + matrix (4D fixed × 40)` | ✅ **PASS (4,320 games)** | BeliefSet 위반 **0**, 티켓 보존 위반 **0**, 무한루프 **0** (단 `PT-06~09` 튜닝 포인트 발굴) |
| **IP 컴플라이언스 자동 검사** | `python3 Tools/check-ip-compliance.py` + `ai-duel-arena.html` grep | ✅ **PASS (0 violations)** | KO/EN 전수 스캔 통과 |
| **HTML 3종 Chrome 검증** | `playwright-cli` (`wireframe`, `playable`, `ai-duel-arena`) | ✅ **PASS (Errors: 0, Warnings: 0)** | 3종 모두 실렌더링·스크린샷 육안 검증 완료 |
| **로컬 아레나 2-Leg 완주** | `Tools/ai-duel-server.mjs` (`diag-playtest-01` Leg 1 + Leg 2) | ✅ **PASS** | Leg 1(Slot 8 검거)·Leg 2(Slot 24 생존) 모두 Conservation OK & 독립 시드 검증 |

---

## Pending Verification (Codex Sprint 1 요청)

- [ ] Codex 독립 환경에서 `swift test` 재실행 및 41건 패치(`ISSUE-001`~`041`) 교차 감사
- [ ] `PT-06`~`PT-09` 패치 후 `bokki-playtest` Release 재빌드 및 1,440판 6×6 매트릭스 + 2P Patrol 120판 회귀 측정
- [ ] 실기기 iPhone / iPad / Apple Watch 테스트 (Phase 1 Xcode 프로젝트 통합 후)
