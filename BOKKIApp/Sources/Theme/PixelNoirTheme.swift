import SwiftUI
import UIKit
import SpriteKit
import BOKKIPixelRenderer
import BOKKICityData
import BOKKICore

// MARK: - 16-Bit Pixel Noir Color Palette (4-Mode LUT + Colorblind-Safe Priority Lock)

public struct NoirResolvedPalette: Sendable, Equatable {
    public let mode: PixelNoirPalette.LUTMode
    public let taxiHex: UInt32
    public let busHex: UInt32
    public let subwayHex: UInt32
    public let corridorHex: UInt32
    public let shadowHex: UInt32
    public let line1Hex: UInt32
    public let line2Hex: UInt32
    public let line3Hex: UInt32
    public let alertHex: UInt32
    public let candidateHex: UInt32
    public let legalHex: UInt32
    public let bgTintHex: UInt32

    public static func palette(for mode: PixelNoirPalette.LUTMode) -> NoirResolvedPalette {
        switch mode {
        case .midnightRain:
            return NoirResolvedPalette(
                mode: .midnightRain,
                taxiHex: 0xF59E0B, busHex: 0x14B8A6, subwayHex: 0xEF4444,
                corridorHex: 0x38BDF8, shadowHex: 0xC084FC,
                line1Hex: 0xD93848, line2Hex: 0x22C55E, line3Hex: 0xEAB308,
                alertHex: 0xDC2626, candidateHex: 0x38BDF8, legalHex: 0xFACC15,
                bgTintHex: 0x0B0F1A
            )
        case .crimsonReveal:
            return NoirResolvedPalette(
                mode: .crimsonReveal,
                taxiHex: 0xF59E0B, busHex: 0x2DD4BF, subwayHex: 0xFB7185,
                corridorHex: 0x60A5FA, shadowHex: 0xE879F9,
                line1Hex: 0xF43F5E, line2Hex: 0x34D399, line3Hex: 0xFBBF24,
                alertHex: 0xEF4444, candidateHex: 0x60A5FA, legalHex: 0xFDE047,
                bgTintHex: 0x160B14
            )
        case .finalFiveTurns:
            return NoirResolvedPalette(
                mode: .finalFiveTurns,
                taxiHex: 0xFBBF24, busHex: 0x38BDF8, subwayHex: 0xF43F5E,
                corridorHex: 0x818CF8, shadowHex: 0xD8B4FE,
                line1Hex: 0xE11D48, line2Hex: 0x10B981, line3Hex: 0xF59E0B,
                alertHex: 0xF43F5E, candidateHex: 0x38BDF8, legalHex: 0xFDE68A,
                bgTintHex: 0x110C1E
            )
        case .colorblindSafe:
            // Okabe-Ito high-contrast palette: distinct across Deuteranopia / Protanopia / Tritanopia!
            return NoirResolvedPalette(
                mode: .colorblindSafe,
                taxiHex: 0xE69F00, busHex: 0x56B4E9, subwayHex: 0xD55E00,
                corridorHex: 0x0072B2, shadowHex: 0xCC79A7,
                line1Hex: 0xD55E00, line2Hex: 0x009E73, line3Hex: 0xF0E442,
                alertHex: 0xCC79A7, candidateHex: 0x56B4E9, legalHex: 0xF0E442,
                bgTintHex: 0x0A0E17
            )
        }
    }

    public func transportColor(_ transport: TransportType) -> Color {
        switch transport {
        case .taxi: return Color(hex: taxiHex)
        case .bus: return Color(hex: busHex)
        case .subway: return Color(hex: subwayHex)
        case .corridor: return Color(hex: corridorHex)
        }
    }

    public func ticketColor(_ ticket: TicketType) -> Color {
        switch ticket {
        case .taxi: return Color(hex: taxiHex)
        case .bus: return Color(hex: busHex)
        case .subway: return Color(hex: subwayHex)
        case .black: return Color(hex: shadowHex)
        }
    }
}

