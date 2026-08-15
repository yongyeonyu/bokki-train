# MATCH3UI01 — Unity 지도 시안 대조 QA

## Comparison target

- **Source visual truth:** `/Users/u_mo_c/.codex/generated_images/019ffb9b-054e-78d0-8997-6f286269f9b2/exec-554573fa-91db-4282-93f5-b4ec725b30b0.png`
- **Source comparison copy:** `/tmp/taption-train-choice3-source-normalized-v3.png`
- **Implementation capture:** `/tmp/taption-train-home-diagnostic-choice3-v11.png`
- **Full-view evidence:** `/tmp/taption-train-choice3-full-ui-comparison-v9.png`
- **Original source dimensions:** 853 × 1844 px.
- **Normalized comparison dimensions:** source 780 × 1688 px; physical iPad capture 780 × 1688 px; combined comparison 1560 × 1688 px. The source was scaled to the physical capture size before the side-by-side review, so no finding below is caused by image density or device chrome.
- **Viewport/state:** physical iPad Pro 12.9 (6th generation), TaptionTrain Debug, Home tab, Korean locale, deterministic timetable seed, `-RailDesignViewport` central-Seoul capture viewport at the reference's displayed zoom (x21.2 versus source x21.3). The debug viewport only affects this QA capture; production launch still uses current/last location.
- **Focused regions reviewed:** top advertising/header/search stack; central rail/vehicle/station composition; Han River/park context; lower map HUD, legend, controls, and four-tab bar.

## What was verified

- The installed iPad build renders the Unity-as-a-Library map, not the old MapKit/SceneKit map.
- The current capture contains actual OSM-derived road, water, park, and 24-line rail vectors; rails remain rendered from the bundled OSM route members and have a 2-physical-pixel core.
- Two-car generated-art trains are visible and constrained to source route vectors; timetable estimates and real-time rows share the same on-track rendering path.
- Unity geometry smoke passed: `RAIL_VEHICLE_SMOKE_PASS`.
- Angle/articulation smoke passed: `ANGTRAIN01_PASS`.
- Physical iPad Debug build, install, launch, and capture succeeded.
- Vector validation passed for 24 lines, 3,142 route segments, and 32,967 coordinates. The validator still reports official station-order verification as pending, so this is not evidence for a 100% operator-order claim.

## Comparison history

1. **Earlier comparison — `/tmp/taption-train-choice3-full-ui-comparison-v5.png`**
   - Findings: city view was too wide, route/station/train density did not match the selected composition, and the source-backed road layer was too quiet.
   - Fixes: added OSM road layers, set a capture-only Seoul viewport matching the source zoom, and introduced screen-cell station/train admission.

2. **Earlier comparison — `/tmp/taption-train-choice3-full-ui-comparison-v6.png`**
   - Findings: enlarged train and transfer tokens became larger than the source at the corrected city zoom.
   - Fixes: restored the compact 30–38pt two-car footprint, restored 28/36/44pt station hierarchy, and moved full-detail admission below the city reference level.

3. **Earlier comparison — `/tmp/taption-train-choice3-full-ui-comparison-v8.png`**
   - Findings: OSM park decals became a large, opaque patch over the southern map.
   - Fixes: retained the actual OSM park positions but reduced their maximum span and opacity.

4. **Latest comparison — `/tmp/taption-train-choice3-full-ui-comparison-v9.png`**
   - Result: map scale, rail-core width, token hierarchy, paper field, river, park cues, controls, HUD, and tabs are materially closer. The following P1/P2 differences remain.

## Findings

- **[P1] Synthetic source geography and actual-map requirement cannot both be visually identical**
  - Location: central map composition.
  - Evidence: the source uses an illustrative, selectively placed Seoul composition (river, parks, station labels, and route framing); the implementation shows factual OSM road/water/park/rail geometry at their real coordinates. The same zoom therefore produces a different feature distribution even with matching color, token, and camera treatment.
  - Impact: this is immediately visible in the full-view comparison and prevents the requested pixel-identical result.
  - Fix: choose one visual truth for release: either retain actual map data and accept an art-directed but geographically different composition, or authorize a fixed illustrative map layer that is no longer an exact real-map representation.

- **[P1] Live AdMob test creative cannot equal the static source ad card**
  - Location: top advertising slot.
  - Evidence: the source contains a branded Korean promotional card; the iPad implementation correctly displays the AdMob test creative and its test-mode label.
  - Impact: the above-the-fold difference is large and changes the header rhythm.
  - Fix: accept provider-controlled ad creative for production, or authorize a non-AdMob house-promotion slot for this exact state. Do not fake a third-party ad creative.

- **[P2] Actual station labels and source icon cadence still differ**
  - Location: central rail network.
  - Evidence: collision-aware real-station labels and source-derived transfer/entrance tokens remain denser and geographically distributed differently than the source's small curated set of named landmarks and decorative signs.
  - Impact: the implementation reads as an actual transit layer, while the source reads as a composed casual-game board.
  - Fix: after resolving P1 map-truth choice, tune landmark admission, label priorities, and generated token slots against that chosen map state.

- **[P2] Map surface texture and terrain silhouette are not identical**
  - Location: parks, river banks, and side streets.
  - Evidence: generated paper and park texture assets now match the source direction, but their placement and crop follow actual OSM polygons rather than the source's painted terrain shapes.
  - Impact: the surface feels related rather than identical when inspected side by side.
  - Fix: use art-directed tile imagery only if the factual-map constraint is relaxed; otherwise retain actual geometry and treat this as intentional stylization.

## Required fidelity surfaces

- **Fonts and typography:** Korean Noto/system text is legible, unmirrored, and collision-aware; the source's landmark labeling is more selectively art-directed. P2 remains until the map-truth decision establishes which label set is correct.
- **Spacing and layout rhythm:** native header/search/HUD/control/tab structure aligns closely in order, radii, and overall rhythm; provider-controlled ad height/content creates the visible P1 top-stack mismatch.
- **Colors and visual tokens:** warm paper, low-contrast road ink, blue water, green park texture, colored rails, white cards, and purple selected tab now follow the source palette closely. Actual feature distribution remains P1/P2, not a token mismatch.
- **Image quality and asset fidelity:** train, station entrance, transfer hub, paper, and park assets are app-owned generated raster assets used in Unity; no visible substitute SVG/CSS art was introduced for those source-style assets. Their placement remains bound to real vector data.
- **Copy and content:** map count/status are live app-state content; the source promotional copy cannot match while the functional AdMob test creative is present.

## Open questions

- Does the release prioritize the factual OSM map and real route geography, or pixel-level reproduction of the selected illustrative board? The two requirements conflict in the current source image.
- Should the active AdMob slot remain provider content, or may this exact visual state use a house-promotion card?

## Implementation checklist

1. Resolve the factual-map versus fixed-illustrated-map product decision.
2. Resolve whether the top slot is functional AdMob creative or a controlled house-promotion state.
3. Re-capture the resolved state on physical iPad and repeat same-size visual QA.

## Follow-up polish

- Fine-tune landmark label priority and per-token spacing after the above decisions.
- Sample exact paper/park texture opacity from the approved final art direction.

final result: blocked
