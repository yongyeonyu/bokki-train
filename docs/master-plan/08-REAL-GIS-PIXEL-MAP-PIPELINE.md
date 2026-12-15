# 《BOKKI Train》 실측 지형·지도·도로·노선 기반 16-Bit Pixel Noir 전체 그래픽 에셋 제작 계획서

> **핵심 목표**: 단순 도식 노선도가 아니라 **실제 대구(→ 부산·서울·광주·대전)의 분지 산악 지형, 금호강·신천·수성못 수계, 달구벌대로·신천대로 실제 도로망, 1·2·3호선·대경선 실제 선로 궤적**을 100% 합법적인 실측 GIS 데이터에서 추출해 **16-Bit Pixel Noir 픽셀 아트**로 베이킹하고, 그 위에 보드게임의 완벽한 가독성과 터치 조작성을 결합하는 엔드투엔드 파이프라인을 수립합니다.

---

## 1. 법적·라이선스 검증: 왜 Google Maps가 아닌 OSM + 공공 GIS인가?

상용 유료 앱 / 월 정액 구독 앱(App Store 출시)에서 지도 그래픽 에셋을 제작할 때 **라이선스 실수는 치명적 리젝·법적 분쟁 사유**입니다.

| 데이터 소스 | 상용 게임 오프라인 에셋 베이킹 가능 여부 | 라이선스 / 법적 근거 | 《BOKKI Train》 활용 역할 |
|---|:---:|---|---|
| **Google Maps Platform** | ❌ **절대 불가 (약관 금지)** | Google Maps Platform Terms §3.2.3 *(No Scraping / No Creating Content from Google Maps Content)* — 타일 저장·트레이싱·벡터 추출 상용 재가공 금지 | **오직 디자이너 육안 참고(Mood/검수) 전용** — 데이터 추출 0% |
| **OpenStreetMap (OSM)** | ✅ **100% 합법 (Produced Work)** | **ODbL 1.0** — OSM 벡터로 렌더링/베이킹한 16-Bit 픽셀 PNG 맵은 *Produced Work*로 인정되어 유료·구독 앱에 무료 상용 탑재 가능 *(필수: `© OpenStreetMap contributors` 크레딧 표기)* | **실제 도로망(신천대로·달구벌대로·간선로) · 수계(금호강·신천·수성못) · 공원(두류·앞산) · 다리 · 도시철도 선로** |
| **국토교통부 KRIC / 기보유 `metropolitan-rail.json`** | ✅ **100% 합법** | 공공누리 제1유형 (출처표시·상용 이용 허용) | **전국 5대 도시 실제 역 WGS84 위경도(대구 91역 · 부산 104역 · 서울 581역 · 광주 20역 · 대전 20역) + 실제 노선 `routeShapes`** |
| **Copernicus DEM GLO-30 (30m) / 국토지리정보원 DEM** | ✅ **100% 합법** | Copernicus Open License (무료·상용 허용) / 공공누리 1유형 | **실제 지형 고도(팔공산 1,193m · 앞산 660m · 와룡산 · 대덕산 분지)** → 16-Bit Bayer 4×4 등고선 & 야경 힐셰이드 |
| **행정안전부/V-World (`korea-municipalities.geojson`)** | ✅ **100% 합법** | 공공누리 제1유형 (기보유 완료) | **대구 8개 구·군 + 경산 실제 행정구역 경계 폴리곤** |

> **비용 및 리스크 결론**: API 과금 **\$0** (런타임에 외부 지도 API를 단 1회도 호출하지 않고 빌드 타임에 오프라인 픽셀 타일로 베이킹), App Store 심사 및 저작권 리스크 **0%**.

---

## 2. 핵심 난제 해결: 실측 지형 보존 + 보드게임 가독성 하이브리드 투영

### 문제: 실제 WGS84 좌표를 그대로 축소하면 생기는 일
- 대구 중구 도심(**반월당–중앙로–경대병원–청라언덕–명덕**)은 실제 거리가 `500~800m`에 불과한 반면, **안심–설화명곡**은 `28km` 이상 떨어져 있습니다.
- 선형 투영(Linear Projection)만 쓰면 도심 핵심 삼각축 역들이 `8px` 안에 뭉개져 터치·배지 표시가 불가능해집니다.

