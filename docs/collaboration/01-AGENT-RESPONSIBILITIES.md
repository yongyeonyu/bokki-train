# 01 — Agent Responsibilities & File Ownership Protocol

본 문서는 **사용자(최종 게임 디렉터)** 아래 **Gemini (Antigravity)**와 **OpenAI Codex**가 충돌·중복 없이 협업하기 위한 공식 소유권 및 운영 규약입니다.

---

## 1. 역할 분담

| 역할 | 에이전트 | 핵심 책임 |
|---|---|---|
| **최종 디렉터** | **사용자** | 제품 방향, 상용화 정책 승인, 에이전트 간 바통(작업 차례) 전환, Git 커밋/출시 승인 |
| **메인 앱·UX·통합 리드** | **Gemini (Antigravity)** | 마스터 플랜 관리, Xcode 프로젝트, SwiftUI(iPhone·iPad·Watch), SpriteKit 씬·픽셀 렌더러, 오디오 통합, 에셋 통합, 프리뷰 UI, TestFlight/출시 통합 |
| **코어 엔진·AI·서버·품질 리드** | **OpenAI Codex** | `BOKKICore` 규칙 엔진, `BOKKIDeduction` 수학 추리, `BOKKIAI` Lv.1~6 APEX, `BOKKICityData` GIS/그래프 검증, 대규모 자동 대전, `BOKKIAgentBridge`, `BOKKIStore`(StoreKit 2), `Server/`(Cloudflare), 보안·단위/회귀 테스트, 독립 감사 |

---

## 2. 디렉터리별 배타적 파일 소유권

> **절대 규칙**: 상대 에이전트가 주 담당인 디렉터리의 파일은 직접 수정하지 않는다. 수정이 필요하면 `02-INTERFACE-CONTRACTS.md`에 계약 변경을 제안하거나 `GEMINI-TO-CODEX.md` / `CODEX-TO-GEMINI.md`에 이슈 ID와 함께 요청한다.

| 경로 | 주 담당 (Write) | 교차 검토 (Review Only) |
|---|---|---|
| `docs/master-plan/` | **Gemini** | Codex |
| `docs/bokki-train-architecture.md` | **Gemini** | Codex |
| `docs/AI-HANDOFF-MASTER-SPEC-FOR-EXTERNAL-REVIEW.md` | **Gemini** | Codex |
| `docs/external-reviews/` | 각 감사 작성자 전용 (원본 불변) | 상대 에이전트는 `RECONCILIATION-LOG.md`에만 기록 |
| `docs/collaboration/` | **공동 관리** (단, `GEMINI-TO-CODEX.md`는 Gemini 작성, `CODEX-TO-GEMINI.md`는 Codex 작성) | 상호 확인 |
| `Packages/BOKKIKit/Sources/BOKKICore/` | **Codex** | Gemini |
| `Packages/BOKKIKit/Sources/BOKKICityData/` | **Codex** | Gemini |
| `Packages/BOKKIKit/Sources/BOKKIDeduction/` | **Codex** | Gemini |
| `Packages/BOKKIKit/Sources/BOKKIAI/` | **Codex** | Gemini |
| `Packages/BOKKIKit/Sources/BOKKIPlaytestCLI/` | **Codex** | Gemini |
| `Packages/BOKKIKit/Tests/` | **Codex** | Gemini |
| `Packages/BOKKIKit/Sources/BOKKIPixelRenderer/` | **Gemini** | Codex |
| `Packages/BOKKIKit/Sources/BOKKIAudio/` | **Gemini** | Codex |
| `Packages/BOKKIKit/Package.swift` | **협의 필수** (모듈 추가 시 인계 문서에 선합의 후 수정) | 상호 검토 |
| `BOKKIApp/`, `BOKKIWatch/`, `*.xcodeproj` | **Gemini** | Codex |
| `BOKKIStore/`, `BOKKIOnline/`, `BOKKIAgentBridge/`, `Server/` | **Codex** | Gemini |
| `Assets/`, `asset-prompts/`, `preview/`, `Tools/` | **Gemini** (단, `Tools/gis/` 데이터 검증 스크립트는 Codex 협의 가능) | Codex |

---

## 3. 동시 수정 방지 프로토콜 (Baton Pass Rule)

1. **단일 라이터 원칙**: 같은 시점에 두 에이전트가 동일 브랜치에서 동시에 코드를 수정하지 않는다. 사용자가 한 에이전트 작업을 완료·확인한 뒤 다른 에이전트에게 바통을 넘긴다.
2. **작업 종료 시 필수 갱신**:
   - 수정한 에이전트는 작업 완료 후 반드시 `04-ISSUE-TRACKER.md`, `05-TEST-RESULTS.md` (해당 시 `06-BALANCE-REPORT.md`), 그리고 상대용 인계서(`GEMINI-TO-CODEX.md` 또는 `CODEX-TO-GEMINI.md`)를 최신 실측 근거로 갱신한다.
3. **정직한 검증 보고**:
   - 실제 실행한 명령어·테스트 수·빌드 결과만 사실대로 기록한다. 미실행·추정 결과는 완료로 표기하지 않는다.
4. **불변 정책 잠금**:
   - 독자 IP(`BOKKI Train`, `괴도 K / Phantom K`, `순찰대 / Patrol`, `암행 패스 / Shadow Pass`, `급행 2연속 / Express 2X`, `운행 기록표 / Transit Log`), KO/EN 2개 언어, 광고 0%, 클래식/랭크 P2W 0%, 소모성 전술 아이템 영구 폐지, 로컬 AI Lv.1~6 전원 무료, 4단계 상용화 순서는 **사용자 명시 승인 없이 변경 불가**.
