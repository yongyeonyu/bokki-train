# 00 — BOKKI Train Project Status

> 2026-12-20 구분: 아래 Phase 1 기록은 `BOKKIApp`의 `com.bokki.train`에 관한 것이다. 현재 아이패드에서 시험 중인 **가가 가가?** 중구 추격 게임은 별도 [DispatchLab 시제품](../../prototypes/dispatch/DEVELOPMENT.md)이며 앱 ID는 `com.bokki.train.dispatchlab`이다. 두 앱의 빌드·서명·BYOA 연결 상태를 합쳐서 해석하지 않는다.

- **최종 갱신**: 2026-12-15 (Gemini / Antigravity × OpenAI Codex)
- **프로젝트 루트**: `/Users/u_mo_c/Documents/BOKKI Train`
- **현재 개발 단계**: **Phase 1 완료 (Phase 1a 솔로 완성본 `c95cce0` + 5-Mode iPhone/iPad 적응형 레이아웃 + Phase 1b 카페 원탁 2~6P & Apple Watch v1 · Codex 개발 완료 GO 획득)** → 다음 단계 **TestFlight 실기기 검증 (Watch 페어링·Embed·iPad 물리 회전) / Stage 2a (`v1.5`)**
- **협업 체제**: **Gemini (Antigravity) × OpenAI Codex CLI (`codex-cli 0.177.4`)** 실시간 로컬 이중 개발·독립 감사 체제

---

## 1. 모듈별 구현 및 검증 현황

| 모듈 / 영역 | 주 담당 | 상태 | 검증 근거 |
|---|---|---|---|
| `docs/master-plan/00~16` | Gemini | ✅ v3.2 동결 (Paid BYO-A Only) | 11개 정본 동기화 (`origin/main` `c95cce0`) |
| `Packages/BOKKIKit/Sources/BOKKICore` | Codex | ✅ Phase 1a + **Phase 1b 완료** (`LocalTableSession` · `WatchCompanionProtocol` · `LocalMatchStore` · `MatchJournal` · `CareerStats`) | `swift test -j 2` **76/76 통과 (13 suites, 0 failures)** |
| `Packages/BOKKIKit/Sources/BOKKICityData` | Codex | ✅ 대구 100노드 v2 + `terrain-v4` 실험 그래프 | 6대 린터·경계 테스트 전수 통과 |
| `Packages/BOKKIKit/Sources/BOKKIDeduction` | Codex | ✅ `Exact BeliefSet`·`HMM`·`EIG`·`Quantum` + `DeductionEngine.review` | T0~종료 추이·정확도·Near-Miss 단위 테스트 통과 |
| `Packages/BOKKIKit/Sources/BOKKIAI` | Codex | ✅ 6단계 무료 로컬 AI (`Lv.1~6 APEX`) | 클래식 36셀 유지 + 3,360판 검증 |
| `Packages/BOKKIKit/Sources/BOKKIAudio` | Gemini | ✅ 2ch SFX 업믹스 수정 + 3-Stem 믹서 + 원탁 텐션 격리 | `ISSUE-025` 포함 **76/76 통과**, 시뮬레이터 크래시 0건 |
| `Packages/BOKKIKit/Sources/BOKKIPixelRenderer` | Gemini | ✅ 16-Bit Pixel Noir 스프라이트 + 4-Mode LUT + 색각 틴트 | iPhone 17 Pro / iPad Pro 13 실구동 검증 |
| `BOKKIApp/` (`BOKKI Train.app`, Universal) | Gemini | ✅ **Phase 1a + 5-Mode 적응형 UI + Phase 1b 원탁 완료 (Codex GO)** | `xcodebuild` **BUILD SUCCEEDED** (`21M`, 광고/Unity/StoreKit 0개), **시뮬레이터 회귀 15/15 PASS**, 15장 실구동 캡처 검수 완료 |
| `BOKKIWatch/` (`BOKKIWatch.app`, watchOS 10+) | Gemini | ✅ **Phase 1b v1 구현 완료** (`WatchConnectivity` 역할 분리 · 손목 내림 자동 차폐 · 디지털 크라운 이동 · 호스트 Ack) | `xcodebuild` **BUILD SUCCEEDED** (`3.7M`), Apple Watch Series 12 실기 캡처 완료 *(실기기 페어링·Embed는 TestFlight 단계 확인)* |
| `Tools/check-ip-compliance.py` | Gemini | ✅ 21개 파일 자동 검증 통과 | **위반 0건 (KO/EN)** |
| `BOKKIStore/` (StoreKit 2) | Codex | ⬜ Stage 2a (`v1.5`) 대기 | 정책 코어 선반영 (`Stage 1` 노출·링크 0) |
| `BOKKIAgentBridge/` (Paid BYO-A) | Codex | ⬜ Stage 2a/4 대기 | 역할별 정보 창 DTO 6종 + 실시간 5법 코어 완료 |
| `BOKKIOnline/` + `Server/` (CF Workers/DO) | Codex | ⬜ Stage 4 (`v3.0`) 대기 | 치팅 방지 투영 게이트 설계 완료 |