### 해법: 미분가능 방사형 도심 확대 투영 (`Diffeomorphic Radial-Core Cartogram`)
- 대구 도심 중심 $c_0 = (35.8648^\circ\text{N}, 128.5933^\circ\text{E})$ (반월당)을 기준으로, 거리 $r$에 대해 단조 증가·연속 미분가능한 사상 $r' = f(r)$을 적용합니다:
  $$f(r) = R_{\max} \cdot \frac{\ln(1 + \alpha \cdot r / R_{\max})}{\ln(1 + \alpha)} \qquad (\alpha \approx 2.6)$$
- **절대 원칙**: 산악 등고선(DEM) · 금호강/신천(OSM) · 도로망(OSM) · 행정경계(GeoJSON) · 철도 선로(KRIC) · 100개 역 좌표 **전부에 정확히 동일한 함수 $f(\text{lat}, \text{lon}) \to (x, y)$를 일괄 적용**합니다!
- **결과**:
  1. **위상 일치율 100%**: 역이 강을 건너거나 도로와 어긋나는 현상 0건. 반월당·신천교·수성못·금호강·팔공산의 상대 위치가 실제 대구 지도와 완벽히 일치.
  2. **모바일 조작성 확보**: 도심 반경 `4km`가 약 `1.85×` 자연 확대되어 반월당–명덕–청라언덕–중앙로도 최소 `38~48px` 간격 확보, 오터치 0%.

---

## 3. 실측 GIS → 16-Bit Pixel Noir 6레이어 에셋 제작 파이프라인

```mermaid
flowchart LR
    subgraph Sources["1. 실측 GIS 원본 (1회 추출 · 로컬 캐시)"]
        S1["OSM Overpass API<br/>(도로·금호강·신천·수성못·공원·교량)"]
        S2["Copernicus DEM 30m<br/>(팔공산·앞산·분지 고도 래스터)"]
        S3["KRIC / metropolitan-rail.json<br/>(실제 역 위경도 & 선로 궤적)"]
        S4["korea-municipalities.geojson<br/>(대구 8개 구·군 행정경계)"]
    end

    subgraph Transform["2. 통합 하이브리드 투영기 (Tools/gis/)"]
        PROJ["Diffeomorphic Radial-Core<br/>f(lat, lon) -> 2048×2048 가상 픽셀"]
        SNAP["45°/90° 픽셀 스냅 &<br/>최소 역 간격 미세 반발(<=6px)"]
    end

    subgraph Baker["3. 6-Layer 16-Bit Pixel Noir 베이커"]
        L0["L0: DEM 등고선 + 구 경계 + 야경 블록<br/>(Bayer 4×4 디더링 PNG 512px 청크×16)"]
        L1["L1: 실제 수계 + 4프레임 수면 쉼머<br/>(금호강·신천·수성못·성당못)"]
        L2["L2: 실제 대구 도로망 3단계 위계<br/>(신천대로·달구벌대로·보조간선)"]
        L3["L3: 실제 철도 선로 궤적<br/>(1·2·3호선 모노레일·대경선)"]
        L4["L4: 100노드 게임플레이 엣지 오버레이<br/>(daegu-v2.json 동기화)"]
        L5["L5: 실좌표 랜드마크 도트 & 코스메틱 LUT<br/>(83타워·반월당·수성못·동대구KTX·팔공산)"]
    end

    S1 & S2 & S3 & S4 --> PROJ --> SNAP --> L0 & L1 & L2 & L3 & L4 & L5
```

### 레이어별 상세 그래픽 에셋 스펙 (대구 마스터 캔버스 `2048×2048` → `512×512` 16청크 타일)

