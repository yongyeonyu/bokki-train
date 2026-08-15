# 지도 데이터 출처

- 전국 시·도·시군구 경계: KOSTAT 2013 기반 `southkorea/southkorea-maps` 자료. 저장소 표기 기준으로 공유·리믹스 가능.
- 서울 동 경계: 서울시/JUSO 2015 기반 `southkorea/seoul-maps` 자료. Apache License 2.0.
- 수도권 철도 선형: © OpenStreetMap contributors, Open Data Commons Open Database License 1.0. 앱 번들에는 2026-08-14 기준 OSM route relation의 rail way 좌표를 추출해 포함했다.
- 수도권 지하철 노선도 시각 참고: 서울교통공사_수도권 지하철 노선도 4종, 공공누리 1유형.
- 수도권 철도 노선색: Seoul Metropolitan Subway line color module 및 공개 노선도 자료를 기준으로 2026-08-14에 정리했다.
- 지도 바탕: Apple 기본 지도 타일·베이스맵을 사용하지 않고, 로컬 SceneKit 3D 월드에서 경계·노선·역·열차를 직접 렌더링한다.
- 차량 편성 참고: 서울시 도시철도 설계 기준과 공항철도 직통열차 공식 안내를 서비스 데이터에 보존한다. 지도 위 열차는 2량 축약 게임 토큰이며 실제 운영 편성과 혼동하지 않도록 표시한다.
- 실시간 위치: 서울 열린데이터광장 [서울시 지하철 실시간 열차 위치정보](https://data.seoul.go.kr/dataList/datasetView.do?infId=OA-12601&serviceKind=1&srvType=A), 일반 인증키 일일 호출 제한 및 이용약관을 따른다. 앱은 승인키를 기기 키체인에만 저장하고, `실시간`과 `정보 없음`을 구분한다.

번들 경계는 확대 단계별 렌더링을 위한 단순화·상세 레이어로 구성되어 있다. 출시 전 최신 공식 행정경계와 이용 조건을 다시 검증한다.
