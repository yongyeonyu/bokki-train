# 《가가 가가?》 — 상용 에디션 (Commercial Edition v1.1 · Phase A–D 통합본)

> *"형사님, 피해자와 아는 사이십니까?"*  
> *"아니요. 저기 담 넘는 놈이요."*

실제 한국 도시(대구 6구역 + **부산 영도** + **경주 황리단길**) 위에서 **택시 예약 블러핑**, **경광등 양방향 포위**, **라쇼몽 K-드라마**, **7대 도파민 시스템**, 그리고 **은색 새 유물 보물찾기 & 3분 보물 레이드**를 즐기는 프리미엄 실시간 전술 추격 게임입니다.

---

## 상용 상품 정책
- **무료 체험**: `EP.01-1 중구 · 새벽의 한 프레임` 경찰 시점 + 유물 1호
- **본편 일시불 해금 (`com.bokki.gagagaga.fullgame`, ₩6,600 / \$4.99, Non-Consumable)**: 대구 6구역 + 부산 영도 + 경주 황리단길 + 도둑 진실 시점 + 3분 보물 레이드 + 유물 8/8(대구 6/6 트루 엔딩) + 훈장 12종·명물 도장 8종 + 진실 복기 카드
- **광고 0개 · 소모성 P2W 0% · 숨겨진 승률 보정 0% · 외부 API 키 불필요**

---

## Phase A–D 주요 고도화

### Phase A · `NationalTileKit` 전국 경량 2.5D 타일 프레임워크
- **공용 36종 K-Noir 2.5D 아틀라스**: `atlas_korea_albedo.png`(224.6 KB) + `atlas_korea_emissive.png`(319.4 KB) + `atlas_manifest.json`(15.7 KB) — **4종 시그니처 히어로 랜드마크(`83타워`, `수성못 영상음악분수`, `영도대교 도개교`, `경주 첨성대`)** 포함
- **8개 지역 `.regionpack.json` 합계 `199.0 KB`** (구역당 `21~28 KB`, `< 200 KB` 예산 완벽 준수)
- `TileChunkStreamer`(3단 LOD · 프러스텀 컬링 · Y-Sorting), `RegionPackLoader` + **GeoJSON 자동 변환 어댑터**(`adaptGeoJSON`)
- `swift test`: **6/6 PASS**

### Phase B · `HumanBaseline` 공정 밸런스 & 3막 페이싱
- **6,544판(`GagaArenaCLI`) 검증**: 6,384 캠페인(8챕터 × 2역할 × 3난이도 × 133) + 160 보물 레이드
- **핵심 불변식**: 안개 누수 **0건**, 단일 방향 80% 캡 **PASS**, 원장 오류 **0건**, 정상 종료 **100%**, 8/8 그래프 연결성 **PASS**
- **난이도 단조성 (`이야기 > 표준 > 극한`)**: **15/16 PASS** (`EP.01-1 중구 경찰` 표준 47.4% vs 극한 48.1% 1판 차 제외), 3막 페이싱(`brokerArrivalTime = 170s / 205s`), 보물 레이드 탈출률 **78.8%** (126/160)
- 상세 지표: [BALANCE_REPORT.md](Docs/BALANCE_REPORT.md)

### Phase C · 7대 도파민 시스템 & 3막 오디오 주스
1. **니어미스 (`0.6~1.5s`) + 히트스톱 줌펀치** (도둑 아드레날린 가속 / 경찰 직감 타깃)
2. **심리전 카운터 컷인 & 콤보 배율 (`x1.0 → x3.0`)** (`완벽히 속았다!` +150만·1.2초 혼란 `?!` / `네 수 읽었다!` 환급·4초 정밀 추적)
3. **보물 액티브 크리티컬 발굴** (황금 타이밍 `0.62~0.92` 탭 시 무소음 은밀 발굴 +100만)
4. **3분 보물 레이드 수배 별 (`★1~3`) & 피버 타임**
5. **12종 장비 덱 빌딩 (역할별 6종 중 2슬롯 자유 편성)** — 경찰(`이동검문·승차대조·무전침묵·드론정찰·잠복택시·광역수배`) / 도둑(`택시예약·가짜가방·보관자전거·보물미끼·지하철급행·CCTV루프`)
6. **`S/A/B/C` 랭크 · 12종 훈장 · 8종 지역 명물 도장** + **종료 직후 3초 자동 진실 하이라이트**
7. **4종 동적 BGM (`1.90 MB`) + 22종 절차적 SFX (`1.23 MB`)** — 3막 크로스페이드 + `0.15x` 슬로우모 덕킹/심장박동

### Phase D · 전국 확장 실증 (부산 영도 & 경주 황리단길)
- **부산 영도구 (`EP.02-1`)**: `.harborCoast` 바이옴 + `영도대교 개폐` 기믹 + `닻 봉인 만 원 봉투` 유물
- **경주 황리단길 (`EP.02-2`)**: `.historicMarket` 바이옴 + `황리단길 인파` 기믹 + `신라 금관 날개 파편` 유물

---

## 빌드 & 검증 명령

```sh
# 1. NationalTileKit 단위 테스트 (6/6)
cd "GagaGaga/Packages/NationalTileKit" && swift test

# 2. GagaCore 단위 테스트 (20/20) & 6,400+판 밸런스 리포트
cd "GagaGaga/Packages/GagaCore" && swift test
swift run GagaArenaCLI --matches 6400 --report "../../Docs/BALANCE_REPORT.md"

# 3. Xcode 프로젝트 재생성 & iOS 테스트 (6/6)
cd "GagaGaga/App" && xcodegen generate --spec project.yml
lockf -k /tmp/bokki-build.lock xcodebuild \
  -project GagaGaga.xcodeproj -scheme GagaGaga -configuration Debug \
  -destination 'platform=iOS Simulator,id=<SIM_UUID>' \
  -derivedDataPath /tmp/gagagaga-dd -jobs 2 CODE_SIGNING_ALLOWED=NO test
```
