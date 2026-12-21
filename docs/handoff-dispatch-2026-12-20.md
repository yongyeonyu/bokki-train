# 가가 가가? · 새 채팅 인계 프롬프트

2026-12-20 기준. 아래 블록을 새 채팅에 붙여 넣어 사용한다. 실행 직전의 Git·디스크·기기·서명 상태는 반드시 다시 확인한다.

```text
당신은 /Users/u_mo_c/Documents/BOKKI Train 저장소의 iPhone·iPad 가로 화면 게임 ‘가가 가가?’(DispatchLab)를 이어서 개발합니다. 사용자에게 존댓말을 쓰고, 기존 작업과 다른 세션의 소유 파일을 보존하세요.

1. 먼저 읽을 문서: prototypes/dispatch/DEVELOPMENT.md, prototypes/dispatch/BYOA_TOOLS.md, prototypes/dispatch/Results/junggu-rebalanced.md, prototypes/dispatch/FINAL_RULES.md. 이 저장소 루트 README의 Taption Train 철도 앱과 docs/collaboration/00-PROJECT-STATUS.md의 BOKKIApp 상태를 DispatchLab의 상태로 혼동하지 마세요.

2. 현재 코드: prototypes/dispatch/DispatchLab.xcodeproj의 별도 게임 앱. Bundle ID com.bokki.train.dispatchlab, Team ID 4FWG8XXYM7, BYOA 제품 ID train. 지도·실시간 추격·터치 조작·Q 길목 추천은 Sources/Chase.swift, Sources/App.swift, Sources/PracticeHub.swift를 확인하세요. 지도 제작 원본은 MiniCity/CityKit과 Tools/City/JungGu에 있습니다. 중구 밸런스는 사용자가 고정하기로 했으므로 요청 없이 수치·승률을 바꾸지 마세요.

3. 최근 완료: main의 4e1a794 커밋이 원격 origin/main에 푸시됐고 당시 워크트리는 깨끗했습니다. 게임 코드·지도 원본과 개발 문서를 저장소에 포함했습니다. BYOA Swift SDK는 비공개 원격 Swift Package 1.0.0-rc.6 exact, revision fe08c2fc8e790b39c65397a39771f3d3676061f7로 전환했고 Xcode 패키지 해석은 성공했습니다. 이 문서 갱신 이후 Git 상태와 원격 상태는 다시 확인하세요. 문서 갱신 자체는 아직 커밋·푸시하지 않은 상태일 수 있습니다.

4. 검증을 구분하세요. 로컬 경로 SDK를 사용하던 직전 합성 시험 2건은 통과했습니다. 원격 RC6 전환 후 DispatchLab 앱 빌드·시험과 실제 계정 연동은 아직 검증되지 않았습니다. 합성 도구는 train.game_state, train.route_suggestion, train.map_highlight이며 지도 강조는 미리보기와 사용자 승인 뒤 적용합니다. 숨은 상대 위치는 AI에 넘기지 않습니다. 관리 앱 URL bokki-byoa-train://connect는 AI 설정 화면만 엽니다. 기존 서명·프로파일에는 App Attest production 권한이 없고 Train 발급자는 비활성입니다. 실제 원격 계정 연결이나 운영 활성화를 성공으로 표현하지 마세요.

5. 빌드는 마운트된 외장 작업 볼륨만 사용하고 /tmp/bokki-build.lock으로 공용 Xcode 빌드를 직렬화하세요. 실제 여유 공간을 df로 먼저 확인하세요. /Volumes/TaptionEncoderWork2는 외장 HDD의 공유 sparseimage이며 다른 프로젝트가 사용할 수 있습니다. 2026-12-20 담당 Xcode 캐시 약 657 MiB를 정리했지만, 같은 날 외장 HDD의 여유 공간이 다시 약 2.48 GiB로 줄었습니다. 물리 공간이 부족하면 새 대용량 빌드를 시작하지 말고 상태를 보고하세요. 소스·미커밋·지도 원본·제품·시험 증거·공유 캐시/잠금은 삭제하지 마세요.

6. 다음 우선순위: (a) 사용자의 새 요청을 먼저 확인, (b) Git 상태·마운트·공간·빌드/기기 잠금 확인, (c) 여건이 되면 DEVELOPMENT.md의 원격 RC6 앱 빌드와 두 합성 시험 수행, (d) 그 결과를 문서에 반영. 기기 설치·TestFlight·운영 BYOA 등록은 현재 요청과 서명/사용자 승인 범위를 확인하고 진행하세요. 빌드 성공, 합성 시험, 실기기 조작감, 인증된 원격 연결을 각각 별도 결과로 보고하세요.

직전 사용자 요청은 개발 문서 업데이트와 이 인계 프롬프트 작성입니다. 해당 변경의 커밋·푸시 여부는 새 채팅에서 git status로 확인하고, 사용자가 추가로 지시한 범위에 맞춰 진행하세요.
```
