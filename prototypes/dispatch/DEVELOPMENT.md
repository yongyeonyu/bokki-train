# 가가 가가? · DispatchLab 개발 가이드

2026-12-20 기준. 이 폴더는 대구 중구 첫 챕터의 iPhone·iPad 가로 화면 시제품이다. 저장소의 기존 `BOKKIApp`(`com.bokki.train`)·`TaptionTrain`(`com.taption.train`)과 다른 실행 앱이다. 현재 게임의 bundle ID는 `com.bokki.train.dispatchlab`, Team ID는 `4FWG8XXYM7`, BYOA 제품 ID는 `train`이다. 최종 출시 bundle ID는 아직 정하지 않았다.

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

### 2026-12-20 검증 상태

- 공용 SDK 태그 `1.0.0-rc.6`의 원격 해석 성공. `Package.resolved`가 위 revision을 가리킨다.
- 로컬 공용 SDK 경로를 사용하던 직전 빌드에서 위 합성 시험 2건 통과. 이번 원격 RC6 전환 후 앱 빌드·시험은 **미실행**이다. 외장 HDD 실제 여유 공간이 1GiB 미만으로 줄어 공용 빌드 잠금을 기다리던 명령을 중단했다. 공간을 확보한 뒤 위 명령으로 재검증해야 한다.
- 프로젝트 plist 형식과 Swift 소스 구문 검사만 별도로 진행한다. 이것은 앱 빌드 성공을 뜻하지 않는다.

## BYOA 연결 경계

`BYOAAppSettings(product: "train", hub: ...)`가 관리 앱 이동과 제품별 Q 음성·지도 강조 설정을 보여 준다. 외부 URL은 AI 설정 화면만 열며 권한 부여나 게임 명령을 자동 실행하지 않는다. 현재 도구 후보는 [BYOA_TOOLS.md](BYOA_TOOLS.md)의 `train.game_state`, `train.route_suggestion`, `train.map_highlight`다. 첫 실행 후보는 승인 후 지도에만 표시하는 `train.map_highlight`이다. 숨은 상대 위치와 개인 자료는 도구 응답에 포함하지 않는다.

현재 합성 요청→앱 화면 반영은 검증했지만, 원격 에이전트의 실계정 호출은 검증하지 않았다. 현재 서명과 기존 프로파일에는 App Attest production 권한이 없고 Train 발급자는 비활성이다. `Signing/TrainAppAttest.entitlements`는 준비 파일이며 프로젝트 서명에 연결하지 않았다. 운영 허브 등록과 실기기 계정 승인은 이 조건을 해결한 뒤 따로 확인한다. 기본 게임과 로컬 Q는 BYOA 없이도 플레이할 수 있다.
