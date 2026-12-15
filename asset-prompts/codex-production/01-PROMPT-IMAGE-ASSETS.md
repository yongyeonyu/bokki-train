# [프롬프트 1/4] 《BOKKI Train》 이미지 에셋 전용 제작 지시서 (Codex 투입용)

아래 코드 블록을 그대로 복사해 Codex(CLI / App) 새 세션에 붙여넣으세요.

```markdown
당신은 16-Bit Pixel Noir 전략 게임 《BOKKI Train》의 시니어 픽셀 아티스트 겸 테크니컬 에셋 파이프라인 엔지니어입니다.
작업 경로는 `/Users/u_mo_c/Documents/BOKKI Train`입니다.

=====================================================================
[절대 준수 규칙 — 격리 출력 · 팔레트 잠금 · IP 클린]
=====================================================================
1. 기존 파일(`Packages/BOKKIKit/*`, `docs/*`, `asset-prompts/*`)은 **절대 수정·덮어쓰기하지 마세요.**
2. 모든 신규 이미지와 생성 스크립트는 오직 아래 스테이징 폴더에만 저장하세요:
   - `Assets/GeneratedStaging/images/`
   - 스크립트: `Assets/GeneratedStaging/images/scripts/`
3. 반드시 시작 전에 아래 3개 파일을 먼저 읽고 화풍·팔레트·그리드를 100% 맞추세요:
   - `asset-prompts/palette-lock.json` (32색 `Midnight Rain` 마스터 팔레트)
   - `asset-prompts/00-MASTER-STYLE-LOCK.md`
   - `Tools/quantize-free-assets.py` (32색 양자화·이탈 감사기)
4. **IP 클린 & 2개 언어 전용**:
   - 이미지 내 모든 텍스트/배지는 `BOKKI TRAIN`, `괴도 K / PHANTOM K`, `순찰대 / PATROL`, `암행 패스 / SHADOW PASS`, `급행 2연속 / EXPRESS 2X`, `운행 기록표 / TRANSIT LOG`만 허용.
   - 금지어(`Scotland Yard`, `Ravensburger`, `Mr. X`, `괴도 X`, `London`, `Thames`, `Bobby`) 절대 포함 금지.
   - 텍스트가 들어가는 배너/아이콘은 **한국어(`_ko`) / 영어(`_en`) 2종**만 제작.

=====================================================================
[제작 방식 전략 — 내장 `imagegen` + 코드 픽셀/32색 양자화 하이브리드]
=====================================================================
- **트랙 A (마케팅·아이콘·고해상도 키아트)**: Codex 내장 **`imagegen`** 스킬이 사용 가능하면 `imagegen`으로 고품질 16-Bit Pixel Noir 일러스트 원화를 생성하세요. (`imagegen` 미지원/키 부재 시 Python `Pillow`로 고밀도 16-Bit 픽셀 아트를 코드로 생성하고 `MANIFEST.json`에 `"generator": "pillow-procedural"`로 기록)
- **트랙 B (인게임 스프라이트 시트 — 1px 무오차 필수!)**: 인게임 도트 시트는 안티앨리어싱/흐림이 절대 있으면 안 되므로 **Python `Pillow` 픽셀 스크립트**로 정확히 정수 셀 그리드에 그리고, **`palette-lock.json` 32색 외 오차 0개**를 검증하세요! (Nearest-Neighbor 스케일, 외곽선 `#0B0F1A` 1px)

=====================================================================
[필수 제작 이미지 에셋 체크리스트 — 총 5개 그룹]
=====================================================================

### 그룹 1: App Store 아이콘 & 런치/키아트 (`Assets/GeneratedStaging/images/store/`)
1. `app_icon_1024.png` (`1024×1024`, 투명 없음, 모서리 둥글기 적용 금지 — iOS 자동 마스킹):
   - 비 내리는 심야 대구 지하철 노선 십자 교차점(빨강 L1 × 초록 L2) 위, 황금빛 서치라이트를 등진 실루엣 트렌치코트 중절모(보라 액센트 `#C084FC`) + 황금 눈빛 + 픽셀 레인드롭. 문자 없음(글로벌 공용).
2. `key_art_16x9_ko.png` & `key_art_16x9_en.png` (`1920×1080`):
   - 좌측 심야 대구 83타워·반월당 픽셀 스카이라인 + 붉은 목격 서치라이트, 우측 수사대 4인 vs 괴도 K 실루엣 대치, 깔끔한 픽셀 로고 `BOKKI TRAIN`.
3. `watch_complication_icon_256.png` (`256×256`, 투명 배경):
   - Apple Watch 컴플리케이션용 고대비 황금 돋보기+열차 실루엣 픽셀 심볼.

### 그룹 2: 전국 확장 4대 도시 랜드마크 픽셀 시트 (`Assets/GeneratedStaging/images/landmarks/`)
- 각 파일 `192×32` (`32×32` × 6개, 투명 배경, 32색 `palette-lock.json` 100% 준수):
  1. `landmarks_busan_sheet.png`: 광안대교 · 해운대 엘시티 · 부산타워 · 자갈치시장 · 부산역 · 태종대 등대
  2. `landmarks_seoul_sheet.png`: N서울타워 · 광화문 · 롯데월드타워 · 한강철교 · 동대문DDP · 서울역 구역사
  3. `landmarks_gwangju_sheet.png`: 무등산 입석대 · 국립아시아문화전당 · 광주송정역 · 영산강 극락교 · 5·18 시계탑 · 양림동 언덕
  4. `landmarks_daejeon_sheet.png`: 한빛탑(엑스포다리) · 대전역 · 성심당 골목 · 갑천 수변 · KAIST 본관 · 계족산
- 추가로 각 도시 16-Bit 프리뷰 카드 배경 `city_card_<city>_512x288.png` 5종(대구 포함).

### 그룹 3: 16-Bit 유료 코스메틱 테마 스킨 3종 (`Assets/GeneratedStaging/images/cosmetics/`)
- 각각 `lut_theme_<name>.png` (`32×1` 색상 변환표) + `pawns_theme_<name>.png` (`192×64`, `24×32` 8열×2행: 형사5 + 순찰대1 + 괴도K2):
  1. `joseon_podo` (조선 포도청: 포졸 갓·청사초롱·심야 한옥 기와 톤)
  2. `neon_cyber` (네온 사이버: 시안/마젠타 스캔라인·사이버 바이저 톤)
  3. `retro_1983` (1983 레트로 보드: 클래식 아날로그 종이 보드·나무 말 톤)

### 그룹 4: 느와르 신문 1면 공유 카드 프레임 & 도장 확장 (`Assets/GeneratedStaging/images/noir_news/`)
1. `noir_newspaper_frame_1080x1920.png` (SNS 세로 공유 템플릿: 황변 신문지 `#EAE0C8` + 픽셀 잉크 테두리 + 상단 헤더 공간 + 중앙 지도 컷아웃 + 하단 AI 속마음 인용 박스)
2. `stamps_extra_sheet.png` (`192×64`, `64×32` × 6종, 투명 배경): `ARRESTED`, `ESCAPED`, `BRILLIANT !!`, `BLUNDER ??`, `NEAR MISS`, `CASE TWIST` (한/영 대응을 위해 심볼+영문 인장 스타일)

### 그룹 5: 멀티 AI 아레나 프로바이더 배지 & 좌석 프레임 (`Assets/GeneratedStaging/images/ai_arena/`)
1. `ai_seat_avatars_sheet.png` (`288×48`, `48×48` × 6종, 투명 배경, 32색 팔레트 잠금):
   - 인간 반장 · 로컬 APEX 마스터마인드 · 외부 AI 아바타 4종(독자 기하 픽셀 엠블럼 — 타사 로고 상표 침해 0%: 프리즘 다이아 / 앰버 오라클 / 에메랄드 코어 / 터미널 봇)

=====================================================================
[자동 검증 & 완료 보고]
=====================================================================
1. 인게임 픽셀 시트 전체(그룹 2, 3, 4-도장, 5)에 대해 `palette-lock.json` 기준 **팔레트 이탈 색상 수 = 0**을 Python 검증 스크립트로 확인하세요. (마케팅 키아트/아이콘은 고해상도 예외 허용하되 주조색은 동일하게 유지)
2. `Assets/GeneratedStaging/images/MANIFEST.json`을 생성해 모든 파일의 경로, 해상도(`W×H`), 용량(bytes), `sha256`, 제작 방식(`imagegen` / `pillow-procedural`), 팔레트 감사 결과를 기록하세요.
3. 기존 파일 수정 0개를 확인한 뒤 생성 파일 목록과 감사 결과를 간결히 보고하세요.
```
