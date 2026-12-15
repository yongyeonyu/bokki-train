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

## Codex Sprint 1 · EXP 01 · 2026-12-15

- [x] 대조표 검토 및 변경 전 `swift test` 32/32 (7 suites, 32.656초). 개별 검증 범위는 04 참조.
- [x] `PT-06`~`PT-09` 패치 후 `bokki-playtest` Release 재빌드 및 1,440판 6×6 매트릭스 + 2P Patrol 120판 회귀 측정
- [ ] 실기기 iPhone / iPad / Apple Watch 테스트 (Phase 1 Xcode 프로젝트 통합 후)

### 최종 실행 기록

`Packages/BOKKIKit`에서 `swift test` 37/37 (8 suites, 22.565초). SprintOneTests에서 1983 D1, 13/14턴 및 검거 예외, 2P A/B 합법수·직접 명령·티켓, 자유 순서 공개 검거, 후원자·영구권 경계를 검증했다. `swift build -c release --product bokki-playtest` 성공 (14.46초).

```sh
cd Packages/BOKKIKit
.build/release/bokki-playtest matrix --preset 4d --order fixed --games 40
for preset in 4d 2p 2p-b 2p-classic; do
  .build/release/bokki-playtest apex-bench --preset "$preset" --order fixed --games 120
done
.build/release/bokki-playtest apex-bench --preset 4d --order flex --games 120
```

기본 3,600판과 2P B·기존 규칙 대조군 1,440판을 합쳐 5,040판. 비종료 이동마다 실제 위치의 FastBeliefState 후보 포함 확인, 모든 이동마다 택시·버스·지하철·암행·2X 총량 검사. 위반 0, 400스텝 상한 도달 0. 티켓은 Release precondition으로 검사하며 JSON violations는 BeliefSet 전용이다. 기존 실행 파일로 보충한 Free Coop 기준 720판은 별도다.

추가로 같은 Release에서 `matrix --preset 4d --order fixed --games 120` 4,320판을 실행했다. 위반·타임아웃 0건. 최종 실행 합계 9,360판 중 1,440판은 매트릭스 시드가 겹친다. 두 시드의 /api/swift-watch 응답도 각각 55, 113개 프레임 전체를 재확인했다.

## EXP 02 · 2026-12-15

변경 전 37/37. 최종 Swift Testing 40/40. 1983 공개 예외·예비권과 10037 이중 암행 후 이동, 동일 구간 대체권 유무, 희소 ID의 후보/확률 정렬을 검사했다. Release 빌드 성공. 마지막 10037 테스트 파일 추가는 프로덕션 코드를 변경하지 않았다.

```sh
cd Packages/BOKKIKit
swift test
swift build -c release --product bokki-playtest
b=.build/release/bokki-playtest
"$b" matrix --preset 4d --order fixed --games 40
"$b" matrix --preset 4d --order fixed --games 120
"$b" matrix --preset 4d --order fixed --games 120 --holdout
for order in fixed flex; do
  "$b" apex-bench --preset 4d --order "$order" --games 120
  "$b" apex-bench --preset 4d --order "$order" --games 120 --holdout
done
"$b" apex-bench --preset 2p --order fixed --games 120
```

8개 실행 총 13,680판. 40판 매트릭스는 기존 120판의 부분집합이고 독립 Fixed APEX는 독립 매트릭스와 720판이 겹친다. 비종료 상태 BeliefSet 위반 0건. 5종 티켓 보존 및 400스텝 종료 precondition 실패 0건. 별도로 보관한 EXP 01 실행 파일의 watch 모드로 독립 시드 6개 매치업 각 120판의 승패를 비교했다. 이 720판은 불변식 집계에서 제외했다.

## Handoff #03 · 2026-12-15 · 로컬 Swift 6

기준 HEAD 1c343c5. 기존 작업 트리의 EXP 02 기준 40개가 모두 통과했다. 새 테스트 8개 포함 시 48개, 차단 인터럽트 테스트 추가 후 49개가 통과했다. 검사 스크립트 python3 Tools/check-ip-compliance.py 결과는 KO/EN 6개 파일, 위반 0건이다. 저장소 전체 문자열 검사나 상표 조회를 뜻하지 않는다.

