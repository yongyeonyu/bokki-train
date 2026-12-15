# 00 — BOKKI Train Project Status

- **최종 갱신**: 2026-12-15 (Gemini / Antigravity)
- **프로젝트 루트**: `/Users/u_mo_c/Documents/BOKKI Train`
- **현재 개발 단계**: **Phase 1 — Foundation & Core Hardening (Stage 1 `v1.0` 완전 무료 출시 준비)**
- **협업 체제**: **Gemini (Antigravity) × OpenAI Codex** 이중 개발 체제 정식 가동

---

## 1. 모듈별 구현 및 검증 현황

| 모듈 / 영역 | 주 담당 | 상태 | 검증 근거 |
|---|---|---|---|
| `docs/master-plan/00~15` | Gemini | ✅ v3.1 동기화 완료 | 41건 감사 전항목 반영 완료 |
| `Packages/BOKKIKit/Sources/BOKKICore` | Codex | ✅ 1차 구현 + 41건 패치 완료 | `swift test` 32/32 통과 (경고 0) |
| `Packages/BOKKIKit/Sources/BOKKICityData` | Codex | ✅ 대구 100노드 v2 + 린터 완료 | 100노드·340간선·18시작풀 검증 완료 |
| `Packages/BOKKIKit/Sources/BOKKIDeduction` | Codex | ✅ Exact BeliefSet·HMM·EIG·Quantum 완료 | 4,320판 BeliefSet 위반 0건 |
| `Packages/BOKKIKit/Sources/BOKKIAI` | Codex | 🟡 구현 완료 / **튜닝 대기 (`PT-06~08`)** | 4,320판 실측 완료, Lv.4 역전·Lv.1 고립 보정 필요 |
| `Packages/BOKKIKit/Sources/BOKKIPlaytestCLI` | Codex | 🟡 구현 완료 / **확장 대기 (`PT-09`)** | Release 빌드 완료, Free Coop 순서 최적화 추가 예정 |
| `Packages/BOKKIKit/Sources/BOKKIAudio` | Gemini | ✅ 믹서·2세그먼트·인터럽트 패치 완료 | `swift test` 컴파일 통과 (실기기 테스트 대기) |
| `Packages/BOKKIKit/Sources/BOKKIPixelRenderer` | Gemini | 🟡 기반 구조 완료 / Stage 1 씬 통합 대기 | SpriteKit 16-Bit Pixel Noir 파이프라인 준비 |
| `preview/` (Wireframe · Playable · Duel Arena) | Gemini | ✅ 3종 완료 | Chrome 콘솔 에러 0 · 경고 0, IP 위반 0건 |
| `Tools/ai-duel-server.mjs` + `duel-arena/` | Gemini | ✅ 라이브 가동 중 (`127.0.0.1:18888`) | 2-Leg 실전 완주 검증 + Gemini↔Codex 대전 대기 |
| `BOKKIApp/` (iOS/iPadOS SwiftUI + SpriteKit) | Gemini | ⬜ 미착수 (Sprint 1 착수 예정) | Xcode 타깃 생성 및 `BOKKIKit` 연결 예정 |
| `BOKKIWatch/` (watchOS 10 컴패니언) | Gemini | ⬜ 미착수 (Phase 1 후반) | `Package.swift`에 `.watchOS(.v10)` 선반영 완료 |
| `BOKKIStore/` (StoreKit 2) | Codex | ⬜ 미착수 (Phase 2a `v1.5`) | `ReleasePhasePolicy.swift` 정책 코어 선반영 완료 |
| `BOKKIOnline/` + `Server/` (CF Workers/DO) | Codex | ⬜ 미착수 (Phase 4 `v3.0`) | Zero-Cheat 투영 게이트 설계 완료 |
| `BOKKIAgentBridge/` (외부 멀티 AI) | Codex | ⬜ 미착수 (Phase 2b/4) | `SeatController.swift`·`AIStrategyMemory.swift` 코어 반영 |

---

## 2. 즉시 착수 스프린트 (Sprint 1)

- **Codex Sprint 1**:
  1. Gemini가 선반영한 41건 패치(`docs/external-reviews/RECONCILIATION-LOG.md`) 교차 검증 및 `swift test` 확인
  2. `PT-06` (`X Lv.4` 비단조 역전), `PT-07` (`2P Patrol` 80.8% 수사대 편향), `PT-08` (`Det Lv.1` 고립률), `PT-09` (`BOKKIPlaytestCLI` Free Coop 공동 최적화) 패치 + 1,440판 Release 회귀 벤치마크
  3. (선택) `http://127.0.0.1:18888` 로컬 아레나에서 실제 Gemini ↔ Codex Leg 1 / Leg 2 역할 교대 대국 진행
- **Gemini Sprint 1**:
  1. Phase 1 네이티브 iOS/iPadOS Xcode 프로젝트(`BOKKIApp`) 골격 생성 및 `BOKKIKit` 패키지 연결
  2. `BOKKIPixelRenderer` 대구 100노드 타일맵 + SpriteKit 카메라(핀치 줌·밀집 역 확대기) + 1-Tap 이동 HUD 통합
  3. `PT-01`(괴도 K 암행/2X 토글 UI), `PT-02`(수사대 지하철 `⚠️ S≤1` 경보 HUD), `PT-05`(택시 기본·버스 귀속 경고) UX 반영