---

## 2. Phase 1 최종 완료 게이트 검증 요약

- **코어 테스트**: `Packages/BOKKIKit` `swift test -j 2` → **76/76 PASS** (`ISSUE-025` 오디오 그래프 + Phase 1a 15건 + Phase 1b `PhaseOneBTests` 7건 포함)
- **네이티브 앱 빌드 & TestFlight Release 아카이브**:
  - `BOKKI Train.app` + 내장 `Watch/BOKKIWatch.app` (`Release` `arm64` / `arm64_32`, `13 MB` / `2.4 MB`) → **`xcodebuild archive` ARCHIVE SUCCEEDED**
  - **Signed TestFlight `.ipa` (`12 MB`)**: **`xcodebuild -exportArchive` EXPORT SUCCEEDED** (`Apple Distribution: Yongyeon Yu (4FWG8XXYM7)`, `beta-reports-active: true`, `iOS Team Store Provisioning Profile: com.bokki.train` & `com.bokki.train.watchkitapp` 자동 등록 완료, `otool -L` 광고/Unity/StoreKit **0개**, `PrivacyInfo.xcprivacy` `35F9.1` & `ITSAppUsesNonExemptEncryption=false` 포함)
  - **TestFlight 업로드 상태**:
    - Build `1000` (19:07 KST)은 iOS/Watch 내 `BOKKIKit_BOKKICityData.bundle`의 `CFBundleIdentifier` 중복(`ITMS-90685`)으로 미노출 확인 → `BOKKIWatch` 타깃에 `Disambiguate Watch SwiftPM Bundle ID` 빌드 스크립트를 추가해 Watch 측 리소스 번들 ID를 `com.bokki.train.watchkitapp.bokkikit.citydata`로 분리 (**6/6 고유 번들 ID 검증, 충돌 0건**).
    - ✅ **Build `1001` App Store Connect 업로드 완료 (`Uploaded BOKKI Train` · `EXPORT SUCCEEDED`, 2026-12-15 22:16 KST)** — `com.bokki.train` `v1.0 (Build 1001)` + 내장 `com.bokki.train.watchkitapp` (`~/Library/Developer/Xcode/Archives/2026-12-15/BOKKI Train Phase1 Build1001.xcarchive` 보존).
  - **실기기 직접 설치**: ✅ **iPhone 18 Pro Max (`00008160-000E195A1140000A`)**에 Release `BOKKI Train v1.0 (Build 1005)` 직접 설치 완료 (`xcrun devicectl device install app` 성공 — Codex `Handoff #09` + `#10` 통합: **대구 5단계 캠페인(12→28→52→100→100역)** · **수사1과 페르소나** · **탐문/검문** · **막차 탈출구 봉쇄** · **파노라마 GIS + 6종 랜드마크** · **지도 위 캐릭터 말풍선 팝업** · **공개 전용 본부장 중재자(`HQMediatorEngine`)**, Core Audio 포함 **86/86 테스트 100% 통과**).
- **앱 계층 실기 시뮬레이터 회귀 (`AppRegressionSelfTest`)**: **15/15 PASS** (Phase 1a 8건 + `P1B-1/2/3` + Codex 감사 추가 `P0-01`, `P1-01`, `P1-02/03`, `P1-04 [dist=0.00, all5Modes=true]`)
- **IP 준수 검사**: `Tools/check-ip-compliance.py` → **21 files scanned, 0 violations (KO/EN)**
- **실구동 시각 검수**:
  - Phase 1a (`docs/collaboration/ui-ux-phase1-captures-v2/01~09.png`)
  - Phase 1b + 5-Mode (`docs/collaboration/ui-ux-phase1b-captures/10, 11, 12, 14, 15, 16.png` — iPhone 세로·진짜 가로 `2622×1206` · iPad 2열 타이틀 · iPad 세로 1:1 지도 + 하단 `6×4` 독 · iPad 원탁 100% 불투명 커튼 · Apple Watch Series 12)
- **Codex CLI 최종 감사 판정 (`01a278d9-4e36-7703-b1ca-e3a08e4a071b`)**:
  - **Phase 1b 개발 완료 및 다음 단계 진입 — GO** (잔여 권고 2건 — `WatchSessionBridge` 활성화 지연 재전송 버퍼 및 `tableRemaskImmediately` 솔로 가드 — 즉시 추가 반영 완료)
  - **정식 App Store 출시 전 실기기 체크리스트 (`CONDITIONAL GO`)**: Xcode 아카이브 단계 iOS 타깃 `Embed Watch Content` 구성, 실기기 iPhone/iPad + Apple Watch 페어링 E2E, iPad 물리 가로 회전 실사.
