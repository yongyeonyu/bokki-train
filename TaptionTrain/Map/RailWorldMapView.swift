import CoreLocation
import SwiftUI

/// The rail-world surfaces the app can host.
///
/// The SceneKit surface is always available and is the default for a checkout
/// without a Unity export. The Unity surface is used automatically once
/// `Scripts/integrate-unity-ios.rb` has linked a generated `UnityFramework`.
/// Both renderers consume the same `RailFeatureModel`, so no screen or data
/// contract changes when the surface is swapped.
enum RailWorldRenderer: String, CaseIterable, Identifiable {
    case sceneKit
    case unity

    var id: String { rawValue }

    var displayName: String {
        switch self {
        case .sceneKit: return "SceneKit"
        case .unity: return "Unity"
        }
    }

    /// The surface this build should use. The decision is made once from the
    /// compile-time link state so a renderer is never half-selected.
    static let preferred: RailWorldRenderer =
        TrainUnityFrameworkHost.isUnityFrameworkLinked ? .unity : .sceneKit
}

/// Commands the SwiftUI HUD can send to whichever rail-world surface is
/// mounted. Keeping this renderer-neutral is what lets the home screen and the
/// watch screen share one set of map controls.
enum RailWorldMapCommand {
    case zoomIn
    case zoomOut
    case reset
    /// Recentres the map. `spanMeters` is the width of the visible area, so a
    /// caller can zoom to a station or pull back to a whole line.
    case focus(coordinate: CLLocationCoordinate2D, spanMeters: CLLocationDistance)
}

extension RailWorldMapCommand: Equatable {
    static func == (lhs: RailWorldMapCommand, rhs: RailWorldMapCommand) -> Bool {
        switch (lhs, rhs) {
        case (.zoomIn, .zoomIn), (.zoomOut, .zoomOut), (.reset, .reset):
            return true
        case let (.focus(lhsCoordinate, lhsSpan), .focus(rhsCoordinate, rhsSpan)):
            return lhsCoordinate.latitude == rhsCoordinate.latitude
                && lhsCoordinate.longitude == rhsCoordinate.longitude
                && lhsSpan == rhsSpan
        default:
            return false
        }
    }
}

/// A rail-world surface that accepts HUD commands.
@MainActor
protocol RailWorldMapCommandTarget: AnyObject {
    func handle(_ command: RailWorldMapCommand)
}

/// The single owner of "the mounted rail-world surface".
///
/// Exactly one surface is on screen at a time, and it registers itself when it
/// attaches and clears itself when it goes away.
///
/// A command sent while nothing is mounted is normally dropped, because a stale
/// zoom from a previous screen must not be replayed onto a new one. The one
/// exception is the command a screen sends as it appears: SwiftUI calls
/// `onAppear` before the representable's `didMoveToWindow`, so the watch
/// screen's initial camera preset used to be discarded and the map opened at
/// the previous screen's framing. Holding a single pending command — cleared
/// whenever a surface unregisters — delivers that preset without ever carrying
/// a command across a screen change.
///
/// `mountGeneration` covers the remaining ordering hazard. Tab changes are not
/// instantaneous: the outgoing screen's surface can still be registered when
/// the incoming screen's `onAppear` runs, in which case the preset would be
/// delivered to the *previous* surface and lost along with it. A screen that
/// needs a specific framing observes the generation and re-sends its preset
/// once its own surface has attached, which makes the outcome independent of
/// teardown order.
@MainActor
final class RailWorldCommandRouter: ObservableObject {
    static let shared = RailWorldCommandRouter()

    private weak var target: RailWorldMapCommandTarget?
    private var pendingCommand: RailWorldMapCommand?

    /// Incremented every time a surface attaches. Screens observe this to learn
    /// that their own surface is now ready to receive commands.
    @Published private(set) var mountGeneration = 0

    private init() {}

    func register(_ target: RailWorldMapCommandTarget) {
        self.target = target
        mountGeneration &+= 1
        guard let pendingCommand else { return }
        self.pendingCommand = nil
        target.handle(pendingCommand)
    }

    func unregister(_ target: RailWorldMapCommandTarget) {
        guard self.target === target else { return }
        self.target = nil
        // A command from the screen being torn down must not reach the next one.
        pendingCommand = nil
    }

    var isSurfaceMounted: Bool { target != nil }

    func send(_ command: RailWorldMapCommand) {
        guard let target else {
            pendingCommand = command
            return
        }
        target.handle(command)
    }

    /// Drops a command that was sent while nothing was mounted.
    ///
    /// A screen that sends a command as it appears and is then left before its
    /// surface attaches would otherwise leave that command behind for the next
    /// screen's map to pick up.
    func cancelPendingCommand() {
        pendingCommand = nil
    }
}

/// Hosts the rail-world surface selected by `RailWorldRenderer.preferred`.
struct RailWorldMapView: View {
    @ObservedObject var model: RailFeatureModel
    let onZoomRatioChanged: (Float) -> Void

    var body: some View {
        switch RailWorldRenderer.preferred {
        case .unity:
            UnityRailMapView(model: model, onZoomRatioChanged: onZoomRatioChanged)
        case .sceneKit:
            Metro3DMapView(model: model, onZoomRatioChanged: onZoomRatioChanged)
        }
    }
}