public enum NoirColor {
    public static let bgDeep       = Color(hex: 0x0B0F1A)
    public static let bgPanel      = Color(hex: 0x121826)
    public static let bgCard       = Color(hex: 0x1A2234)
    public static let border       = Color(hex: 0x2F3D59)
    public static let borderBright = Color(hex: 0x3E4F70)

    public static let waterDeep    = Color(hex: 0x0D1F38)
    public static let waterGlow    = Color(hex: 0x38BDF8)

    public static let taxi         = Color(hex: 0xF59E0B)
    public static let taxiLight    = Color(hex: 0xFDE68A)
    public static let bus          = Color(hex: 0x14B8A6)
    public static let busLight     = Color(hex: 0x5EEAD4)
    public static let subway       = Color(hex: 0xEF4444)
    public static let corridor     = Color(hex: 0x38BDF8)
    public static let shadowPass   = Color(hex: 0xC084FC)

    public static let line1Red     = Color(hex: 0xD93848)
    public static let line2Green   = Color(hex: 0x22C55E)
    public static let line3Gold    = Color(hex: 0xEAB308)

    public static let inkPrimary   = Color(hex: 0xF8FAFC)
    public static let inkSecondary = Color(hex: 0x94A3B8)
    public static let alertCrimson = Color(hex: 0xDC2626)
    public static let accentGold   = Color(hex: 0xFACC15)

    public static func unitColor(index: Int, role: PoliceRole) -> Color {
        if role == .bobby { return Color(hex: 0x60A5FA) }
        switch index {
        case 0: return Color(hex: 0xF43F5E)
        case 1: return Color(hex: 0x06B6D4)
        case 2: return Color(hex: 0x10B981)
        case 3: return Color(hex: 0xF97316)
        default: return Color(hex: 0xA855F7)
        }
    }

    public static func unitUIColor(index: Int, role: PoliceRole) -> UIColor {
        UIColor(unitColor(index: index, role: role))
    }

    /// Guaranteed high-contrast ink color for solid character callout pills.
    public static func badgeTextUIColor(for fill: UIColor) -> UIColor {
        var r: CGFloat = 0, g: CGFloat = 0, b: CGFloat = 0, a: CGFloat = 1
        fill.getRed(&r, green: &g, blue: &b, alpha: &a)
        let luma = 0.299 * r + 0.587 * g + 0.114 * b
        return luma > 0.58 ? UIColor(hex: 0x070B14) : UIColor(hex: 0xFFFFFF)
    }

    public static func ticketColor(_ ticket: TicketType, palette: NoirResolvedPalette = .palette(for: .midnightRain)) -> Color {
        palette.ticketColor(ticket)
    }

    public static func transportColor(_ transport: TransportType, palette: NoirResolvedPalette = .palette(for: .midnightRain)) -> Color {
        palette.transportColor(transport)
    }
}

public extension Color {
    init(hex: UInt32, alpha: Double = 1.0) {
        self.init(
            .sRGB,
            red: Double((hex >> 16) & 0xFF) / 255.0,
            green: Double((hex >> 8) & 0xFF) / 255.0,
            blue: Double(hex & 0xFF) / 255.0,
            opacity: alpha
        )
    }
}

public extension UIColor {
    convenience init(hex: UInt32, alpha: CGFloat = 1.0) {
        self.init(
            red: CGFloat((hex >> 16) & 0xFF) / 255.0,
            green: CGFloat((hex >> 8) & 0xFF) / 255.0,
            blue: CGFloat(hex & 0xFF) / 255.0,
            alpha: alpha
        )
    }

    func blended(over base: UIColor) -> UIColor {
        var fr: CGFloat = 0, fg: CGFloat = 0, fb: CGFloat = 0, fa: CGFloat = 1
        var br: CGFloat = 0, bg: CGFloat = 0, bb: CGFloat = 0, ba: CGFloat = 1
        getRed(&fr, green: &fg, blue: &fb, alpha: &fa)
        base.getRed(&br, green: &bg, blue: &bb, alpha: &ba)
        let inv = 1.0 - fa
        return UIColor(red: fr * fa + br * inv, green: fg * fa + bg * inv, blue: fb * fa + bb * inv, alpha: 1.0)
    }
}

