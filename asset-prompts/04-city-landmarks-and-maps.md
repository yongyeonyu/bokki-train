# 04. 한국 전국 도시 랜드마크(`32×32`) & 픽셀 지도 타일(`512×512`) 프롬프트

> **시인성 철칙**: 랜드마크와 도시 지형은 게임 말·정거장 배지보다 **한 단계 낮은 채도와 명도(Noir Slate `#121826 ~ #3E4F70`)**로 억제하고, 창문·노선 표시·수면 반사 등 **최소 2~4픽셀의 핵심 포인트 색**만 점등합니다.

---

## A. 도시별 랜드마크 스프라이트 시트 (`32×32` px · 6열 × 1행 = `192×32` px)

### 1) 대구 6대 랜드마크 (`landmarks_daegu_sheet.png` — 구현 완료 규격)
```text
[MASTER POSITIVE PREFIX]
32x32 pixel art miniature city landmark icons, 6 icons side by side on transparent background, subdued nocturnal architectural slate palette (#232E45 #2F3D59 #3E4F70) with tiny crisp accent lights and 1px #0B0F1A outline:
1) Daegu 83 Tower: slender dark tower silhouette with gold observation deck band (#FACC15) and crimson antenna tip (#DC2626).
2) Banwoldang Metro Dome: dark subway dome entrance with twin red (#D93848) and green (#22C55E) underground sign panels.
3) Suseong Lake Pavilion: tiny glowing amber Korean pavilion (#FDE68A) sitting above a dark blue pixel lake oval (#1F4A7A #38BDF8).
4) Dongdaegu KTX Train: sleek silver-white bullet train nose (#E2E8F0) with cobalt blue stripe (#3B82F6).
5) Sincheon Bridge: dark river water base (#153257) spanned by a crisp cyan illuminated steel arch (#38BDF8).
6) Line 3 Monorail: elevated dark concrete piers supporting a compact yellow monorail car (#EAB308).
```

### 2) 부산 6대 랜드마크 (`landmarks_busan_sheet.png` — Phase 2 유료 앱용)
```text
[MASTER POSITIVE PREFIX]
32x32 pixel art miniature Korean city landmark icons, 6 icons side by side on transparent background, subdued midnight architectural slate palette with crisp 1px #0B0F1A outline:
1) Gwangan Diamond Bridge: dark sea base (#0D1F38) with twin suspension towers and glowing cyan suspension cables (#38BDF8).
2) Jagalchi Fish Market: iconic seagull-wing wavy dark slate roof with warm amber harbor light strip (#F59E0B).
3) Haeundae Skyscrapers: trio of nocturnal coastal glass towers with scattered teal and gold pixel window lights (#5EEAD4 #FACC15).
4) Busan Tower (Yongdusan): octagonal white-steel observation tower with glowing crimson beacon top (#EF4444).
5) Seomyeon Underground Hub: dark metro crossroads dome with orange (#F97316) and green (#22C55E) line bars.
6) Suyeong River Ferry: dark nocturnal commuter ferry silhouette with tiny cyan wake pixels (#38BDF8) and warm cabin dots.
```

### 3) 서울·수도권 6대 랜드마크 (`landmarks_seoul_sheet.png` — Phase 3 IAP용)
```text
[MASTER POSITIVE PREFIX]
32x32 pixel art miniature Korean city landmark icons, 6 icons side by side on transparent background, subdued midnight architectural slate palette with crisp 1px #0B0F1A outline:
1) N Seoul Tower: iconic mountain silhouette topped by dark spire tower with glowing cyan-gold observation ring (#38BDF8 #FACC15).
2) Lotte World Tower: ultra-tall tapered midnight glass spire with subtle vertical highlight strip (#E2E8F0) and tiny red beacon.
3) Gwanghwamun Gate: traditional curved Korean palace roof silhouette in dark slate with warm lantern amber doorway (#F59E0B).
4) Yeouido 63 Building: gold-tinted dark rectangular tower (#F59E0B muted) beside dark Han River band (#153257).
5) Seoul Station Historic Dome: classic brick-toned red-slate dome (#D93848 muted) with glowing clock dot (#FDE68A).
6) Han River Water Taxi Dock: dark river pier with cyan water-corridor buoy (#38BDF8) and sleek nocturnal riverboat.
```

### 4) 광주 & 대전 랜드마크 (`landmarks_gwangju_daejeon_sheet.png` — 시즌 2 확장용)
```text
[MASTER POSITIVE PREFIX]
32x32 pixel art miniature Korean city landmark icons, 6 icons side by side on transparent background, subdued midnight architectural slate palette with crisp 1px #0B0F1A outline:
1) Gwangju Asia Culture Center (ACC): sleek low-slung geometric nocturnal plaza with glowing warm recessed light strip (#FACC15).
2) Gwangju Songjeong KTX Station: modern curved canopy roof with cobalt KTX nose (#3B82F6).
3) Yeongsangang Waterfront Corridor: twin dark bridge arches over shimmering deep-blue river (#1F4A7A #38BDF8).
4) Daejeon Expo Hanbit Tower: iconic futuristic circular ring-and-cone tower with glowing cyan core (#38BDF8).
5) Daejeon Line 2 Hydrogen Tram: sleek teal-and-white street tram silhouette (#14B8A6 #E2E8F0) on dark rail strip.
6) Gapcheon Riverside Bridge: nocturnal arched bridge spanning dark river with golden reflection pixels (#FACC15).
```

---

## B. 도시 지형 베이스 타일 생성 규칙 (`512×512` px 청크)

> **권장 제작 방식**: 도시 지형 베이스는 AI로 직접 그리면 실제 역 좌표와 어긋나므로, **`Tools/build-pixel-assets.py` (실제 한국 GeoJSON 투영 + Bayer 4×4 디더링)**로 좌표를 100% 정확하게 베이킹한 뒤, AI는 오직 **반복 가능한 타일 텍스처(비 오는 아스팔트 블록, 산악 등고선 패턴, 4프레임 수면 반짝임)** 생성에만 사용합니다.

```text
[MASTER POSITIVE PREFIX]
Seamless tileable 64x64 pixel art top-down nocturnal city map background texture, very low contrast midnight slate (#0B0F1A #121826 #1A2234), ordered Bayer 4x4 dithering, faint minimalist urban street blocks with sparse 1px dim warm window specks, designed strictly as an unobtrusive dark background layer beneath bright subway transit lines.
```
