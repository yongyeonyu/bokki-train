# Taption Train Rail World (Unity as a Library)

This is the Train-only Unity source project. It has no files copied from
`Taption tycoon`; its `Library/`, iOS export and generated Xcode products are
intentionally untracked.

## Native ownership

SwiftUI remains the app host and owns the ad banner, four-tab navigation,
location permission, timetable, route calculation and realtime-provider
contract. Unity owns only an optional map surface.

The native host sends JSON to the single `TaptionTrainRailWorldBridge` object:

- `ReceiveDatasetJson`: `bundleDate`, line colour list and normalized stations
  (`id`, `name`, line and coordinate),
  plus optional `routeShapes[{lineID,segments[[{lat,lon}]]}]` from the bundled
  OSM route vectors. When present, Unity creates one mesh per line and never
  joins independent OSM member ways with an invented straight edge.
- `ReceiveRealtimeJson`: normalized `stableID`, `lineID`, `lat`, `lon`,
  `direction` (`up`, `down`, `clockwise`, `counterclockwise`, or `unknown`) and
  status. TOPIS current-station rows must first be resolved by the native host
  to the exact bundled station coordinate for the same `lineID`. Each train is
  rendered as two cars only after its source coordinate snaps to the
  corresponding bundled `routeShapes` segment (within about 1 km); its heading
  follows that segment and reverses for `down`/`counterclockwise`. Trains with
  an unknown line, missing shape, invalid Korean coordinate, or off-route
  source point are omitted rather than being drawn off the railway.
- `SelectStation`: native selection reflection.
- `SetDetailLevel`: `overview`, `standard`, or `detail`.

`RailWorldBridge` deliberately does not call a transit provider. `datasetReady`
is the only optional native callback and is defined with `DllImport("__Internal")`
only on a device export.

## Vehicle mesh

`RailVehicleMeshFactory` generates a two-car, generic metropolitan-EMU-style
3D mesh from code (beveled body, roof, glazing, bogies, line stripe and status
lamp). It uses no copied operational-vehicle photo, logo, livery artwork, FBX,
or other operator-owned asset; the native dataset injects only the line colour.
The retained `PixelTrain.svg` is an original source asset from the earlier
pixel-renderer experiment, not an imported vehicle image. Neither asset path
affects vector snapping or off-route hiding.

## Vector validation gate

Run `Scripts/validate-rail-vectors.sh` before an export. It checks the Train
bundle has exactly 24 named lines, a non-empty OSM relation source and shape
vector for every line, valid Korean coordinate ranges, and the required ODbL
attribution. It intentionally reports station order as **pending official
verification**: the current bundle itself says its route order must be checked
against an operator source before release. The script does not manufacture an
official order or alter the dataset.

## C# compile gate

Run `Scripts/verify-csharp.sh` before an export, and after any change to
`Assets/Scripts` or `Assets/Editor`. Unity projects are only source folders
until an Editor builds them, so a typo or a wrong Unity API call can otherwise
sit undetected until someone opens Unity and hits Play.

The script compiles the real sources against hand-written `UnityEngine` and
`UnityEditor` stubs in `.workbuddy-ai/verify/` using an isolated .NET SDK. It
is a **compile check, not a runtime check**: rendering, scene wiring, asset
references and player behaviour are still only verifiable in the Editor.

Five configurations are compiled, because the scripts branch on preprocessor
symbols and one build cannot cover them all:

```
runtime scripts (player)              Assets/Scripts, no symbols
runtime scripts (UNITY_IOS)           the shipping iOS branches
runtime scripts (UNITY_STANDALONE)    the desktop/editor mouse-input branch
runtime scripts (UNITY_IOS + EDITOR)  both at once
editor + export scripts               Assets/Editor with UNITY_EDITOR
```

Two details worth keeping:

- A multi-symbol value must use `%3B` for the separator. MSBuild splits an
  unescaped `;` into separate command-line properties and aborts with MSB1006
  before compiling anything.
- Each project fails loudly if its source glob matches no files. A wrong
  relative path otherwise makes MSBuild compile nothing and still report
  success, which reads as "the scripts compile" when nothing was compiled.

## Physical tourist-map context

`Assets/Resources/Map/korea-natural-earth-terrain-2026-08-16.json` is a
corridor-sized, simplified Natural Earth physical-vector payload: coastline,
major rivers, lakes, and named elevation points. The matching
`korea-relief-srtm-natural-earth-2026-08-16.png` is a cropped, low-resolution
Natural Earth shaded-relief raster derived from SRTM Plus. `KoreaTerrainLayer`
renders the relief below the exact rail vectors and keeps the physical vectors
above it; it does not bake routes into the image. The layer is built once, and
mountain labels are hidden at close station zoom so map interaction remains
responsive.

Sources and attribution:

- Natural Earth 10m physical vectors and elevation points, public domain:
  https://www.naturalearthdata.com/downloads/10m-physical-vectors/
- Natural Earth 10m shaded relief (SRTM Plus derived), public domain:
  https://www.naturalearthdata.com/downloads/10m-raster-data/10m-shaded-relief/
- Existing OSM rail/context extracts: © OpenStreetMap contributors, ODbL:
  https://www.openstreetmap.org/copyright
- Yeouido island polygon: OpenStreetMap relation 18367968, © OpenStreetMap
  contributors, ODbL:
  https://www.openstreetmap.org/relation/18367968

## Export

Use the installed Unity 6000.3.22f1, and export to the ignored build directory
(or another clean absolute directory outside this Unity source tree):

```sh
Unity/TaptionTrainRailWorld/Scripts/export-ios-as-library.sh \
  "$PWD/Unity/TaptionTrainRailWorld/Builds/iOS"
```

The output directory must be empty. The script fails before Unity starts when
the directory is inside the source tree but outside ignored `Builds`, or contains stale files, then
verifies `Unity-iPhone.xcodeproj`, `UnityFramework/UnityFramework.h`,
`UnityFramework/UnityFramework.tbd`, and `Data` as one matched export. Do not
copy a framework, Data directory, or IL2CPP output from Taption Tycoon.

## Full-screen lifecycle template

`Integration/TrainUnityBridge.h.template` and `.mm.template` define the
full-screen host sequence without creating a second Unity runtime:

1. Call `startFullScreenWithLaunchOptions:` once for the Unity-owned surface.
2. Send the dataset JSON before realtime JSON; both use the contracts documented
   in the template header and are ignored until the matching route vectors exist.
3. Forward `applicationWillResignActive`, `applicationDidEnterBackground`,
   `applicationWillEnterForeground`, and `applicationDidBecomeActive` to pause
   and resume the same framework instance.
4. Call `leaveFullScreen` to pause the renderer, and `unload` only when the
   framework will not be reused.

## Xcode integration gate

After a successful export, manually perform this deliberate integration batch:

1. Add the exported `Unity-iPhone.xcodeproj` to `TaptionTrain.xcodeproj` as a project reference.
2. Add a dependency on its `UnityFramework` target; embed and code-sign that product in `TaptionTrain`.
3. Add the exact exported `Data` and required Frameworks as resources/frameworks according to the Unity export's generated project settings.
4. Copy `Integration/TrainUnityBridge.h.template` and `.mm.template` into a native Objective-C++ bridge target, then expose its API to Swift through a bridging header or a Swift wrapper.
5. Attach Unity's root view only inside the dedicated map surface; retain the SwiftUI app shell above it. Forward app/scene lifecycle callbacks only after a device smoke test.

The templates intentionally are not compiled by this app yet. Before those five
steps the native SceneKit map remains the active, safe renderer.