| 검증 | 표본 | 관측 |
|---|---|---|
| 클래식 고정 matrix --games 40 --preset 4d --order fixed | 1,440판 | 36셀 형사 승률이 EXP 02와 모두 일치. 후보 집합 위반 0 |
| K6 분리 실험 | 8조합 × 2계열 × 2레벨 × 120 = 3,840판 | 기본 40/33·41/43승, 전체 42/37·48/47승. 후보 집합 위반 0 |
| D5 거리 계수 실험 | 4안 × 2계열 × 2레벨 × 120 = 1,920판 | 양쪽 역전 동시 해소 0안. 후보 집합 위반 0 |
| 커스텀 v1·v2 | 각 8안 × 2계열 × 120 = 합계 3,840판 | 5종 티켓 총량 및 진행 중 광역 후보 집합 단언 실패 0. 단절 지점이 있는 중간 실험이므로 기본 룰로 사용 금지 |
| v1 난이도 민감도 | D4·D6 대 K5 각 8안 × 120 = 합계 1,920판 | 첫 설정 A에서 77/120, 80/120승 |
| 출발 풀 및 경유 정책 탐색 | 임시 드라이버 2종 × 4안 × 2계열 × 120 = 1,920판 | 안전한 경유 및 거리 동률 시 형사와 먼 곳 우선. 초기 지도와 3호선 보조 연결 실험 모두 목표 미충족. 제품 설정에 미포함 |

단위 검증은 암행 패스 사용 후 숨은 현재역과 경유지에 표식 숫자를 넣고 실제 이동 경로를 지운 두 상태에서 형사·관전자·양 언어 내레이터의 정렬 JSON 바이트가 같은지 확인했다. 형사 무전이 괴도 창에 없고 종료 전 복기 요청이 거절되는지도 검사했다. 좌석 테스트는 무키 데모, 4분기와 5수 계획, 정책 적중 결정 구간 200ms 미만, 중복 응답, 인계 경쟁, 불법수 1회 복구, 시간 초과·서비스 실패·재거절 대행, 경로 차단을 다룬다. 이 수치는 로컬 actor 테스트이며 전송 지연이나 UI 첫 프레임 지연을 포함하지 않는다.

재현 명령은 Packages/BOKKIKit에서 실행한다.

```sh
swift test -j 2
swift build -c release -j 2
.build/release/bokki-playtest matrix --preset 4d --order fixed --games 40
.build/release/bokki-playtest terrain-bench --games 120
.build/release/bokki-playtest terrain-bench --games 120 --holdout
```

최종 terrain-v3에서 swift test -j 2는 10개 스위트 50/50 통과(250.257초). 고가역 지하철 출구와 만료 봉투·과다 선계획 거절을 포함한다. swift build -c release -j 2 전체 빌드 성공(77.76초). 최종 지형 8안 × 2계열 × 120판 = 1,920판에서 5종 티켓 총량과 진행 중 광역 후보 포함 단언 실패 0건이다. 위 표와 합해 16,800판이며 반복된 시드는 독립 표본으로 볼 수 없다. 하위 지도 posterior 전수 검증, 실제 공급자 응답·과금·앱 렌더링은 포함하지 않는다.

## EXP 04 · terrain-v4 · 2026-12-15

- 기준 HEAD 1c343c5의 기존 작업 트리. swift build -c release -j 2 성공(87.88초). swift test -j 2 최종 10개 스위트 54/54 통과(124.372초).
- 첫 실행에서는 기존 retryTimeoutAndFailure가 100ms 제한에서 1회 실패했다. 합성 타임아웃만 100ms로 유지하고, 불법수 복구·재거절·서비스 실패는 제품 기본 예산으로 분리했다. 제품 시간 제한은 변경하지 않았다. 재실행에서 해당 테스트와 신규 4개가 모두 통과했다.
- 신규 검증은 기한 후 로컬 대행 및 외부 만료 거절, 공개 라운드 캐시 1회 폐기, 고정·자유 24슬롯 조우의 복귀와 지갑 격리, 지상·지하·양쪽 케이블과 0스텝 복기다.
- 이전 문단과 동일한 Release 명령으로 클래식 1,440판과 커스텀 1,920판, 합계 3,360판을 실행했다. 클래식 36셀 승률과 대각선 지표는 실행 시간 제외 EXP 03과 동일하다. 두 모드 모두 진행 중 광역 후보 포함 및 5종 티켓 보존 위반 0건. 커스텀 8안 전체에서 24슬롯 이전 전원 고립 0건. 상세 표는 06-BALANCE-REPORT.md에 있다.
- IP 검사 6파일 위반 0건. 검증 범위는 로컬 Swift 코어와 CLI이며 실제 공급자 네트워크와 네이티브 앱은 포함하지 않았다.
