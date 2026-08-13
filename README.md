# Taption Train

iPhone용 SwiftUI/MapKit 앱의 첫 번째 기반 구현이다.

- 상단 Google AdMob 배너는 개발 중 계정 보호를 위해 Google 공식 테스트 ID를 사용한다.
- 하단 메뉴는 홈·경로·관전·투어 4개다.
- 홈 지도는 번들 GeoJSON으로 전국 시·도·시군구 및 서울 동 경계를 표시한다.
- 홈 지도는 수도권 철도 24개 노선, 967개 역 seed, 현재 위치 아이콘, 선택 경로 활성/비활성 상태를 표시한다.
- 역 선택 시 양방향 시간표, 날짜 드래그, 오늘 복귀, 예상/갱신 시각 표시를 제공한다.
- 실제 출시 전 Xcode 빌드 설정의 `ADMOB_APPLICATION_ID`, `ADMOB_BANNER_UNIT_ID`를 운영 ID로 교체한다.
- 실제 출시 전 seed 시간표는 서울교통공사 등 공식·허가 데이터로 교체해야 한다.
