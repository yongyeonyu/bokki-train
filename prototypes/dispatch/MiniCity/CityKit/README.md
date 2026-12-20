# CityKit 1 · 대구 중구와 강변 샘플

이 폴더는 독립된 지도 제작 도구다. 게임 빌드와 분리되어 있다. 도시마다 건물 그림을 새로 그리거나 간판을 손으로 옮길 필요 없이 공통 아틀라스와 지역별 지형 데이터를 조합한다.

## 실행

macOS의 Apple SD Gothic Neo, Python 3.10 이상, Pillow 10.1 이상을 사용한다. 이 작업공간에서는 /tmp/jgmapvenv/bin/python으로 실행했다. 폴더 안에서 다음 순서로 실행한다.

```sh
python3 render.py junggu.json river.json
python3 verify.py
```

새 지역은 river.json을 복제해 다른 id와 좌표를 넣고 파일 이름을 인수로 전달한다. 여러 파일을 한 번에 처리할 수 있다. 같은 id의 출력은 덮어쓰므로 중복시키지 않는다. atlas.py는 원본 시설 그림과 기본 중구 설정을 다시 만들 때만 실행한다. 상위 MiniCity의 facilities.py, shops.py, places.txt를 읽고 이 폴더의 atlas.png, assets.json, junggu.json을 다시 쓴다.

## 입력 규격

- version 1, id 영숫자와 하이픈, bounds [서쪽, 북쪽, 동쪽, 남쪽]. 모든 좌표는 평면 미터 단위이며 오른쪽이 동쪽, 아래가 남쪽이다. 경위도 입력은 아래 GeoJSON 어댑터가 자동 투영한다. seed는 선택이며 기본값은 301이다.
- credit 출처 문구, main 간선도로, local 골목, rail 철도는 각각 점 [x,y]이 두 개 이상인 선의 목록이다. blocks 건물 윤곽, parks 녹지, water 수면은 점이 세 개 이상인 다각형 목록이다. 레이어를 생략하면 빈 목록으로 처리한다. geometry에 상대 경로를 넣으면 이 여섯 레이어와 credit을 외부 JSON에서 읽는다.
- facilities는 kind, at [x,y], 선택 name을 담은 객체 목록이다. 사용 가능한 종류는 assets.json의 poi. 뒤 이름과 같다. 장식용 건물은 윤곽 중심을 우선하고 빈 곳을 절차적으로 채운다. 실제 층수, 건축 외관, 차량, 횡단보도와 나무는 현장 고증 대상이 아니다.
- 기존 자료에 없는 지역의 원천 지형과 시설 좌표, OSM 데이터 정제, 이동 경로 그래프 및 사건 설정은 별도로 필요하다. 실시간 지도 편집기나 자동 다운로드 기능은 포함하지 않는다.

## 출력 규격과 연동

각 id 폴더에 map.jpg, preview.jpg, layout.json을 만든다. 원본 해상도는 긴 변 4608px 이하, 최대 2.4px/m다. 앱의 지도와 오버레이가 같은 종횡비를 사용하도록 한다. 게임 좌표는 bounds의 좌측 상단을 빼고 scale을 곱해 구한다. 모든 픽셀 좌표는 좌측 상단 원점이다.

atlas.png의 256px 셀 50종은 자체 제작한 주택·상점·탑 30종, 수목 7종, 기존 프로젝트의 시설 그림 13종이다. assets.json의 rect는 [x,y,폭,높이], anchor는 셀 내부 지면 기준점, span은 건물 기준 폭이다. layout.json의 objects는 그리는 순서대로 [키, x, y, 표시 폭]이며 표시 폭을 span으로 나눈 배율을 셀과 기준점에 적용한다. 완성 지도를 배경으로 사용할 경우 오브젝트를 다시 그리지 않는다. 시설 pin은 실제 지점, anchor는 겹침을 피한 그림 위치, hit는 [왼쪽, 위, 오른쪽, 아래]다. 앱에서는 화면 배율에 맞춰 최소 터치 영역을 보정해야 한다. verify.py는 세 샘플의 자산 참조, 이미지 크기, 시설 수와 영역 겹침을 검사한다.

중구 지형은 기존 JungGu.json의 OpenStreetMap 자료를 사용했다. 배포 시 © OpenStreetMap contributors, ODbL 1.0 및 https://www.openstreetmap.org/copyright 고지를 유지한다. 강변은 합성 지형이다.

## OSM GeoJSON에서 한 번에 만들기

```sh
python3 geo.py pilot.geojson
python3 geo.py /path/to/new.geojson --id chapter-02
```

GeoJSON 어댑터는 외부 통신 없이 WGS84 경도·위도 순서의 FeatureCollection을 읽는다. id를 생략하면 파일명 본문을 사용한다. id.json과 id 폴더를 함께 생성한다. OSM 태그는 properties 바로 아래 또는 properties.tags에서 읽는다. 각 도로·철도는 선, 녹지·수면·건물은 다각형, 시설은 점 또는 다각형으로 넣는다. Multi 형식도 개별 도형으로 분리한다. 다각형은 외곽선만 사용하며 내부 홀과 GeometryCollection은 반영하지 않는다. 상세 태그 대응표는 geo.py의 kinds에 있다. 시설이 과밀해 배치할 수 없으면 오류를 내므로 더 작은 영역이나 대표 시설만 선택한다.

동서 12km, 남북 12km 이내 지역용 근사 투영이다. 출력 JSON의 projection을 사용해 x = (경도 − west) × sx, y = (north − 위도) × sy로 복원한다. 이후 위의 bounds와 scale 공식을 사용한다. pilot.geojson은 원격 다운로드 없이 동작을 확인하기 위한 합성 자료다. verify.py는 세 지역을 확인하고 이 합성 입력에서 6개 지형 분류와 시설, 거리와 터치 핀 좌표를 추가 검사한다.

## 중구 게임용 지도

이 폴더에서 `python3 game_map.py`를 실행하면 앱의 FacilityMap.png를 갱신한다. 원본 지도와 같은 지형과 아틀라스를 이용하며, 시설은 기존 게임의 진입로 및 터치 좌표에 고정한다. 지도 출처 표시는 게임 화면에서 그린다. 배경 생성은 도로 길이, 요금, 사건 파일을 변경하지 않는다. 독립 미리보기는 `render.py`를 사용한다.
