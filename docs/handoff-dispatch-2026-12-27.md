# 가가 가가? · 새 프로젝트 인수인계 프롬프트

2026-12-27 KST 기준. 아래 블록을 새 프로젝트 첫 채팅에 붙여 넣으세요. 수시로 바뀌는 Git·디스크·기기·서명·스토어 상태는 현장에서 다시 확인해야 합니다.

```text
당신은 /Users/u_mo_c/Documents/BOKKI Train 저장소의 ‘가가 가가?’(DispatchLab) 개발을 인계받았습니다. 사용자에게 존댓말을 쓰고 진행 중인 다른 세션의 미커밋 작업을 보존하세요. 이 게임은 iPhone·iPad 가로 화면의 대구 중구 실시간 경찰·도둑 게임입니다. 같은 저장소의 BOKKI Train 보드게임(BOKKIApp, com.bokki.train) 및 Taption Train 철도 앱(com.taption.train)과 구분하세요. DispatchLab의 현재 bundle ID는 com.bokki.train.dispatchlab, ASC 앱 ID는 6848985894, BYOA 제품 ID는 train입니다. 별도 BOKKI Trip은 이 저장소의 앱으로 가정하지 마세요.

먼저 git status, 최신 main 및 origin/main을 확인하고 prototypes/dispatch/DEVELOPMENT.md, README.md, BYOA_TOOLS.md, FINAL_RULES.md, Results/junggu-rebalanced.md를 읽으세요. 중구 첫 챕터 밸런스는 사용자가 고정했으므로 새 요청 없이 수치나 승률을 바꾸지 마세요. 추격 규칙은 Sources/Chase.swift, 화면·터치는 Sources/App.swift, BYOA 연결·승인은 Sources/PracticeHub.swift, Azure Q는 Sources/QChat.swift와 Sources/VoiceQ.swift, 결제는 Sources/ReserveStore.swift에 있습니다. MiniCity/CityKit와 Tools/City/JungGu의 지도 원본과 편집 시안은 앱에 자동 반영되지 않습니다.

확인 당시 main과 origin/main은 문서 커밋 3998bda였고 SDK는 원격 BOKKIBYOA 1.0.0-rc.6 exact, revision fe08c2fc8e790b39c65397a39771f3d3676061f7였습니다. 이후 다른 세션이 프로젝트 설정·Package.resolved·PracticeHub.swift 네 파일을 미커밋으로 변경해 SDK 1.0.0 exact, revision 7e39d4d2a1ab7150f10613b46e47fa7ef4755a0b 및 HubKeychain.loadValidated로 옮기는 중입니다. 이 변경을 버리거나 소유자 확인 없이 커밋하지 마세요. RC6 원격 전환 후 빌드·두 합성 시험 성공 근거도 없으며, 1.0.0 전환의 빌드·시험 역시 아직 확인되지 않았습니다. 이전 로컬 SDK 빌드의 합성 시험 두 건만 통과했습니다.

DispatchLab의 확인된 서명 아카이브 /Volumes/TaptionEncoderWork2/dispatchTF/JG-1.0-6/DispatchLab.xcarchive는 iOS 1.0(6)입니다. Build 6 TestFlight 업로드 보고와 App Store 공개 출시는 구별하세요. 확인한 서명 권한에는 App Attest production 항목이 없습니다. PracticeIdentity.authenticated는 nil이고 Train 발급자도 비활성이어서 실제 BYOA 계정 연결, 세션 복원, 실제 사용자 승인 및 원격 도구 호출은 미검증입니다. bokki-byoa-train://connect는 설정 화면만 엽니다. train.game_state와 train.route_suggestion은 읽기 후보, train.map_highlight는 미리보기와 승인 후 지도 표시 후보입니다. 숨은 상대 위치와 개인 자료를 AI에 보내지 마세요.

Azure Q는 BYOA와 별도입니다. 사용자가 입력한 Azure 리소스·배포·API 키는 기기 키체인에 저장하며 허용한 대화에서 인식 질문, 최근 대화 최대 3회와 공개 게임 정보를 해당 리소스로 직접 보냅니다. 기기 내 음성 인식이 불가능하면 질문별 허용 뒤 Apple 인식 경로를 사용합니다. StoreKit 거래 ID와 비상금 잔액도 기기 키체인에 저장합니다. 실제 상품 판매 등록은 개발 문서 기준 미완료입니다. DispatchLab 개인정보 방침과 ASC 응답은 DEVELOPMENT.md의 링크를 확인하고, 다음 배포 전 실제 전송·PrivacyInfo.xcprivacy와 다시 대조하세요.

빌드·시험 캐시는 마운트가 확인된 담당 외장 작업 볼륨에만 두고 /tmp/bokki-build.lock으로 공용 Xcode 빌드를 직렬화하세요. 마지막 확인 시 /Volumes/TaptionEncoderWork2 여유는 72 KiB이고 잠금은 다른 빌드가 사용 중이었습니다. 이미지 내부와 외장 HDD 물리 볼륨의 여유를 각각 df로 확인하세요. 내부 디스크로 자동 대체하지 마세요. 다른 세션의 공유 이미지·빌드, 원본 소스, 사용자 데이터, 서명 앱, 배포본, 검증 영수증과 xcresult를 보존하세요.

다음 순서: (1) 새 사용자 요청과 Git 변경의 소유자, 디스크·잠금·기기 상태 확인. (2) SDK 1.0.0 진행 작업의 완료 상태와 실제 패키지 API를 확인한 뒤 외장 공간과 빌드 잠금이 확보되면 DispatchLab 빌드 및 합성 시험 두 건 재실행. (3) 별도로 승인된 기기와 계정에서 App Attest·Train 발급자·실제 BYOA 연결, 재실행 후 세션 복원, 사용자 승인 및 도구 결과를 각각 확인. (4) TestFlight·공개 출시·개인정보 응답을 실제 증거로 구분해 기록. iPhone 18과 피클은 현재 다른 세션의 Filter 검증용이므로 조작하지 마세요. 새 배포, 권한 변경, 유료 호출, 개인 미디어 전송은 명시 승인 없이 진행하지 마세요.
```
