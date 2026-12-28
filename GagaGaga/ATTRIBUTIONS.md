# 《가가 가가?》 (GagaGaga) — Open-Source & Asset Attributions

This document lists all third-party, open-data, Creative Commons, and original procedural assets included in `GagaGaga/App/Resources/`.

---

## 1. Geographic & Map Data (ODbL 1.0)

- **OpenStreetMap Contributors**
  - **License:** Open Database License (ODbL) 1.0 — https://opendatacommons.org/licenses/odbl/1-0/
  - **Copyright:** © OpenStreetMap contributors (`https://www.openstreetmap.org/copyright`)
  - **Usage:** Underlying Daegu Jung-gu road geometry and real-world landmark/facility reference coordinates used for CH.01 (`map_ch01_junggu_base.jpg`, `map_ch01_junggu_glow.png`), graded from the project's `FacilityMap.png` and `Facilities.dataset/list.json`.

---

## 2. Background Music (CC-BY 4.0)

The following seamless loop stems were excerpted, crossfaded, and EBU R128 loudness-normalized from Kevin MacLeod's noir jazz collection:

- **`bgm_investigate.m4a`** (~50.0s, −18 LUFS, AAC 96 kbps)
  - Source: *"Night on the Docks - Sax"* — Kevin MacLeod (`incompetech.com`)
  - File: `Assets/FreeMediaVault/BGM_Noir_KevinMacLeod_CCBY4/night_on_the_docks_sax.mp3`
  - License: Creative Commons: By Attribution 4.0 License (http://creativecommons.org/licenses/by/4.0/)
- **`bgm_chase.m4a`** (~48.0s, −16 LUFS, AAC 96 kbps)
  - Source: *"Spy Glass"* — Kevin MacLeod (`incompetech.com`)
  - File: `Assets/FreeMediaVault/BGM_Noir_KevinMacLeod_CCBY4/spy_glass.mp3`
  - License: Creative Commons: By Attribution 4.0 License (http://creativecommons.org/licenses/by/4.0/)
- **`bgm_fever_climax.m4a`** (~45.0s, −15.5 LUFS, AAC 96 kbps)
  - Source: *"Covert Affair"* — Kevin MacLeod (`incompetech.com`)
  - File: `Assets/FreeMediaVault/BGM_Noir_KevinMacLeod_CCBY4/covert_affair.mp3`
  - License: Creative Commons: By Attribution 4.0 License (http://creativecommons.org/licenses/by/4.0/)

*Required credit notice:*
> Music by Kevin MacLeod (incompetech.com)  
> Licensed under Creative Commons: By Attribution 4.0 License  
> http://creativecommons.org/licenses/by/4.0/

---

## 3. Ambient Sound & Biome Loops

- **`bgm_rain_ambient.m4a`** (~30.0s, −24 LUFS, AAC 64 kbps)
  - Source: `Assets/FreeMediaVault/SFX_CC0/amb_rain_loop_1.wav` (CC0 rain ambience collection — Ylmir / FreeMediaVault CC0 archive; Kenney UI SFX set referenced in archive under CC0 / www.kenney.nl)
  - License: Creative Commons Zero (CC0 1.0) — Public Domain Dedication (no attribution legally required; credited with gratitude).
- **`amb_city_dawn.m4a`** (~24.0s, −23 LUFS, AAC 64 kbps, seamless crossfaded stereo loop)
  - Source: **100% Original Procedural Synthesis** (`GagaGaga/Tools/build_audio.py`) — soft distant city hum, gentle dawn breeze, sparse warm bell harmonic bed, and muted horizon bird chirps.
- **`amb_harbor_night.m4a`** (~24.0s, −23 LUFS, AAC 64 kbps, seamless crossfaded stereo loop)
  - Source: **100% Original Procedural Synthesis** (`GagaGaga/Tools/build_audio.py`) — asynchronous ocean wave swells, distant cavernous ship foghorn rumble, harbor buoy clinks, and rigging wind.

---

## 4. Original Procedural Sound Effects (100% Project-Owned)

All 28 mono 16-bit 44.1 kHz `.wav` SFX files in `GagaGaga/App/Resources/Audio/` were synthesized procedurally using `GagaGaga/Tools/build_audio.py` (Python standard library DSP: oscillators, biquad filtering, ADSR envelopes, formant filtering, Schroeder reverb, soft saturation, and mastering EQ/sub polish). Zero external copyrighted samples are used:

- `sfx_radio_squelch.wav`
- `sfx_taxi_dispatch.wav`
- `sfx_siren_pulse.wav`
- `sfx_cuff_arrest.wav` *(re-mastered: steel ratchet transients + deep lock thud, −1.0 dBFS)*
- `sfx_escape_car.wav`
- `sfx_reveal_stinger_3hit.wav` *(re-mastered: Signature K-Drama 3-hit D-minor twist stinger, −1.0 dBFS)*
- `sfx_treasure_radar_cold.wav`
- `sfx_treasure_radar_warm.wav`
- `sfx_treasure_radar_hot.wav`
- `sfx_treasure_found.wav` *(re-mastered: gleaming Dmaj9 arpeggio + sub warmth, −1.0 dBFS)*
- `sfx_heartbeat_slowmo.wav`
- `sfx_ui_tap.wav` *(runtime micro-pitch variation `0.94...1.06`)*
- `sfx_ui_confirm.wav`
- `sfx_ui_alert.wav`
- `sfx_bluff_cancel.wav`
- `sfx_camera_shutter.wav`
- `sfx_nearmiss_whoosh.wav` *(re-mastered: Doppler air-tear + chest-punch sub apex, −1.0 dBFS)*
- `sfx_cutin_objection.wav` *(re-mastered: brass/gavel slam + whip crack clarity, −1.0 dBFS)*
- `sfx_crit_dig.wav`
- `sfx_combo_up.wav`
- `sfx_stamp_slam.wav`
- `sfx_drone_scan.wav`
- `sfx_voice_taesu.wav` *(gruff low-mid detective radio blip)*
- `sfx_voice_donggu.wav` *(nimble mid-high wry thief click-chirp blip)*
- `sfx_voice_q.wav` *(crisp electronic synth-terminal radio pip)*
- `sfx_voice_female.wav` *(soft clear alto chime-formant blip)*
- `sfx_order_whoosh.wav` *(tactical air-whip dispatch whoosh)*
- `sfx_bridge_horn.wav` *(resonant harbor drawbridge warning horn + mechanical rumble)*

---

## 5. Original Graded & Procedural Diorama Map Art (100% Project-Owned)

Generated deterministically by `GagaGaga/Tools/grade_diorama_maps.swift` using macOS CoreGraphics & CoreImage:

- **CH.01 Jung-gu** (`map_ch01_junggu_base.jpg`, `map_ch01_junggu_glow.png`) — K-Noir blue-hour grading of the project's `FacilityMap.png` (referencing ODbL 1.0 OSM geometry above) plus 13 facility emissive glow pools.
- **CH.02 Dong-gu** (`map_ch02_donggu_base.jpg`, `map_ch02_donggu_glow.png`) — Original procedural K-Noir diorama plate (Geumho River, Dongdaegu Station corridor).
- **CH.03 Suseong-gu** (`map_ch03_suseong_base.jpg`, `map_ch03_suseong_glow.png`) — Original procedural K-Noir diorama plate (Suseong Lake & fountain basin).
- **CH.04 Buk-gu** (`map_ch04_bukgu_base.jpg`, `map_ch04_bukgu_glow.png`) — Original procedural K-Noir diorama plate (Chilseong Market grid, Sincheon Stream, CCTV glow pools).
- **CH.05 Dalseo / Dalseong** (`map_ch05_dalseo_base.jpg`, `map_ch05_dalseo_glow.png`) — Original procedural K-Noir diorama plate (Duryu Park, IC highway cloverleaf, festival stage glow).
- **CH.06 Daegu Finale** (`map_ch06_finale_base.jpg`, `map_ch06_finale_glow.png`) — Original procedural night-rain citywide basin diorama (Palgongsan, Apsan, Geumho/Sincheon rivers, radial expressways).
