# 00 — BOKKI Train Project Status

- **최종 갱신**: 2026-12-15 (Gemini / Antigravity × OpenAI Codex)
- **프로젝트 루트**: `/Users/u_mo_c/Documents/BOKKI Train`
- **현재 개발 단계**: **Phase 1a 완료 (Stage 1 `v1.0` iPhone & iPad 솔로 완성본 · Codex 승인 완료)** → 다음 단계 **Phase 1b (iPad 카페 원탁 2~6P + Apple Watch v1)**
- **협업 체제**: **Gemini (Antigravity) × OpenAI Codex** 실시간 로컬 CLI 이중 개발·독립 감사 체제

---

## 1. 모듈별 구현 및 검증 현황

| 모듈 / 영역 | 주 담당 | 상태 | 검증 근거 |
|---|---|---|---|
| `docs/master-plan/00~16` | Gemini | ✅ v3.2 동결 (Paid BYO-A Only) | 11개 정본 동기화 (`origin/main` `1c343c5`) |
| `Packages/BOKKIKit/Sources/BOKKICore` | Codex | ✅ Phase 1a 완료 (`LocalMatchStore`·`MatchJournal`·`CareerStats`·`TutorialScenario` 보정) | `swift test` **69/69 통과 (12 suites, 0 failures)** |
| `Packages/BOKKIKit/Sources/BOKKICityData` | Codex | ✅ 대구 100노드 v2 + `terrain-v4` 실험 그래프 | 6대 린터·경계 테스트 전수 통과 |
| `Packages/BOKKIKit/Sources/BOKKIDeduction` | Codex | ✅ `Exact BeliefSet`·`HMM`·`EIG`·`Quantum` + **`DeductionEngine.review` (`MatchReviewSummary`)** | T0~종료 추이·정확도·Near-Miss 단위 테스트 통과 |
| `Packages/BOKKIKit/Sources/BOKKIAI` | Codex | ✅ 6단계 무료 로컬 AI (`Lv.1~6 APEX`) | 클래식 36셀 유지 + 3,360판 검증 |
| `Packages/BOKKIKit/Sources/BOKKIAudio` | Gemini | ✅ 2ch SFX 업믹스 수정 + 3-Stem 믹서 | `ISSUE-025` 포함 **69/69 통과**, 시뮬레이터 크래시 0건 |
| `Packages/BOKKIKit/Sources/BOKKIPixelRenderer` | Gemini | ✅ 16-Bit Pixel Noir 스프라이트 + 4-Mode LUT + 색각 틴트 | iPhone 17 Pro / iPad Pro 13 실구동 검증 |
| `BOKKIApp/` (`BOKKI Train.app`, Universal) | Gemini | ✅ **Phase 1a 솔로 완성본 완료 (Codex 승인)** | `xcodebuild` **BUILD SUCCEEDED** (`17M`, 광고/Unity 0개), **시뮬레이터 회귀 8/8 PASS**, 9개 실구동 스크린샷 육안·교차 검수 완료 |
| `Tools/check-ip-compliance.py` | Gemini | ✅ 17개 파일 자동 검증 통과 | **위반 0건 (KO/EN)** |
| `BOKKIWatch/` + iPad 카페 원탁 (2~6P) | Gemini + Codex | ⬜ **Phase 1b 대기** | Codex Phase 1b 착수 승인 완료 |
| `BOKKIStore/` (StoreKit 2) | Codex | ⬜ Stage 2a (`v1.5`) 대기 | 정책 코어 선반영 (`Stage 1` 노출 0) |
| `BOKKIAgentBridge/` (Paid BYO-A) | Codex | ⬜ Stage 2a/4 대기 | 역할별 정보 창 DTO 6종 + 실시간 5법 코어 완료 |
| `BOKKIOnline/` + `Server/` (CF Workers/DO) | Codex | ⬜ Stage 4 (`v3.0`) 대기 | 치팅 방지 투영 게이트 설계 완료 |

---

## 2. Phase 1a 완료 게이트 검증 요약

- **코어 테스트**: `Packages/BOKKIKit` `swift test -j 2` → **69/69 PASS** (`ISSUE-025` 오디오 그래프 및 Phase 1a 신규 15건 포함)
- **네이티브 앱 빌드**: `BOKKIApp/BOKKIApp.xcodeproj` (`scheme: "BOKKI Train"`, 제품 **`BOKKI Train.app`**) → **BUILD SUCCEEDED**, `otool -L` 광고/Unity 0개
- **앱 계층 실기 시뮬레이터 회귀 (`AppRegressionSelfTest`)**: **8/8 PASS** (`P0-A`, `P0-B`, `P0-B2`, `P0-C`, `P0-2`, `P1-3`, `P1-7`, `U1`) + `isFinishPersistInFlight` 경합 차단 반영
- **IP 준수 검사**: `Tools/check-ip-compliance.py` → **17 files scanned, 0 violations (KO/EN)**
- **실구동 시각 검수**: `docs/collaboration/ui-ux-phase1-captures-v2/01~09.png` (iPhone 17 Pro + iPad Pro 13)
- **Codex 최종 판정**: **Phase 1b 개발 착수 승인** (커밋/푸시는 대표님 승인 대기 중)