// MARK: - Nearest-Neighbor Pixel Sprite Sheet Slicer (Zero Blurring!)

@MainActor
public final class PixelSpriteStore {
    public static let shared = PixelSpriteStore()

    private var sheetImages: [String: UIImage] = [:]
    private var uiCache: [String: UIImage] = [:]
    private var textureCache: [String: SKTexture] = [:]

    private init() {}

    public func fullImage(_ manifest: PixelAssetManifest) -> UIImage? {
        if let cached = sheetImages[manifest.resourceName] { return cached }
        guard let url = manifest.resourceURL(),
              let data = try? Data(contentsOf: url),
              let img = UIImage(data: data) else { return nil }
        sheetImages[manifest.resourceName] = img
        return img
    }

    public func cellImage(_ manifest: PixelAssetManifest, col: Int, row: Int) -> UIImage? {
        let key = "\(manifest.resourceName)_\(col)_\(row)"
        if let cached = uiCache[key] { return cached }
        guard let sheet = fullImage(manifest), let cg = sheet.cgImage else { return nil }
        let safeCol = max(0, min(manifest.columns - 1, col))
        let safeRow = max(0, min(manifest.rows - 1, row))
        let rect = CGRect(
            x: safeCol * manifest.cellWidth,
            y: safeRow * manifest.cellHeight,
            width: manifest.cellWidth,
            height: manifest.cellHeight
        )
        guard let cropped = cg.cropping(to: rect) else { return nil }
        let result = UIImage(cgImage: cropped, scale: 1.0, orientation: .up)
        uiCache[key] = result
        return result
    }

    public func cellTexture(_ manifest: PixelAssetManifest, col: Int, row: Int) -> SKTexture? {
        let key = "\(manifest.resourceName)_\(col)_\(row)"
        if let cached = textureCache[key] { return cached }
        guard let img = cellImage(manifest, col: col, row: row) else { return nil }
        let tex = SKTexture(image: img)
        tex.filteringMode = .nearest
        textureCache[key] = tex
        return tex
    }

    public func fullTexture(_ manifest: PixelAssetManifest) -> SKTexture? {
        if let cached = textureCache[manifest.resourceName] { return cached }
        guard let img = fullImage(manifest) else { return nil }
        let tex = SKTexture(image: img)
        tex.filteringMode = .nearest
        textureCache[manifest.resourceName] = tex
        return tex
    }

    public func pawnCol(for unit: PoliceUnit) -> Int {
        if unit.role == .bobby {
            return min(6, 5 + (unit.index % 2))
        }
        return min(4, max(0, unit.index))
    }
}

public struct PixelSpriteView: View {
    let manifest: PixelAssetManifest
    let col: Int
    let row: Int
    let size: CGSize

    public init(_ manifest: PixelAssetManifest, col: Int, row: Int = 0, width: CGFloat, height: CGFloat) {
        self.manifest = manifest
        self.col = col
        self.row = row
        self.size = CGSize(width: width, height: height)
    }

    public var body: some View {
        if let img = PixelSpriteStore.shared.cellImage(manifest, col: col, row: row) {
            Image(uiImage: img)
                .interpolation(.none)
                .resizable()
                .frame(width: size.width, height: size.height)
        } else {
            Rectangle()
                .fill(NoirColor.bgCard)
                .frame(width: size.width, height: size.height)
        }
    }
}

public struct NoirCardModifier: ViewModifier {
    var borderColor: Color = NoirColor.border
    var background: Color = NoirColor.bgPanel

    public func body(content: Content) -> some View {
        content
            .background(background)
            .overlay(
                RoundedRectangle(cornerRadius: 6)
                    .stroke(borderColor, lineWidth: 1.5)
            )
            .clipShape(RoundedRectangle(cornerRadius: 6))
    }
}

public extension View {
    func noirCard(border: Color = NoirColor.border, background: Color = NoirColor.bgPanel) -> some View {
        modifier(NoirCardModifier(borderColor: border, background: background))
    }
}
