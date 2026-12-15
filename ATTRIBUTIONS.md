# 지도 데이터 출처 (레거시 수도권 참고 자료)

- 전국 시·도·시군구 경계: KOSTAT 2013 기반 `southkorea/southkorea-maps` 자료. 저장소 표기 기준으로 공유·리믹스 가능.
- 서울 동 경계: 서울시/JUSO 2015 기반 `southkorea/seoul-maps` 자료. Apache License 2.0.
- 수도권 철도 선형: © OpenStreetMap contributors, Open Data Commons Open Database License 1.0. 앱 번들에는 2026-08-14 기준 OSM route relation의 rail way 좌표를 추출해 포함했다.
- 수도권 지하철 노선도 시각 참고: 서울교통공사_수도권 지하철 노선도 4종, 공공누리 1유형.
- 수도권 철도 노선색: Seoul Metropolitan Subway line color module 및 공개 노선도 자료를 기준으로 2026-08-14에 정리했다.

---

# 《BOKKI Train》 공식 데이터 · 오디오 · 폰트 · 픽셀 에셋 라이선스 및 증빙 대장 (`ISSUE-030`, `ISSUE-031`)

> 본 문서는 번들에 실제 포함된 모든 음원·폰트·지도 파일의 **SHA-256 해시 · 원작자 · 원본 URL · 라이선스 버전 · 변환/편집 내역**을 1:1 역조회 가능하도록 기록합니다. 앱 내 오프라인 `CreditsView`도 본 대장을 기준으로 렌더링됩니다.

## 1. 대구 실측 지형·도로·수계·철도 GIS 데이터 (`ISSUE-030` — 출처 투명 구분)
- **기계 검증 매니페스트**: `Tools/gis/bake-real-daegu-map.py` 실행 시 매 빌드마다 `daegu-gis-provenance.json`을 출력해 각 입력 레이어의 실제 사용 여부와 출력 PNG SHA-256을 기록합니다.
- **[현재 프리뷰 빌드 실제 사용] 행정구역 경계 & 대구 91개 역 WGS84 좌표**:
  - KOSTAT 2013 `southkorea-maps` (대구광역시 8개 구·군 폴리곤)
  - 철도산업정보센터(KRIC) 공공데이터, 공공누리 제1유형(출처표시) — 대구 도시철도 1·2·3호선 역 WGS84 좌표
- **[현재 프리뷰 빌드 대체 합성 지형 안내]**:
  - 현재 로컬 저장소에 OSM Overpass 캐시 및 Copernicus DEM 타일이 아직 적재되지 않아, 프리뷰 PNG의 신천·금호강·간선도로 및 팔공산·앞산 등고선은 `bake-real-daegu-map.py` 내부의 WGS84 대표 좌표 기반 **합성 대체 지형(Synthetic Fallback)**으로 생성됩니다.