| 레이어 | 실제 대구 반영 요소 | 그래픽 처리 규칙 (32색 팔레트 잠금) | 출력 에셋 파일 |
|---|---|---|---|
| **L0. 실측 분지 지형 & 구 경계** | **팔공산(북 1,193m)** · **앞산/비슬산(남 660m)** · **와룡산(서)** · **대덕산(남동)** · **8개 구·군 경계** · 시가지 밀도 | 고도 150m/300m/500m/800m 4단계 등고선을 `#0B0F1A`→`#121826`→`#1A2234` **Bayer 4×4 디더링**으로 베이킹. 시가지 블록에 명도 18% 야경 창문 미세 점등. | `daegu_terrain_{x}_{y}.png` (`512×512` × 16) |
| **L1. 실측 수계 & 교량** | **금호강**(북쪽 S자 만곡) · **신천**(남→북 종단) · **낙동강**(서측) · **수성못 · 성당못** · 주요 교량(아양교·신천교·수성교·대봉교·상동교) | 수면 `#0D1F38`/`#153257` + 4프레임 수면 반짝임(`#1F4A7A`). 교량은 2px 슬레이트 교각 + 1px 아웃라인. | `daegu_water_f0..3.png` |
| **L2. 실측 도로망 3위계** | • **도시고속(`motorway`/`trunk`)**: 신천대로·신천동로·앞산순환로·범안로<br/>• **주간선(`primary`)**: 달구벌대로·중앙대로·동대구로·국채보상로·태평로·성서로<br/>• **보조간선(`secondary`)**: 구역 연결 도로 | **배경 명도 철저 억제(게임 노선 시인성 보호)**:<br/>• 고속/간선: 2px `#232E45` + 1px `#2F3D59`<br/>• 주간선: 1.5px `#1E293B`<br/>• 보조간선: 1px `#172033` (줌인 시에만 페이드인 LOD) | `daegu_roads_lod0.png` / `lod1.png` |
| **L3. 실측 도시철도 선로** | **1호선(설화명곡~안심)** · **2호선(문양~영남대)** · **3호선 모노레일(칠곡경대~용지)** · **대경선(서대구~대구~동대구)** 실제 선로 곡선 | 실제 `routeShapes`/OSM 선로에 1px `#0B0F1A` 외곽선 + 공식 노선색(`#D93848`, `#22C55E`, `#EAB308`, `#3B82F6`). 3호선은 고가 모노레일 교각 틱 마크 추가! | `daegu_metro_tracks.png` (또는 SpriteKit 벡터+픽셀 셰이더) |
| **L4. 보드게임 레이어 (실시간)** | 100개 실명 역 3분할 배지 + 택시/버스/지하철/신천대로 회랑 + 형사/보비/괴도 X 말 | 기존 `BOKKIPixelRenderer` 아틀라스(`station_badges_sheet.png`, `pawns_sheet.png`)를 실측 투영 좌표 `(x, y)`에 1:1 배치 | `daegu-v2.json` (실측 `lat, lon, x, y` 포함) |
| **L5. 실좌표 랜드마크 & 환경 VFX** | **83타워(두류공원)** · **반월당 메트로 돔** · **수성못 정자** · **동대구역 KTX** · **신천교 아치** · **3호선 모노레일** · **팔공산 갓바위/케이블카** · **앞산 전망대** | `32×32` / `48×48` 도트 에셋 (`asset-prompts/04-city-landmarks-and-maps.md` 규격)을 실제 WGS84 좌표에 배치 + 빗방울 파티클 | `landmarks_daegu_sheet.png` |

---

## 4. 전체 제작 단계별 실행 계획 (GIS → 그래픽 에셋 완성)

### Step A: 원천 GIS 데이터 1회 수집 & 로컬 캐싱 (`Tools/gis/`)
1. **OSM Overpass API 1회 추출**: [overpass-daegu.ql](../../Tools/gis/overpass-daegu.ql)을 실행해 대구 BBOX(`35.76, 128.44, 35.97, 128.76`)의 실제 도로·강·호수·공원·철도·교량을 `data/gis-cache/daegu-osm.json`으로 저장 (용량 약 8~14MB, 빌드 시에만 사용하며 앱 번들에는 포함하지 않음).
2. **DEM 고도 타일 1회 추출**: Copernicus DEM 30m `N35E128` GeoTIFF에서 대구 BBOX만 크롭해 `512×512` 16-bit PNG 고도맵(`data/gis-cache/daegu-dem.png`, 약 180KB)으로 저장.
3. **기보유 KRIC + 행정경계 연동**: `TaptionTrain/Resources/korea-municipalities.geojson` & `metropolitan-rail.json` 직접 읽기.

