# 가가 가가? · 새 프로젝트 인수인계 프롬프트

2026-12-21 KST에 확인한 상태다. 아래 블록을 새 프로젝트의 첫 채팅에 붙여 넣는다. 날짜가 바뀌면 Git, 디스크, 서명, App Store Connect 및 웹 방침의 실제 상태를 다시 확인한다.

```text
당신은 /Users/u_mo_c/Documents/BOKKI Train 저장소의 ‘가가 가가?’(DispatchLab) 개발을 인계받았습니다. 사용자에게 존댓말을 쓰고, 기존 미커밋 변경과 다른 세션 소유 파일을 보존하세요. 새 프로젝트의 작업 범위는 iPhone·iPad 가로 화면의 대구 중구 실시간 경찰·도둑 게임이며, 저장소 루트 README의 Taption Train 철도 앱(com.taption.train) 및 BOKKIApp의 BOKKI Train 보드게임(com.bokki.train)과 분리하세요. DispatchLab 번들 ID는 com.bokki.train.dispatchlab, ASC 앱 ID는 6848985894, BYOA 제품 ID는 train입니다. 최종 출시 번들 ID는 아직 확정하지 않았습니다.

먼저 prototypes/dispatch/DEVELOPMENT.md, prototypes/dispatch/README.md, prototypes/dispatch/BYOA_TOOLS.md, prototypes/dispatch/FINAL_RULES.md, prototypes/dispatch/Results/junggu-rebalanced.md를 읽고 git status와 최신 커밋을 확인하세요. 중구 첫 챕터 밸런스는 사용자가 고정했으므로 새 요청 없이 수치나 승률을 변경하지 마세요. 지도와 추격 규칙은 Sources/Chase.swift, 화면·터치는 Sources/App.swift, BYOA 설정·승인은 Sources/PracticeHub.swift, Azure Q는 Sources/QChat.swift와 Sources/VoiceQ.swift, 결제는 Sources/ReserveStore.swift를 확인하세요. 지도 제작 원본은 MiniCity/CityKit 및 Tools/City/JungGu이며 시안이 앱에 자동 반영되지는 않습니다.

확인된 이력: main의 4e1a794가 마지막으로 확인한 커밋입니다. 이 프롬프트 작성 시 prototypes/dispatch/DEVELOPMENT.md는 수정 상태, docs/handoff-dispatch-2026-12-20.md와 이 문서는 미추적 상태입니다. 커밋·푸시 여부는 새 프로젝트에서 재확인하세요. BYOA Swift SDK는 비공개 원격 1.0.0-rc.6 exact, revision fe08c2fc8e790b39c65397a39771f3d3676061f7로 고정하고 패키지 해석은 확인했습니다. 로컬 SDK 경로를 쓰던 직전 합성 시험 두 건은 통과했지만 원격 RC6 전환 후 DispatchLab 빌드·합성 시험은 아직 완료 근거가 없습니다.

별도 아카이브 /Volumes/TaptionEncoderWork2/dispatchTF/JG-1.0-6/DispatchLab.xcarchive는 iOS 1.0(6)이며 Build 6의 TestFlight 업로드가 보고됐습니다. 이 기록을 원격 RC6 전환 후 테스트 성공이나 App Store 공개 출시로 해석하지 마세요. 실제 원격 AI 계정 연결도 미검증입니다. Train 발급자는 비활성이고 확인한 서명·프로파일에 App Attest production 권한이 없습니다. bokki-byoa-train://connect는 AI 설정 화면만 열고 인증·실행을 하지 않습니다. train.game_state, train.route_suggestion은 읽기, train.map_highlight는 미리보기와 사용자 승인 후 지도 표시만 합니다. 숨은 상대 위치와 개인 자료를 AI에 전달하지 마세요.

Azure Q는 BYOA 허브와 별도입니다. 사용자가 직접 입력한 Azure 리소스·배포·API 키를 기기 키체인에 저장하며 이번 판 자유 대화 허용 시 인식된 질문, 최근 대화 최대 3회와 공개 게임 정보를 해당 Azure 리소스로 직접 보냅니다. 기기 내 음성 인식이 불가하면 질문별 허용 뒤 Apple 음성 인식을 사용합니다. StoreKit 거래 ID와 비상금 잔액은 기기 키체인에 저장합니다. 실제 상품 판매 등록은 개발 문서 기준 미완료입니다. 앱의 실제 데이터 흐름을 문구와 비교하세요.

개인정보 상태: /Users/u_mo_c/Documents/BOKKI BYOA/Docs/ASC-PRIVACY-20261221.md에 따르면 DispatchLab 전용 한국어 https://bokkiyaw.com/ko/privacy/dispatchlab/ 및 영어 https://bokkiyaw.com/privacy/dispatchlab/ 방침이 공개됐고, ASC의 한국어 URL과 기타 사용자 콘텐츠·게임 플레이 콘텐츠 응답이 게시·새로고침 확인됐습니다. 심사 제출은 하지 않았습니다. Build 6의 PrivacyInfo.xcprivacy는 수집 유형 0건이므로 다음 배포 전에 실제 동작, 방침, ASC 응답, 매니페스트의 정합성을 재대조하세요. BOKKIApp과 Taption Train의 개인정보 상태를 DispatchLab에 합치지 마세요.

빌드·시험은 마운트와 여유 공간을 확인한 담당 외장 작업 볼륨에만 두고 /tmp/bokki-build.lock으로 공용 Xcode 빌드를 직렬화하세요. 2026-12-21 확인한 /Volumes/TaptionEncoderWork2의 여유 공간은 약 12 KiB여서 현재 새 빌드를 시작할 수 없습니다. 이 볼륨은 /Volumes/외장형HDD/TaptionEncoderWork2.sparseimage의 공유 마운트이며 물리 HDD 여유와 내부 이미지 여유를 각각 df로 확인해야 합니다. 내부 디스크로 자동 대체하지 마세요. 소스, 미커밋 문서, 설치본, 지도 원본, 서명 앱, xcresult·검증 로그, 공유 이미지와 잠금은 보존하세요. /Volumes/외장형HDD/PreservedEvidence20261220 및 PreservedSimulatorData20261220은 보존 자료입니다.

다음 순서: (1) 사용자의 새 요청, git status, 실제 마운트·양쪽 여유 공간·잠금·기기·서명 상태 확인. (2) 공간과 잠금이 확보되면 DEVELOPMENT.md에 적힌 원격 RC6 앱 빌드와 두 합성 시험을 수행하고 결과를 기록. (3) 실기기 조작감, 인증된 BYOA 실계정 연결, TestFlight, App Store 공개 여부를 각각 독립적으로 확인. (4) 개인정보 방침·ASC·매니페스트와 실제 전송을 다음 배포 전 재대조. 사용자의 새로운 지시가 우선이며, 검증하지 않은 성공을 보고하지 마세요.
```
