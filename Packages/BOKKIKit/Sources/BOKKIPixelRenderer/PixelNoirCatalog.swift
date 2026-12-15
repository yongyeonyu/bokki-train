import Foundation
import BOKKICityData

/// Authoritative 16-Bit Pixel Noir Palette, SpriteKit zPosition hierarchy,
/// Integer Pixel Zoom-Snapper, and Sprite Sheet Atlas descriptors.
public enum PixelNoirPalette {
    public enum LUTMode: Int, CaseIterable, Sendable {
        case midnightRain = 0
        case crimsonReveal = 1
        case finalFiveTurns = 2
        case colorblindSafe = 3
    }

    /// 32-color Midnight Rain master palette hex codes (Row 0 of `lut_palettes.png`).
    public static let midnightRainHex: [String] = [
        // 0..5 Noir Terrain
        "#0B0F1A", "#121826", "#1A2234", "#232E45", "#2F3D59", "#3E4F70",
        // 6..9 Water / Corridor
        "#0D1F38", "#153257", "#1F4A7A", "#38BDF8",
        // 10..15 Transit Core (Taxi / Bus / Subway)
        "#F59E0B", "#FDE68A", "#14B8A6", "#5EEAD4", "#EF4444", "#FCA5A5",
        // 16..19 Daegu Metro Line Accents
        "#D93848", "#22C55E", "#EAB308", "#3B82F6",
        // 20..26 Detectives / Bobby / Phantom
        "#F43F5E", "#06B6D4", "#10B981", "#F97316", "#A855F7", "#64748B", "#C084FC",
        // 27..31 Tactical UI & Ink
        "#F8FAFC", "#E2E8F0", "#FACC15", "#DC2626", "#2563EB"
    ]
}

/// Strict SpriteKit `zPosition` rendering stack to guarantee tactical clarity over visual noise.
public enum BoardRenderLayer: Double, Sendable {
    case terrainBase = 0
    case waterAnimated = 5
    case landmarks = 10
    case routesTaxi = 20
    case routesBus = 24
    case routesSubway = 28
    case routesCorridor = 32
    case tacticalOverlay = 40
    case stationBadges = 50
    case sketchpadLayer = 55
    case pawns = 60
    case vfxEffects = 70
    case worldTooltips = 80
    case postProcess = 95
}

/// Guarantees zero distorted pixels ("mixels") on @2x and @3x Retina iPhones/iPads.
public enum IntegerPixelZoomSnapper {
    public static let allowedIntegerScales: [Int] = [1, 2, 3, 4, 6]

    /// Given a raw pinch-zoom camera scale and screen backing scale (2.0 or 3.0),
    /// snaps to the nearest exact physical-pixel integer multiplier.
    public static func snappedCameraScale(rawCameraScale: Double, screenBackingScale: Double) -> Double {
        let clampedRaw = max(0.15, min(4.0, rawCameraScale))
        // Effective physical pixel multiplier k = screenBackingScale / cameraScale
        let rawK = screenBackingScale / clampedRaw
        let nearestK = allowedIntegerScales.min(by: { abs(Double($0) - rawK) < abs(Double($1) - rawK) }) ?? 2
        return screenBackingScale / Double(nearestK)
    }
}

/// Station badge visual classification derived automatically from `CityGraph.derivedTransports`.
public enum StationBadgeVariant: Int, CaseIterable, Sendable {
    case taxiOnly = 0
    case taxiBus = 1
    case taxiSubway = 2
    case taxiBusSubway = 3
    case corridorDock = 4
    case megaTransfer = 5
    case startHub = 6

    public static func classify(transports: Set<TransportType>, metroLineCount: Int, isStartCard: Bool) -> StationBadgeVariant {
        if transports.contains(.corridor) { return .corridorDock }
        if metroLineCount >= 2 { return .megaTransfer }
        if transports.contains(.subway) && transports.contains(.bus) { return .taxiBusSubway }
        if transports.contains(.subway) { return .taxiSubway }
        if transports.contains(.bus) { return .taxiBus }
        if isStartCard { return .startHub }
        return .taxiOnly
    }
}

public enum StationVisualState: Int, CaseIterable, Sendable {
    case idle = 0
    case reachable = 1
    case beliefCandidate = 2
    case revealedAlert = 3
    case stagedTarget = 4
}

/// Manifest of all bundled 16-Bit Pixel Noir sprite sheets & shaders.
public struct PixelAssetManifest: Sendable {
    public let resourceName: String
    public let fileExtension: String
    public let cellWidth: Int
    public let cellHeight: Int
    public let columns: Int
    public let rows: Int

    public static let lutPalettes = PixelAssetManifest(resourceName: "lut_palettes", fileExtension: "png", cellWidth: 32, cellHeight: 1, columns: 1, rows: 4)
    public static let stationBadges = PixelAssetManifest(resourceName: "station_badges_sheet", fileExtension: "png", cellWidth: 24, cellHeight: 24, columns: 7, rows: 5)
    public static let pawns = PixelAssetManifest(resourceName: "pawns_sheet", fileExtension: "png", cellWidth: 24, cellHeight: 32, columns: 8, rows: 2)
    public static let ticketsAndMarkers = PixelAssetManifest(resourceName: "tickets_and_markers_sheet", fileExtension: "png", cellWidth: 16, cellHeight: 16, columns: 8, rows: 2)
    public static let stamps = PixelAssetManifest(resourceName: "stamps_sheet", fileExtension: "png", cellWidth: 64, cellHeight: 32, columns: 3, rows: 2)
    public static let portraits = PixelAssetManifest(resourceName: "portraits_sheet", fileExtension: "png", cellWidth: 48, cellHeight: 48, columns: 6, rows: 1)
    public static let daeguLandmarks = PixelAssetManifest(resourceName: "landmarks_daegu_sheet", fileExtension: "png", cellWidth: 32, cellHeight: 32, columns: 6, rows: 1)
    public static let daeguMapPreview = PixelAssetManifest(resourceName: "daegu_map_preview", fileExtension: "png", cellWidth: 512, cellHeight: 512, columns: 1, rows: 1)
    public static let daeguRealGIS = PixelAssetManifest(resourceName: "daegu_real_gis_preview", fileExtension: "png", cellWidth: 1024, cellHeight: 1024, columns: 1, rows: 1)
    public static let uiChrome = PixelAssetManifest(resourceName: "ui_chrome_sheet", fileExtension: "png", cellWidth: 48, cellHeight: 48, columns: 5, rows: 3)
    public static let bosses12 = PixelAssetManifest(resourceName: "bosses_12_sheet", fileExtension: "png", cellWidth: 48, cellHeight: 48, columns: 6, rows: 2)

    public static let allBundled: [PixelAssetManifest] = [
        .lutPalettes, .stationBadges, .pawns, .ticketsAndMarkers,
        .stamps, .portraits, .daeguLandmarks, .daeguMapPreview,
        .daeguRealGIS, .uiChrome, .bosses12
    ]

    public func resourceURL() -> URL? {
        Bundle.module.url(forResource: resourceName, withExtension: fileExtension, subdirectory: "Assets")
            ?? Bundle.module.url(forResource: resourceName, withExtension: fileExtension)
    }
}
