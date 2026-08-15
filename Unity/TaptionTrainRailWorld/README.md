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
  corresponding bundled `routeShapes` segment (within about 3 km); its heading
  follows that segment and reverses for `down`/`counterclockwise`. Trains with
  an unknown line, missing shape, invalid Korean coordinate, or off-route
  source point are omitted rather than being drawn off the railway.
- `SelectStation`: native selection reflection.
- `SetDetailLevel`: `overview`, `standard`, or `detail`.

`RailWorldBridge` deliberately does not call a transit provider. `datasetReady`
is the only optional native callback and is defined with `DllImport("__Internal")`
only on a device export.

## Pixel train asset

Unity 6000's base project does not include the optional `com.unity.vectorgraphics`
SVG importer. `Assets/StreamingAssets/PixelTrain.svg` is therefore bundled as
the source of truth and `RailWorldBridge` safely renders its declared rectangular
pixels as small cuboids at runtime. This requires no preview package, renders a
two-car consist, applies each line's supplied colour to the stripe, and retains
the real-time status pixel. It never affects vector snapping or off-route hiding.

## Vector validation gate

Run `Scripts/validate-rail-vectors.sh` before an export. It checks the Train
bundle has exactly 24 named lines, a non-empty OSM relation source and shape
vector for every line, valid Korean coordinate ranges, and the required ODbL
attribution. It intentionally reports station order as **pending official
verification**: the current bundle itself says its route order must be checked
against an operator source before release. The script does not manufacture an
official order or alter the dataset.

## Export

Use the installed Unity 6000.3.22f1, and export to a clean absolute directory
outside this source checkout:

```sh
Unity/TaptionTrainRailWorld/Scripts/export-ios-as-library.sh /tmp/taption-train-railworld-ios
```

The exporter creates a Unity-iPhone Xcode project whose `UnityFramework`,
`Data`, and generated Frameworks are a matched set. Do not copy a framework,
Data directory, or IL2CPP output from Taption Tycoon.

## Xcode integration gate

After a successful export, manually perform this deliberate integration batch:

1. Add the exported `Unity-iPhone.xcodeproj` to `TaptionTrain.xcodeproj` as a project reference.
2. Add a dependency on its `UnityFramework` target; embed and code-sign that product in `TaptionTrain`.
3. Add the exact exported `Data` and required Frameworks as resources/frameworks according to the Unity export's generated project settings.
4. Copy `Integration/TrainUnityBridge.h.template` and `.mm.template` into a native Objective-C++ bridge target, then expose its API to Swift through a bridging header or a Swift wrapper.
5. Attach Unity's root view only inside the dedicated map surface; retain the SwiftUI app shell above it. Forward app/scene lifecycle callbacks only after a device smoke test.

The templates intentionally are not compiled by this app yet. Before those five
steps the native SceneKit map remains the active, safe renderer.
