# 01. 정거장 배지 · 티켓 · 추리 스케치패드 · 공식 도장 프롬프트

> 항상 `[00-MASTER-STYLE-LOCK.md]`의 **MASTER POSITIVE PREFIX**와 **MASTER NEGATIVE**를 결합해서 사용합니다.

---

## A. 정거장 3분할 배지 (`station_badges_sheet.png` · 셀 `24×24` px · 7열 × 5행)

```text
[MASTER POSITIVE PREFIX]
Game UI icon sprite sheet, top-down flat tactical boardgame station nodes, exact 24x24 pixel cell grid, 7 columns by 5 rows, evenly spaced on transparent background.
Columns (left to right) represent 7 transit combinations with color+shape double-coding and a dark slate center circle (#121826) reserved for station numbers:
Col 1: Taxi-only amber circle (#F59E0B).
Col 2: Taxi+Bus split circle (top amber #F59E0B, bottom teal #14B8A6).
Col 3: Taxi+Subway split circle (top amber #F59E0B, bottom crimson #EF4444) with a small diamond top notch.
Col 4: 3-way split iconic ring (amber #F59E0B, teal #14B8A6, crimson #EF4444).
Col 5: River Corridor dock badge (amber/teal top with glowing cyan water dock bar #38BDF8 at bottom).
Col 6: Mega Transfer Hub square double-rimmed gold (#FACC15) and crimson (#EF4444) frame.
Col 7: Start Card Hub amber circle with 4 tiny gold corner rivets (#FACC15).
Rows (top to bottom) represent 5 tactical states:
Row 1: Idle default.
Row 2: Reachable highlight with crisp 1px white outer ring (#F8FAFC).
Row 3: BeliefSet candidate with dashed electric cyan outer dots (#38BDF8).
Row 4: Reveal Alert with double crimson (#DC2626) and gold (#FACC15) warning ring.
Row 5: Squad Staged Target lock-on with emerald ring (#10B981).
```

---

## B. 트래블 로그 티켓 & 추리 스케치패드 (`tickets_and_markers_sheet.png` · 셀 `16×16` px · 8열 × 2행)

```text
[MASTER POSITIVE PREFIX]
16x16 pixel art micro-icon sprite sheet, 8 columns by 2 rows, sharp tabletop detective boardgame icons.
Row 1 (Travel Log Tickets & Slots):
1) Yellow-amber Taxi ticket (#F59E0B) with notched sides and letter "T".
2) Teal Bus ticket (#14B8A6) with notched sides and letter "B".
3) Crimson Subway metro ticket (#EF4444) with notched sides and letter "M".
4) Classified Black Ticket (#121826) with purple foil stripe (#C084FC) and gold "?" mark.
5) Brass Double-Move ticket (#FACC15) reading "2X".
6) Standard dark slate travel-log slot frame (#2F3D59).
7) Reveal-turn slot frame with gold border (#FACC15) and 4 corner rivets.
8) Active pulsing cyan slot frame (#38BDF8).
Row 2 (Detective Sketchpad & Move Review Grades):
1) Chalk yellow "?" suspect pin.
2) Crisp crimson "X" eliminated marker.
3) Cyan water wave corridor warning icon.
4) Emerald tactical ghost staged move arrow.
5) Bright amber-gold near-miss clash spark.
6) Cyan "!!" Brilliant move badge.
7) Green "!" Best move badge.
8) Crimson "??" Blunder move badge.
```

---

## C. 공식 잉크 도장 (`stamps_sheet.png` · 셀 `64×32` px · 3열 × 2행)

```text
[MASTER POSITIVE PREFIX]
64x32 pixel art distressed rubber ink stamp badges, 3 columns by 2 rows, Papers Please bureaucratic detective dossier style, double rectangular pixel border with subtle chipped ink gaps, crisp blocky uppercase pixel typography centered inside each stamp:
1) "ARRESTED" in deep crimson ink (#DC2626).
2) "AIDED" in police cobalt blue ink (#2563EB).
3) "ESCAPED" in bone white wax-seal monochrome (#E2E8F0).
4) "BRILLIANT" in electric cyan ink (#38BDF8).
5) "BLUNDER" in warning rose-red ink (#F43F5E).
6) "SECRET" in classified gold ink (#FACC15).
```

---

## D. 9-Slice 수사 서류철 UI 프레임 (`ui_chrome_9slice.png` · `48×48` px 타일)

```text
[MASTER POSITIVE PREFIX]
9-slice pixel art UI panel kit for a dark detective war room HUD, deep slate steel frame (#1A2234 fill, #2F3D59 bevel, #0B0F1A 1px outer border), tiny 2x2 riveted corners, matching minimalist ticket counter slot, Fischer chess clock LCD bar, and dark Shannon entropy meter gauge.
```
