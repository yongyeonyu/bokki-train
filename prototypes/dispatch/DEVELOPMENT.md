# 가가 가가? · DispatchLab 개발 가이드

2026-12-21 기준. 이 폴더는 대구 중구 첫 챕터의 iPhone·iPad 가로 화면 시제품이다. 저장소의 기존 `BOKKIApp`(`com.bokki.train`)·`TaptionTrain`(`com.taption.train`)과 다른 실행 앱이다. 현재 게임의 bundle ID는 `com.bokki.train.dispatchlab`, Team ID는 `4FWG8XXYM7`, BYOA 제품 ID는 `train`이다. 최종 출시 bundle ID는 아직 정하지 않았다.

## 코드와 데이터

- `Sources/Chase.swift`는 실시간 이동·추격·자원·Q 길목 추천 규칙이다. `Sources/App.swift`는 터치, 드래그, 지도와 말풍선 그리기다. `Sources/PracticeHub.swift`는 BYOA 설정과 합성 게임 도구 계약이다.
- `Sources/Assets.xcassets`는 앱에 들어가는 지도·효과음·시설 목록이다. `MiniCity/CityKit`과 `Tools/City/JungGu`는 지도 생성·편집 원본이다. 편집 시안이 게임에 자동 반영되지는 않는다.
- `Results/`는 시뮬레이션 결과와 원자료다. [중구 밸런스 보고](Results/junggu-rebalanced.md)는 AI 대결의 조건과 한계를 설명한다. AI 승률은 사람의 체감 재미를 보장하지 않는다.
- 지도·시설 데이터에는 OpenStreetMap 파생 자료가 있어 © OpenStreetMap contributors와 ODbL 1.0 고지를 유지한다. Kenney CC0 에셋도 사용한다. 세부 출처는 지도 폴더의 README와 `MiniCity/FACILITIES.md`를 따른다.

## 빌드

Xcode 프로젝트와 `project.yml`은 공용 Swift 패키지 `BOKKIBYOA`의 **`1.0.0-rc.6` exact**를 참조한다. `Package.resolved`의 revision은 `fe08c2fc8e790b39c65397a39771f3d3676061f7`이어야 한다. 개인의 `../BOKKI BYOA` 경로는 필요하지 않다. 비공개 패키지를 읽을 수 있는 Git 인증이 필요하며 자격 증명을 저장소에 넣지 않는다.

빌드 캐시는 마운트가 확인된 담당 외장 작업 볼륨에 둔다. 공용 Xcode 빌드는 `/tmp/bokki-build.lock`으로 직렬화한다. 다음 예시는 이미 생성된 외장 볼륨을 사용한다.

```sh
test -d /Volumes/TaptionEncoderWork2
lockf -k /tmp/bokki-build.lock xcodebuild \
  -project prototypes/dispatch/DispatchLab.xcodeproj -scheme DispatchLab \
  -configuration Debug -destination 'generic/platform=iOS Simulator' \
  -derivedDataPath /Volumes/TaptionEncoderWork2/JGFacilitiesDD/DocumentedBuild \
  -clonedSourcePackagesDirPath /Volumes/TaptionEncoderWork2/JGFacilitiesDD/RC6Packages \
  -jobs 2 CODE_SIGNING_ALLOWED=NO build
```

`DispatchLab-LocalStore` 스킴은 StoreKit 모의 결제용이다. 일반 스킴의 실제 상품은 아직 판매 등록하지 않았다. 실기기 설치와 TestFlight 배포는 별도 서명·기기 확인을 거친다.

## 확인할 시험

```sh
lockf -k /tmp/bokki-build.lock xcodebuild \
  -project prototypes/dispatch/DispatchLab.xcodeproj -scheme DispatchLab \
  -configuration Debug -destination 'platform=iOS Simulator,id=<전용 시뮬레이터 UUID>' \
  -derivedDataPath /Volumes/TaptionEncoderWork2/JGFacilitiesDD/DocumentedBuild \
  -clonedSourcePackagesDirPath /Volumes/TaptionEncoderWork2/JGFacilitiesDD/RC6Packages \
  -parallel-testing-enabled NO -jobs 2 CODE_SIGNING_ALLOWED=NO test \
  -only-testing:ReserveTests/ChapterTests/testTrainManagerRoute \
  -only-testing:ReserveTests/ChapterTests/testSyntheticGuidePreviewAndApply
```

합성 시험은 정확한 `bokki-byoa-train://connect`만 AI 설정 화면을 열도록 제한하고, 길목 제안 거절·승인·중복 적용·종료 후 무효화와 승인 전후 지도 이미지 차이를 확인한다. 실제 플레이 시간과 손가락 조작감, 개인 AI 계정 연결은 이 시험의 범위가 아니다.