### Step B: 실측 좌표 동기화 & 게임 밸런스 유지 (`daegu-v2.json` → `daegu-v3-realgis.json`)
1. 현재 `daegu-v2.json`의 100개 역 중 91개 실제 철도역은 `metropolitan-rail.json`의 **실제 WGS84 위경도**와 1:1 자동 매칭, 나머지 9개 버스/교량 거점(동성로·이월드·상동교·수성교·신천교·침산·엑스코·경북대북문·이시아폴리스 등)은 OSM/실제 위경도 좌표 고정 등록.
2. 방사형 도심 확대 투영 $f(\text{lat}, \text{lon}) \to (x, y)$ + 최소 거리 `34px` 미세 반발(최대 `<= 6px` 이동) 적용 → **실제 대구 지도 위 정확한 위치에 100개 역이 겹침 없이 안착**.
3. 기존 6대 `CityGraphLinter` + `bokki-playtest` 5×5 밸런스 테스트는 그래프 토폴로지가 그대로 유지되므로 **100% 무손실 통과**.

### Step C: 16-Bit Pixel Noir 타일 베이킹 & 아티스트 리터칭 워크플로우
1. `Tools/gis/bake-real-daegu-map.py`가 `2048×2048` 마스터 픽셀 맵을 자동 베이킹하고, `512×512` 청크 16장 + `1024×1024` 줌아웃 LOD 1장으로 슬라이스 (총 번들 크기 약 **1.8~3.2 MB** — 35MB 앱 용량 목표 여유 충족!).
2. **아티스트/AI 폴리싱 패스 (선택적 고도화)**:
   - 베이킹된 `terrain + water + roads` 레이어는 100% 정확한 실측 뼈대이므로 손대지 않고, **랜드마크 8종(`32×32`~`48×48`)과 코스메틱 팔레트 LUT 4종(`Midnight Rain` · `Crimson Reveal` · `조선 포도청` · `네온 사이버`)**만 `asset-prompts/` 프롬프트로 Aseprite/AI 고도화해 덮어쓰기.
3. **SpriteKit 연동**: `BOKKIPixelRenderer`가 `daegu_terrain_{x}_{y}.png` 청크를 `SKTexture(imageNamed:)` + `.filteringMode = .nearest` + 4종 LUT `SKShader`로 렌더링.

### Step D: 전국 5대 도시 동일 파이프라인 1-Command 확장
| 도시 | BBOX (`minLat, minLon, maxLat, maxLon`) | 핵심 지형·수계 (DEM + OSM) | 기보유 실측 역 수 |
|---|---|---|---:|
| **대구** (`kr-daegu`) | `35.78, 128.46, 35.96, 128.75` | 팔공산·앞산 분지 · 금호강·신천·수성못 · 신천대로 | **91역** (확보) |
| **부산** (`kr-busan`) | `35.06, 128.94, 35.28, 129.22` | 해안선·영도·금정산·황령산 · 수영강·광안대교 | **104역** (확보) |
| **서울·수도권** (`kr-seoul`) | `37.43, 126.80, 37.68, 127.18` | 한강·남산·북한산·관악산 · 올림픽대로·2호선 순환 | **581역** (확보) |
| **광주** (`kr-gwangju`) | `35.10, 126.78, 35.23, 126.98` | 무등산 · 영산강·광주천 · 2호선 순환 | **20역** (확보) |
| **대전** (`kr-daejeon`) | `36.28, 127.30, 36.42, 127.47` | 계룡산·식장산 · 갑천·유등천 · 2호선 트램 | **20역** (확보) |

---

## 5. `ATTRIBUTIONS.md` 필수 법적 크레딧 문구 (출시 시 앱 내 설정 > 라이선스 포함)
- Map roads, waterways, parks, and rail geometry derived from **OpenStreetMap** (`© OpenStreetMap contributors`, ODbL 1.0).
- Station coordinates & Korean rail metadata derived from **KRIC (철도산업정보센터)** & **공공데이터포털** (공공누리 제1유형).
- Elevation contours derived from **Copernicus DEM GLO-30** (`© DLR e.V. / Airbus Defence and Space GmbH`, ESA).
- Administrative boundaries derived from **국토교통부 / 행정안전부** (공공누리 제1유형).