- **[실측 베이크 전환 시 필수 귀속 (OSM/DEM 캐시 적재 후 적용)]**:
  - **OSM 도로·수계·철도 선형**: © OpenStreetMap contributors, [ODbL 1.0](https://opendatacommons.org/licenses/odbl/1-0/) (`OSMF Attribution Guidelines` 준수; 게임용 래스터 Produced Work 표시 + 파생 경로 DB 제공 의무 별도 검토).
  - **고도/지형 음영**: Copernicus DEM GLO-30 (© DLR e.V. 2010–2014 and © Airbus Defence and Space GmbH 2014–2018 provided under COPERNICUS by the European Union and ESA).

---

## 2. 번들 출하 오디오 26종 1:1 파일 해시·저작자·변환 이력 (`ISSUE-031`)
- **총 번들 용량**: `7,597,839 bytes` (`7.25 MiB` = BGM 6종 `6.87 MiB` + SFX 20종 `0.38 MiB`)
- **변환 파이프라인**: BGM은 macOS `afconvert -f m4af -d aac -b 96000` (96kbps AAC `.m4a`) 인코딩, SFX는 `afconvert -f caff -d ima4` (IMA4 ADPCM `.caf`) 인코딩.

### 2.1 BGM & 빗소리 스템 6종 (`Packages/BOKKIKit/Sources/BOKKIAudio/Resources/BGM/`)

| 번들 파일명 | 크기(B) | SHA-256 (앞16) | 원곡 제목 · 원본 파일 | 저작자 · 원문 출처 | 라이선스 | 가공/편집 내역 |
|---|---:|---|---|---|---|---|
| `bgm_noir_main.m4a` | 1,589,455 | `12d29522c2545630` | *"Covert Affair"* (`covert_affair.mp3`) | Kevin MacLeod (`https://incompetech.com/music/royalty-free/music.html`) | [CC BY 4.0](https://creativecommons.org/licenses/by/4.0/) | MP3→96kbps AAC `.m4a` 트랜스코딩 (무트리밍) |
| `bgm_noir_title.m4a` | 1,372,477 | `ee35bafa351f6245` | *"Night on the Docks - Sax"* (`night_on_the_docks_sax.mp3`) | Kevin MacLeod (`https://incompetech.com/music/royalty-free/music.html`) | [CC BY 4.0](https://creativecommons.org/licenses/by/4.0/) | MP3→96kbps AAC `.m4a` 트랜스코딩 (무트리밍) |
| `bgm_noir_tension.m4a` | 1,831,880 | `009656622abcff2f` | *"Spy Glass"* (`spy_glass.mp3`) | Kevin MacLeod (`https://incompetech.com/music/royalty-free/music.html`) | [CC BY 4.0](https://creativecommons.org/licenses/by/4.0/) | MP3→96kbps AAC `.m4a` 트랜스코딩 (무트리밍) |
| `bgm_tutorial_calm.m4a` | 1,771,983 | `f3ea6c72ad10b3c2` | *"Cool Vibes"* (`cool_vibes.mp3`) | Kevin MacLeod (`https://incompetech.com/music/royalty-free/music.html`) | [CC BY 4.0](https://creativecommons.org/licenses/by/4.0/) | MP3→96kbps AAC `.m4a` 트랜스코딩 (무트리밍) |
| `bgm_chiptune_rush.m4a` | 94,156 | `be180604536d588d` | *5 Action Chiptunes — Title Screen* (`Juhani Junkala [Retro Game Music Pack] Title Screen.wav`) | Juhani Junkala / SubspaceAudio (`https://opengameart.org/content/5-chiptunes-action`) | [CC0 1.0](https://creativecommons.org/publicdomain/zero/1.0/) | WAV→96kbps AAC `.m4a` 트랜스코딩 |
| `amb_midnight_rain.m4a` | 538,748 | `7e4ff5b9cecdf2d5` | *AMB Rain Loop 1* (`amb_rain_loop_1.wav`) | Kresiek (`https://opengameart.org/content/rain-loop`) | [CC0 1.0](https://creativecommons.org/publicdomain/zero/1.0/) | WAV→96kbps AAC `.m4a` 심리스 루프 인코딩 |

> **CC BY 4.0 법적 고지 (Kevin MacLeod 4곡 필수 표기)**:  
> *"Covert Affair"*, *"Night on the Docks - Sax"*, *"Spy Glass"*, *"Cool Vibes"* by Kevin MacLeod (incompetech.com)  
> Licensed under Creative Commons: By Attribution 4.0 License — `https://creativecommons.org/licenses/by/4.0/`  
> Changes made: transcoded to 96 kbps AAC `.m4a` for iOS bundle delivery.

### 2.2 코어 효과음(SFX) 20종 (`Packages/BOKKIKit/Sources/BOKKIAudio/Resources/SFX/` · 전원 CC0 1.0)

| 번들 파일명 | 크기(B) | SHA-256 (앞16) | 원본 파일명 | 저작자 · 출처 | 라이선스 | 가공 내역 |
|---|---:|---|---|---|---|---|
| `sfx_move_taxi.caf` | 5,252 | `69ded18e54c3f8b5` | `sfx_movement_footsteps1a.wav` | Juhani Junkala (`opengameart.org/content/512-sound-effects-8-bit-style`) | CC0 1.0 | IMA4 `.caf` 변환 |
| `sfx_move_bus.caf` | 7,394 | `d82dc865553ae40c` | `sfx_movement_jump1.wav` | Juhani Junkala (`512 Retro SFX`) | CC0 1.0 | IMA4 `.caf` 변환 |
| `sfx_move_subway.caf` | 39,218 | `9b4d4ef3120bc93e` | `twoTone2.mp3` | Kenney (`kenney.nl/assets/digital-audio`) | CC0 1.0 | IMA4 `.caf` 변환 |
| `sfx_shadow_pass.caf` | 38,028 | `8d7ea6c388a6ba70` | `sfx_sounds_negative1.wav` | Juhani Junkala (`512 Retro SFX`) | CC0 1.0 | IMA4 `.caf` 변환 |
| `sfx_express_2x.caf` | 14,466 | `2e2458d5d234bf2c` | `powerUp7.mp3` | Kenney (`kenney.nl/assets/digital-audio`) | CC0 1.0 | IMA4 `.caf` 변환 |
| `sfx_reveal_siren.caf` | 22,626 | `aaee1b7d504399ff` | `sfx_alarm_loop1.wav` | Juhani Junkala (`512 Retro SFX`) | CC0 1.0 | IMA4 `.caf` 변환 |
| `sfx_heartbeat.caf` | 109,394 | `fbc0444ac99e866f` | `heartbeat_cc0.mp3` | qubodup (`opengameart.org/content/heartbeat-single-sound`) | CC0 1.0 | IMA4 `.caf` 변환 |
| `sfx_near_miss.caf` | 7,904 | `925264700f0e5848` | `sfx_movement_jump13.wav` | Juhani Junkala (`512 Retro SFX`) | CC0 1.0 | IMA4 `.caf` 변환 |
| `sfx_stamp_arrest.caf` | 27,556 | `82ef27d8480e3382` | `door.wav` | Artisticdude (`opengameart.org/content/rpg-sound-pack`) | CC0 1.0 | IMA4 `.caf` 변환 |
| `sfx_arrest_fanfare.caf` | 16,200 | `f2e3f2478c09650a` | `sfx_sounds_fanfare1.wav` | Juhani Junkala (`512 Retro SFX`) | CC0 1.0 | IMA4 `.caf` 변환 |
| `sfx_escape_fail.caf` | 22,762 | `506fb190996eee5c` | `sfx_sounds_falling1.wav` | Juhani Junkala (`512 Retro SFX`) | CC0 1.0 | IMA4 `.caf` 변환 |
| `sfx_ticket_transfer.caf` | 13,854 | `ff52bc8d110036d0` | `sfx_coin_single1.wav` | Juhani Junkala (`512 Retro SFX`) | CC0 1.0 | IMA4 `.caf` 변환 |
| `sfx_sketch_pin.caf` | 6,306 | `b3b6cfa489a8ba3b` | `click1.wav` | Kenney (`kenney.nl/assets/ui-audio`) | CC0 1.0 | IMA4 `.caf` 변환 |
| `sfx_sketch_elim.caf` | 6,136 | `3b4b131ad0fe0483` | `click3.wav` | Kenney (`kenney.nl/assets/ui-audio`) | CC0 1.0 | IMA4 `.caf` 변환 |
| `sfx_mindlab_confirm.caf` | 20,348 | `112182d5b5e725a7` | `sfx_coin_cluster1.wav` | Juhani Junkala (`512 Retro SFX`) | CC0 1.0 | IMA4 `.caf` 변환 |
| `sfx_grade_brilliant.caf` | 10,692 | `a3063a8d74f3e8c9` | `sfx_sounds_fanfare2.wav` | Juhani Junkala (`512 Retro SFX`) | CC0 1.0 | IMA4 `.caf` 변환 |
| `sfx_grade_blunder.caf` | 9,060 | `1a998d4814bd59f3` | `sfx_sounds_error3.wav` | Juhani Junkala (`512 Retro SFX`) | CC0 1.0 | IMA4 `.caf` 변환 |
| `sfx_ui_click.caf` | 5,422 | `c5d3380f0022d204` | `click2.wav` | Kenney (`kenney.nl/assets/ui-audio`) | CC0 1.0 | IMA4 `.caf` 변환 |
| `sfx_log_open.caf` | 11,270 | `ebab31cbdf9cd023` | `sfx_menu_select2.wav` | Juhani Junkala (`512 Retro SFX`) | CC0 1.0 | IMA4 `.caf` 변환 |
| `sfx_rush_tick.caf` | 5,252 | `cbc35cfd1c644be3` | `sfx_menu_move4.wav` | Juhani Junkala (`512 Retro SFX`) | CC0 1.0 | IMA4 `.caf` 변환 |

> 예비 보관소(`Assets/FreeMediaVault/`, 총 941파일, 미번들)에 포함된 추가 Kevin MacLeod 3곡(*"I Knew a Guy"*, *"Dances and Dames"*, *"On the Cool Side"*)은 향후 Stage 2 추가 도시팩/OST 편입 시 동일 형식으로 해시·출처를 본 대장에 추가합니다.

---

## 3. 한글 + 영문 픽셀 폰트 (`Assets/Fonts/` · SIL OFL 1.1 전문 동봉)
- **Galmuri v2.40.4 (`Galmuri11.ttf`, `Galmuri11-Bold.ttf`, `Galmuri9.ttf`, `Galmuri14.ttf`)** — Copyright © Minseo Lee (`https://github.com/quiple/galmuri`), SIL Open Font License 1.1 ([Galmuri-OFL-LICENSE.txt](file:///Users/u_mo_c/Documents/BOKKI%20Train/Assets/Fonts/Galmuri-OFL-LICENSE.txt)).
- **NeoDunggeunmo v1.601 (`neodgm.ttf`)** — Copyright © Eunbin Jeong (`https://github.com/neodgm/neodgm`), SIL Open Font License 1.1 ([NeoDunggeunmo-OFL-LICENSE.txt](file:///Users/u_mo_c/Documents/BOKKI%20Train/Assets/Fonts/NeoDunggeunmo-OFL-LICENSE.txt)).

## 4. 자체 제작 16-Bit 픽셀 시트 11종 (`BOKKIPixelRenderer`)
- `BOKKIPixelRenderer/Resources/` 내 11개 PNG 시트는 본 프로젝트 자체 스크립트(`Tools/build-cohesive-ui-and-bosses.py`, `Tools/gis/bake-real-daegu-map.py` 등)로 생성된 독립 제작 에셋이며 32색 고정 팔레트(`palette-lock.json`) 양자화를 통과했습니다.