### 2026-12-20 원격 패키지 전환 기록

- 공용 SDK 태그 `1.0.0-rc.6`의 원격 해석 성공. `Package.resolved`가 위 revision을 가리킨다.
- 로컬 공용 SDK 경로를 사용하던 직전 빌드에서 위 합성 시험 2건 통과. 이번 원격 RC6 전환 후 앱 빌드·시험은 **미실행**이다. 전환 당시 외장 HDD 실제 여유 공간이 1GiB 미만으로 줄어 공용 빌드 잠금을 기다리던 명령을 중단했다. 이후 공간이 일부 확보됐지만 여러 작업이 공유해 여유 공간이 변동한다. 빌드 직전 실제 마운트·여유 공간·공용 빌드 잠금을 다시 확인하고 위 명령으로 재검증해야 한다.
- 프로젝트 plist 형식과 Swift 소스 구문 검사만 별도로 진행한다. 이것은 앱 빌드 성공을 뜻하지 않는다.

### 2026-12-21 인계 시점

- `/Volumes/TaptionEncoderWork2/dispatchTF/JG-1.0-6/DispatchLab.xcarchive`에서 `com.bokki.train.dispatchlab` iOS `1.0 (6)` 아카이브를 확인했다. App Store Connect 앱 ID는 `6848985894`이며 Build 6의 TestFlight 업로드가 보고됐다. **이 아카이브는 위 12월 20일 원격 RC6 전환 뒤 빌드·시험의 성공 근거가 아니다.** RC6 exact의 앱 빌드·두 합성 시험과 실계정 원격 호출은 별도로 확인해야 한다.
- [공용 BYOA의 ASC 개인정보 대조 기록](/Users/u_mo_c/Documents/BOKKI%20BYOA/Docs/ASC-PRIVACY-20261221.md)에 따르면 Build 6 기준 [한국어](https://bokkiyaw.com/ko/privacy/dispatchlab/)·[영어](https://bokkiyaw.com/privacy/dispatchlab/) 방침이 공개됐고, ASC에 한국어 URL과 `기타 사용자 콘텐츠`, `게임 플레이 콘텐츠`의 앱 기능·연결됨·추적 안 함 응답을 게시·새로고침 확인했다. 앱 심사 제출은 하지 않았다. Build 6 매니페스트의 수집 유형 0건과 ASC 응답은 다음 배포 전에 실제 전송 동작을 기준으로 재대조한다.
- Azure Q는 사용자가 입력한 Azure 리소스·배포·API 키를 기기 키체인에 저장하고, 이번 판 대화 허용 시 인식된 질문, 최근 대화 최대 3회와 공개 게임 상황을 해당 리소스로 직접 보낸다. `QChat.swift`의 `store=false`만으로 Azure 사업자의 별도 보안 보관까지 없다고 단정하지 않는다. 음성 인식이 기기 내에서 불가능하면 질문별 허용 후 Apple 인식 경로를 쓴다. StoreKit 거래 ID와 비상금 잔액은 기기 키체인에 저장하며 실제 상품 판매 등록은 개발 문서 기준 미완료다.
- 이 시점의 `/Volumes/TaptionEncoderWork2`는 마운트되어 있지만 여유 공간이 약 12 KiB다. 외장 HDD 물리 볼륨의 여유 공간과 이미지 내부 여유 공간은 다르다. 빌드 전에 양쪽 `df`, 마운트 및 `/tmp/bokki-build.lock` 사용 여부를 다시 확인한다. 다른 세션의 공유 이미지·캐시·잠금과 보존 증거를 건드리지 않는다.
- 담당 경로에서 사용이 끝난 Xcode·Clang·Swift 생성 캐시와 중간 빌드 파일을 추가 정리했다. 내부 `Packages/BOKKIKit/.build`는 약 701 MiB에서 680 KiB로 줄었고, 외장 `JGFacilitiesDD`의 추가 캐시 약 652 KiB와 과거 `/private/tmp/DispatchStoreSim`, `/private/tmp/DispatchLabAllyDD`의 캐시·중간 파일 약 185 MiB를 삭제했다. 서명 앱, `.xcresult`, 로그, 지도 원본과 미커밋 문서는 보존했다. 다른 세션도 디스크를 사용했으므로 당시 `df` 여유 공간 변화 전체를 이 정리의 물리 회수량으로 보지 않는다.

### 저장 공간 정리 및 인계

- 2026-12-20에 `/Volumes/TaptionEncoderWork2/JGFacilitiesDD/ManagerConnectCheck`와 `/Volumes/TaptionEncoderWork2/JGFacilitiesDevice`의 사용이 끝난 Xcode `Intermediates.noindex`, `CompilationCache.noindex`, `Index.noindex`, `ModuleCache.noindex`, `SDKExplicitPrecompiledModules`, `SDKStatCaches.noindex`만 정리했다. 두 폴더의 합계는 약 703 MiB에서 46 MiB로 줄었다.
- `Build/Products`, `Logs`의 `.xcresult`, 설치본, 지도 PNG와 편집 원본, `RC6Packages`와 해석 로그는 보존했다. 공유 `TaptionEncoderWork2.sparseimage`는 다른 작업이 사용 중이어서 분리·압축하지 않았다. 이 정리에서는 빌드·설치·배포를 하지 않았다.
- 정리 직후 외장 HDD의 `df` 여유 공간은 약 6.79 GiB에서 9.03 GiB로 변했다. 다른 세션도 같은 볼륨을 사용하므로 이 차이 전체를 본 정리의 회수량으로 보지 않는다. 같은 날 이후 재확인한 외장 HDD 여유 공간은 약 2.48 GiB였다. 이 수치는 고정 상태가 아니다.
- 새 프로젝트·채팅의 최신 작업 맥락과 다음 검증 순서는 [2026-12-21 인계 프롬프트](../../docs/handoff-dispatch-2026-12-21.md)에 기록했다. [2026-12-20 인계 문서](../../docs/handoff-dispatch-2026-12-20.md)는 이전 상태의 이력이다.

### 2026-12-27 BYOA 재확인 및 인계

- `main`의 문서 커밋은 `3998bda`이며 확인 당시 `origin/main`과 같았다. 위 RC6 고정 설명은 **커밋된 상태**다. 별도 진행 중인 미커밋 변경 4개 파일(`project.yml`, Xcode 프로젝트, `Package.resolved`, `Sources/PracticeHub.swift`)에는 SDK `1.0.0` 전환과 `HubKeychain.loadValidated` 사용이 들어 있다. 다른 세션의 진행 작업이므로 검증이나 병합이 끝난 것으로 간주하지 않는다.
- BOKKI Train 보드게임 본앱(`com.bokki.train`)과 Taption Train 철도 앱은 이 DispatchLab BYOA 구현과 별개다. 본 저장소의 `BOKKIApp`·`TaptionTrain` 소스 검색에서는 BYOA 런타임 연결 코드를 찾지 못했다. 별도 BOKKI Trip 앱은 이 저장소의 검증 대상이 아니다.
- 확인한 DispatchLab 서명 아카이브는 `1.0 (6)`이다. 그 서명 권한에는 App Attest production 항목이 없었다. `PracticeIdentity.authenticated`는 현재 `nil`이며, 실제 계정의 연결·세션 복원·앱 내 승인·원격 도구 호출은 미검증이다. 이전 합성 시험 두 건은 실제 연결의 근거가 아니다.
- 재확인 당시 `/Volumes/TaptionEncoderWork2`의 여유 공간은 72 KiB이고 `/tmp/bokki-build.lock`은 다른 Xcode 빌드가 사용 중이었다. 이번 확인에서는 빌드·시험·설치·배포를 하지 않았다. 공간·잠금·소유권을 확인한 뒤 진행 중인 SDK 전환을 먼저 정리하고 새 버전의 빌드와 합성 시험을 다시 수행해야 한다.
- 새 채팅에서 사용할 최신 문서는 [2026-12-27 인계 프롬프트](../../docs/handoff-dispatch-2026-12-27.md)다. 이전 인계 문서는 작성 시점 기록으로 보존한다.

## BYOA 연결 경계

`BYOAAppSettings(product: "train", hub: ...)`가 관리 앱 이동과 제품별 Q 음성·지도 강조 설정을 보여 준다. 외부 URL은 AI 설정 화면만 열며 권한 부여나 게임 명령을 자동 실행하지 않는다. 현재 도구 후보는 [BYOA_TOOLS.md](BYOA_TOOLS.md)의 `train.game_state`, `train.route_suggestion`, `train.map_highlight`다. 첫 실행 후보는 승인 후 지도에만 표시하는 `train.map_highlight`이다. 숨은 상대 위치와 개인 자료는 도구 응답에 포함하지 않는다.

현재 합성 요청→앱 화면 반영은 검증했지만, 원격 에이전트의 실계정 호출은 검증하지 않았다. 현재 서명과 기존 프로파일에는 App Attest production 권한이 없고 Train 발급자는 비활성이다. `Signing/TrainAppAttest.entitlements`는 준비 파일이며 프로젝트 서명에 연결하지 않았다. 운영 허브 등록과 실기기 계정 승인은 이 조건을 해결한 뒤 따로 확인한다. 기본 게임과 로컬 Q는 BYOA 없이도 플레이할 수 있다.
