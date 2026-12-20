# 중구 시설과 진입로

중구 지도에는 7개 길목과 13개 건물 입구가 있다. 기본 도로 13개, 진입로 13개, 시설 사이 골목과 시장 연결로 5개가 양방향으로 연결된다. 추가 경로와 노란 입구는 그림의 배치에 맞춘 게임용 경로다. 길이와 이동 시간, 중간 유턴, 조우, 잔상과 다시보기가 같은 선을 이용한다.

건물이나 Q 말풍선의 추천을 누르면 시간이 멈춘다. 주황색 경로와 효과, 비용을 확인한 뒤 입구로 이동한다. 도중에 목적지를 바꾸면 방문 예약이 취소된다. 입구에 도착하면 행동 메뉴가 열린다. 행동 선택 전에는 비용이 들지 않으며 한 판에 시설별로 한 번 쓸 수 있다. 방문 중 추격이 시작되면 추격이 우선이다.

Q는 수사비, 노출도, 제보 시각, 픽업 시점과 길목 잠복 상황에 따라 조언을 바꾼다. 경찰이 받는 조언에는 신고되지 않은 도둑의 이동 계획을 사용하지 않는다. 경찰과 도둑의 시설별 효과와 비용은 [Chase.swift](../Sources/Chase.swift)의 Facility와 visit에서 관리한다.

## 위치 자료와 그림

[© OpenStreetMap contributors](https://www.openstreetmap.org/copyright) · ODbL 1.0. [시설 목록](../Sources/Assets.xcassets/Facilities.dataset/list.json)의 OSM 항목은 ODbL 1.0으로 제공한다. ref는 openstreetmap.org/ 뒤에 붙이는 객체 경로다. 원본 경위도를 JungGu 좌표로 변환하여 1m당 2px로 표시했다. way는 꼭짓점의 평균이다. x와 y는 시설 기준점, dx와 dy는 겹침을 피하기 위한 그림 이동량이다. 업소의 현 영업 상태를 보증하지 않는다. 경찰서는 기존 챕터의 [형사팀 출발점](../JUNGGU_MAP.md)을 썼다. [그린빌사우나](https://ltw.purpleo.kr/article/2540)는 남산동 위치를 별도로 반영했다. 건물 외관과 행동은 게임용 창작이다. 배경에는 Kenney CC0 에셋과 예시용 건물이 포함된다.

## 생성

macOS에서 Pillow가 설치된 Python으로 MiniCity에서 python3 facilities.py 실행 후 python3 preview.py를 실행한다. facilities.html은 초기 디자인의 오프라인 터치 메뉴 예시이며 게임 저장, 비용 차감 및 추격은 iOS 앱에서만 실행한다. 기존 5종과 새 8종은 shops.py와 facilities.py에 있다.
