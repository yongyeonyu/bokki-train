#!/usr/bin/env swift
import CoreGraphics
import Foundation
import ImageIO
import UniformTypeIdentifiers

// MARK: - Minimal Atlas Manifest Mirror (zero external package deps)

struct TileRect: Codable {
    let x: Int
    let y: Int
    let w: Int
    let h: Int
}

struct TileAssetDef: Codable {
    let key: String
    let biome: String
    let category: String
    let albedoRect: TileRect
    let emissiveRect: TileRect
    let anchorX: Double
    let anchorY: Double
    let widthMeters: Double
    let heightMeters: Double
    let isHero: Bool
}

struct TileAtlasManifest: Codable {
    let version: Int
    let atlasWidth: Int
    let atlasHeight: Int
    let albedoFile: String
    let emissiveFile: String
    let tiles: [TileAssetDef]
}

// MARK: - Color Helpers

struct RGBA {
    let r: CGFloat
    let g: CGFloat
    let b: CGFloat
    let a: CGFloat

    init(_ hex: UInt32, _ a: CGFloat = 1.0) {
        self.r = CGFloat((hex >> 16) & 0xFF) / 255.0
        self.g = CGFloat((hex >> 8) & 0xFF) / 255.0
        self.b = CGFloat(hex & 0xFF) / 255.0
        self.a = a
    }

    init(_ r: CGFloat, _ g: CGFloat, _ b: CGFloat, _ a: CGFloat = 1.0) {
        self.r = min(max(r, 0), 1)
        self.g = min(max(g, 0), 1)
        self.b = min(max(b, 0), 1)
        self.a = min(max(a, 0), 1)
    }

    func alpha(_ a: CGFloat) -> RGBA { RGBA(r, g, b, a) }
    func lighter(_ amount: CGFloat) -> RGBA {
        RGBA(r + (1 - r) * amount, g + (1 - g) * amount, b + (1 - b) * amount, a)
    }
    func darker(_ amount: CGFloat) -> RGBA {
        RGBA(r * (1 - amount), g * (1 - amount), b * (1 - amount), a)
    }
    func tinted(_ target: RGBA, _ t: CGFloat) -> RGBA {
        RGBA(r + (target.r - r) * t, g + (target.g - g) * t, b + (target.b - b) * t, a)
    }
    var cg: CGColor {
        CGColor(colorSpace: CGColorSpaceCreateDeviceRGB(), components: [r, g, b, a])!
    }
}

let atlasW = 2048
let atlasH = 1024

// Graphic-novel K-Noir palette (inked moonlight slate + Korean sodium/neon)
enum Pal {
    static let ink          = RGBA(0x070B14, 0.96) // Crisp comic ink outline
    static let inkSoft      = RGBA(0x070B14, 0.62)
    static let shadowAO     = RGBA(0x04070E, 0.48)
    static let rimCool      = RGBA(0x8BB5E3, 0.58)
    static let rimWarm      = RGBA(0xFFD99A, 0.56)

    static let slateRoof    = RGBA(0x2B3444)
    static let slateLeft    = RGBA(0x415269)
    static let slateRight   = RGBA(0x1C2432)
    static let slateDark    = RGBA(0x151B26)

    static let concreteTop  = RGBA(0x465162)
    static let concreteL    = RGBA(0x5B6A7F)
    static let concreteR    = RGBA(0x283242)

    static let urethaneRoof = RGBA(0x215B4A) // Iconic Korean green waterproof rooftop
    static let urethaneRim  = RGBA(0x49A386, 0.72)

    static let brickTop     = RGBA(0x5A3732)
    static let brickL       = RGBA(0x83463C)
    static let brickR       = RGBA(0x3D211D)

    static let glassTop     = RGBA(0x1F364E)
    static let glassL       = RGBA(0x2E5C7D)
    static let glassR       = RGBA(0x112336)

    static let woodL        = RGBA(0x9A6B43)
    static let woodR        = RGBA(0x53351F)
    static let woodDark     = RGBA(0x352113)
    static let giwaTop      = RGBA(0x2B3543)
    static let giwaHi       = RGBA(0x4B5C73)
    static let giwaMid      = RGBA(0x2E3A4A)
    static let giwaDark     = RGBA(0x181F29)
    static let giwaEdge     = RGBA(0x6C809C)

    static let stoneTop     = RGBA(0x878B91)
    static let stoneL       = RGBA(0x93989E)
    static let stoneR       = RGBA(0x494D54)

    static let graniteTop   = RGBA(0xABA496)
    static let graniteL     = RGBA(0x9E988A)
    static let graniteR     = RGBA(0x4D4941)

    static let steelL       = RGBA(0x5C7187)
    static let steelR       = RGBA(0x253240)
    static let steelRed     = RGBA(0xB83A32)
    static let steelRedDark = RGBA(0x611A16)

    static let hazardYellow = RGBA(0xE8B931)
    static let cream        = RGBA(0xEFE2C9)

    static let amberGlow    = RGBA(0xFFB647)
    static let sodiumGlow   = RGBA(0xFF9C33)
    static let warmWindow   = RGBA(0xFFD98E)
    static let softYellow   = RGBA(0xFFECB5)
    static let cyanGlow     = RGBA(0x2CE5FF)
    static let tealGlow     = RGBA(0x25D4C8)
    static let magentaGlow  = RGBA(0xFF47A6)
    static let crimsonGlow  = RGBA(0xFF3347)
    static let emeraldGlow  = RGBA(0x32EB97)
    static let coolWindow   = RGBA(0x8ED8FF)
    static let whiteGlow    = RGBA(0xF7FAFF)
}

// MARK: - CoreGraphics Isometric Graphic-Novel Painter

struct IsoPainter {
    let albedo: CGContext
    let emissive: CGContext
    let size: CGFloat // 128 or 256
    let cx: CGFloat   // Cell base origin X (center)
    let by: CGFloat   // Cell base origin Y (ground center)

    /// Uniform ink weight tuned so outlines stay crisp at map zoom.
    var inkW: CGFloat { size >= 256 ? 2.25 : 1.75 }
    var seamW: CGFloat { size >= 256 ? 1.25 : 0.95 }
    var fineW: CGFloat { size >= 256 ? 0.9 : 0.72 }

    /// Projects isometric local coords (x = right-up, y = left-up, z = up).
    /// front = (-hx, -hy), left = (-hx, +hy), right = (+hx, -hy), back = (+hx, +hy)
    func pt(_ x: CGFloat, _ y: CGFloat, _ z: CGFloat = 0) -> CGPoint {
        CGPoint(x: cx + (x - y) * 0.866, y: by + (x + y) * 0.433 + z)
    }

    func fillPoly(_ ctx: CGContext, _ pts: [CGPoint], _ color: RGBA) {
        guard pts.count >= 3 else { return }
        ctx.saveGState()
        ctx.setFillColor(color.cg)
        ctx.beginPath()
        ctx.move(to: pts[0])
        for p in pts.dropFirst() { ctx.addLine(to: p) }
        ctx.closePath()
        ctx.fillPath()
        ctx.restoreGState()
    }

    func fillPolyGradient(_ ctx: CGContext, _ pts: [CGPoint], from startColor: RGBA, to endColor: RGBA, start: CGPoint, end: CGPoint) {
        guard pts.count >= 3 else { return }
        guard let grad = CGGradient(
            colorsSpace: CGColorSpaceCreateDeviceRGB(),
            colors: [startColor.cg, endColor.cg] as CFArray,
            locations: [0.0, 1.0]
        ) else {
            fillPoly(ctx, pts, startColor)
            return
        }
        ctx.saveGState()
        ctx.beginPath()
        ctx.move(to: pts[0])
        for p in pts.dropFirst() { ctx.addLine(to: p) }
        ctx.closePath()
        ctx.clip()
        ctx.drawLinearGradient(grad, start: start, end: end, options: [.drawsBeforeStartLocation, .drawsAfterEndLocation])
        ctx.restoreGState()
    }

    func fillPoly3Tone(_ ctx: CGContext, _ pts: [CGPoint], hi: RGBA, mid: RGBA, lo: RGBA, start: CGPoint, end: CGPoint, midLoc: CGFloat = 0.42) {
        guard pts.count >= 3 else { return }
        guard let grad = CGGradient(
            colorsSpace: CGColorSpaceCreateDeviceRGB(),
            colors: [hi.cg, mid.cg, lo.cg] as CFArray,
            locations: [0.0, midLoc, 1.0]
        ) else {
            fillPoly(ctx, pts, mid)
            return
        }
        ctx.saveGState()
        ctx.beginPath()
        ctx.move(to: pts[0])
        for p in pts.dropFirst() { ctx.addLine(to: p) }
        ctx.closePath()
        ctx.clip()
        ctx.drawLinearGradient(grad, start: start, end: end, options: [.drawsBeforeStartLocation, .drawsAfterEndLocation])
        ctx.restoreGState()
    }

    func strokePoly(_ ctx: CGContext, _ pts: [CGPoint], _ color: RGBA, width: CGFloat = 1.0, closed: Bool = true) {
        guard pts.count >= 2 else { return }
        ctx.saveGState()
        ctx.setStrokeColor(color.cg)
        ctx.setLineWidth(width)
        ctx.setLineJoin(.round)
        ctx.setLineCap(.round)
        ctx.beginPath()
        ctx.move(to: pts[0])
        for p in pts.dropFirst() { ctx.addLine(to: p) }
        if closed { ctx.closePath() }
        ctx.strokePath()
        ctx.restoreGState()
    }

    func line(_ ctx: CGContext, _ a: CGPoint, _ b: CGPoint, _ color: RGBA, width: CGFloat = 1.0) {
        strokePoly(ctx, [a, b], color, width: width, closed: false)
    }

    func quadLine(_ ctx: CGContext, _ a: CGPoint, _ ctrl: CGPoint, _ b: CGPoint, _ color: RGBA, width: CGFloat) {
        ctx.saveGState()
        ctx.setStrokeColor(color.cg)
        ctx.setLineWidth(width)
        ctx.setLineCap(.round)
        ctx.beginPath()
        ctx.move(to: a)
        ctx.addQuadCurve(to: b, control: ctrl)
        ctx.strokePath()
        ctx.restoreGState()
    }

    func inkedLine(_ a: CGPoint, _ b: CGPoint, _ color: RGBA, width: CGFloat, inkExtra: CGFloat = 1.5) {
        line(albedo, a, b, Pal.ink, width: width + inkExtra)
        line(albedo, a, b, color, width: width)
    }

    /// Soft directional bottom-right cast shadow + tight ground AO contact occlusion.
    func groundShadow(_ rx: CGFloat, _ ry: CGFloat, alpha: CGFloat = 0.56, offsetX: CGFloat = 0.22, offsetY: CGFloat = -0.14) {
        let cs = CGColorSpaceCreateDeviceRGB()
        // 1. Directional cast shadow angled toward bottom-right
        let castCX = cx + rx * offsetX
        let castCY = by + ry * offsetY
        albedo.saveGState()
        albedo.translateBy(x: castCX, y: castCY)
        albedo.scaleBy(x: 1.08, y: (ry / max(rx, 1)) * 1.06)
        if let grad = CGGradient(
            colorsSpace: cs,
            colors: [RGBA(0x04070E, 0.48 * alpha / 0.56).cg, RGBA(0x04070E, 0.26 * alpha / 0.56).cg, RGBA(0x04070E, 0.0).cg] as CFArray,
            locations: [0.0, 0.62, 1.0]
        ) {
            albedo.drawRadialGradient(grad, startCenter: .zero, startRadius: 0, endCenter: .zero, endRadius: rx, options: [])
        }
        albedo.restoreGState()

        // 2. Tight dark contact AO under base footprint
        albedo.saveGState()
        albedo.translateBy(x: cx, y: by + ry * 0.14)
        albedo.scaleBy(x: 0.90, y: (ry / max(rx, 1)) * 0.88)
        if let aoGrad = CGGradient(
            colorsSpace: cs,
            colors: [RGBA(0x03050B, 0.68 * alpha / 0.56).cg, RGBA(0x03050B, 0.28 * alpha / 0.56).cg, RGBA(0x03050B, 0.0).cg] as CFArray,
            locations: [0.0, 0.58, 1.0]
        ) {
            albedo.drawRadialGradient(aoGrad, startCenter: .zero, startRadius: 0, endCenter: .zero, endRadius: rx, options: [])
        }
        albedo.restoreGState()
    }

    /// 3-tone cel-shaded isometric box with crisp #070B14 comic ink outline,
    /// directional moonlight rim, base AO fade, and optional recessed parapet roof.
    func isoBox(
        ox: CGFloat = 0, oy: CGFloat = 0, oz: CGFloat = 0,
        wx: CGFloat, wy: CGFloat, h: CGFloat,
        top: RGBA, left: RGBA, right: RGBA,
        rim: RGBA? = Pal.rimCool,
        drawInk: Bool = true,
        parapet: Bool = false,
        wetRoof: Bool = false,
        inkWidth: CGFloat? = nil
    ) {
        let hx = wx * 0.5, hy = wy * 0.5
        // Crisp ground-anchored isoBox & gentle safe margin so front ink outline never clips y=0
        let fB = pt(ox - hx, oy - hy, oz)
        let lB = pt(ox - hx, oy + hy, oz)
        let rB = pt(ox + hx, oy - hy, oz)
        let fT = pt(ox - hx, oy - hy, oz + h)
        let lT = pt(ox - hx, oy + hy, oz + h)
        let rT = pt(ox + hx, oy - hy, oz + h)
        let kT = pt(ox + hx, oy + hy, oz + h)

        // Left face: moonlit 3-tone cel shading + bottom AO darkening
        fillPoly3Tone(
            albedo, [fB, lB, lT, fT],
            hi: left.lighter(0.16), mid: left, lo: left.darker(0.32),
            start: lT, end: fB, midLoc: 0.45
        )
        // Subtle crisp vertical highlight strip near top-left edge
        let lEdgeA = pt(ox - hx, oy + hy - wy * 0.14, oz + h)
        let lEdgeB = pt(ox - hx, oy + hy - wy * 0.14, oz)
        fillPoly(albedo, [lB, lEdgeB, lEdgeA, lT], left.lighter(0.20).alpha(0.35))

        // Right face: deeper slate shadow with subtle vertical shading
        fillPoly3Tone(
            albedo, [fB, rB, rT, fT],
            hi: right.lighter(0.08), mid: right, lo: right.darker(0.36),
            start: fT, end: rB, midLoc: 0.48
        )

        // Top face: 3-tone roof gradient from top-left moonlight to bottom-right shadow
        fillPoly3Tone(
            albedo, [fT, lT, kT, rT],
            hi: top.lighter(0.18), mid: top, lo: top.darker(0.20),
            start: lT, end: rT, midLoc: 0.46
        )

        // Optional recessed rooftop parapet border (authentic Korean flat roofs)
        if parapet && wx >= 14 && wy >= 14 {
            let insetX = min(wx * 0.12, 3.2)
            let insetY = min(wy * 0.12, 3.2)
            let pF = pt(ox - hx + insetX, oy - hy + insetY, oz + h)
            let pL = pt(ox - hx + insetX, oy + hy - insetY, oz + h)
            let pK = pt(ox + hx - insetX, oy + hy - insetY, oz + h)
            let pR = pt(ox + hx - insetX, oy - hy + insetY, oz + h)
            fillPoly(albedo, [pF, pL, pK, pR], top.darker(0.22))
            // Inner parapet shadow lip along back-left & back-right inner walls
            strokePoly(albedo, [pL, pK, pR], Pal.ink.alpha(0.55), width: seamW * 1.3, closed: false)
            strokePoly(albedo, [pL, pF, pR], top.lighter(0.28).alpha(0.42), width: fineW, closed: false)
        }

        // Subtle wet rain-sheen diagonal specular streak / puddle on dark roofs
        if wetRoof && wx >= 18 && wy >= 18 {
            let s0 = pt(ox - hx * 0.45, oy + hy * 0.35, oz + h)
            let s1 = pt(ox - hx * 0.12, oy + hy * 0.55, oz + h)
            let s2 = pt(ox + hx * 0.38, oy - hy * 0.32, oz + h)
            let s3 = pt(ox + hx * 0.08, oy - hy * 0.48, oz + h)
            fillPoly(albedo, [s0, s1, s2, s3], RGBA(0x88C8FF, 0.12))
            let puddle = pt(ox + hx * 0.10, oy + hy * 0.08, oz + h)
            isoCircle(puddle, rx: wx * 0.16, ry: wy * 0.08, RGBA(0x162436, 0.45), in: albedo)
            isoCircle(CGPoint(x: puddle.x - wx * 0.04, y: puddle.y + 0.8), rx: wx * 0.08, ry: wy * 0.03, RGBA(0x98D2FF, 0.24), in: albedo)
        }

        // Crisp rim highlights along upper edges
        if let rim = rim {
            strokePoly(albedo, [lT, fT], rim, width: fineW * 1.35, closed: false)
            strokePoly(albedo, [fT, rT], rim.alpha(rim.a * 0.52), width: fineW, closed: false)
        }

        // Subtle inner edge crease & comic ink outer silhouette
        if drawInk {
            let w = inkWidth ?? inkW
            line(albedo, fB, fT, Pal.ink.alpha(0.55), width: seamW)
            strokePoly(albedo, [fB, lB, lT, kT, rT, rB], Pal.ink, width: w, closed: true)
            // Soft top-front edge definition
            strokePoly(albedo, [lT, fT, rT], Pal.ink.alpha(0.42), width: fineW, closed: false)
        }
    }

    /// Subtle wet asphalt/slate diagonal glint line on a box facade or deck.
    func roofSkylight(ox: CGFloat, oy: CGFloat, oz: CGFloat, wx: CGFloat, wy: CGFloat, warm: Bool = false) {
        let hx = wx * 0.5, hy = wy * 0.5
        let pF = pt(ox - hx, oy - hy, oz + 0.3)
        let pL = pt(ox - hx, oy + hy, oz + 0.3)
        let pK = pt(ox + hx, oy + hy, oz + 0.3)
        let pR = pt(ox + hx, oy - hy, oz + 0.3)
        let paneCol = warm ? RGBA(0xB88948, 0.72) : RGBA(0x3B7196, 0.82)
        fillPolyGradient(albedo, [pF, pL, pK, pR], from: paneCol.lighter(0.28), to: paneCol.darker(0.35), start: pL, end: pR)
        strokePoly(albedo, [pF, pL, pK, pR], Pal.ink, width: fineW, closed: true)
        line(albedo, pt(ox, oy - hy, oz + 0.3), pt(ox, oy + hy, oz + 0.3), Pal.ink.alpha(0.75), width: fineW * 0.8)
        if warm {
            glowPoly([pF, pL, pK, pR], Pal.amberGlow, alpha: 0.42)
        }
    }

    /// Draws clustered, mullioned glowing window grid on LEFT face (x = ox - wx/2).
    func leftWindows(
        ox: CGFloat = 0, oy: CGFloat = 0, oz: CGFloat = 0,
        wx: CGFloat, wy: CGFloat, h: CGFloat,
        cols: Int, rows: Int,
        color: RGBA, altColor: RGBA? = nil,
        seed: Int = 1, litChance: Double = 0.62,
        padX: CGFloat = 0.16, padZ: CGFloat = 0.18,
        mullion: Bool = true
    ) {
        let fx = ox - wx * 0.5 - 0.1
        let cellY = wy / CGFloat(cols)
        let cellZ = h / CGFloat(rows)
        for r in 0..<rows {
            // Slight floor-cluster bias so real lit apartments/offices feel inhabited
            let floorBias = (abs((r * 313 + seed * 97) % 10) < 4) ? 0.15 : -0.08
            for c in 0..<cols {
                let hash = abs((r * 73856093) ^ (c * 19349663) ^ (seed * 83492791)) % 100
                let isLit = (Double(hash) / 100.0) < (litChance + floorBias)
                let y0 = oy - wy * 0.5 + CGFloat(c) * cellY + cellY * padX
                let y1 = oy - wy * 0.5 + CGFloat(c + 1) * cellY - cellY * padX
                let z0 = oz + CGFloat(r) * cellZ + cellZ * padZ
                let z1 = oz + CGFloat(r + 1) * cellZ - cellZ * padZ
                let quad = [pt(fx, y0, z0), pt(fx, y1, z0), pt(fx, y1, z1), pt(fx, y0, z1)]
                if isLit {
                    let col = (altColor != nil && hash % 5 == 0) ? altColor! : color
                    let topTone = col.lighter(0.22)
                    fillPolyGradient(albedo, quad, from: topTone, to: col.darker(0.18), start: pt(fx, y1, z1), end: pt(fx, y0, z0))
                    // Subtle dark blinds on occasional windows
                    if hash % 7 == 0 && (z1 - z0) > 4 {
                        let zm = z0 + (z1 - z0) * 0.62
                        fillPoly(albedo, [pt(fx, y0, zm), pt(fx, y1, zm), pt(fx, y1, z1), pt(fx, y0, z1)], Pal.ink.alpha(0.35))
                    }
                    glowPoly(quad, col, alpha: hash % 9 == 0 ? 0.58 : 0.92)
                } else {
                    fillPolyGradient(albedo, quad, from: RGBA(0x162233, 0.96), to: RGBA(0x0B1018, 0.96), start: pt(fx, y1, z1), end: pt(fx, y0, z0))
                    // Cool moonlight reflection slash on unlit glass
                    line(albedo, pt(fx, y0 + (y1 - y0) * 0.25, z1), pt(fx, y1 - (y1 - y0) * 0.2, z0 + (z1 - z0) * 0.25), RGBA(0x6D9BC4, 0.22), width: fineW * 0.8)
                }
                if mullion {
                    strokePoly(albedo, quad, Pal.ink.alpha(0.72), width: fineW * 0.8, closed: true)
                    // Bright sill line underneath
                    line(albedo, pt(fx, y0, z0), pt(fx, y1, z0), RGBA(0x8FA4BF, 0.22), width: fineW * 0.7)
                }
            }
        }
    }

    /// Draws clustered, mullioned glowing window grid on RIGHT face (y = oy - wy/2).
    func rightWindows(
        ox: CGFloat = 0, oy: CGFloat = 0, oz: CGFloat = 0,
        wx: CGFloat, wy: CGFloat, h: CGFloat,
        cols: Int, rows: Int,
        color: RGBA, altColor: RGBA? = nil,
        seed: Int = 2, litChance: Double = 0.55,
        padX: CGFloat = 0.16, padZ: CGFloat = 0.18,
        mullion: Bool = true
    ) {
        let fy = oy - wy * 0.5 - 0.1
        let cellX = wx / CGFloat(cols)
        let cellZ = h / CGFloat(rows)
        for r in 0..<rows {
            let floorBias = (abs((r * 211 + seed * 53) % 10) < 4) ? 0.14 : -0.10
            for c in 0..<cols {
                let hash = abs((r * 19349663) ^ (c * 83492791) ^ (seed * 73856093)) % 100
                let isLit = (Double(hash) / 100.0) < (litChance + floorBias)
                let x0 = ox - wx * 0.5 + CGFloat(c) * cellX + cellX * padX
                let x1 = ox - wx * 0.5 + CGFloat(c + 1) * cellX - cellX * padX
                let z0 = oz + CGFloat(r) * cellZ + cellZ * padZ
                let z1 = oz + CGFloat(r + 1) * cellZ - cellZ * padZ
                let quad = [pt(x0, fy, z0), pt(x1, fy, z0), pt(x1, fy, z1), pt(x0, fy, z1)]
                if isLit {
                    let col = (altColor != nil && hash % 4 == 0) ? altColor! : color
                    fillPolyGradient(albedo, quad, from: col.alpha(0.86), to: col.darker(0.30).alpha(0.90), start: pt(x0, fy, z1), end: pt(x1, fy, z0))
                    glowPoly(quad, col, alpha: hash % 8 == 0 ? 0.45 : 0.76)
                } else {
                    fillPoly(albedo, quad, RGBA(0x0B1018, 0.94))
                }
                if mullion {
                    strokePoly(albedo, quad, Pal.ink.alpha(0.76), width: fineW * 0.75, closed: true)
                }
            }
        }
    }

    func glowPoly(_ pts: [CGPoint], _ color: RGBA, alpha: CGFloat = 0.95) {
        fillPoly(emissive, pts, color.alpha(alpha))
    }

    func glowCircle(_ center: CGPoint, radius: CGFloat, _ color: RGBA, peakAlpha: CGFloat = 0.95) {
        let colors = [color.alpha(peakAlpha).cg, color.alpha(peakAlpha * 0.36).cg, color.alpha(0.0).cg] as CFArray
        let locs: [CGFloat] = [0.0, 0.42, 1.0]
        guard let grad = CGGradient(colorsSpace: CGColorSpaceCreateDeviceRGB(), colors: colors, locations: locs) else { return }
        emissive.saveGState()
        emissive.drawRadialGradient(grad, startCenter: center, startRadius: 0, endCenter: center, endRadius: radius, options: [])
        emissive.restoreGState()
    }

    func albedoGlowCircle(_ center: CGPoint, radius: CGFloat, _ color: RGBA, peakAlpha: CGFloat = 0.85) {
        let colors = [color.alpha(peakAlpha).cg, color.alpha(peakAlpha * 0.28).cg, color.alpha(0.0).cg] as CFArray
        let locs: [CGFloat] = [0.0, 0.44, 1.0]
        guard let grad = CGGradient(colorsSpace: CGColorSpaceCreateDeviceRGB(), colors: colors, locations: locs) else { return }
        albedo.saveGState()
        albedo.drawRadialGradient(grad, startCenter: center, startRadius: 0, endCenter: center, endRadius: radius, options: [])
        albedo.restoreGState()
    }

    /// Layered Korean-style vertical neon sign blade with dark ink housing, steel brackets,
    /// abstract crisp geometric color bars (NO garbled text!), and clean emissive glow.
    func neonSign(_ base: CGPoint, w: CGFloat, h: CGFloat, color: RGBA, stripe: RGBA = Pal.whiteGlow, brackets: Bool = true) {
        let r = CGRect(x: base.x - w * 0.5, y: base.y, width: w, height: h)
        if brackets {
            line(albedo, CGPoint(x: r.maxX, y: r.minY + h * 0.2), CGPoint(x: r.maxX + 3.5, y: r.minY + h * 0.2), Pal.ink, width: fineW * 1.4)
            line(albedo, CGPoint(x: r.maxX, y: r.maxY - h * 0.2), CGPoint(x: r.maxX + 3.5, y: r.maxY - h * 0.2), Pal.ink, width: fineW * 1.4)
        }
        albedo.saveGState()
        albedo.setFillColor(Pal.ink.cg)
        albedo.fill(r.insetBy(dx: -1.4, dy: -1.4))
        albedo.setFillColor(color.darker(0.10).cg)
        albedo.fill(r)
        albedo.restoreGState()

        emissive.saveGState()
        emissive.setFillColor(color.alpha(0.92).cg)
        emissive.fill(r)
        emissive.restoreGState()

        // Crisp stacked abstract horizontal/vertical neon bars (no garbled letters)
        let bars = max(3, Int(h / 7))
        let padY = h * 0.12
        let slot = (h - padY * 2) / CGFloat(bars)
        for i in 0..<bars {
            let by = r.minY + padY + CGFloat(i) * slot + slot * 0.18
            let bh = max(1.6, slot * 0.52)
            let bw = (i % 2 == 0) ? w * 0.62 : w * 0.42
            let br = CGRect(x: r.midX - bw * 0.5, y: by, width: bw, height: bh)
            let bCol = (i == 0 || i == bars - 1) ? Pal.whiteGlow : stripe
            albedo.saveGState()
            albedo.setFillColor(bCol.alpha(0.92).cg)
            albedo.fill(br)
            albedo.restoreGState()
            emissive.saveGState()
            emissive.setFillColor(bCol.alpha(0.76).cg)
            emissive.fill(br)
            emissive.restoreGState()
        }

        // Outer neon tube rim
        albedo.saveGState()
        albedo.setStrokeColor(Pal.ink.cg)
        albedo.setLineWidth(fineW * 1.2)
        albedo.stroke(r.insetBy(dx: -0.9, dy: -0.9))
        albedo.restoreGState()

        glowCircle(CGPoint(x: r.midX, y: r.midY), radius: max(w, h) * 0.85, color, peakAlpha: 0.52)
    }

    /// Striped Korean commercial storefront awning (alternating color + cream ribs + scalloped valance).
    func stripedAwning(
        ox: CGFloat = 0, oy: CGFloat = 0, zLow: CGFloat, zHigh: CGFloat,
        xFront: CGFloat, xBack: CGFloat, yStart: CGFloat, yEnd: CGFloat,
        stripes: Int = 5, colA: RGBA, colB: RGBA = Pal.cream
    ) {
        let dy = (yEnd - yStart) / CGFloat(stripes)
        for i in 0..<stripes {
            let y0 = oy + yStart + CGFloat(i) * dy
            let y1 = y0 + dy
            let col = (i % 2 == 0) ? colA : colB
            let quad = [pt(ox + xFront, y0, zLow), pt(ox + xFront, y1, zLow), pt(ox + xBack, y1, zHigh), pt(ox + xBack, y0, zHigh)]
            fillPoly(albedo, quad, col)
            // Front hanging valance flap
            let val = [pt(ox + xFront, y0, zLow - 2.6), pt(ox + xFront, y1, zLow - 2.6), pt(ox + xFront, y1, zLow), pt(ox + xFront, y0, zLow)]
            fillPoly(albedo, val, col.darker(0.24))
        }
        // Ink frame around awning & valance
        let outer = [pt(ox + xFront, oy + yStart, zLow - 2.6), pt(ox + xFront, oy + yEnd, zLow - 2.6),
                     pt(ox + xFront, oy + yEnd, zLow), pt(ox + xBack, oy + yEnd, zHigh),
                     pt(ox + xBack, oy + yStart, zHigh), pt(ox + xFront, oy + yStart, zLow)]
        strokePoly(albedo, outer, Pal.ink, width: fineW * 1.25, closed: true)
    }

    /// Rooftop HVAC condenser unit with fan grille & louvers.
    func rooftopHVAC(ox: CGFloat, oy: CGFloat, oz: CGFloat, wx: CGFloat = 10, wy: CGFloat = 8, h: CGFloat = 6) {
        isoBox(ox: ox, oy: oy, oz: oz, wx: wx, wy: wy, h: h, top: RGBA(0x636E80), left: RGBA(0x4E5B6E), right: RGBA(0x2B3442), rim: RGBA(0x9BB0CC, 0.45), inkWidth: fineW * 1.2)
        // Top fan grille ring
        let fc = pt(ox, oy, oz + h)
        isoCircle(fc, rx: min(wx, wy) * 0.30, ry: min(wx, wy) * 0.16, RGBA(0x181F29), in: albedo)
        albedo.saveGState()
        albedo.setStrokeColor(RGBA(0x8899B0, 0.55).cg)
        albedo.setLineWidth(fineW * 0.7)
        albedo.strokeEllipse(in: CGRect(x: fc.x - min(wx, wy) * 0.28, y: fc.y - min(wx, wy) * 0.15, width: min(wx, wy) * 0.56, height: min(wx, wy) * 0.30))
        albedo.restoreGState()
        // Side vent louvers
        for k in 1...2 {
            let lz = oz + h * CGFloat(k) / 3.0
            line(albedo, pt(ox - wx * 0.5 - 0.1, oy - wy * 0.32, lz), pt(ox - wx * 0.5 - 0.1, oy + wy * 0.32, lz), Pal.ink.alpha(0.7), width: fineW * 0.7)
        }
    }

    /// Classic Korean rooftop green/blue FRP water tank with ribs & domed lid.
    func waterTank(ox: CGFloat, oy: CGFloat, oz: CGFloat, r: CGFloat = 5.0, h: CGFloat = 9.0, green: Bool = false) {
        let baseL = green ? RGBA(0x2B876A) : RGBA(0x2F7CB5)
        let baseR = green ? RGBA(0x154738) : RGBA(0x163E5E)
        let topC  = green ? RGBA(0x41B08D) : RGBA(0x4D9ED9)
        isoCylinder(ox: ox, oy: oy, oz: oz, rBottom: r, rTop: r, h: h, leftCol: baseL, rightCol: baseR, topCol: topC, inkWidth: fineW * 1.15)
        // Rib band
        let midP = pt(ox, oy, oz + h * 0.5)
        albedo.saveGState()
        albedo.setStrokeColor(Pal.ink.alpha(0.45).cg)
        albedo.setLineWidth(fineW * 0.8)
        albedo.addArc(center: midP, radius: r, startAngle: .pi, endAngle: 0, clockwise: false)
        albedo.strokePath()
        albedo.restoreGState()
    }

    /// Small parabolic rooftop satellite dish.
    func satelliteDish(ox: CGFloat, oy: CGFloat, oz: CGFloat, r: CGFloat = 4.2) {
        let b = pt(ox, oy, oz)
        let c = pt(ox, oy, oz + 4.5)
        line(albedo, b, c, Pal.ink, width: fineW * 1.3)
        isoCircle(c, rx: r, ry: r * 0.65, Pal.ink, in: albedo)
        isoCircle(CGPoint(x: c.x - 0.5, y: c.y + 0.5), rx: r * 0.78, ry: r * 0.48, RGBA(0xCBD6E3), in: albedo)
        line(albedo, c, CGPoint(x: c.x - r * 0.85, y: c.y + r * 0.55), Pal.ink, width: fineW * 0.9)
    }

    /// Hazard stripe band (yellow + charcoal) wrapping cleanly along an isometric edge from a to b.
    func hazardBandIso(a: CGPoint, b: CGPoint, height: CGFloat, stripes: Int = 6) {
        for i in 0..<stripes {
            let t0 = CGFloat(i) / CGFloat(stripes)
            let t1 = CGFloat(i + 1) / CGFloat(stripes)
            let p0 = CGPoint(x: a.x + (b.x - a.x) * t0, y: a.y + (b.y - a.y) * t0)
            let p1 = CGPoint(x: a.x + (b.x - a.x) * t1, y: a.y + (b.y - a.y) * t1)
            let p2 = CGPoint(x: p1.x, y: p1.y + height)
            let p3 = CGPoint(x: p0.x, y: p0.y + height)
            fillPoly(albedo, [p0, p1, p2, p3], i % 2 == 0 ? Pal.hazardYellow : RGBA(0x141820))
        }
        strokePoly(albedo, [a, b, CGPoint(x: b.x, y: b.y + height), CGPoint(x: a.x, y: a.y + height)], Pal.ink, width: fineW * 0.9, closed: true)
    }

    /// True symmetric conical dome seated cleanly onto a circular cylinder rim.
    func isoCone(ox: CGFloat = 0, oy: CGFloat = 0, oz: CGFloat, radius: CGFloat, h: CGFloat, leftCol: RGBA, rightCol: RGBA) {
        let rim = pt(ox, oy, oz)
        let ry = radius * 0.45
        let apex = CGPoint(x: rim.x, y: rim.y + h)
        let path = CGMutablePath()
        path.move(to: CGPoint(x: rim.x - radius, y: rim.y))
        path.addLine(to: apex)
        path.addLine(to: CGPoint(x: rim.x + radius, y: rim.y))
        path.addQuadCurve(to: CGPoint(x: rim.x - radius, y: rim.y), control: CGPoint(x: rim.x, y: rim.y - ry * 1.9))
        path.closeSubpath()

        albedo.saveGState()
        albedo.addPath(path)
        albedo.clip()
        let grad = CGGradient(
            colorsSpace: CGColorSpaceCreateDeviceRGB(),
            colors: [leftCol.lighter(0.24).cg, leftCol.cg, rightCol.darker(0.16).cg] as CFArray,
            locations: [0.0, 0.36, 1.0]
        )!
        albedo.drawLinearGradient(grad, start: CGPoint(x: rim.x - radius, y: rim.y), end: CGPoint(x: rim.x + radius, y: rim.y), options: [.drawsBeforeStartLocation, .drawsAfterEndLocation])
        albedo.restoreGState()

        albedo.saveGState()
        albedo.setStrokeColor(Pal.ink.cg)
        albedo.setLineWidth(inkW * 0.92)
        albedo.setLineJoin(.round)
        albedo.addPath(path)
        albedo.strokePath()
        albedo.restoreGState()
    }

    func isoCircle(_ center: CGPoint, rx: CGFloat, ry: CGFloat, _ color: RGBA, in ctx: CGContext) {
        ctx.saveGState()
        ctx.setFillColor(color.cg)
        ctx.fillEllipse(in: CGRect(x: center.x - rx, y: center.y - ry, width: rx * 2, height: ry * 2))
        ctx.restoreGState()
    }

    func strokeIsoCircle(_ center: CGPoint, rx: CGFloat, ry: CGFloat, _ color: RGBA, width: CGFloat, in ctx: CGContext) {
        ctx.saveGState()
        ctx.setStrokeColor(color.cg)
        ctx.setLineWidth(width)
        ctx.strokeEllipse(in: CGRect(x: center.x - rx, y: center.y - ry, width: rx * 2, height: ry * 2))
        ctx.restoreGState()
    }

    /// 3-tone cel-shaded isometric cylinder with crisp comic ink outline.
    func isoCylinder(
        ox: CGFloat = 0, oy: CGFloat = 0, oz: CGFloat = 0,
        rBottom: CGFloat, rTop: CGFloat, h: CGFloat,
        leftCol: RGBA, rightCol: RGBA, topCol: RGBA,
        drawInk: Bool = true,
        inkWidth: CGFloat? = nil
    ) {
        let base = pt(ox, oy, oz)
        let top = pt(ox, oy, oz + h)
        let ryB = rBottom * 0.45
        let ryT = rTop * 0.45

        let body = CGMutablePath()
        body.move(to: CGPoint(x: base.x - rBottom, y: base.y))
        body.addLine(to: CGPoint(x: top.x - rTop, y: top.y))
        body.addLine(to: CGPoint(x: top.x + rTop, y: top.y))
        body.addLine(to: CGPoint(x: base.x + rBottom, y: base.y))
        body.addEllipse(in: CGRect(x: base.x - rBottom, y: base.y - ryB, width: rBottom * 2, height: ryB * 2))
        body.closeSubpath()

        // 3-tone horizontal shading (cool moonlight highlight strip -> mid -> deep shadow)
        let maxR = max(rBottom, rTop)
        let grad = CGGradient(
            colorsSpace: CGColorSpaceCreateDeviceRGB(),
            colors: [leftCol.lighter(0.24).cg, leftCol.cg, leftCol.tinted(rightCol, 0.45).cg, rightCol.darker(0.18).cg] as CFArray,
            locations: [0.0, 0.28, 0.62, 1.0]
        )!

        // Draw bottom half arc cap + side body seamlessly
        let sidePath = CGMutablePath()
        sidePath.move(to: CGPoint(x: base.x - rBottom, y: base.y))
        sidePath.addLine(to: CGPoint(x: top.x - rTop, y: top.y))
        sidePath.addLine(to: CGPoint(x: top.x + rTop, y: top.y))
        sidePath.addLine(to: CGPoint(x: base.x + rBottom, y: base.y))
        sidePath.addQuadCurve(to: CGPoint(x: base.x - rBottom, y: base.y), control: CGPoint(x: base.x, y: base.y - ryB * 1.92))
        sidePath.closeSubpath()

        albedo.saveGState()
        albedo.addPath(sidePath)
        albedo.clip()
        albedo.drawLinearGradient(grad, start: CGPoint(x: base.x - maxR, y: base.y), end: CGPoint(x: base.x + maxR, y: base.y), options: [.drawsBeforeStartLocation, .drawsAfterEndLocation])
        // Subtle base AO darkening band
        let aoGrad = CGGradient(
            colorsSpace: CGColorSpaceCreateDeviceRGB(),
            colors: [Pal.ink.alpha(0.32).cg, Pal.ink.alpha(0.0).cg] as CFArray,
            locations: [0.0, 1.0]
        )!
        albedo.drawLinearGradient(aoGrad, start: CGPoint(x: base.x, y: base.y - ryB), end: CGPoint(x: base.x, y: base.y + min(h * 0.35, 16)), options: [])
        albedo.restoreGState()

        // Top oval face with highlight rim
        isoCircle(top, rx: rTop, ry: ryT, topCol, in: albedo)
        isoCircle(CGPoint(x: top.x - rTop * 0.16, y: top.y + ryT * 0.12), rx: rTop * 0.62, ry: ryT * 0.56, topCol.lighter(0.18).alpha(0.55), in: albedo)

        if drawInk {
            let w = inkWidth ?? inkW
            albedo.saveGState()
            albedo.setStrokeColor(Pal.ink.cg)
            albedo.setLineWidth(w)
            albedo.setLineJoin(.round)
            albedo.setLineCap(.round)
            albedo.addPath(sidePath)
            albedo.strokePath()
            albedo.restoreGState()
            strokeIsoCircle(top, rx: rTop, ry: ryT, Pal.ink.alpha(0.86), width: max(fineW, w * 0.72), in: albedo)
        }
    }

    /// Concave sweeping Korean *giwa* hip-and-gable roof with rhythmic tile ribs,
    /// upturned eaves (`처마`), deep under-eave shadow, and crisp #070B14 ink outline.
    func giwaRoof(ox: CGFloat = 0, oy: CGFloat = 0, oz: CGFloat, wx: CGFloat, wy: CGFloat, ridgeH: CGFloat, slateTint: RGBA? = nil) {
        let hx = wx * 0.58, hy = wy * 0.58
        let f = pt(ox - hx, oy - hy, oz)
        let l = pt(ox - hx, oy + hy, oz + 2.2) // upturned corner eave
        let r = pt(ox + hx, oy - hy, oz + 2.2)
        let k = pt(ox + hx, oy + hy, oz)
        let rA = pt(ox, oy - hy * 0.48, oz + ridgeH)
        let rB = pt(ox, oy + hy * 0.48, oz + ridgeH)

        // Subtle under-eave dark shadow lip
        fillPoly(albedo, [
            CGPoint(x: l.x, y: l.y - 2.6),
            CGPoint(x: f.x, y: f.y - 3.0),
            CGPoint(x: r.x, y: r.y - 2.6),
            r, f, l
        ], Pal.ink.alpha(0.80))

        let hiCol = slateTint?.lighter(0.20) ?? Pal.giwaHi
        let midCol = slateTint ?? Pal.giwaMid
        let darkCol = slateTint?.darker(0.32) ?? Pal.giwaDark

        // Build concave curved front-left slope (moonlit)
        let flPath = CGMutablePath()
        flPath.move(to: f)
        flPath.addQuadCurve(to: l, control: CGPoint(x: (f.x + l.x) * 0.5, y: (f.y + l.y) * 0.5 - 3.2))
        flPath.addQuadCurve(to: rB, control: CGPoint(x: (l.x + rB.x) * 0.5 + 3.0, y: (l.y + rB.y) * 0.5 - 4.2))
        flPath.addLine(to: rA)
        flPath.addQuadCurve(to: f, control: CGPoint(x: (rA.x + f.x) * 0.5 - 1.2, y: (rA.y + f.y) * 0.5 - 4.5))
        flPath.closeSubpath()

        // Back-left slope
        let blPath = CGMutablePath()
        blPath.move(to: l)
        blPath.addLine(to: k)
        blPath.addLine(to: rB)
        blPath.closeSubpath()

        // Right shadowed slope
        let rPath = CGMutablePath()
        rPath.move(to: r)
        rPath.addLine(to: k)
        rPath.addLine(to: rB)
        rPath.addLine(to: rA)
        rPath.closeSubpath()

        // Front-right triangular hip slope
        let frPath = CGMutablePath()
        frPath.move(to: f)
        frPath.addQuadCurve(to: r, control: CGPoint(x: (f.x + r.x) * 0.5, y: (f.y + r.y) * 0.5 - 3.2))
        frPath.addQuadCurve(to: rA, control: CGPoint(x: (r.x + rA.x) * 0.5 - 2.0, y: (r.y + rA.y) * 0.5 - 4.2))
        frPath.closeSubpath()

        // Fill slopes with 3-tone directional light
        albedo.saveGState()
        albedo.setFillColor(darkCol.darker(0.15).cg)
        albedo.addPath(blPath); albedo.fillPath()
        albedo.setFillColor(darkCol.cg)
        albedo.addPath(rPath); albedo.fillPath()
        albedo.setFillColor(darkCol.lighter(0.08).cg)
        albedo.addPath(frPath); albedo.fillPath()
        albedo.restoreGState()

        albedo.saveGState()
        albedo.addPath(flPath); albedo.clip()
        let g = CGGradient(
            colorsSpace: CGColorSpaceCreateDeviceRGB(),
            colors: [hiCol.cg, midCol.cg, darkCol.cg] as CFArray,
            locations: [0.0, 0.52, 1.0]
        )!
        albedo.drawLinearGradient(g, start: l, end: rA, options: [.drawsBeforeStartLocation, .drawsAfterEndLocation])
        albedo.restoreGState()

        // Rhythmic curved giwa tile ribs (`수키와`)
        for i in 1...6 {
            let t = CGFloat(i) / 7.0
            let eA = pt(ox - hx, oy - hy + (hy * 2 * t), oz + (t * 1.4))
            let tA = pt(ox, oy - hy * 0.48 + (hy * 0.96 * t), oz + ridgeH)
            let ctrl = CGPoint(x: (eA.x + tA.x) * 0.5 + 1.0, y: (eA.y + tA.y) * 0.5 - 3.8)
            quadLine(albedo, eA, ctrl, tA, Pal.ink.alpha(0.55), width: fineW * 0.95)
            quadLine(albedo, CGPoint(x: eA.x - 0.8, y: eA.y), CGPoint(x: ctrl.x - 0.8, y: ctrl.y), CGPoint(x: tA.x - 0.8, y: tA.y), hiCol.lighter(0.28).alpha(0.45), width: fineW * 0.7)
        }
        // Subtle front-right ribs
        for i in 1...3 {
            let t = CGFloat(i) / 4.0
            let eB = pt(ox - hx + (hx * 2 * t), oy - hy, oz)
            quadLine(albedo, eB, CGPoint(x: (eB.x + rA.x) * 0.5, y: (eB.y + rA.y) * 0.5 - 3.0), rA, Pal.ink.alpha(0.55), width: fineW * 0.8)
        }

        // Cool moonlight highlight along front eaves & crisp ink outer border
        quadLine(albedo, f, CGPoint(x: (f.x + l.x) * 0.5, y: (f.y + l.y) * 0.5 - 3.2), l, hiCol.lighter(0.32), width: seamW * 1.2)
        quadLine(albedo, f, CGPoint(x: (f.x + r.x) * 0.5, y: (f.y + r.y) * 0.5 - 3.2), r, midCol.lighter(0.18), width: seamW)

        // Heavy ink silhouette
        albedo.saveGState()
        albedo.setStrokeColor(Pal.ink.cg)
        albedo.setLineWidth(inkW)
        albedo.setLineJoin(.round)
        albedo.setLineCap(.round)
        albedo.addPath(flPath); albedo.strokePath()
        albedo.addPath(frPath); albedo.strokePath()
        albedo.addPath(rPath); albedo.strokePath()
        albedo.restoreGState()

        // Main roof ridge beam (`용마루`) & upturned end caps (`취두`)
        inkedLine(rA, rB, hiCol.lighter(0.38), width: max(2.2, size / 58.0), inkExtra: 1.6)
        for tip in [f, l, r, rA, rB] {
            isoCircle(tip, rx: size >= 256 ? 2.6 : 1.9, ry: size >= 256 ? 2.2 : 1.6, Pal.ink, in: albedo)
            isoCircle(CGPoint(x: tip.x, y: tip.y + 0.5), rx: size >= 256 ? 1.4 : 1.0, ry: size >= 256 ? 1.2 : 0.9, hiCol.lighter(0.45), in: albedo)
        }
    }

    /// Graphic-novel cel-shaded foliage cluster: unified ink outline first, then shadow/mid/rim puffs.
    func foliageCanopy(_ puffs: [(CGFloat, CGFloat, CGFloat, CGFloat, CGFloat, RGBA)]) {
        // 1. Unified crisp #070B14 ink silhouette behind all puffs
        for (ox, oy, oz, rx, ry, _) in puffs {
            let c = pt(ox, oy, oz)
            isoCircle(c, rx: rx + inkW * 0.95, ry: ry + inkW * 0.95, Pal.ink, in: albedo)
        }
        // 2. Layered body puffs with inner highlight crescents
        for (ox, oy, oz, rx, ry, col) in puffs {
            let c = pt(ox, oy, oz)
            isoCircle(c, rx: rx, ry: ry, col.darker(0.18), in: albedo)
            isoCircle(CGPoint(x: c.x - rx * 0.14, y: c.y + ry * 0.18), rx: rx * 0.78, ry: ry * 0.72, col, in: albedo)
            isoCircle(CGPoint(x: c.x - rx * 0.28, y: c.y + ry * 0.34), rx: rx * 0.42, ry: ry * 0.34, col.lighter(0.28).alpha(0.75), in: albedo)
        }
    }

    /// Shipping container with corrugated side ribs, corner castings, and crisp ink outline.
    func container(ox: CGFloat, oy: CGFloat, oz: CGFloat, wx: CGFloat, wy: CGFloat, h: CGFloat, color: RGBA) {
        isoBox(ox: ox, oy: oy, oz: oz, wx: wx, wy: wy, h: h, top: color.lighter(0.12), left: color, right: color.darker(0.42), rim: color.lighter(0.42).alpha(0.55), inkWidth: inkW * 0.92)
        // Corrugation ribs on visible left face
        let ribs = 6
        for i in 1..<ribs {
            let t = CGFloat(i) / CGFloat(ribs)
            let yy = oy - wy * 0.5 + wy * t
            line(albedo, pt(ox - wx * 0.5 - 0.1, yy, oz + 1.5), pt(ox - wx * 0.5 - 0.1, yy, oz + h - 1.5), Pal.ink.alpha(0.42), width: fineW)
        }
        // Corrugation ribs on visible right face (door side bars)
        for i in 1..<4 {
            let t = CGFloat(i) / 4.0
            let xx = ox - wx * 0.5 + wx * t
            line(albedo, pt(xx, oy - wy * 0.5 - 0.1, oz + 1.5), pt(xx, oy - wy * 0.5 - 0.1, oz + h - 1.5), Pal.ink.alpha(0.5), width: fineW * 0.95)
        }
        // Subtle white stenciled ID bar (abstract crisp rectangle, NO garbled text)
        fillPoly(albedo, [
            pt(ox - wx * 0.5 - 0.1, oy - wy * 0.15, oz + h * 0.62),
            pt(ox - wx * 0.5 - 0.1, oy + wy * 0.25, oz + h * 0.62),
            pt(ox - wx * 0.5 - 0.1, oy + wy * 0.25, oz + h * 0.78),
            pt(ox - wx * 0.5 - 0.1, oy - wy * 0.15, oz + h * 0.78)
        ], Pal.whiteGlow.alpha(0.65))
    }
}

// MARK: - Tile Specifications (32 Standard 128×128 + 8 Hero 256×256)

typealias TileDrawFn = (IsoPainter) -> Void

struct TileSpec {
    let key: String
    let biome: String
    let category: String
    let col: Int
    let row: Int
    let cellSize: Int
    let topOffsetY: Int
    let widthMeters: Double
    let heightMeters: Double
    let isHero: Bool
    let anchorY: Double
    let draw: TileDrawFn
}

func makeSpecs() -> [TileSpec] {
    var specs: [TileSpec] = []
    func std(_ idx: Int, _ key: String, _ biome: String, _ cat: String, _ w: Double, _ h: Double, _ anchorY: Double = 0.16, _ draw: @escaping TileDrawFn) {
        let col = idx % 16
        let row = idx / 16
        specs.append(TileSpec(
            key: key, biome: biome, category: cat,
            col: col, row: row, cellSize: 128, topOffsetY: 0,
            widthMeters: w, heightMeters: h, isHero: false, anchorY: anchorY, draw: draw
        ))
    }
    func hero(_ idx: Int, _ key: String, _ biome: String, _ w: Double, _ h: Double, _ anchorY: Double = 0.12, _ draw: @escaping TileDrawFn) {
        specs.append(TileSpec(
            key: key, biome: biome, category: "hero",
            col: idx, row: 0, cellSize: 256, topOffsetY: 512,
            widthMeters: w, heightMeters: h, isHero: true, anchorY: anchorY, draw: draw
        ))
    }
    func provinceHero(_ col: Int, _ key: String, _ biome: String, _ w: Double, _ h: Double, _ anchorY: Double = 0.14, _ draw: @escaping TileDrawFn) {
        specs.append(TileSpec(
            key: key, biome: biome, category: "hero",
            col: col, row: 0, cellSize: 256, topOffsetY: 256,
            widthMeters: w, heightMeters: h, isHero: true, anchorY: anchorY, draw: draw
        ))
    }

    // --- ROW 0 (16 tiles: 0..15) ---

    // 0: gukbap (24h Korean Gukbap diner)
    std(0, "gukbap", "historicMarket", "commercial", 16, 10) { p in
        p.groundShadow(38, 17, alpha: 0.6)
        p.isoBox(wx: 42, wy: 36, h: 28, top: Pal.slateRoof, left: RGBA(0x635041), right: RGBA(0x362B23), parapet: true, wetRoof: true)
        // Warm sliding glass storefront doors
        p.leftWindows(wx: 42, wy: 36, h: 15, cols: 3, rows: 1, color: Pal.amberGlow, altColor: Pal.warmWindow, seed: 11, litChance: 1.0, padX: 0.08, padZ: 0.08)
        p.rightWindows(wx: 42, wy: 36, h: 14, cols: 2, rows: 1, color: Pal.warmWindow, seed: 12, litChance: 0.9, padX: 0.12, padZ: 0.12)
        // Layered striped red/cream Korean diner awning
        p.stripedAwning(zLow: 15.5, zHigh: 21.5, xFront: -27, xBack: -21, yStart: -18.5, yEnd: 18.5, stripes: 6, colA: RGBA(0xA63428), colB: Pal.cream)
        // Warm lantern dot glow tucked under awning
        for oy in [-11.0, 0.0, 11.0] {
            let lp = p.pt(-23.5, CGFloat(oy), 13.5)
            p.isoCircle(lp, rx: 1.6, ry: 1.6, Pal.softYellow, in: p.albedo)
            p.glowCircle(lp, radius: 7.5, Pal.amberGlow, peakAlpha: 0.72)
        }
        // Rooftop kitchen exhaust hood & water tank
        p.rooftopHVAC(ox: 7, oy: 6, oz: 28, wx: 13, wy: 10, h: 7)
        p.waterTank(ox: -9, oy: 9, oz: 28, r: 4.5, h: 7.5, green: true)
        p.glowCircle(p.pt(-20, 0, 9), radius: 22, Pal.sodiumGlow, peakAlpha: 0.56)
        // Crisp vertical glowing gukbap neon blade (warm amber/crimson without blowing out to white)
        p.neonSign(p.pt(-25, -14, 18), w: 8.5, h: 24, color: Pal.sodiumGlow, stripe: Pal.crimsonGlow)
    }

    // 1: conv24 (24h Convenience store)
    std(1, "conv24", "metroDowntown", "commercial", 15, 9) { p in
        p.groundShadow(36, 16, alpha: 0.58)
        p.isoBox(wx: 40, wy: 36, h: 26, top: Pal.concreteTop, left: RGBA(0x4A5B73), right: RGBA(0x263042), parapet: true, wetRoof: true)
        // Crisp glowing tricolor convenience fascia band (emerald / white / amber)
        let fL1 = [p.pt(-20.4, -18, 17), p.pt(-20.4, 18, 17), p.pt(-20.4, 18, 20.5), p.pt(-20.4, -18, 20.5)]
        let fL2 = [p.pt(-20.4, -18, 20.5), p.pt(-20.4, 18, 20.5), p.pt(-20.4, 18, 23.5), p.pt(-20.4, -18, 23.5)]
        let fL3 = [p.pt(-20.4, -18, 23.5), p.pt(-20.4, 18, 23.5), p.pt(-20.4, 18, 26), p.pt(-20.4, -18, 26)]
        p.fillPoly(p.albedo, fL1, Pal.emeraldGlow)
        p.fillPoly(p.albedo, fL2, Pal.whiteGlow)
        p.fillPoly(p.albedo, fL3, Pal.sodiumGlow)
        p.glowPoly(fL1, Pal.emeraldGlow, alpha: 0.90)
        p.glowPoly(fL2, Pal.whiteGlow, alpha: 0.72)
        p.glowPoly(fL3, Pal.amberGlow, alpha: 0.90)
        let fR1 = [p.pt(-20, -18.4, 17), p.pt(20, -18.4, 17), p.pt(20, -18.4, 20.5), p.pt(-20, -18.4, 20.5)]
        let fR2 = [p.pt(-20, -18.4, 20.5), p.pt(20, -18.4, 20.5), p.pt(20, -18.4, 23.5), p.pt(-20, -18.4, 23.5)]
        let fR3 = [p.pt(-20, -18.4, 23.5), p.pt(20, -18.4, 23.5), p.pt(20, -18.4, 26), p.pt(-20, -18.4, 26)]
        p.fillPoly(p.albedo, fR1, Pal.emeraldGlow.darker(0.18))
        p.fillPoly(p.albedo, fR2, Pal.whiteGlow.darker(0.14))
        p.fillPoly(p.albedo, fR3, Pal.sodiumGlow.darker(0.16))
        p.glowPoly(fR1, Pal.emeraldGlow, alpha: 0.74)
        p.glowPoly(fR3, Pal.amberGlow, alpha: 0.74)
        p.strokePoly(p.albedo, [p.pt(-20.4, 18, 17), p.pt(-20.4, -18, 17), p.pt(20, -18.4, 17)], Pal.ink, width: p.fineW * 1.2, closed: false)
        // Bright fluorescent storefront glass
        p.leftWindows(wx: 40, wy: 36, h: 15, cols: 3, rows: 1, color: Pal.coolWindow, altColor: Pal.whiteGlow, seed: 21, litChance: 1.0, padX: 0.08, padZ: 0.08)
        p.rightWindows(wx: 40, wy: 36, h: 15, cols: 3, rows: 1, color: Pal.whiteGlow, altColor: Pal.coolWindow, seed: 22, litChance: 0.95, padX: 0.1, padZ: 0.08)
        // Rooftop AC condensers
        p.rooftopHVAC(ox: 7, oy: 4, oz: 26, wx: 11, wy: 10, h: 6)
        p.rooftopHVAC(ox: -7, oy: -4, oz: 26, wx: 9, wy: 8, h: 5)
        p.glowCircle(p.pt(-14, 0, 12), radius: 26, Pal.cyanGlow, peakAlpha: 0.42)
    }

    // 2: pcbang (PC Bang neon arcade)
    std(2, "pcbang", "metroDowntown", "commercial", 16, 18) { p in
        p.groundShadow(38, 17, alpha: 0.62)
        p.isoBox(wx: 38, wy: 36, h: 48, top: Pal.slateDark, left: RGBA(0x273049), right: RGBA(0x141828), rim: Pal.cyanGlow.alpha(0.68), parapet: true, wetRoof: true)
        p.leftWindows(oz: 4, wx: 38, wy: 36, h: 40, cols: 3, rows: 3, color: Pal.cyanGlow, altColor: Pal.magentaGlow, seed: 31, litChance: 0.85)
        p.rightWindows(oz: 4, wx: 38, wy: 36, h: 40, cols: 2, rows: 3, color: Pal.magentaGlow, altColor: Pal.cyanGlow, seed: 32, litChance: 0.78)
        // Rooftop neon trim rails
        p.glowPoly([p.pt(-19.2, -18, 45.5), p.pt(-19.2, 18, 45.5), p.pt(-19.2, 18, 48), p.pt(-19.2, -18, 48)], Pal.cyanGlow, alpha: 0.96)
        p.glowPoly([p.pt(-19, -18.2, 45.5), p.pt(19, -18.2, 45.5), p.pt(19, -18.2, 48), p.pt(-19, -18.2, 48)], Pal.magentaGlow, alpha: 0.96)
        p.strokePoly(p.albedo, [p.pt(-19.2, 18, 46), p.pt(-19.2, -18, 46), p.pt(19, -18.2, 46)], Pal.cyanGlow, width: 2.0, closed: false)
        // Twin layered Korean arcade neon sign blades
        p.neonSign(p.pt(-23, -15, 16), w: 9.5, h: 33, color: Pal.cyanGlow, stripe: Pal.magentaGlow)
        p.neonSign(p.pt(14, -20, 20), w: 8.5, h: 26, color: Pal.magentaGlow, stripe: Pal.whiteGlow)
        // Penthouse & satellite dish
        p.rooftopHVAC(ox: 6, oy: 6, oz: 48, wx: 12, wy: 11, h: 6)
        p.satelliteDish(ox: -9, oy: 8, oz: 48, r: 4.0)
    }

    // 3: sauna (Jjimjilbang bathhouse + tall brick chimney)
    std(3, "sauna", "historicMarket", "commercial", 20, 22) { p in
        p.groundShadow(38, 17, alpha: 0.62)
        p.isoBox(wx: 38, wy: 34, h: 36, top: Pal.urethaneRoof, left: Pal.brickL, right: Pal.brickR, rim: Pal.urethaneRim, parapet: true)
        p.leftWindows(oz: 6, wx: 38, wy: 34, h: 26, cols: 3, rows: 2, color: Pal.amberGlow, altColor: Pal.warmWindow, seed: 41, litChance: 0.72)
        p.rightWindows(oz: 6, wx: 38, wy: 34, h: 26, cols: 3, rows: 2, color: Pal.warmWindow, seed: 42, litChance: 0.68)
        // Subtle brick cornice belt
        p.strokePoly(p.albedo, [p.pt(-19, 17, 20), p.pt(-19, -17, 20), p.pt(19, -17, 20)], Pal.ink.alpha(0.6), width: p.seamW, closed: false)
        // Rooftop skylight & water tank
        p.roofSkylight(ox: -5, oy: -3, oz: 36, wx: 13, wy: 11, warm: true)
        p.waterTank(ox: -9, oy: 9, oz: 36, r: 4.2, h: 8, green: false)
        // Tall brick chimney stack with band collars & red beacon
        p.isoCylinder(ox: 11, oy: 10, oz: 36, rBottom: 5.5, rTop: 4.0, h: 37, leftCol: RGBA(0x944F42), rightCol: RGBA(0x47231C), topCol: RGBA(0x1C1717))
        p.isoCylinder(ox: 11, oy: 10, oz: 66, rBottom: 4.3, rTop: 4.5, h: 4, leftCol: RGBA(0xD4D8DE), rightCol: RGBA(0x6E7580), topCol: RGBA(0x2B2F36), inkWidth: p.fineW * 1.2)
        let tip = p.pt(11, 10, 74)
        p.isoCircle(tip, rx: 2.8, ry: 2.8, Pal.ink, in: p.albedo)
        p.isoCircle(tip, rx: 2.0, ry: 2.0, Pal.crimsonGlow, in: p.albedo)
        p.glowCircle(tip, radius: 13, Pal.crimsonGlow, peakAlpha: 0.92)
        // Glowing circular hot-spring emblem on front-left facade
        let emb = p.pt(-19.2, 0, 24)
        p.isoCircle(emb, rx: 6.5, ry: 6.5, Pal.ink, in: p.albedo)
        p.isoCircle(emb, rx: 5.0, ry: 5.0, Pal.crimsonGlow, in: p.albedo)
        p.isoCircle(CGPoint(x: emb.x, y: emb.y + 0.5), rx: 2.4, ry: 2.4, Pal.softYellow, in: p.albedo)
        p.glowCircle(emb, radius: 13, Pal.amberGlow, peakAlpha: 0.78)
    }

    // 4: motel (Retro Korean motel with crimson vertical neon)
    std(4, "motel", "metroDowntown", "commercial", 16, 24) { p in
        p.groundShadow(38, 17, alpha: 0.62)
        p.isoBox(wx: 34, wy: 36, h: 58, top: Pal.slateRoof, left: RGBA(0x4C465C), right: RGBA(0x252132), parapet: true, wetRoof: true)
        // Ground parking bay arch with warm curb strip
        let arch = [p.pt(-17.3, -10, 0), p.pt(-17.3, 10, 0), p.pt(-17.3, 10, 12.5), p.pt(-17.3, -10, 12.5)]
        p.fillPoly(p.albedo, arch, RGBA(0x090C13))
        p.strokePoly(p.albedo, arch, Pal.amberGlow.alpha(0.75), width: p.seamW * 1.15)
        p.glowPoly([p.pt(-17.3, -9, 10.5), p.pt(-17.3, 9, 10.5), p.pt(-17.3, 9, 12.2), p.pt(-17.3, -9, 12.2)], Pal.amberGlow, alpha: 0.65)
        p.leftWindows(oz: 16, wx: 34, wy: 36, h: 38, cols: 3, rows: 4, color: Pal.warmWindow, altColor: Pal.magentaGlow, seed: 51, litChance: 0.52)
        p.rightWindows(oz: 16, wx: 34, wy: 36, h: 38, cols: 3, rows: 4, color: Pal.amberGlow, altColor: Pal.magentaGlow, seed: 52, litChance: 0.48)
        p.neonSign(p.pt(-21, -13, 22), w: 8.5, h: 38, color: Pal.crimsonGlow, stripe: Pal.amberGlow)
        // Elevator penthouse + blue water tank
        p.isoBox(ox: 4, oy: 4, oz: 58, wx: 14, wy: 14, h: 8, top: Pal.concreteTop, left: Pal.concreteL, right: Pal.concreteR, inkWidth: p.fineW * 1.2)
        p.waterTank(ox: -9, oy: 7, oz: 58, r: 4.0, h: 7.0, green: false)
    }

    // 5: apt_mid (5-8F Korean corridor apartment with green urethane roof)
    std(5, "apt_mid", "metroDowntown", "residential", 24, 26) { p in
        p.groundShadow(40, 17, alpha: 0.62)
        p.isoBox(oz: 2, wx: 44, wy: 26, h: 50, top: Pal.urethaneRoof, left: Pal.concreteL, right: Pal.concreteR, rim: Pal.urethaneRim, parapet: true)
        p.leftWindows(oz: 8, wx: 44, wy: 26, h: 40, cols: 2, rows: 5, color: Pal.warmWindow, altColor: Pal.coolWindow, seed: 61, litChance: 0.52)
        p.rightWindows(oz: 8, wx: 44, wy: 26, h: 40, cols: 5, rows: 5, color: Pal.warmWindow, altColor: Pal.softYellow, seed: 62, litChance: 0.56)
        // Stair tower penthouse & iconic blue FRP water tank + HVAC
        p.isoBox(ox: -11, oy: 0, oz: 52, wx: 11, wy: 11, h: 10, top: Pal.urethaneRoof.lighter(0.1), left: Pal.concreteL, right: Pal.concreteR, inkWidth: p.fineW * 1.25)
        p.waterTank(ox: 13, oy: 0, oz: 52, r: 5.4, h: 10.0, green: false)
        p.rooftopHVAC(ox: 2, oy: 3.5, oz: 52, wx: 8.5, wy: 7.5, h: 5)
    }

    // 6: apt_high (15F+ high-rise apartment tower)
    std(6, "apt_high", "metroDowntown", "residential", 22, 46) { p in
        p.groundShadow(40, 17, alpha: 0.64)
        p.isoBox(wx: 40, wy: 26, h: 78, top: Pal.urethaneRoof, left: Pal.concreteL, right: Pal.concreteR, rim: Pal.rimCool, parapet: true)
        p.leftWindows(oz: 6, wx: 40, wy: 26, h: 68, cols: 3, rows: 9, color: Pal.warmWindow, altColor: Pal.coolWindow, seed: 71, litChance: 0.56, padZ: 0.22)
        p.rightWindows(oz: 6, wx: 40, wy: 26, h: 68, cols: 5, rows: 9, color: Pal.softYellow, altColor: Pal.coolWindow, seed: 72, litChance: 0.52, padZ: 0.22)
        // Twin elevator penthouse & aviation warning mast
        p.isoBox(ox: -4, oy: 0, oz: 78, wx: 14, wy: 12, h: 9, top: Pal.concreteTop, left: Pal.concreteL, right: Pal.concreteR, inkWidth: p.fineW * 1.25)
        p.waterTank(ox: 11, oy: 0, oz: 78, r: 4.5, h: 7.5, green: true)
        let tip = p.pt(-4, 0, 93)
        p.inkedLine(p.pt(-4, 0, 87), tip, RGBA(0xA3B2C7), width: 1.5, inkExtra: 1.2)
        p.isoCircle(tip, rx: 1.8, ry: 1.8, Pal.crimsonGlow, in: p.albedo)
        p.glowCircle(tip, radius: 11, Pal.crimsonGlow, peakAlpha: 0.94)
    }

    // 7: office_tower (Glass curtain-wall office tower)
    std(7, "office_tower", "metroDowntown", "commercial", 24, 50) { p in
        p.groundShadow(42, 18, alpha: 0.65)
        p.isoBox(wx: 36, wy: 34, h: 76, top: Pal.glassTop, left: Pal.glassL, right: Pal.glassR, rim: Pal.cyanGlow.alpha(0.70), parapet: true, wetRoof: true)
        // Diagonal moonlight glass reflection slash across left curtain wall
        fillSlash(p, wx: 36, wy: 34, z0: 14, z1: 68, col: RGBA(0x9CE0FF, 0.16))
        p.leftWindows(oz: 8, wx: 36, wy: 34, h: 62, cols: 4, rows: 9, color: Pal.coolWindow, altColor: Pal.amberGlow, seed: 81, litChance: 0.66, padX: 0.08, padZ: 0.22)
        p.rightWindows(oz: 8, wx: 36, wy: 34, h: 62, cols: 4, rows: 9, color: Pal.cyanGlow, altColor: Pal.warmWindow, seed: 82, litChance: 0.50, padX: 0.08, padZ: 0.22)
        // Crown step + glowing skyline cyan light band + antenna mast
        p.isoBox(oz: 76, wx: 28, wy: 26, h: 11, top: Pal.slateDark, left: Pal.glassL, right: Pal.glassR, rim: Pal.cyanGlow.alpha(0.85), inkWidth: p.inkW * 0.92)
        p.glowPoly([p.pt(-14.2, -13, 82.5), p.pt(-14.2, 13, 82.5), p.pt(-14.2, 13, 86), p.pt(-14.2, -13, 86)], Pal.cyanGlow, alpha: 0.96)
        p.glowPoly([p.pt(-14, -13.2, 82.5), p.pt(14, -13.2, 82.5), p.pt(14, -13.2, 86), p.pt(-14, -13.2, 86)], Pal.cyanGlow, alpha: 0.80)
        p.strokePoly(p.albedo, [p.pt(-14.2, 13, 84), p.pt(-14.2, -13, 84), p.pt(14, -13.2, 84)], Pal.cyanGlow, width: 2.2, closed: false)
        let tip = p.pt(0, 0, 96)
        p.inkedLine(p.pt(0, 0, 87), tip, RGBA(0xB8CFE8), width: 1.4, inkExtra: 1.2)
        p.glowCircle(tip, radius: 9, Pal.crimsonGlow, peakAlpha: 0.88)
    }

    // 8: villa (Red-brick multi-unit Korean villa)
    std(8, "villa", "metroDowntown", "residential", 16, 15) { p in
        p.groundShadow(36, 16, alpha: 0.6)
        p.isoBox(wx: 38, wy: 34, h: 38, top: Pal.urethaneRoof, left: Pal.brickL, right: Pal.brickR)
        // Subtle horizontal brick floor courses
        for z in [13, 25] {
            p.line(p.albedo, p.pt(-19.1, 17, CGFloat(z)), p.pt(-19.1, -17, CGFloat(z)), Pal.ink.alpha(0.45), width: p.fineW)
            p.line(p.albedo, p.pt(-19.1, -17, CGFloat(z)), p.pt(19.1, -17, CGFloat(z)), Pal.ink.alpha(0.45), width: p.fineW)
        }
        p.leftWindows(oz: 5, wx: 38, wy: 34, h: 30, cols: 2, rows: 3, color: Pal.warmWindow, seed: 91, litChance: 0.60)
        p.rightWindows(oz: 5, wx: 38, wy: 34, h: 30, cols: 2, rows: 3, color: Pal.amberGlow, seed: 92, litChance: 0.52)
        // Granite parapet coping cap + green water tank
        p.isoBox(oz: 38, wx: 41, wy: 37, h: 3.5, top: Pal.urethaneRoof, left: Pal.concreteL, right: Pal.concreteR, rim: Pal.urethaneRim, parapet: true, inkWidth: p.inkW * 0.9)
        p.waterTank(ox: 9, oy: 7, oz: 41.5, r: 4.0, h: 6.5, green: true)
    }

    // 9: police_hq (District police station)
    std(9, "police_hq", "metroDowntown", "civic", 24, 20) { p in
        p.groundShadow(40, 17, alpha: 0.62)
        p.isoBox(oz: 2, wx: 40, wy: 30, h: 41, top: Pal.concreteTop, left: RGBA(0x475A7A), right: RGBA(0x232F44), parapet: true, wetRoof: true)
        p.leftWindows(oz: 14, wx: 40, wy: 30, h: 23, cols: 3, rows: 2, color: Pal.coolWindow, seed: 101, litChance: 0.85)
        p.rightWindows(oz: 14, wx: 40, wy: 30, h: 23, cols: 4, rows: 2, color: Pal.whiteGlow, altColor: Pal.coolWindow, seed: 102, litChance: 0.78)
        // Entrance canopy + warm glass lobby
        p.isoBox(ox: -21, oy: 0, oz: 11, wx: 8.5, wy: 18, h: 3.0, top: RGBA(0x2D3C54), left: RGBA(0x4A628A), right: RGBA(0x1C273A), rim: Pal.cyanGlow.alpha(0.65), inkWidth: p.fineW * 1.25)
        // Signature rooftop red & blue patrol lightbar
        let barL = [p.pt(-20.5, -8, 42), p.pt(-20.5, 0, 42), p.pt(-20.5, 0, 46.5), p.pt(-20.5, -8, 46.5)]
        let barR = [p.pt(-20.5, 0, 42), p.pt(-20.5, 8, 42), p.pt(-20.5, 8, 46.5), p.pt(-20.5, 0, 46.5)]
        p.fillPoly(p.albedo, barL, Pal.crimsonGlow)
        p.fillPoly(p.albedo, barR, Pal.cyanGlow)
        p.strokePoly(p.albedo, barL + [barR[1], barR[2]], Pal.ink, width: p.fineW * 1.1, closed: false)
        p.glowPoly(barL, Pal.crimsonGlow, alpha: 0.96)
        p.glowPoly(barR, Pal.cyanGlow, alpha: 0.96)
        p.glowCircle(p.pt(-21, -4, 44.5), radius: 14, Pal.crimsonGlow, peakAlpha: 0.72)
        p.glowCircle(p.pt(-21, 4, 44.5), radius: 14, Pal.cyanGlow, peakAlpha: 0.72)
        // Rooftop comms dish
        p.satelliteDish(ox: 9, oy: 6, oz: 43, r: 4.2)
    }

    // 10: bank (Granite colonnade regional bank)
    std(10, "bank", "metroDowntown", "civic", 24, 24) { p in
        p.groundShadow(40, 17, alpha: 0.62)
        p.isoBox(oz: 2, wx: 40, wy: 32, h: 46, top: Pal.stoneTop, left: Pal.stoneL, right: Pal.stoneR, parapet: true)
        p.leftWindows(oz: 14, wx: 40, wy: 32, h: 26, cols: 3, rows: 3, color: Pal.amberGlow, seed: 111, litChance: 0.76)
        p.rightWindows(oz: 14, wx: 40, wy: 32, h: 26, cols: 4, rows: 3, color: Pal.warmWindow, seed: 112, litChance: 0.62)
        // Classical granite entry pilasters on front-left facade
        for oy in [-13.5, -4.5, 4.5, 13.5] {
            p.inkedLine(p.pt(-20.4, CGFloat(oy), 2), p.pt(-20.4, CGFloat(oy), 13.5), Pal.stoneL.lighter(0.18), width: 1.9, inkExtra: 1.0)
        }
        // Gold illuminated cornice band
        let gL = [p.pt(-20.3, -16, 42), p.pt(-20.3, 16, 42), p.pt(-20.3, 16, 45.5), p.pt(-20.3, -16, 45.5)]
        let gR = [p.pt(-20, -16.3, 42), p.pt(20, -16.3, 42), p.pt(20, -16.3, 45.5), p.pt(-20, -16.3, 45.5)]
        p.fillPoly(p.albedo, gL, Pal.amberGlow)
        p.fillPoly(p.albedo, gR, Pal.amberGlow.darker(0.15))
        p.glowPoly(gL, Pal.amberGlow, alpha: 0.94)
        p.glowPoly(gR, Pal.amberGlow, alpha: 0.76)
        p.rooftopHVAC(ox: 7, oy: 5, oz: 48, wx: 11, wy: 9, h: 6)
    }

    // 11: gas (K-Noir gas station canopy)
    std(11, "gas", "industrialHighway", "commercial", 24, 10) { p in
        p.groundShadow(40, 17, alpha: 0.56)
        // Rear mini mart office (positioned cleanly beside canopy so no hidden window leaks!)
        p.isoBox(ox: 14, oy: 12, oz: 2, wx: 17, wy: 22, h: 19, top: Pal.concreteTop, left: Pal.concreteL, right: Pal.concreteR, parapet: true)
        // Fuel pump islands with hazard base
        p.isoBox(ox: -10, oy: -4, oz: 2, wx: 6, wy: 11, h: 9.5, top: RGBA(0xDB4E32), left: RGBA(0xDBD4CB), right: RGBA(0x827A72), inkWidth: p.fineW * 1.25)
        p.isoBox(ox: -2, oy: -11, oz: 2, wx: 6, wy: 11, h: 9.5, top: RGBA(0xDB4E32), left: RGBA(0xDBD4CB), right: RGBA(0x827A72), inkWidth: p.fineW * 1.25)
        // Inked steel canopy columns
        for (px, py) in [(-18, -14), (-18, 8), (2, -14), (2, 8)] {
            p.inkedLine(p.pt(CGFloat(px), CGFloat(py), 2), p.pt(CGFloat(px), CGFloat(py), 23), RGBA(0x8E9BAE), width: 2.0, inkExtra: 1.4)
        }
        // Bright cantilevered canopy roof with amber/crimson glow edge
        p.isoBox(ox: -8, oy: -3, oz: 23, wx: 34, wy: 34, h: 5.5, top: Pal.slateRoof, left: Pal.amberGlow, right: RGBA(0xCC4432), rim: Pal.whiteGlow.alpha(0.85), wetRoof: true)
        p.glowPoly([p.pt(-25.2, -20, 23), p.pt(-25.2, 14, 23), p.pt(-25.2, 14, 26.5), p.pt(-25.2, -20, 26.5)], Pal.amberGlow, alpha: 0.96)
        p.glowPoly([p.pt(-25, -20.2, 23), p.pt(9, -20.2, 23), p.pt(9, -20.2, 26.5), p.pt(-25, -20.2, 26.5)], Pal.crimsonGlow, alpha: 0.92)
        // Soft warm forecourt glow pooling under canopy (no bleeding office window boxes!)
        p.glowCircle(p.pt(-8, -3, 12), radius: 26, Pal.warmWindow, peakAlpha: 0.50)
    }

    // 12: subway (Metro entrance glass arch)
    std(12, "subway", "metroDowntown", "transit", 16, 10) { p in
        p.groundShadow(36, 15, alpha: 0.58)
        p.isoBox(wx: 38, wy: 24, h: 9, top: Pal.slateDark, left: Pal.concreteL, right: Pal.concreteR)
        // Dark descending stairwell void + warm step edge glint
        p.fillPoly(p.albedo, [p.pt(-14, -9, 9), p.pt(-14, 9, 9), p.pt(14, 9, 9), p.pt(14, -9, 9)], RGBA(0x05070C))
        for x in [-10, -5, 0, 5] {
            p.line(p.albedo, p.pt(CGFloat(x), -8, 9), p.pt(CGFloat(x), 8, 9), Pal.amberGlow.alpha(0.45), width: p.fineW * 0.9)
        }
        // Arched glass-and-steel canopy panes
        p.fillPoly(p.albedo, [p.pt(-14, -11, 9), p.pt(14, -11, 9), p.pt(14, 0, 26), p.pt(-14, 0, 26)], RGBA(0x306A96, 0.56))
        p.fillPoly(p.albedo, [p.pt(-14, 11, 9), p.pt(14, 11, 9), p.pt(14, 0, 26), p.pt(-14, 0, 26)], RGBA(0x4D96C7, 0.52))
        for xOff in [-13, -4.5, 4.5, 13] {
            let a = p.pt(CGFloat(xOff), -11, 9)
            let b = p.pt(CGFloat(xOff), 0, 26)
            let c = p.pt(CGFloat(xOff), 11, 9)
            p.strokePoly(p.albedo, [a, b, c], Pal.ink, width: p.seamW * 2.2, closed: false)
            p.strokePoly(p.albedo, [a, b, c], RGBA(0x8AC0E8), width: p.seamW * 0.95, closed: false)
        }
        // Glowing emerald/amber metro beacon pylon
        p.neonSign(p.pt(-21, 0, 12), w: 9.5, h: 21, color: Pal.emeraldGlow, stripe: Pal.amberGlow)
        p.glowCircle(p.pt(-6, 0, 11), radius: 22, Pal.amberGlow, peakAlpha: 0.52)
    }

    // 13: market_stall (Traditional Korean arcade stall with string bulbs)
    std(13, "market_stall", "historicMarket", "commercial", 16, 8) { p in
        p.groundShadow(36, 15, alpha: 0.56)
        // Base wooden counter with displayed produce bins
        p.isoBox(wx: 38, wy: 24, h: 12, top: RGBA(0x875835), left: Pal.woodL, right: Pal.woodR)
        for oy in [-7.0, 0.0, 7.0] {
            p.isoBox(ox: -12, oy: CGFloat(oy), oz: 12, wx: 8, wy: 5.5, h: 2.6, top: oy == 0 ? RGBA(0xDE613E) : RGBA(0xE8B43C), left: Pal.woodL, right: Pal.woodR, inkWidth: p.fineW * 0.9)
        }
        // Corner poles
        for (px, py) in [(-18, -11), (-18, 11), (18, -11), (18, 11)] {
            p.inkedLine(p.pt(CGFloat(px), CGFloat(py), 0), p.pt(CGFloat(px), CGFloat(py), 21), RGBA(0x5E564E), width: 1.5, inkExtra: 1.1)
        }
        // Striped warm coral/cream market awning
        p.stripedAwning(zLow: 18, zHigh: 24, xFront: -22, xBack: 20, yStart: -14, yEnd: 14, stripes: 6, colA: RGBA(0xCF5536), colB: Pal.cream)
        // Warm tungsten bulb string under eaves
        for i in 0..<5 {
            let b = p.pt(-17 + CGFloat(i) * 8.2, -12, 16.5)
            p.isoCircle(b, rx: 1.9, ry: 1.9, Pal.softYellow, in: p.albedo)
            p.glowCircle(b, radius: 8.5, Pal.amberGlow, peakAlpha: 0.88)
        }
        p.glowCircle(p.pt(-8, 0, 12), radius: 20, Pal.amberGlow, peakAlpha: 0.38)
    }

    // 14: tree_pine (Korean red pine)
    std(14, "tree_pine", "ruralStation", "nature", 9, 12, 0.14) { p in
        p.groundShadow(22, 10, alpha: 0.48)
        // Inked gnarled red-pine trunk & fork branch
        p.inkedLine(p.pt(0, 0, 0), p.pt(2.5, -1, 25), RGBA(0x69422E), width: 4.8, inkExtra: 2.2)
        p.inkedLine(p.pt(1.5, 0, 15), p.pt(-9, 2.5, 24), RGBA(0x69422E), width: 2.8, inkExtra: 1.8)
        // Cel-shaded emerald pine canopy puffs
        p.foliageCanopy([
            (-9, 2, 24, 15, 8.5, RGBA(0x1D4F40)),
            (5, -2, 29, 18, 9.5, RGBA(0x25634F)),
            (-1, 1, 37, 16, 9.0, RGBA(0x2D755C)),
            (2, 0, 45, 12.5, 8.0, RGBA(0x3A8F70)),
            (0, 0, 51, 8.5, 6.0, RGBA(0x52AB88))
        ])
    }

    // 15: tree_cherry (Night-lit cherry blossom)
    std(15, "tree_cherry", "metroDowntown", "nature", 10, 12, 0.14) { p in
        p.groundShadow(23, 10, alpha: 0.48)
        p.inkedLine(p.pt(0, 0, 0), p.pt(-1, 0, 23), RGBA(0x4E383C), width: 4.4, inkExtra: 2.1)
        p.foliageCanopy([
            (-9, 3, 28, 13.5, 10.5, RGBA(0x9E5070)),
            (9, -3, 27, 12.5, 9.5, RGBA(0x87405D)),
            (0, 2, 36, 15.5, 12.5, RGBA(0xD47DA0)),
            (-4, -2, 41, 12, 9.5, RGBA(0xF0A6C4)),
            (4, 0, 38, 11, 8.8, RGBA(0xE68FB2))
        ])
        p.glowCircle(p.pt(-2, 0, 32), radius: 24, RGBA(0xFF9EC7), peakAlpha: 0.40)
    }

    // --- ROW 1 (16 tiles: 16..31) ---

    // 16: tree_ginkgo (Autumn ginkgo golden canopy)
    std(16, "tree_ginkgo", "historicMarket", "nature", 9, 12, 0.14) { p in
        p.groundShadow(22, 10, alpha: 0.48)
        p.inkedLine(p.pt(0, 0, 0), p.pt(0, 0, 25), RGBA(0x574433), width: 4.0, inkExtra: 2.0)
        p.foliageCanopy([
            (-8, 2, 27, 12.5, 9.5, RGBA(0x9C681B)),
            (8, -2, 28, 12.5, 9.5, RGBA(0x875814)),
            (0, 1, 37, 14.5, 11.5, RGBA(0xD99E26)),
            (0, 0, 44, 10.5, 8.5, RGBA(0xF7C948))
        ])
        p.glowCircle(p.pt(0, 0, 34), radius: 20, RGBA(0xFFCC4D), peakAlpha: 0.34)
    }

    // 17: harbor_crane (Riveted steel port gantry container crane)
    std(17, "harbor_crane", "harborCoast", "harbor", 24, 38, 0.13) { p in
        p.groundShadow(38, 15, alpha: 0.48)
        let colRed = Pal.steelRed
        let colDark = Pal.steelRedDark
        // A-frame riveted steel legs
        p.inkedLine(p.pt(-14, -10, 0), p.pt(-8, -6, 56), colRed, width: 3.0, inkExtra: 1.8)
        p.inkedLine(p.pt(-14, 10, 0), p.pt(-8, 6, 56), colRed, width: 3.0, inkExtra: 1.8)
        p.inkedLine(p.pt(14, -10, 0), p.pt(8, -6, 56), colDark, width: 3.0, inkExtra: 1.8)
        p.inkedLine(p.pt(14, 10, 0), p.pt(8, 6, 56), colDark, width: 3.0, inkExtra: 1.8)
        // Cross-bracing lattice
        p.inkedLine(p.pt(-12, -8, 28), p.pt(12, -8, 28), colRed, width: 2.0, inkExtra: 1.3)
        p.inkedLine(p.pt(-12, 8, 28), p.pt(12, 8, 28), colRed, width: 2.0, inkExtra: 1.3)
        p.line(p.albedo, p.pt(-14, -10, 0), p.pt(12, -8, 28), Pal.ink, width: 1.8)
        p.line(p.albedo, p.pt(14, -10, 0), p.pt(-12, -8, 28), Pal.ink, width: 1.8)
        p.line(p.albedo, p.pt(-12, -8, 28), p.pt(8, -6, 56), colDark, width: 1.3)
        p.line(p.albedo, p.pt(12, -8, 28), p.pt(-8, -6, 56), colDark, width: 1.3)
        // Long cantilevered boom + cables + trolley hook
        let boomL = p.pt(-38, -12, 57)
        let boomR = p.pt(26, 9, 57)
        let apex = p.pt(0, 0, 82)
        p.inkedLine(boomL, boomR, colRed, width: 4.0, inkExtra: 2.0)
        p.inkedLine(p.pt(-8, -6, 56), apex, colRed, width: 2.4, inkExtra: 1.5)
        p.inkedLine(p.pt(8, 6, 56), apex, colDark, width: 2.4, inkExtra: 1.5)
        p.line(p.albedo, apex, boomL, RGBA(0xCFDCEB, 0.85), width: 1.15)
        p.line(p.albedo, apex, boomR, RGBA(0xB8C7D9, 0.72), width: 1.15)
        // Hanging hoist cable + spreader bar
        let trolley = p.pt(-24, -7.5, 56)
        p.line(p.albedo, trolley, p.pt(-24, -7.5, 36), Pal.ink, width: 1.2)
        p.line(p.albedo, p.pt(-28, -7.5, 36), p.pt(-20, -7.5, 36), Pal.hazardYellow, width: 2.2)
        // Illuminated operator cabin
        p.isoBox(ox: -12, oy: -4, oz: 49, wx: 9, wy: 7, h: 6.5, top: Pal.whiteGlow, left: Pal.amberGlow, right: Pal.slateDark, inkWidth: p.fineW * 1.2)
        p.glowCircle(p.pt(-12, -4, 52), radius: 8, Pal.amberGlow, peakAlpha: 0.72)
        // Crimson aviation warning beacons
        for b in [boomL, apex, boomR] {
            p.isoCircle(b, rx: 2.3, ry: 2.3, Pal.ink, in: p.albedo)
            p.isoCircle(b, rx: 1.6, ry: 1.6, Pal.crimsonGlow, in: p.albedo)
            p.glowCircle(b, radius: 10, Pal.crimsonGlow, peakAlpha: 0.94)
        }
    }

    // 18: lighthouse (Coastal red/white striped lighthouse with smooth faded beam)
    std(18, "lighthouse", "harborCoast", "harbor", 12, 26, 0.14) { p in
        p.groundShadow(26, 12, alpha: 0.54)
        p.isoBox(wx: 28, wy: 28, h: 10, top: Pal.stoneTop, left: Pal.stoneL, right: Pal.stoneR)
        // Tapered white/red/white segments with ink borders
        p.isoCylinder(oz: 10, rBottom: 13, rTop: 10.5, h: 20, leftCol: RGBA(0xE6EDF5), rightCol: RGBA(0x788799), topCol: RGBA(0xDCE4ED))
        p.isoCylinder(oz: 30, rBottom: 10.5, rTop: 8.5, h: 16, leftCol: RGBA(0xD93B3B), rightCol: RGBA(0x6E1B1B), topCol: RGBA(0xCC3B3B))
        p.isoCylinder(oz: 46, rBottom: 8.5, rTop: 7.0, h: 16, leftCol: RGBA(0xE6EDF5), rightCol: RGBA(0x788799), topCol: RGBA(0x414B59))
        // Balcony gallery collar
        p.isoCylinder(oz: 61, rBottom: 8.8, rTop: 8.8, h: 2.8, leftCol: RGBA(0x637387), rightCol: RGBA(0x2D3847), topCol: RGBA(0x7D8FA3), inkWidth: p.fineW * 1.15)
        // Lantern room + domed cap
        let lamp = p.pt(0, 0, 68.5)
        // Smooth radial-faded sweeping golden beam cone (zero hard edge clip!)
        let beamEnd = CGPoint(x: lamp.x - 42, y: lamp.y + 8)
        let beamPath = [lamp, CGPoint(x: lamp.x - 44, y: lamp.y + 22), CGPoint(x: lamp.x - 44, y: lamp.y - 6)]
        p.fillPolyGradient(p.albedo, beamPath, from: Pal.amberGlow.alpha(0.36), to: Pal.amberGlow.alpha(0.0), start: lamp, end: beamEnd)
        p.fillPolyGradient(p.emissive, beamPath, from: Pal.amberGlow.alpha(0.62), to: Pal.amberGlow.alpha(0.0), start: lamp, end: beamEnd)

        p.isoCircle(lamp, rx: 6.8, ry: 6.2, Pal.ink, in: p.albedo)
        p.isoCircle(lamp, rx: 5.5, ry: 5.0, Pal.amberGlow, in: p.albedo)
        p.isoCircle(CGPoint(x: lamp.x - 1, y: lamp.y + 0.8), rx: 2.8, ry: 2.6, Pal.whiteGlow, in: p.albedo)
        // Symmetric conical red lantern dome seated squarely on collar!
        p.isoCone(oz: 72.5, radius: 7.8, h: 11.5, leftCol: RGBA(0xDB3B3B), rightCol: RGBA(0x7A1E1E))
        p.glowCircle(lamp, radius: 20, Pal.amberGlow, peakAlpha: 0.98)
    }

    // 19: warehouse_port (Long corrugated shipping warehouse)
    std(19, "warehouse_port", "harborCoast", "industrial", 28, 16) { p in
        p.groundShadow(42, 17, alpha: 0.62)
        p.isoBox(oz: 3, wx: 44, wy: 28, h: 27, top: Pal.slateRoof, left: Pal.steelL, right: Pal.steelR, parapet: true, wetRoof: true)
        // Corrugated steel roof ribs
        for i in -2...2 {
            let off = CGFloat(i) * 7.5
            p.line(p.albedo, p.pt(off, -13, 30.2), p.pt(off, 13, 30.2), Pal.ink.alpha(0.65), width: 1.2)
        }
        // Roll-up cargo bay shutters
        for c in [-12, 0, 12] {
            let bay = [p.pt(CGFloat(c) - 4.2, -14.2, 3), p.pt(CGFloat(c) + 4.2, -14.2, 3), p.pt(CGFloat(c) + 4.2, -14.2, 17), p.pt(CGFloat(c) - 4.2, -14.2, 17)]
            p.fillPoly(p.albedo, bay, RGBA(0x161E29))
            for z in stride(from: 6.0, to: 16.0, by: 3.0) {
                p.line(p.albedo, p.pt(CGFloat(c) - 3.8, -14.2, CGFloat(z)), p.pt(CGFloat(c) + 3.8, -14.2, CGFloat(z)), RGBA(0x3F4F63, 0.7), width: p.fineW * 0.8)
            }
            p.strokePoly(p.albedo, bay, Pal.ink, width: p.fineW * 1.15, closed: true)
        }
        // Sodium yard lights over loading bays
        for c in [-12, 12] {
            let lpt = p.pt(CGFloat(c), -15, 21.5)
            p.isoCircle(lpt, rx: 1.8, ry: 1.4, Pal.softYellow, in: p.albedo)
            p.glowCircle(lpt, radius: 13, Pal.amberGlow, peakAlpha: 0.78)
        }
        p.rooftopHVAC(ox: 11, oy: 5, oz: 30, wx: 9, wy: 7, h: 5)
    }

    // 20: basalt_wall (Volcanic coastal seawall bastion)
    std(20, "basalt_wall", "harborCoast", "civic", 16, 10) { p in
        p.groundShadow(36, 15, alpha: 0.56)
        // Subtle coastal foam edge arc along bottom-front
        let foam = [p.pt(-25, -12, 0), p.pt(-25, 11, 0), p.pt(-23, 12, 0), p.pt(-23, -11, 0)]
        p.fillPoly(p.albedo, foam, RGBA(0x9EE2F5, 0.42))
        p.isoBox(wx: 46, wy: 18, h: 22, top: RGBA(0x3D4652), left: RGBA(0x373E47), right: RGBA(0x1D2228))
        // Stacked volcanic ashlar basalt courses
        for z in [7, 14] {
            p.line(p.albedo, p.pt(-23.1, -9, CGFloat(z)), p.pt(-23.1, 9, CGFloat(z)), Pal.ink.alpha(0.85), width: p.seamW)
            p.line(p.albedo, p.pt(-23, -9.1, CGFloat(z)), p.pt(23, -9.1, CGFloat(z)), Pal.ink.alpha(0.85), width: p.seamW)
        }
        for oy in [-4, 4] {
            p.line(p.albedo, p.pt(-23.1, CGFloat(oy), 0), p.pt(-23.1, CGFloat(oy), 7), Pal.ink.alpha(0.7), width: p.fineW)
            p.line(p.albedo, p.pt(-23.1, CGFloat(oy + 3), 7), p.pt(-23.1, CGFloat(oy + 3), 14), Pal.ink.alpha(0.7), width: p.fineW)
        }
        // Subtle coastal moss lip & warm seawall lantern
        p.strokePoly(p.albedo, [p.pt(-23, 9, 22), p.pt(-23, -9, 22), p.pt(23, -9, 22)], RGBA(0x4A7A5A, 0.78), width: 2.0, closed: false)
        let lp = p.pt(-23.4, 0, 12.5)
        p.isoCircle(lp, rx: 1.8, ry: 2.2, Pal.softYellow, in: p.albedo)
        p.glowCircle(lp, radius: 10, Pal.amberGlow, peakAlpha: 0.70)
    }

    // 21: hanok_small (Traditional Korean hanok with curved giwa roof)
    std(21, "hanok_small", "historicMarket", "historic", 18, 12) { p in
        p.groundShadow(40, 17, alpha: 0.6)
        // Raised granite plinth (*gidan*) with masonry seam
        p.isoBox(wx: 44, wy: 34, h: 6, top: Pal.graniteTop, left: Pal.graniteL, right: Pal.graniteR)
        // Timber & warm hanji walls
        p.isoBox(oz: 6, wx: 36, wy: 26, h: 19, top: Pal.woodL, left: RGBA(0xBD9F73), right: RGBA(0x6E583D), drawInk: true, inkWidth: p.seamW * 1.4)
        // Dark wooden pillar frames (*기둥*)
        for oy in [-12.5, -4.0, 4.0, 12.5] {
            p.inkedLine(p.pt(-18.2, CGFloat(oy), 6), p.pt(-18.2, CGFloat(oy), 24), Pal.woodDark, width: 1.4, inkExtra: 0.6)
        }
        // Warm glowing hanji sliding doors
        p.leftWindows(oz: 7.5, wx: 36, wy: 26, h: 13.5, cols: 3, rows: 1, color: Pal.amberGlow, altColor: Pal.warmWindow, seed: 211, litChance: 0.92, padX: 0.14, padZ: 0.08)
        p.rightWindows(oz: 7.5, wx: 36, wy: 26, h: 13.5, cols: 2, rows: 1, color: Pal.warmWindow, seed: 212, litChance: 0.80, padX: 0.18, padZ: 0.08)
        // Concave curved *giwa* roof
        p.giwaRoof(oz: 23.5, wx: 45, wy: 35, ridgeH: 19)
        // Subtle eave lantern glow
        let lp = p.pt(-20, -10, 21)
        p.isoCircle(lp, rx: 1.8, ry: 2.2, Pal.amberGlow, in: p.albedo)
        p.glowCircle(lp, radius: 9, Pal.amberGlow, peakAlpha: 0.72)
        p.glowCircle(p.pt(-18, 0, 14), radius: 20, Pal.amberGlow, peakAlpha: 0.36)
    }

    // 22: hanok_gate (Ornate courtyard gate with hanging lanterns)
    std(22, "hanok_gate", "historicMarket", "historic", 18, 14) { p in
        p.groundShadow(38, 16, alpha: 0.6)
        // Flanking low stone courtyard walls topped with dark giwa coping
        p.isoBox(ox: 0, oy: -18, wx: 10, wy: 16, h: 14, top: Pal.giwaTop, left: Pal.graniteL, right: Pal.graniteR)
        p.isoBox(ox: 0, oy: 18, wx: 10, wy: 16, h: 14, top: Pal.giwaTop, left: Pal.graniteL, right: Pal.graniteR)
        // Central vermilion timber gatehouse
        p.isoBox(wx: 16, wy: 22, h: 26, top: Pal.woodL, left: RGBA(0x8A332A), right: RGBA(0x4D1B16))
        // Tall curved double-eave gate roof
        p.giwaRoof(oz: 24.5, wx: 27, wy: 35, ridgeH: 21)
        // Twin hanging amber paper lanterns (*청사초롱*)
        for oy in [-9, 9] {
            let lp = p.pt(-9.5, CGFloat(oy), 19)
            p.isoCircle(lp, rx: 3.6, ry: 4.4, Pal.ink, in: p.albedo)
            p.isoCircle(lp, rx: 2.6, ry: 3.4, Pal.amberGlow, in: p.albedo)
            p.isoCircle(CGPoint(x: lp.x, y: lp.y + 0.6), rx: 1.2, ry: 1.6, Pal.whiteGlow, in: p.albedo)
            p.glowCircle(lp, radius: 13, Pal.amberGlow, peakAlpha: 0.90)
        }
    }

    // 23: stone_pagoda (Silla 5-tier weathered granite pagoda)
    std(23, "stone_pagoda", "historicMarket", "historic", 10, 18, 0.14) { p in
        p.groundShadow(26, 12, alpha: 0.56)
        var z: CGFloat = 0
        let tiers: [(CGFloat, CGFloat)] = [(28, 7), (22, 8), (18, 7), (14, 6), (10, 6), (7, 5)]
        for (idx, (w, h)) in tiers.enumerated() {
            p.isoBox(oz: z, wx: w, wy: w, h: h, top: Pal.graniteTop, left: Pal.graniteL, right: Pal.graniteR, rim: RGBA(0xD4CEBF, 0.45), inkWidth: p.seamW * 1.4)
            if idx >= 1 {
                // Stepped overhanging eave stone
                p.isoBox(oz: z + h, wx: w + 6.5, wy: w + 6.5, h: 2.8, top: Pal.graniteTop.lighter(0.08), left: Pal.graniteL, right: Pal.graniteR, inkWidth: p.fineW * 1.25)
                z += h + 2.8
            } else {
                z += h
            }
        }
        p.inkedLine(p.pt(0, 0, z), p.pt(0, 0, z + 14), RGBA(0xC9C2B2), width: 2.0, inkExtra: 1.4)
        // Warm museum ground uplighting halo
        p.glowCircle(p.pt(-4, 0, 18), radius: 26, Pal.amberGlow, peakAlpha: 0.48)
    }

    // 24: factory_smokestack (Industrial hall + twin striped chimneys)
    std(24, "factory_smokestack", "industrialHighway", "industrial", 30, 34) { p in
        p.groundShadow(42, 17, alpha: 0.64)
        p.isoBox(oz: 3, wx: 40, wy: 32, h: 25, top: Pal.slateDark, left: RGBA(0x454954), right: RGBA(0x22252C), parapet: true)
        // Glowing furnace slit windows
        p.leftWindows(oz: 8, wx: 40, wy: 32, h: 12, cols: 4, rows: 1, color: RGBA(0xFF7B29), altColor: Pal.amberGlow, seed: 241, litChance: 0.80)
        // Twin tall industrial smokestacks with red/white warning bands
        for (sx, sy, sh) in [(10, 9, 54), (12, -5, 46)] {
            p.isoCylinder(ox: CGFloat(sx), oy: CGFloat(sy), oz: 28, rBottom: 5.0, rTop: 3.6, h: CGFloat(sh), leftCol: RGBA(0x737A85), rightCol: RGBA(0x2C313B), topCol: RGBA(0x181B20))
            p.isoCylinder(ox: CGFloat(sx), oy: CGFloat(sy), oz: 28 + CGFloat(sh) - 10, rBottom: 4.1, rTop: 3.8, h: 5.5, leftCol: Pal.steelRed, rightCol: Pal.steelRedDark, topCol: Pal.steelRed, inkWidth: p.fineW * 1.1)
            let tip = p.pt(CGFloat(sx), CGFloat(sy), 28 + CGFloat(sh) + 2)
            p.glowCircle(tip, radius: 9, Pal.crimsonGlow, peakAlpha: 0.90)
        }
        p.glowCircle(p.pt(-14, -2, 12), radius: 18, RGBA(0xFF7B29), peakAlpha: 0.34)
    }

    // 25: ic_pillar (Highway interchange concrete pier + viaduct)
    std(25, "ic_pillar", "industrialHighway", "transit", 26, 18) { p in
        p.groundShadow(38, 14, alpha: 0.48)
        p.isoBox(wx: 12, wy: 12, h: 28, top: Pal.concreteTop, left: Pal.concreteL, right: Pal.concreteR)
        // Elevated highway viaduct deck spanning across cell
        p.isoBox(oz: 28, wx: 58, wy: 24, h: 6.5, top: RGBA(0x252B36), left: Pal.concreteL, right: Pal.concreteR, rim: Pal.rimCool)
        // Wet asphalt sheen + dashed amber highway lane lines
        p.line(p.albedo, p.pt(-24, 0, 34.7), p.pt(-6, 0, 34.7), Pal.amberGlow.alpha(0.85), width: 1.8)
        p.line(p.albedo, p.pt(6, 0, 34.7), p.pt(24, 0, 34.7), Pal.amberGlow.alpha(0.85), width: 1.8)
        // Viaduct sodium streetlamps
        for xOff in [-18, 18] {
            let postTop = p.pt(CGFloat(xOff), -11, 46)
            p.inkedLine(p.pt(CGFloat(xOff), -11, 34.5), postTop, RGBA(0x8899B0), width: 1.5, inkExtra: 1.1)
            p.isoCircle(postTop, rx: 1.8, ry: 1.5, Pal.softYellow, in: p.albedo)
            p.glowCircle(postTop, radius: 11, Pal.amberGlow, peakAlpha: 0.85)
        }
    }

    // 26: rural_watertower (Braced steel cylindrical water tower)
    std(26, "rural_watertower", "ruralStation", "industrial", 12, 24, 0.14) { p in
        p.groundShadow(26, 11, alpha: 0.48)
        let legs: [(CGFloat, CGFloat)] = [(-11, -11), (-11, 11), (11, -11), (11, 11)]
        for (lx, ly) in legs {
            p.inkedLine(p.pt(lx, ly, 0), p.pt(lx * 0.72, ly * 0.72, 34), RGBA(0x66788C), width: 2.0, inkExtra: 1.4)
        }
        p.inkedLine(p.pt(-10, -10, 14), p.pt(10, -10, 14), RGBA(0x495666), width: 1.3, inkExtra: 1.0)
        p.inkedLine(p.pt(-10, -10, 14), p.pt(-10, 10, 14), RGBA(0x495666), width: 1.3, inkExtra: 1.0)
        p.isoCylinder(oz: 34, rBottom: 14, rTop: 14, h: 22, leftCol: RGBA(0x7B92A6), rightCol: RGBA(0x364657), topCol: RGBA(0x9BB0C2))
        // Symmetric conical roof seated squarely on cylindrical tank rim!
        p.isoCone(oz: 56, radius: 15.2, h: 14.5, leftCol: RGBA(0x6D869C), rightCol: RGBA(0x2F4152))
        p.glowCircle(p.pt(0, 0, 71.5), radius: 8.5, Pal.crimsonGlow, peakAlpha: 0.85)
    }

    // 27: old_station (Vintage regional rail station)
    std(27, "old_station", "ruralStation", "transit", 26, 14) { p in
        p.groundShadow(44, 18, alpha: 0.62)
        p.isoBox(wx: 48, wy: 26, h: 22, top: RGBA(0x2F5950), left: RGBA(0x7D6655), right: RGBA(0x47372D))
        p.leftWindows(oz: 4, wx: 48, wy: 26, h: 12, cols: 3, rows: 1, color: Pal.warmWindow, seed: 271, litChance: 0.92)
        p.rightWindows(oz: 4, wx: 48, wy: 26, h: 12, cols: 4, rows: 1, color: Pal.amberGlow, seed: 272, litChance: 0.86)
        // Vintage green-slate curved roof
        p.giwaRoof(oz: 21.5, wx: 52, wy: 30, ridgeH: 15, slateTint: RGBA(0x2F5C52))
        // Glowing circular station clock
        let clk = p.pt(-23.2, 0, 20.5)
        p.isoCircle(clk, rx: 4.8, ry: 4.8, Pal.ink, in: p.albedo)
        p.isoCircle(clk, rx: 3.6, ry: 3.6, Pal.softYellow, in: p.albedo)
        p.glowCircle(clk, radius: 13, Pal.amberGlow, peakAlpha: 0.78)
    }

    // 28: streetlamp (Curved Korean streetlamp prop)
    std(28, "streetlamp", "metroDowntown", "prop", 4, 9, 0.12) { p in
        p.groundShadow(13, 5.5, alpha: 0.42)
        p.inkedLine(p.pt(0, 0, 0), p.pt(0, 0, 52), RGBA(0x6D7C91), width: 2.6, inkExtra: 1.6)
        p.inkedLine(p.pt(0, 0, 52), p.pt(-12, 0, 58), RGBA(0x889AB3), width: 2.0, inkExtra: 1.4)
        let bulb = p.pt(-13, 0, 56)
        p.isoCircle(bulb, rx: 4.0, ry: 3.2, Pal.ink, in: p.albedo)
        p.isoCircle(bulb, rx: 3.0, ry: 2.3, Pal.softYellow, in: p.albedo)
        p.glowCircle(bulb, radius: 22, Pal.amberGlow, peakAlpha: 0.94)
        p.glowCircle(p.pt(-10, 0, 3), radius: 24, Pal.amberGlow, peakAlpha: 0.34)
    }

    // 29: container_stack (Colorful ribbed Busan shipping containers)
    std(29, "container_stack", "harborCoast", "harbor", 18, 10) { p in
        p.groundShadow(36, 16, alpha: 0.58)
        p.container(ox: -4, oy: 4, oz: 0, wx: 36, wy: 16, h: 15, color: RGBA(0x2F7E8C))
        p.container(ox: 4, oy: -10, oz: 0, wx: 36, wy: 16, h: 15, color: RGBA(0xB84633))
        p.container(ox: 0, oy: 4, oz: 15, wx: 36, wy: 16, h: 15, color: RGBA(0xC9932E))
    }

    // 30: bus_stop (Illuminated glass night bus shelter)
    std(30, "bus_stop", "metroDowntown", "transit", 12, 6, 0.14) { p in
        p.groundShadow(28, 12, alpha: 0.54)
        p.isoBox(wx: 32, wy: 14, h: 2.5, top: Pal.concreteTop, left: Pal.concreteL, right: Pal.concreteR)
        // Small inked waiting bench inside shelter
        p.isoBox(ox: 4, oy: 2, oz: 2.5, wx: 12, wy: 4, h: 4, top: Pal.woodL, left: Pal.woodR, right: Pal.woodDark, inkWidth: p.fineW)
        let glass = [p.pt(-14, 6, 2.5), p.pt(14, 6, 2.5), p.pt(14, 6, 20), p.pt(-14, 6, 20)]
        p.fillPoly(p.albedo, glass, RGBA(0x5DA6DB, 0.52))
        p.strokePoly(p.albedo, glass, Pal.ink, width: p.fineW * 1.2, closed: true)
        // Support steel posts
        for px in [-14, 14] {
            p.inkedLine(p.pt(CGFloat(px), 6, 2.5), p.pt(CGFloat(px), 6, 20), RGBA(0x889AB0), width: 1.4, inkExtra: 0.8)
        }
        p.isoBox(oz: 20, wx: 34, wy: 16, h: 3.5, top: RGBA(0x324863), left: Pal.cyanGlow, right: RGBA(0x1E2A3B), rim: Pal.whiteGlow.alpha(0.75))
        p.glowPoly([p.pt(-17.2, -8, 20.5), p.pt(-17.2, 8, 20.5), p.pt(-17.2, 8, 22.8), p.pt(-17.2, -8, 22.8)], Pal.cyanGlow, alpha: 0.85)
        // Glowing cyan route kiosk panel with clean horizontal route bars
        let kiosk = [p.pt(-12, 5.4, 5), p.pt(-3.5, 5.4, 5), p.pt(-3.5, 5.4, 17.5), p.pt(-12, 5.4, 17.5)]
        p.fillPoly(p.albedo, kiosk, Pal.cyanGlow)
        p.strokePoly(p.albedo, kiosk, Pal.ink, width: p.fineW, closed: true)
        p.glowPoly(kiosk, Pal.cyanGlow, alpha: 0.94)
        p.glowCircle(p.pt(-7.5, 4, 12), radius: 19, Pal.cyanGlow, peakAlpha: 0.52)
    }

    // 31: neon_sign_tower (Corner neon billboard pylon)
    std(31, "neon_sign_tower", "metroDowntown", "prop", 10, 22, 0.14) { p in
        p.groundShadow(20, 9, alpha: 0.46)
        p.inkedLine(p.pt(-4.5, 0, 0), p.pt(-4.5, 0, 62), RGBA(0x5C6B80), width: 2.0, inkExtra: 1.4)
        p.inkedLine(p.pt(4.5, 0, 0), p.pt(4.5, 0, 62), RGBA(0x384252), width: 2.0, inkExtra: 1.4)
        p.neonSign(p.pt(0, 0, 17), w: 13, h: 24, color: Pal.magentaGlow, stripe: Pal.whiteGlow, brackets: false)
        p.neonSign(p.pt(-2, 0, 44), w: 14.5, h: 21, color: Pal.cyanGlow, stripe: Pal.amberGlow, brackets: false)
        p.glowCircle(p.pt(0, 0, 42), radius: 28, Pal.cyanGlow, peakAlpha: 0.36)
    }

    // --- HERO LANDMARKS (256 × 256 cells at y = 512) ---

    // Hero 0: Daegu 83 Tower (hero_83tower)
    hero(0, "hero_83tower", "metroDowntown", 48, 202, 0.11) { p in
        let baseCenter = CGPoint(x: p.cx, y: p.by + 4)
        p.groundShadow(60, 20, alpha: 0.62, offsetX: 0.22, offsetY: -0.04)
        // Stepped circular granite plaza terrace (zero bottom clip, faithful to 83 Tower park plaza!)
        p.isoCylinder(oz: 4, rBottom: 56, rTop: 52, h: 8, leftCol: RGBA(0x4E5C70), rightCol: RGBA(0x212936), topCol: RGBA(0x354254))
        p.isoCylinder(oz: 12, rBottom: 38, rTop: 35, h: 6, leftCol: RGBA(0x5E6F87), rightCol: RGBA(0x283242), topCol: RGBA(0x415269))
        p.glowCircle(CGPoint(x: baseCenter.x, y: p.by + 16), radius: 52, Pal.amberGlow, peakAlpha: 0.28)
        // Subtle plaza uplight perimeter nodes
        for i in 0..<8 {
            let ang = CGFloat.pi + (CGFloat(i) + 0.5) / 8.0 * CGFloat.pi
            let lx = p.cx + cos(ang) * 46
            let ly = p.by + 12 + sin(ang) * 20
            p.isoCircle(CGPoint(x: lx, y: ly), rx: 2.0, ry: 1.6, Pal.softYellow, in: p.albedo)
            p.glowCircle(CGPoint(x: lx, y: ly), radius: 9, Pal.amberGlow, peakAlpha: 0.65)
        }

        // Tapered iconic Daegu 83 octagonal shaft with inked vertical ribs!
        p.isoCylinder(oz: 18, rBottom: 23, rTop: 9.5, h: 102, leftCol: RGBA(0x708299), rightCol: RGBA(0x252E3C), topCol: RGBA(0x3D4959))
        // Crisp octagonal structural facet ribs converging upward
        let ribFractions: [CGFloat] = [-0.62, -0.22, 0.22, 0.62]
        for f in ribFractions {
            let b = CGPoint(x: p.cx + f * 23, y: p.by + 18 - (1 - abs(f)) * 5.0)
            let t = CGPoint(x: p.cx + f * 9.5, y: p.by + 120 - (1 - abs(f)) * 2.2)
            p.line(p.albedo, b, t, Pal.ink.alpha(0.68), width: 1.4)
        }
        // Subtle vertical cyan/amber architectural LED accent strips along shaft
        p.line(p.emissive, CGPoint(x: p.cx - 8.5, y: p.by + 24), CGPoint(x: p.cx - 3.6, y: p.by + 118), Pal.cyanGlow.alpha(0.85), width: 2.8)
        p.line(p.emissive, CGPoint(x: p.cx + 7.5, y: p.by + 24), CGPoint(x: p.cx + 3.1, y: p.by + 118), Pal.amberGlow.alpha(0.68), width: 2.2)

        // Iconic flared saucer observation deck drum
        p.isoCylinder(oz: 118, rBottom: 13, rTop: 31, h: 14, leftCol: RGBA(0x49617D), rightCol: RGBA(0x1D2838), topCol: RGBA(0x2A394C))
        p.isoCylinder(oz: 132, rBottom: 31, rTop: 28, h: 16, leftCol: RGBA(0x365B7A), rightCol: RGBA(0x16293B), topCol: RGBA(0x34465C))

        // True isometric curved glowing red-cyan-amber beacon ring wrapped tightly around drum!
        let ringY = p.by + 138
        let ringRX: CGFloat = 29.8
        let ringRY: CGFloat = 13.4
        let segments = 24
        for i in 0..<segments {
            let a0 = CGFloat.pi + CGFloat(i) / CGFloat(segments) * CGFloat.pi
            let a1 = CGFloat.pi + CGFloat(i + 1) / CGFloat(segments) * CGFloat.pi
            let p0 = CGPoint(x: p.cx + cos(a0) * ringRX, y: ringY + sin(a0) * ringRY)
            let p1 = CGPoint(x: p.cx + cos(a1) * ringRX, y: ringY + sin(a1) * ringRY)
            let col: RGBA = (i < 8) ? Pal.cyanGlow : ((i < 16) ? Pal.amberGlow : Pal.crimsonGlow)
            p.line(p.albedo, p0, p1, col, width: 4.0)
            p.line(p.emissive, p0, p1, col.alpha(0.95), width: 5.8)
        }
        // Upper white/cyan observation window band
        let winY = p.by + 144
        for i in 1..<(segments - 1) {
            if i % 2 == 0 {
                let a0 = CGFloat.pi + CGFloat(i) / CGFloat(segments) * CGFloat.pi
                let a1 = CGFloat.pi + (CGFloat(i) + 0.72) / CGFloat(segments) * CGFloat.pi
                let p0 = CGPoint(x: p.cx + cos(a0) * 27.6, y: winY + sin(a0) * 12.2)
                let p1 = CGPoint(x: p.cx + cos(a1) * 27.6, y: winY + sin(a1) * 12.2)
                p.line(p.albedo, p0, p1, Pal.softYellow, width: 2.6)
                p.line(p.emissive, p0, p1, Pal.amberGlow.alpha(0.92), width: 3.4)
            }
        }
        p.glowCircle(CGPoint(x: p.cx, y: ringY), radius: 46, Pal.amberGlow, peakAlpha: 0.36)
        p.glowCircle(CGPoint(x: p.cx - 24, y: ringY + 2), radius: 18, Pal.cyanGlow, peakAlpha: 0.38)
        p.glowCircle(CGPoint(x: p.cx + 24, y: ringY + 2), radius: 18, Pal.crimsonGlow, peakAlpha: 0.38)

        // Tapered upper crown collar + inked spire mast (kept safely inside cell top!)
        p.isoCylinder(oz: 148, rBottom: 17, rTop: 5.5, h: 19, leftCol: RGBA(0x8295AB), rightCol: RGBA(0x313C4A), topCol: RGBA(0xA7B9CF))
        let spireTop = CGPoint(x: p.cx, y: p.by + 196)
        p.inkedLine(CGPoint(x: p.cx, y: p.by + 167), spireTop, RGBA(0xDCE6F2), width: 2.5, inkExtra: 1.8)
        p.glowCircle(spireTop, radius: 24, Pal.crimsonGlow, peakAlpha: 0.96)
        p.isoCircle(spireTop, rx: 4.5, ry: 4.5, Pal.ink, in: p.albedo)
        p.isoCircle(spireTop, rx: 3.4, ry: 3.4, Pal.crimsonGlow, in: p.albedo)
        p.isoCircle(CGPoint(x: spireTop.x - 0.8, y: spireTop.y + 0.8), rx: 1.5, ry: 1.5, Pal.whiteGlow, in: p.albedo)
    }

    // Hero 1: Suseong Lake Musical Fountain (hero_suseong_fountain)
    hero(1, "hero_suseong_fountain", "metroDowntown", 70, 24, 0.48) { p in
        let mid = CGPoint(x: p.cx, y: p.size * 0.48)
        // Outer carved granite promenade rim with #070B14 comic ink outline
        p.isoCircle(mid, rx: 109, ry: 50, Pal.ink, in: p.albedo)
        p.isoCircle(mid, rx: 105, ry: 47, RGBA(0x46556B), in: p.albedo)
        p.isoCircle(mid, rx: 98, ry: 43, Pal.ink, in: p.albedo)
        // Dark nocturnal lake radial gradient basin
        p.albedo.saveGState()
        p.albedo.addEllipse(in: CGRect(x: mid.x - 95, y: mid.y - 41, width: 190, height: 82))
        p.albedo.clip()
        let lakeGrad = CGGradient(
            colorsSpace: CGColorSpaceCreateDeviceRGB(),
            colors: [RGBA(0x164E70).cg, RGBA(0x0A253A).cg, RGBA(0x061321).cg] as CFArray,
            locations: [0.0, 0.58, 1.0]
        )!
        p.albedo.drawRadialGradient(lakeGrad, startCenter: mid, startRadius: 0, endCenter: mid, endRadius: 96, options: [])
        p.albedo.restoreGState()

        // Layered concentric illuminated fountain nozzle rings
        let rings: [(CGFloat, CGFloat, RGBA, CGFloat)] = [
            (76, 33, Pal.cyanGlow, 2.8),
            (54, 23.5, Pal.tealGlow, 2.6),
            (32, 14, Pal.amberGlow, 2.8),
            (13, 6, Pal.whiteGlow, 2.4)
        ]
        for (rx, ry, col, lw) in rings {
            p.strokeIsoCircle(mid, rx: rx, ry: ry, col.alpha(0.68), width: lw * 0.72, in: p.albedo)
            p.strokeIsoCircle(mid, rx: rx, ry: ry, col.alpha(0.84), width: lw * 1.15, in: p.emissive)
        }
        // Subtle dashed shimmering ripple arcs across dark basin
        p.strokeIsoCircle(CGPoint(x: mid.x, y: mid.y + 1), rx: 86, ry: 37, RGBA(0x6EDFFF, 0.28), width: 1.1, in: p.albedo)

        // Dramatic sparkling water arcs (main tall fan + secondary crisscross plumes)
        let jets: [(CGFloat, CGFloat, CGFloat, RGBA, CGFloat)] = [
            (-70, -28, 42, Pal.cyanGlow, 2.8),
            (-50, -18, 62, Pal.tealGlow, 3.4),
            (-26, -8,  80, Pal.emeraldGlow, 3.8),
            (0,   0,   96, Pal.whiteGlow, 5.2),
            (26,  8,   80, Pal.amberGlow, 3.8),
            (50,  18,  62, Pal.magentaGlow, 3.4),
            (70,  28,  42, Pal.cyanGlow, 2.8)
        ]
        for (tipDX, baseDX, h, col, w) in jets {
            let base = CGPoint(x: mid.x + baseDX, y: mid.y)
            let peak = CGPoint(x: mid.x + tipDX, y: mid.y + h)
            let ctrl = CGPoint(x: mid.x + (baseDX + tipDX) * 0.44, y: mid.y + h * 1.12)
            p.quadLine(p.albedo, base, ctrl, peak, col.alpha(0.84), width: w)
            p.quadLine(p.emissive, base, ctrl, peak, col.alpha(0.95), width: w + 1.2)
            // Sparkling mist crowns & falling droplet dots
            p.albedoGlowCircle(peak, radius: tipDX == 0 ? 22 : 13, col, peakAlpha: 0.48)
            p.glowCircle(peak, radius: tipDX == 0 ? 32 : 19, col, peakAlpha: 0.78)
            for d in 1...3 {
                let t = CGFloat(d) * 0.25
                let sp = CGPoint(x: peak.x + (tipDX >= 0 ? 1 : -1) * t * 10, y: peak.y - t * 16)
                p.isoCircle(sp, rx: 1.5, ry: 1.5, Pal.whiteGlow.alpha(0.9), in: p.albedo)
                p.glowCircle(sp, radius: 5.5, col, peakAlpha: 0.75)
            }
        }
        p.glowCircle(mid, radius: 80, Pal.cyanGlow, peakAlpha: 0.34)
        p.glowCircle(mid, radius: 36, Pal.amberGlow, peakAlpha: 0.32)

        // Shoreline promenade amber lantern bollards
        for i in 0..<8 {
            let ang = Double(i) * (.pi * 2.0 / 8.0)
            let lx = mid.x + CGFloat(cos(ang)) * 101
            let ly = mid.y + CGFloat(sin(ang)) * 44.5
            p.isoCircle(CGPoint(x: lx, y: ly), rx: 3.4, ry: 3.4, Pal.ink, in: p.albedo)
            p.isoCircle(CGPoint(x: lx, y: ly), rx: 2.3, ry: 2.3, Pal.softYellow, in: p.albedo)
            p.glowCircle(CGPoint(x: lx, y: ly), radius: 13, Pal.amberGlow, peakAlpha: 0.85)
        }
    }

    // Hero 2: Busan Yeongdo Bascule Drawbridge (hero_yeongdo_bridge)
    hero(2, "hero_yeongdo_bridge", "harborCoast", 90, 48, 0.25) { p in
        let waterMid = CGPoint(x: p.cx, y: p.size * 0.28)
        // Nocturnal harbor water basin + subtle ripple arcs & foam rings
        p.isoCircle(waterMid, rx: 112, ry: 30, RGBA(0x092438, 0.78), in: p.albedo)
        p.strokeIsoCircle(waterMid, rx: 102, ry: 26, RGBA(0x28678C, 0.35), width: 1.4, in: p.albedo)
        p.strokeIsoCircle(CGPoint(x: waterMid.x, y: waterMid.y + 1), rx: 64, ry: 15, RGBA(0x4FA3CC, 0.28), width: 1.2, in: p.albedo)

        // Concrete bridge piers left & right with harbor foam skirts
        for sgn: CGFloat in [-1, 1] {
            let ox = sgn * 52
            let pCenter = p.pt(ox, 0, 0)
            p.isoCircle(pCenter, rx: 28, ry: 12, RGBA(0x88D4EB, 0.36), in: p.albedo) // harbor foam edge
            p.isoBox(ox: ox, oy: 0, oz: 0, wx: 28, wy: 40, h: 32, top: Pal.concreteTop, left: Pal.concreteL, right: Pal.concreteR, rim: Pal.rimCool)
            // True isometric yellow/black hazard striping wrapping BOTH visible pier faces!
            p.hazardBandIso(a: p.pt(ox - 14.1, -20.1, 7), b: p.pt(ox - 14.1, 20.1, 7), height: 4.5, stripes: 6)
            p.hazardBandIso(a: p.pt(ox - 14.1, -20.1, 7), b: p.pt(ox + 14.1, -20.1, 7), height: 4.5, stripes: 5)
            // Approach steel roadway spans (comfortably inside 256px cell!)
            p.isoBox(ox: sgn * 76, oy: 0, oz: 30, wx: 44, wy: 30, h: 8, top: RGBA(0x232C38), left: Pal.steelL, right: Pal.steelR, wetRoof: true)
            // Glowing amber deck curb strip & dashed lane line
            p.line(p.albedo, p.pt(sgn * 56, -14.2, 38.5), p.pt(sgn * 96, -14.2, 38.5), Pal.amberGlow, width: 2.0)
            p.line(p.emissive, p.pt(sgn * 56, -14.2, 38.5), p.pt(sgn * 96, -14.2, 38.5), Pal.amberGlow.alpha(0.75), width: 2.4)
            p.line(p.albedo, p.pt(sgn * 60, 0, 38.5), p.pt(sgn * 92, 0, 38.5), Pal.whiteGlow.alpha(0.70), width: 1.4)
            // Crisp marine operator control booth seated on outer pier deck edge
            let bx = sgn < 0 ? ox - 4 : ox + 4
            p.isoBox(ox: bx, oy: -12, oz: 38, wx: 10, wy: 8, h: 10, top: Pal.slateRoof, left: Pal.steelL, right: Pal.steelR, inkWidth: p.fineW * 1.2)
            p.leftWindows(ox: bx, oy: -12, oz: 42, wx: 10, wy: 8, h: 4, cols: 2, rows: 1, color: Pal.amberGlow, seed: sgn < 0 ? 301 : 302, litChance: 1.0, mullion: false)
        }

        // Dramatic twin raised bascule steel truss arms with clean V-gap, X-bracing & twin red beacons!
        func drawArm(sign: CGFloat) {
            let baseA = p.pt(sign * 42, -13, 36)
            let baseB = p.pt(sign * 42, 13, 36)
            let tipA  = p.pt(sign * 14, -13, 102)
            let tipB  = p.pt(sign * 14, 13, 102)
            let upperA = CGPoint(x: baseA.x - sign * 8, y: baseA.y + 12)
            let upperTipA = CGPoint(x: tipA.x - sign * 3, y: tipA.y + 4)

            // Deck underside with wet steel sheen
            p.fillPolyGradient(p.albedo, [baseA, baseB, tipB, tipA], from: RGBA(0x465C75), to: RGBA(0x1E2A38), start: tipA, end: baseB)
            p.strokePoly(p.albedo, [baseA, baseB, tipB, tipA], Pal.ink, width: p.inkW, closed: true)

            // Cross-beams & diagonal X-bracing lattice along raised span
            let bays = 5
            for i in 0..<bays {
                let t0 = CGFloat(i) / CGFloat(bays)
                let t1 = CGFloat(i + 1) / CGFloat(bays)
                let a0 = CGPoint(x: baseA.x + (tipA.x - baseA.x) * t0, y: baseA.y + (tipA.y - baseA.y) * t0)
                let b0 = CGPoint(x: baseB.x + (tipB.x - baseB.x) * t0, y: baseB.y + (tipB.y - baseB.y) * t0)
                let a1 = CGPoint(x: baseA.x + (tipA.x - baseA.x) * t1, y: baseA.y + (tipA.y - baseA.y) * t1)
                let b1 = CGPoint(x: baseB.x + (tipB.x - baseB.x) * t1, y: baseB.y + (tipB.y - baseB.y) * t1)
                p.line(p.albedo, a1, b1, Pal.ink, width: 2.2)
                p.line(p.albedo, a0, b1, i == bays - 1 ? Pal.hazardYellow : RGBA(0x7E96B0, 0.85), width: 1.5)
                p.line(p.albedo, b0, a1, RGBA(0x46596E, 0.8), width: 1.2)
            }
            // Heavy riveted outer truss chords
            p.inkedLine(baseA, tipA, RGBA(0x8CA6C2), width: 3.4, inkExtra: 1.8)
            p.inkedLine(baseB, tipB, RGBA(0x52677D), width: 2.8, inkExtra: 1.6)
            p.inkedLine(upperA, upperTipA, RGBA(0xB8CFE8), width: 2.0, inkExtra: 1.2)
            // Twin glowing marine red beacons cleanly separated at BOTH tips!
            p.glowCircle(tipA, radius: 17, Pal.crimsonGlow, peakAlpha: 0.96)
            p.isoCircle(tipA, rx: 4.0, ry: 4.0, Pal.ink, in: p.albedo)
            p.isoCircle(tipA, rx: 2.9, ry: 2.9, Pal.crimsonGlow, in: p.albedo)
            p.isoCircle(CGPoint(x: tipA.x - 0.6, y: tipA.y + 0.6), rx: 1.2, ry: 1.2, Pal.whiteGlow, in: p.albedo)
            // Green/cyan channel light mid-pier
            let chLight = p.pt(sign * 42, -16, 20)
            p.glowCircle(chLight, radius: 11, Pal.emeraldGlow, peakAlpha: 0.80)
        }
        drawArm(sign: -1)
        drawArm(sign: 1)

        // Warm harbor bridge road lamps
        for lx in [-80, -56, 56, 80] {
            let lp = p.pt(CGFloat(lx), -15, 50)
            p.inkedLine(p.pt(CGFloat(lx), -15, 38), lp, RGBA(0x8B9CB0), width: 1.8, inkExtra: 1.2)
            p.isoCircle(lp, rx: 2.4, ry: 2.0, Pal.softYellow, in: p.albedo)
            p.glowCircle(lp, radius: 15, Pal.amberGlow, peakAlpha: 0.86)
        }
        p.glowCircle(waterMid, radius: 48, Pal.cyanGlow, peakAlpha: 0.28)
    }

    // Hero 3: Gyeongju Cheomseongdae Observatory (hero_cheomseongdae)
    hero(3, "hero_cheomseongdae", "historicMarket", 36, 46, 0.14) { p in
        p.groundShadow(66, 22, alpha: 0.62, offsetX: 0.20, offsetY: -0.06)
        // Lush layered Silla tumuli mound with contour cel shading & crisp ink contour
        let mCenter = p.pt(0, 0, 2)
        p.isoCircle(mCenter, rx: 76, ry: 29, Pal.ink, in: p.albedo)
        p.isoCircle(mCenter, rx: 73, ry: 27, RGBA(0x1D3B28), in: p.albedo)
        p.isoCircle(CGPoint(x: mCenter.x - 4, y: mCenter.y + 2), rx: 60, ry: 21, RGBA(0x285237), in: p.albedo)
        p.isoCircle(CGPoint(x: mCenter.x - 8, y: mCenter.y + 4), rx: 44, ry: 15, RGBA(0x366B47), in: p.albedo)

        // Square carved granite foundation plinth (*gidan*)
        p.isoBox(oz: 2, wx: 68, wy: 68, h: 12, top: Pal.graniteTop, left: Pal.graniteL, right: Pal.graniteR, rim: RGBA(0xDED7C8, 0.55))

        // Iconic bottle-shaped stacked granite masonry stone courses
        let courses: [(CGFloat, CGFloat, CGFloat, CGFloat)] = [
            (14, 28.0, 26.8, 12), (26, 26.8, 25.4, 12), (38, 25.4, 24.0, 12),
            (50, 24.0, 22.4, 12), (62, 22.4, 20.6, 12), (74, 20.6, 18.8, 12),
            (86, 18.8, 17.0, 12), (98, 17.0, 15.6, 12), (110, 15.6, 15.0, 11),
            (121, 15.0, 15.6, 11)
        ]
        for (idx, (oz, rb, rt, h)) in courses.enumerated() {
            let tint: CGFloat = (idx % 2 == 0) ? 0.0 : 0.06
            p.isoCylinder(
                oz: oz, rBottom: rb, rTop: rt, h: h,
                leftCol: Pal.graniteL.lighter(tint),
                rightCol: Pal.graniteR.darker(tint),
                topCol: Pal.graniteTop,
                drawInk: true,
                inkWidth: p.inkW * 0.85
            )
            // Staggered vertical granite block mortar seams around front face
            let stones = 6
            for s in 0..<stones {
                let offset = (idx % 2 == 0) ? 0.0 : 0.5
                let frac = (CGFloat(s) + CGFloat(offset)) / CGFloat(stones)
                let ang = CGFloat.pi + frac * CGFloat.pi
                let xB = p.cx + cos(ang) * rb
                let yB = p.by + oz + sin(ang) * (rb * 0.45)
                let xT = p.cx + cos(ang) * rt
                let yT = p.by + oz + h + sin(ang) * (rt * 0.45)
                p.line(p.albedo, CGPoint(x: xB, y: yB), CGPoint(x: xT, y: yT), Pal.ink.alpha(0.55), width: p.fineW * 0.95)
            }
        }

        // Iconic recessed square central window (`남쪽 창`) with thick beveled stone frame & warm lantern glow!
        let winOuter = [p.pt(-16, -10.5, 62), p.pt(-16, 10.5, 62), p.pt(-16, 10.5, 86), p.pt(-16, -10.5, 86)]
        let winInner = [p.pt(-16.2, -7.2, 65.5), p.pt(-16.2, 7.2, 65.5), p.pt(-16.2, 7.2, 82.5), p.pt(-16.2, -7.2, 82.5)]
        p.fillPoly(p.albedo, winOuter, Pal.graniteTop.lighter(0.10))
        p.strokePoly(p.albedo, winOuter, Pal.ink, width: p.inkW * 0.8, closed: true)
        p.fillPolyGradient(p.albedo, winInner, from: Pal.softYellow, to: Pal.sodiumGlow, start: p.pt(-16.2, 0, 82), end: p.pt(-16.2, 0, 65))
        p.strokePoly(p.albedo, winInner, Pal.ink, width: p.seamW, closed: true)
        p.glowPoly(winInner, Pal.amberGlow, alpha: 0.96)
        p.glowCircle(p.pt(-16, 0, 74), radius: 34, Pal.amberGlow, peakAlpha: 0.62)

        // Signature `#` crisscross granite capstone beams (*jeongjaseok*)
        p.isoBox(ox: 0, oy: -12, oz: 132, wx: 44, wy: 7.5, h: 6.5, top: Pal.graniteTop.lighter(0.14), left: Pal.graniteL, right: Pal.graniteR, inkWidth: p.inkW * 0.88)
        p.isoBox(ox: 0, oy: 12, oz: 132, wx: 44, wy: 7.5, h: 6.5, top: Pal.graniteTop.lighter(0.14), left: Pal.graniteL, right: Pal.graniteR, inkWidth: p.inkW * 0.88)
        p.isoBox(ox: -12, oy: 0, oz: 138, wx: 7.5, wy: 44, h: 6.5, top: Pal.graniteTop.lighter(0.20), left: Pal.graniteL.lighter(0.06), right: Pal.graniteR, inkWidth: p.inkW * 0.88)
        p.isoBox(ox: 12, oy: 0, oz: 138, wx: 7.5, wy: 44, h: 6.5, top: Pal.graniteTop.lighter(0.20), left: Pal.graniteL.lighter(0.06), right: Pal.graniteR, inkWidth: p.inkW * 0.88)

        // Warm heritage uplighting halo
        p.glowCircle(p.pt(0, 0, 26), radius: 72, Pal.amberGlow, peakAlpha: 0.42)
        p.glowCircle(p.pt(0, 0, 126), radius: 42, Pal.warmWindow, peakAlpha: 0.34)
    }

    // Hero 4: Daejeon Hanbit Tower (hero_hanbit_tower) — x=1024, y=512
    hero(4, "hero_hanbit_tower", "metroDowntown", 55, 93, 0.14) { p in
        let cx = p.cx
        let by = p.by // 35.84

        // Soft AO ground shadow safely inside cell
        p.groundShadow(64, 21, alpha: 0.58, offsetX: 0.18, offsetY: -0.02)

        // Stepped circular illuminated Expo plaza terrace (two concentric tiers)
        p.isoCylinder(oz: 6, rBottom: 66, rTop: 61, h: 8, leftCol: RGBA(0x526378), rightCol: RGBA(0x222C3B), topCol: RGBA(0x36465C))
        // Subtle etched Expo starburst radial lines on outer terrace top
        let plazaTop = CGPoint(x: cx, y: by + 14)
        for i in 0..<12 {
            let ang = CGFloat(i) * (.pi * 2.0 / 12.0)
            let pIn = CGPoint(x: plazaTop.x + cos(ang) * 41, y: plazaTop.y + sin(ang) * 18.4)
            let pOut = CGPoint(x: plazaTop.x + cos(ang) * 58, y: plazaTop.y + sin(ang) * 26.0)
            p.line(p.albedo, pIn, pOut, Pal.cyanGlow.alpha(0.28), width: 1.0)
        }
        p.strokeIsoCircle(plazaTop, rx: 58.5, ry: 26.2, Pal.cyanGlow.alpha(0.45), width: 1.3, in: p.albedo)
        p.strokeIsoCircle(plazaTop, rx: 58.5, ry: 26.2, Pal.cyanGlow.alpha(0.62), width: 1.8, in: p.emissive)

        // Upper inner granite plaza drum
        p.isoCylinder(oz: 14, rBottom: 40, rTop: 36, h: 7, leftCol: RGBA(0x6C7E96), rightCol: RGBA(0x2A3545), topCol: RGBA(0x475A73))
        // Perimeter warm-amber & cyan uplight nodes along stepped terrace edge
        for i in 0..<8 {
            let ang = CGFloat.pi + (CGFloat(i) + 0.5) / 8.0 * CGFloat.pi
            let lx = cx + cos(ang) * 53
            let ly = by + 14 + sin(ang) * 23.5
            let nodeCol = (i % 2 == 0) ? Pal.cyanGlow : Pal.amberGlow
            p.isoCircle(CGPoint(x: lx, y: ly), rx: 2.3, ry: 1.8, Pal.ink, in: p.albedo)
            p.isoCircle(CGPoint(x: lx, y: ly), rx: 1.6, ry: 1.2, nodeCol.lighter(0.35), in: p.albedo)
            p.glowCircle(CGPoint(x: lx, y: ly), radius: 11, nodeCol, peakAlpha: 0.72)
        }
        // Gentle plaza reflected pool glow
        p.glowCircle(CGPoint(x: cx, y: by + 26), radius: 24, Pal.cyanGlow, peakAlpha: 0.24)

        // Back half of the flared cyan orbital ring (drawn BEFORE tower shaft for true 3D occlusion)
        let ringY = by + 84
        let ringRX: CGFloat = 39.0
        let ringRY: CGFloat = 15.0
        let ringSegs = 28
        for i in 0..<(ringSegs / 2) {
            let a0 = CGFloat(i) / CGFloat(ringSegs) * (.pi * 2.0)
            let a1 = CGFloat(i + 1) / CGFloat(ringSegs) * (.pi * 2.0)
            let p0 = CGPoint(x: cx + cos(a0) * ringRX, y: ringY + sin(a0) * ringRY)
            let p1 = CGPoint(x: cx + cos(a1) * ringRX, y: ringY + sin(a1) * ringRY)
            p.line(p.albedo, p0, p1, Pal.ink, width: 8.2)
            p.line(p.albedo, p0, p1, RGBA(0x2D4B63), width: 5.4)
            p.line(p.albedo, p0, p1, Pal.cyanGlow.alpha(0.70), width: 2.2)
            p.line(p.emissive, p0, p1, Pal.cyanGlow.alpha(0.55), width: 3.4)
        }

        // Sweeping silver-slate conical/concave Hanbit Tower shaft (custom bezier curve!)
        let shaftBaseY = by + 21
        let shaftTopY = by + 130
        let rBase: CGFloat = 29.0
        let rNeck: CGFloat = 11.2
        let shaftPath = CGMutablePath()
        shaftPath.move(to: CGPoint(x: cx - rBase, y: shaftBaseY))
        shaftPath.addCurve(
            to: CGPoint(x: cx - rNeck, y: shaftTopY),
            control1: CGPoint(x: cx - 19.0, y: by + 54),
            control2: CGPoint(x: cx - 13.5, y: by + 98)
        )
        shaftPath.addLine(to: CGPoint(x: cx + rNeck, y: shaftTopY))
        shaftPath.addCurve(
            to: CGPoint(x: cx + rBase, y: shaftBaseY),
            control1: CGPoint(x: cx + 13.5, y: by + 98),
            control2: CGPoint(x: cx + 19.0, y: by + 54)
        )
        shaftPath.addQuadCurve(
            to: CGPoint(x: cx - rBase, y: shaftBaseY),
            control: CGPoint(x: cx, y: shaftBaseY - rBase * 0.48)
        )
        shaftPath.closeSubpath()

        p.albedo.saveGState()
        p.albedo.addPath(shaftPath)
        p.albedo.clip()
        if let grad = CGGradient(
            colorsSpace: CGColorSpaceCreateDeviceRGB(),
            colors: [
                RGBA(0xB9CBE0).cg,   // cool moonlight rim highlight
                RGBA(0x7E93AB).cg,   // silver-slate lit mid
                RGBA(0x475A70).cg,   // slate transition
                RGBA(0x202A38).cg    // deep shadow side
            ] as CFArray,
            locations: [0.0, 0.28, 0.62, 1.0]
        ) {
            p.albedo.drawLinearGradient(
                grad,
                start: CGPoint(x: cx - rBase, y: shaftBaseY),
                end: CGPoint(x: cx + rBase, y: shaftBaseY),
                options: [.drawsBeforeStartLocation, .drawsAfterEndLocation]
            )
        }
        // Subtle base contact AO gradient climbing the flared skirt
        if let aoGrad = CGGradient(
            colorsSpace: CGColorSpaceCreateDeviceRGB(),
            colors: [Pal.ink.alpha(0.42).cg, Pal.ink.alpha(0.0).cg] as CFArray,
            locations: [0.0, 1.0]
        ) {
            p.albedo.drawLinearGradient(
                aoGrad,
                start: CGPoint(x: cx, y: shaftBaseY - 8),
                end: CGPoint(x: cx, y: shaftBaseY + 26),
                options: []
            )
        }
        p.albedo.restoreGState()

        // Crisp vertical sweeping structural ribs along the curved tower shaft
        let ribFracs: [CGFloat] = [-0.58, -0.22, 0.22, 0.58]
        for f in ribFracs {
            let p0 = CGPoint(x: cx + f * rBase, y: shaftBaseY - (1 - abs(f)) * 6.0)
            let c1 = CGPoint(x: cx + f * 18.5, y: by + 54 - (1 - abs(f)) * 3.5)
            let c2 = CGPoint(x: cx + f * 13.0, y: by + 98 - (1 - abs(f)) * 2.2)
            let p1 = CGPoint(x: cx + f * rNeck, y: shaftTopY - (1 - abs(f)) * 1.5)
            p.albedo.saveGState()
            p.albedo.setStrokeColor(Pal.ink.alpha(0.62).cg)
            p.albedo.setLineWidth(1.25)
            p.albedo.beginPath()
            p.albedo.move(to: p0)
            p.albedo.addCurve(to: p1, control1: c1, control2: c2)
            p.albedo.strokePath()
            p.albedo.restoreGState()
        }
        // Horizontal architectural panel seam rings on shaft
        for seamZ: CGFloat in [46, 68, 108] {
            let t = (seamZ - 21) / (130 - 21)
            let w = rBase * pow(1 - t, 1.4) + rNeck * (1 - pow(1 - t, 1.4))
            p.quadLine(
                p.albedo,
                CGPoint(x: cx - w, y: by + seamZ),
                CGPoint(x: cx, y: by + seamZ - w * 0.42),
                CGPoint(x: cx + w, y: by + seamZ),
                Pal.ink.alpha(0.45),
                width: 1.0
            )
        }
        // Cool specular highlight strip down left flank
        p.albedo.saveGState()
        p.albedo.setStrokeColor(RGBA(0xD8E8FA, 0.55).cg)
        p.albedo.setLineWidth(1.8)
        p.albedo.beginPath()
        p.albedo.move(to: CGPoint(x: cx - 22.5, y: shaftBaseY + 2))
        p.albedo.addCurve(
            to: CGPoint(x: cx - 8.2, y: shaftTopY - 2),
            control1: CGPoint(x: cx - 14.5, y: by + 56),
            control2: CGPoint(x: cx - 10.2, y: by + 96)
        )
        p.albedo.strokePath()
        p.albedo.restoreGState()

        // Outer comic ink outline of swept shaft
        p.albedo.saveGState()
        p.albedo.setStrokeColor(Pal.ink.cg)
        p.albedo.setLineWidth(p.inkW)
        p.albedo.setLineJoin(.round)
        p.albedo.addPath(shaftPath)
        p.albedo.strokePath()
        p.albedo.restoreGState()

        // Luminous vertical cyan LED accent strip up center-left spine
        p.emissive.saveGState()
        p.emissive.setStrokeColor(Pal.cyanGlow.alpha(0.75).cg)
        p.emissive.setLineWidth(2.6)
        p.emissive.beginPath()
        p.emissive.move(to: CGPoint(x: cx - 6.0, y: by + 26))
        p.emissive.addCurve(
            to: CGPoint(x: cx - 2.4, y: by + 124),
            control1: CGPoint(x: cx - 4.0, y: by + 56),
            control2: CGPoint(x: cx - 2.9, y: by + 96)
        )
        p.emissive.strokePath()
        p.emissive.restoreGState()

        // Subtle flared support strut ring under the glowing orbital ring
        p.isoCylinder(oz: 80, rBottom: 18, rTop: 22, h: 7, leftCol: RGBA(0x526A85), rightCol: RGBA(0x1D2838), topCol: RGBA(0x364C66), inkWidth: p.seamW * 1.3)

        // Front half of the flared glowing cyan orbital ring (sweeps cleanly IN FRONT of shaft!)
        for i in (ringSegs / 2)..<ringSegs {
            let a0 = CGFloat(i) / CGFloat(ringSegs) * (.pi * 2.0)
            let a1 = CGFloat(i + 1) / CGFloat(ringSegs) * (.pi * 2.0)
            let p0 = CGPoint(x: cx + cos(a0) * ringRX, y: ringY + sin(a0) * ringRY)
            let p1 = CGPoint(x: cx + cos(a1) * ringRX, y: ringY + sin(a1) * ringRY)
            p.line(p.albedo, p0, p1, Pal.ink, width: 9.2)
            p.line(p.albedo, p0, p1, RGBA(0x2F5270), width: 6.4)
            p.line(p.albedo, p0, p1, Pal.cyanGlow, width: 3.1)
            p.line(p.albedo, p0, p1, Pal.whiteGlow.alpha(0.72), width: 1.1)
            p.line(p.emissive, p0, p1, Pal.cyanGlow.alpha(0.95), width: 4.8)
        }
        p.glowCircle(CGPoint(x: cx - 28, y: ringY - 4), radius: 22, Pal.cyanGlow, peakAlpha: 0.42)
        p.glowCircle(CGPoint(x: cx + 28, y: ringY - 4), radius: 22, Pal.cyanGlow, peakAlpha: 0.42)
        p.glowCircle(CGPoint(x: cx, y: ringY - 12), radius: 28, Pal.cyanGlow, peakAlpha: 0.34)

        // Luminous glass saucer observation deck (signature flared Hanbit Tower pod!)
        p.isoCylinder(oz: 126, rBottom: 14, rTop: 34, h: 12, leftCol: RGBA(0x617791), rightCol: RGBA(0x243040), topCol: RGBA(0x3B4D63))
        p.isoCylinder(oz: 138, rBottom: 34, rTop: 31, h: 15, leftCol: RGBA(0x2D4F6E), rightCol: RGBA(0x132436), topCol: RGBA(0x475E78))
        // Upper bright rim accent collar
        let deckMidY = by + 145
        let deckSegs = 22
        for i in 1..<(deckSegs - 1) {
            let a0 = CGFloat.pi + CGFloat(i) / CGFloat(deckSegs) * CGFloat.pi
            let a1 = CGFloat.pi + (CGFloat(i) + 0.72) / CGFloat(deckSegs) * CGFloat.pi
            let q0 = CGPoint(x: cx + cos(a0) * 32.0, y: deckMidY + sin(a0) * 14.0)
            let q1 = CGPoint(x: cx + cos(a1) * 32.0, y: deckMidY + sin(a1) * 14.0)
            let col: RGBA = (i % 3 == 0) ? Pal.cyanGlow : Pal.amberGlow
            p.line(p.albedo, q0, q1, Pal.ink, width: 5.4)
            p.line(p.albedo, q0, q1, col.lighter(0.18), width: 3.4)
            p.line(p.emissive, q0, q1, col.alpha(0.92), width: 4.4)
        }
        // Thin glowing cyan trim stripe directly below deck windows
        p.quadLine(
            p.albedo,
            CGPoint(x: cx - 32.5, y: by + 139),
            CGPoint(x: cx, y: by + 124),
            CGPoint(x: cx + 32.5, y: by + 139),
            Pal.cyanGlow.alpha(0.9),
            width: 1.8
        )
        p.quadLine(
            p.emissive,
            CGPoint(x: cx - 32.5, y: by + 139),
            CGPoint(x: cx, y: by + 124),
            CGPoint(x: cx + 32.5, y: by + 139),
            Pal.cyanGlow.alpha(0.85),
            width: 2.8
        )
        p.glowCircle(CGPoint(x: cx, y: deckMidY), radius: 42, Pal.amberGlow, peakAlpha: 0.28)
        p.glowCircle(CGPoint(x: cx - 22, y: deckMidY), radius: 20, Pal.cyanGlow, peakAlpha: 0.34)

        // Domed metallic upper saucer roof cap + flared crown collar
        p.isoCone(oz: 153, radius: 31, h: 11, leftCol: RGBA(0x9BB0C7), rightCol: RGBA(0x364457))
        p.isoCylinder(oz: 160, rBottom: 11, rTop: 5.0, h: 15, leftCol: RGBA(0x8EA3BA), rightCol: RGBA(0x334052), topCol: RGBA(0xB9CAE0))

        // Tall crimson aviation spire beacon (spireTip.y = 230.84, glow radius 20 -> top 250.84 < 256!)
        let spireBase = CGPoint(x: cx, y: by + 175)
        let spireTip = CGPoint(x: cx, y: by + 195)
        p.inkedLine(spireBase, spireTip, RGBA(0xDCE6F2), width: 2.4, inkExtra: 1.7)
        // Small crimson upper collar ring
        p.line(p.albedo, CGPoint(x: cx - 4.2, y: by + 184), CGPoint(x: cx + 4.2, y: by + 184), Pal.steelRed, width: 2.4)
        p.glowCircle(spireTip, radius: 20, Pal.crimsonGlow, peakAlpha: 0.96)
        p.isoCircle(spireTip, rx: 4.4, ry: 4.4, Pal.ink, in: p.albedo)
        p.isoCircle(spireTip, rx: 3.3, ry: 3.3, Pal.crimsonGlow, in: p.albedo)
        p.isoCircle(CGPoint(x: spireTip.x - 0.8, y: spireTip.y + 0.8), rx: 1.4, ry: 1.4, Pal.whiteGlow, in: p.albedo)
    }

    // Hero 5: Gwangju ACC Plaza of Light (hero_acc_plaza) — x=1280, y=512
    hero(5, "hero_acc_plaza", "historicMarket", 95, 26, 0.14) { p in
        // Ground shadow tightly below architectural plaza block (anchorY = 0.14 -> by = 35.84)
        p.albedo.saveGState()
        p.albedo.translateBy(x: p.cx + 4, y: p.by + 24)
        p.albedo.scaleBy(x: 1.0, y: 0.44)
        if let sGrad = CGGradient(
            colorsSpace: CGColorSpaceCreateDeviceRGB(),
            colors: [RGBA(0x03050B, 0.62).cg, RGBA(0x03050B, 0.28).cg, RGBA(0x03050B, 0.0).cg] as CFArray,
            locations: [0.0, 0.65, 1.0]
        ) {
            p.albedo.drawRadialGradient(sGrad, startCenter: .zero, startRadius: 0, endCenter: .zero, endRadius: 96, options: [])
        }
        p.albedo.restoreGState()

        let baseZ: CGFloat = 24
        let terraL = RGBA(0x9E644E)
        let terraR = RGBA(0x523125)
        let concTop = RGBA(0x4E5B6E)
        let concL = RGBA(0x63738A)
        let concR = RGBA(0x2B3647)

        // Outer architectural foundation slab (sits cleanly inside cell: front corner y ≈ 14!)
        p.isoBox(
            ox: 0, oy: 0, oz: baseZ, wx: 108, wy: 108, h: 12,
            top: concTop, left: concL, right: concR, rim: RGBA(0xB8CBE0, 0.45), parapet: false
        )

        // Sunken courtyard inner stepped cavity (dramatic recessed architectural floor)
        let rimZ = baseZ + 12
        let floorZ = baseZ + 5.5
        let cw: CGFloat = 41 // inner courtyard half-width
        let rL = p.pt(-cw, cw, rimZ)
        let rK = p.pt(cw, cw, rimZ)
        let rR = p.pt(cw, -cw, rimZ)
        let fF = p.pt(-cw, -cw, floorZ)
        let fL = p.pt(-cw, cw, floorZ)
        let fK = p.pt(cw, cw, floorZ)
        let fR = p.pt(cw, -cw, floorZ)

        // Deep sunken inner retaining walls (left-back lit terracotta, right-back cool concrete shadow)
        p.fillPolyGradient(p.albedo, [rL, rK, fK, fL], from: terraR.darker(0.18), to: terraR.darker(0.42), start: rL, end: fK)
        p.fillPolyGradient(p.albedo, [rK, rR, fR, fK], from: terraL.darker(0.08), to: terraR.darker(0.22), start: rK, end: fR)

        // Dark slate wet-stone sunken courtyard floor with crisp geometric paving seams
        p.fillPoly3Tone(
            p.albedo, [fF, fL, fK, fR],
            hi: RGBA(0x2E3F54), mid: RGBA(0x1E2938), lo: RGBA(0x121924),
            start: fL, end: fR, midLoc: 0.48
        )
        for i in -3...3 {
            let off = CGFloat(i) * 10.5
            p.line(p.albedo, p.pt(off, -cw, floorZ), p.pt(off, cw, floorZ), Pal.ink.alpha(0.38), width: 0.9)
            p.line(p.albedo, p.pt(-cw, off, floorZ), p.pt(cw, off, floorZ), Pal.ink.alpha(0.38), width: 0.9)
        }
        // Subtle bounced amber & cyan light pools spilled across the sunken floor from skywells
        let warmPool = p.pt(-16, 18, floorZ)
        let cyanPool = p.pt(18, -16, floorZ)
        p.albedoGlowCircle(warmPool, radius: 24, Pal.amberGlow, peakAlpha: 0.24)
        p.albedoGlowCircle(cyanPool, radius: 22, Pal.cyanGlow, peakAlpha: 0.22)
        p.glowCircle(warmPool, radius: 22, Pal.amberGlow, peakAlpha: 0.28)
        p.glowCircle(cyanPool, radius: 20, Pal.cyanGlow, peakAlpha: 0.28)

        // Ink edges framing the sunken pit opening
        p.strokePoly(p.albedo, [rL, rK, rR], Pal.ink, width: 1.8, closed: false)
        p.strokePoly(p.albedo, [fL, fK, fR], Pal.ink.alpha(0.82), width: 1.2, closed: false)

        // Front-left grand stepped entrance stairs descending into the sunken plaza!
        for step in 0..<4 {
            let t = CGFloat(step) / 4.0
            let sz = rimZ - t * (rimZ - floorZ)
            let sx = -cw - 9 + t * 9
            p.isoBox(
                ox: sx, oy: -4, oz: floorZ, wx: 4.5, wy: 24, h: max(1.4, sz - floorZ),
                top: RGBA(0x708096).darker(t * 0.16), left: concL, right: concR, rim: nil, inkWidth: 0.85
            )
        }

        // Raised terracotta architectural framing walls along back-left & back-right plaza edges
        p.isoBox(ox: 0, oy: 49, oz: rimZ, wx: 98, wy: 10, h: 16, top: RGBA(0x2D4F3B), left: terraL, right: terraR, rim: RGBA(0xE8B498, 0.45))
        p.isoBox(ox: 49, oy: 0, oz: rimZ, wx: 10, wy: 98, h: 16, top: RGBA(0x274534), left: terraL, right: terraR, rim: RGBA(0xE8B498, 0.45))
        // Terracotta accent cornice stripe on front outer retaining wall face
        p.fillPoly(p.albedo, [
            p.pt(-54.2, -54.2, baseZ + 6),
            p.pt(-54.2, 54.2, baseZ + 6),
            p.pt(-54.2, 54.2, baseZ + 9.5),
            p.pt(-54.2, -54.2, baseZ + 9.5)
        ], terraL.alpha(0.92))
        p.fillPoly(p.albedo, [
            p.pt(-54.2, -54.2, baseZ + 6),
            p.pt(54.2, -54.2, baseZ + 6),
            p.pt(54.2, -54.2, baseZ + 9.5),
            p.pt(-54.2, -54.2, baseZ + 9.5)
        ], terraR.alpha(0.95))

        // Helper for angled glowing glass skywell light-wells (iconic ACC underground gallery lanterns!)
        func drawSkywell(ox: CGFloat, oy: CGFloat, oz: CGFloat, wx: CGFloat, wy: CGFloat, hBack: CGFloat, hFront: CGFloat, glowCol: RGBA) {
            let hx = wx * 0.5, hy = wy * 0.5
            let bF = p.pt(ox - hx, oy - hy, oz)
            let bL = p.pt(ox - hx, oy + hy, oz)
            let bR = p.pt(ox + hx, oy - hy, oz)
            let tF = p.pt(ox - hx, oy - hy, oz + hFront)
            let tL = p.pt(ox - hx, oy + hy, oz + hFront)
            let tK = p.pt(ox + hx, oy + hy, oz + hBack)
            let tR = p.pt(ox + hx, oy - hy, oz + hBack)

            // Glowing interior gallery light panels pouring upward
            p.fillPolyGradient(p.albedo, [bF, bL, tL, tF], from: glowCol.lighter(0.28), to: glowCol.darker(0.22), start: tL, end: bF)
            p.fillPolyGradient(p.albedo, [bF, bR, tR, tF], from: glowCol.lighter(0.08), to: glowCol.darker(0.35), start: tF, end: bR)
            // Angled glass roof pane
            p.fillPolyGradient(p.albedo, [tF, tL, tK, tR], from: glowCol.lighter(0.45).alpha(0.92), to: glowCol.darker(0.05).alpha(0.88), start: tK, end: tF)

            p.glowPoly([bF, bL, tL, tF], glowCol, alpha: 0.90)
            p.glowPoly([bF, bR, tR, tF], glowCol, alpha: 0.72)
            p.glowPoly([tF, tL, tK, tR], glowCol, alpha: 0.78)

            // Crisp ink mullions & outer frame
            p.line(p.albedo, p.pt(ox - hx, oy, oz), p.pt(ox - hx, oy, oz + hFront), Pal.ink.alpha(0.85), width: 1.1)
            p.line(p.albedo, p.pt(ox, oy - hy, oz), p.pt(ox, oy - hy, oz + hFront), Pal.ink.alpha(0.85), width: 1.1)
            p.line(p.albedo, p.pt(ox, oy - hy, oz + hFront), p.pt(ox, oy + hy, oz + hBack), Pal.ink.alpha(0.75), width: 1.0)
            p.strokePoly(p.albedo, [bF, bL, tL, tK, tR, bR], Pal.ink, width: 1.85, closed: true)
            p.strokePoly(p.albedo, [tL, tF, tR], Pal.ink, width: 1.35, closed: false)

            let midGlow = p.pt(ox, oy, oz + (hBack + hFront) * 0.45)
            p.glowCircle(midGlow, radius: 24, glowCol, peakAlpha: 0.48)
        }

        // Three iconic angled ACC skywells framing the courtyard
        drawSkywell(ox: -20, oy: 22, oz: floorZ, wx: 22, wy: 18, hBack: 22, hFront: 10, glowCol: Pal.amberGlow)
        drawSkywell(ox: 22, oy: -18, oz: floorZ, wx: 18, wy: 24, hBack: 21, hFront: 9.5, glowCol: Pal.cyanGlow)
        drawSkywell(ox: 21, oy: 21, oz: floorZ, wx: 20, wy: 20, hBack: 26, hFront: 12, glowCol: Pal.warmWindow)

        // Central luminous bamboo-like light sculpture fountain (`빛의 대나무`)
        let scCenter = p.pt(-2, -2, floorZ + 0.5)
        p.isoCircle(scCenter, rx: 19, ry: 8.5, Pal.ink, in: p.albedo)
        p.isoCircle(scCenter, rx: 16.5, ry: 7.2, RGBA(0x0B2B40), in: p.albedo)
        p.strokeIsoCircle(scCenter, rx: 13.0, ry: 5.6, Pal.cyanGlow.alpha(0.82), width: 1.8, in: p.albedo)
        p.strokeIsoCircle(scCenter, rx: 13.0, ry: 5.6, Pal.cyanGlow.alpha(0.92), width: 2.5, in: p.emissive)
        p.strokeIsoCircle(scCenter, rx: 7.2, ry: 3.1, Pal.amberGlow.alpha(0.82), width: 1.5, in: p.emissive)

        let stalks: [(CGFloat, CGFloat, CGFloat, RGBA)] = [
            (-7,  3, 30, Pal.cyanGlow),
            (-3, -4, 44, Pal.emeraldGlow),
            (0,   1, 56, Pal.whiteGlow),
            (4,  -3, 46, Pal.amberGlow),
            (7,   4, 34, Pal.cyanGlow),
            (-1,  6, 39, Pal.tealGlow)
        ]
        for (sx, sy, sh, col) in stalks {
            let b = p.pt(-2 + sx, -2 + sy, floorZ + 1.5)
            let t = p.pt(-2 + sx, -2 + sy, floorZ + 1.5 + sh)
            p.inkedLine(b, t, col.lighter(0.18), width: 2.4, inkExtra: 1.5)
            p.line(p.emissive, b, t, col.alpha(0.95), width: 3.4)
            p.isoCircle(t, rx: 2.2, ry: 2.2, Pal.whiteGlow, in: p.albedo)
            p.glowCircle(t, radius: 11, col, peakAlpha: 0.78)
        }
        p.glowCircle(p.pt(-2, -2, floorZ + 28), radius: 28, Pal.cyanGlow, peakAlpha: 0.34)
        p.glowCircle(p.pt(-2, -2, floorZ + 4), radius: 22, Pal.amberGlow, peakAlpha: 0.28)

        // Lush dark accent park tree clusters perched along upper roof-park retaining walls
        p.foliageCanopy([
            (-32, 49, rimZ + 20, 12, 10, RGBA(0x2A6648)),
            (-14, 49, rimZ + 22, 13, 11, RGBA(0x327554)),
            (4,   49, rimZ + 20, 11, 9.5, RGBA(0x265C41)),
            (28,  49, rimZ + 21, 12, 10, RGBA(0x2E6E4E)),
            (49,  34, rimZ + 22, 13, 11, RGBA(0x357856)),
            (49,  12, rimZ + 20, 12, 10, RGBA(0x286144)),
            (49, -12, rimZ + 20, 11, 9.5, RGBA(0x2E6E4E)),
            (49, -32, rimZ + 19, 10, 9.0, RGBA(0x24573D))
        ])

        // Warm miniature plaza bollard lamps along outer front terrace lip
        for (bx, by) in [(-49.0, -34.0), (-49.0, 24.0), (-26.0, -49.0), (24.0, -49.0)] {
            let lp = p.pt(CGFloat(bx), CGFloat(by), rimZ + 5.5)
            p.inkedLine(p.pt(CGFloat(bx), CGFloat(by), rimZ), lp, RGBA(0x8899B0), width: 1.4, inkExtra: 1.0)
            p.isoCircle(lp, rx: 2.0, ry: 1.8, Pal.softYellow, in: p.albedo)
            p.glowCircle(lp, radius: 10, Pal.amberGlow, peakAlpha: 0.72)
        }
    }

    // Hero 6: Incheon Cable-Stayed Bridge (hero_incheon_bridge) — x=1536, y=512
    hero(6, "hero_incheon_bridge", "harborCoast", 160, 92, 0.18) { p in
        let waterMid = CGPoint(x: p.cx, y: 74)

        // Dark choppy harbor water ellipse with shimmering rim ripples (comfortably inside [10..246]!)
        p.isoCircle(waterMid, rx: 114, ry: 27, Pal.ink.alpha(0.75), in: p.albedo)
        p.albedo.saveGState()
        p.albedo.addEllipse(in: CGRect(x: waterMid.x - 112, y: waterMid.y - 25, width: 224, height: 50))
        p.albedo.clip()
        if let wGrad = CGGradient(
            colorsSpace: CGColorSpaceCreateDeviceRGB(),
            colors: [RGBA(0x164463).cg, RGBA(0x0B2438).cg, RGBA(0x061321).cg] as CFArray,
            locations: [0.0, 0.56, 1.0]
        ) {
            p.albedo.drawRadialGradient(wGrad, startCenter: CGPoint(x: waterMid.x, y: waterMid.y + 4), startRadius: 6, endCenter: waterMid, endRadius: 114, options: [])
        }
        p.albedo.restoreGState()

        // Choppy moonlight ripple slashes & shimmering harbor wave crests
        let ripples: [(CGFloat, CGFloat, CGFloat)] = [
            (-76, -8, 22), (-38, -14, 28), (12, -16, 30), (62, -10, 24),
            (-58, 12, 18), (0, 14, 26), (48, 12, 20), (-18, -3, 24), (28, 3, 22)
        ]
        for (rx, ry, len) in ripples {
            p.line(
                p.albedo,
                CGPoint(x: waterMid.x + rx - len * 0.5, y: waterMid.y + ry),
                CGPoint(x: waterMid.x + rx + len * 0.5, y: waterMid.y + ry),
                RGBA(0x64B4DE, 0.34),
                width: 1.3
            )
        }
        p.strokeIsoCircle(waterMid, rx: 106, ry: 23, RGBA(0x4EA6D4, 0.28), width: 1.2, in: p.albedo)

        // Subtle warm golden light reflections dancing in harbor water beneath the deck
        for fx: CGFloat in [42, 68, 96, 128, 160, 188, 214] {
            let fy = 63 + sin((fx - 128) * 0.04) * 3
            p.glowCircle(CGPoint(x: fx, y: fy), radius: 9, Pal.amberGlow, peakAlpha: 0.20)
            p.line(p.albedo, CGPoint(x: fx - 4, y: fy), CGPoint(x: fx + 4, y: fy), Pal.amberGlow.alpha(0.32), width: 1.5)
        }

        // Helper for bridge deck centerline arc spanning gracefully across the harbor
        func deckY(_ x: CGFloat) -> CGFloat {
            let u = (x - 128.0) / 108.0
            return 104.0 - u * u * 16.0
        }

        // Back-face stay cables helper (drawn first behind pylons for crisp layering)
        func drawDiamondPylon(px: CGFloat, baseY: CGFloat, deckAnchorY: CGFloat, topY: CGFloat, scale: CGFloat) {
            let wBase: CGFloat = 20.0 * scale
            let wWaist: CGFloat = 26.0 * scale
            let waistY: CGFloat = deckAnchorY + 14.0 * scale
            let shoulderY: CGFloat = topY - 40.0 * scale
            let wShoulder: CGFloat = 15.0 * scale
            let tipW: CGFloat = 3.2 * scale

            // Marine foam ring & yellow/black striped pier fender base
            p.isoCircle(CGPoint(x: px, y: baseY), rx: 27 * scale, ry: 8.5 * scale, RGBA(0x88D4EB, 0.36), in: p.albedo)
            p.isoCircle(CGPoint(x: px, y: baseY + 2), rx: 22 * scale, ry: 6.5 * scale, Pal.ink, in: p.albedo)
            let fA = CGPoint(x: px - 20 * scale, y: baseY + 2)
            let fB = CGPoint(x: px + 20 * scale, y: baseY + 2)
            p.hazardBandIso(a: fA, b: fB, height: 6.0 * scale, stripes: 6)

            // Twin soaring diamond / inverted-Y concrete-steel pylon legs
            let leftLeg: [CGPoint] = [
                CGPoint(x: px - wBase, y: baseY + 7 * scale),
                CGPoint(x: px - wBase + 6.5 * scale, y: baseY + 7 * scale),
                CGPoint(x: px - wWaist + 6.5 * scale, y: waistY),
                CGPoint(x: px - wShoulder + 5.5 * scale, y: shoulderY),
                CGPoint(x: px - 0.8, y: topY),
                CGPoint(x: px - tipW, y: topY),
                CGPoint(x: px - wShoulder, y: shoulderY),
                CGPoint(x: px - wWaist, y: waistY)
            ]
            let rightLeg: [CGPoint] = [
                CGPoint(x: px + wBase - 6.5 * scale, y: baseY + 7 * scale),
                CGPoint(x: px + wBase, y: baseY + 7 * scale),
                CGPoint(x: px + wWaist, y: waistY),
                CGPoint(x: px + wShoulder, y: shoulderY),
                CGPoint(x: px + tipW, y: topY),
                CGPoint(x: px + 0.8, y: topY),
                CGPoint(x: px + wShoulder - 5.5 * scale, y: shoulderY),
                CGPoint(x: px + wWaist - 6.5 * scale, y: waistY)
            ]
            // Crossbeams (lower pier beam + iconic diamond waist strut + upper collar)
            let lowerBeam: [CGPoint] = [
                CGPoint(x: px - wBase + 2, y: deckAnchorY - 12 * scale),
                CGPoint(x: px + wBase - 2, y: deckAnchorY - 12 * scale),
                CGPoint(x: px + wBase - 2, y: deckAnchorY - 5 * scale),
                CGPoint(x: px - wBase + 2, y: deckAnchorY - 5 * scale)
            ]
            let upperBeam: [CGPoint] = [
                CGPoint(x: px - wShoulder + 2, y: shoulderY - 3 * scale),
                CGPoint(x: px + wShoulder - 2, y: shoulderY - 3 * scale),
                CGPoint(x: px + wShoulder - 2, y: shoulderY + 3 * scale),
                CGPoint(x: px - wShoulder + 2, y: shoulderY + 3 * scale)
            ]

            p.fillPolyGradient(p.albedo, lowerBeam, from: RGBA(0x70849C), to: RGBA(0x2B384A), start: lowerBeam[0], end: lowerBeam[1])
            p.strokePoly(p.albedo, lowerBeam, Pal.ink, width: 1.6, closed: true)

            p.fillPolyGradient(p.albedo, upperBeam, from: RGBA(0x889FB8), to: RGBA(0x344457), start: upperBeam[0], end: upperBeam[1])
            p.strokePoly(p.albedo, upperBeam, Pal.ink, width: 1.5, closed: true)

            // Lit silver-slate left diamond leg & shadowed right leg
            p.fillPoly3Tone(
                p.albedo, leftLeg,
                hi: RGBA(0xC5D4E6), mid: RGBA(0x8196AD), lo: RGBA(0x415269),
                start: CGPoint(x: px - wWaist, y: waistY),
                end: CGPoint(x: px, y: waistY),
                midLoc: 0.45
            )
            p.strokePoly(p.albedo, leftLeg, Pal.ink, width: 1.85, closed: true)

            p.fillPoly3Tone(
                p.albedo, rightLeg,
                hi: RGBA(0x6D829B), mid: RGBA(0x3C4D63), lo: RGBA(0x1E2836),
                start: CGPoint(x: px, y: waistY),
                end: CGPoint(x: px + wWaist, y: waistY),
                midLoc: 0.45
            )
            p.strokePoly(p.albedo, rightLeg, Pal.ink, width: 1.85, closed: true)

            // Subtle upper anchor pinnacle mast & glowing crimson marine aviation beacon!
            let beaconPt = CGPoint(x: px, y: topY + 6.5)
            p.inkedLine(CGPoint(x: px, y: topY), beaconPt, RGBA(0xDCE6F2), width: 1.9, inkExtra: 1.3)
            p.glowCircle(beaconPt, radius: 16, Pal.crimsonGlow, peakAlpha: 0.96)
            p.isoCircle(beaconPt, rx: 3.6, ry: 3.6, Pal.ink, in: p.albedo)
            p.isoCircle(beaconPt, rx: 2.6, ry: 2.6, Pal.crimsonGlow, in: p.albedo)
            p.isoCircle(CGPoint(x: beaconPt.x - 0.6, y: beaconPt.y + 0.6), rx: 1.1, ry: 1.1, Pal.whiteGlow, in: p.albedo)
        }

        // Draw taut fan-harp stay cables BEFORE front deck fascia so they anchor cleanly!
        func drawCableFan(px: CGFloat, topAnchorY: CGFloat, cableCount: Int, reachLeft: CGFloat, reachRight: CGFloat) {
            for i in 0..<cableCount {
                let t = CGFloat(i) / CGFloat(max(cableCount - 1, 1))
                let anchorY = topAnchorY - t * 34.0
                let lx = px - 18.0 - t * reachLeft
                let rx = px + 18.0 + t * reachRight
                if lx >= 22 {
                    let ly = deckY(lx) + 3.0
                    p.line(p.albedo, CGPoint(x: px - 1.5, y: anchorY), CGPoint(x: lx, y: ly), Pal.ink.alpha(0.75), width: 1.75)
                    p.line(p.albedo, CGPoint(x: px - 1.5, y: anchorY), CGPoint(x: lx, y: ly), RGBA(0xBFD9F2, 0.85), width: 0.85)
                }
                if rx <= 234 {
                    let ry = deckY(rx) + 3.0
                    p.line(p.albedo, CGPoint(x: px + 1.5, y: anchorY), CGPoint(x: rx, y: ry), Pal.ink.alpha(0.75), width: 1.75)
                    p.line(p.albedo, CGPoint(x: px + 1.5, y: anchorY), CGPoint(x: rx, y: ry), RGBA(0x9CBCE0, 0.82), width: 0.85)
                }
            }
        }

        // Left & right pylons coordinates (subtle twin symmetry, comfortably inside [20..236]!)
        let pLeftX: CGFloat = 80
        let pRightX: CGFloat = 176
        let pBaseY: CGFloat = 68
        let pTopY: CGFloat = 218

        // Back stay cables (slight depth tint)
        drawCableFan(px: pLeftX, topAnchorY: pTopY - 4, cableCount: 7, reachLeft: 40, reachRight: 30)
        drawCableFan(px: pRightX, topAnchorY: pTopY - 4, cableCount: 7, reachLeft: 30, reachRight: 40)

        // Draw curved wet-asphalt cable-stayed roadway deck spanning across x = 20..236
        let segs = 28
        var topPts: [CGPoint] = []
        var botPts: [CGPoint] = []
        var roadBackPts: [CGPoint] = []
        for i in 0...segs {
            let x = 20.0 + CGFloat(i) / CGFloat(segs) * 216.0
            let y = deckY(x)
            roadBackPts.append(CGPoint(x: x, y: y + 9.0))
            topPts.append(CGPoint(x: x, y: y))
            botPts.append(CGPoint(x: x, y: y - 7.5))
        }
        // Top wet-asphalt roadway ribbon
        var roadPoly = roadBackPts
        roadPoly.append(contentsOf: topPts.reversed())
        p.fillPoly3Tone(
            p.albedo, roadPoly,
            hi: RGBA(0x3B4B61), mid: RGBA(0x232D3B), lo: RGBA(0x161E29),
            start: CGPoint(x: 128, y: 114), end: CGPoint(x: 128, y: 88), midLoc: 0.5
        )
        p.strokePoly(p.albedo, roadPoly, Pal.ink, width: 1.75, closed: true)

        // Concrete girder front fascia & shadowed soffit
        var girderPoly = topPts
        girderPoly.append(contentsOf: botPts.reversed())
        p.fillPolyGradient(
            p.albedo, girderPoly,
            from: RGBA(0x6D8199), to: RGBA(0x293545),
            start: CGPoint(x: 128, y: 104), end: CGPoint(x: 128, y: 94)
        )
        p.strokePoly(p.albedo, girderPoly, Pal.ink, width: 1.85, closed: true)

        // Subtle yellow edge stripes & dashed white center lane markings on curved deck
        for i in 0..<segs {
            let x0 = 20.0 + CGFloat(i) / CGFloat(segs) * 216.0
            let x1 = 20.0 + CGFloat(i + 1) / CGFloat(segs) * 216.0
            let y0 = deckY(x0)
            let y1 = deckY(x1)
            // Golden/amber curb glow strip along front barrier
            p.line(p.albedo, CGPoint(x: x0, y: y0 + 0.8), CGPoint(x: x1, y: y1 + 0.8), Pal.amberGlow.alpha(0.88), width: 1.4)
            p.line(p.emissive, CGPoint(x: x0, y: y0 + 0.8), CGPoint(x: x1, y: y1 + 0.8), Pal.amberGlow.alpha(0.68), width: 2.2)
            // Dashed white highway center line
            if i % 2 == 0 {
                p.line(p.albedo, CGPoint(x: x0 + 1.0, y: y0 + 4.5), CGPoint(x: x1 - 1.0, y: y1 + 4.5), Pal.whiteGlow.alpha(0.75), width: 1.1)
            }
        }

        // Draw twin soaring diamond-shaped pylons cleanly intersecting deck
        drawDiamondPylon(px: pLeftX, baseY: pBaseY, deckAnchorY: deckY(pLeftX), topY: pTopY, scale: 0.94)
        drawDiamondPylon(px: pRightX, baseY: pBaseY, deckAnchorY: deckY(pRightX), topY: pTopY, scale: 0.94)

        // Crisp glowing amber/gold deck lampposts evenly spaced along span
        let lampXs: [CGFloat] = [34, 56, 102, 128, 154, 200, 222]
        for lx in lampXs {
            let ly = deckY(lx)
            let lampTop = CGPoint(x: lx, y: ly + 12.5)
            p.inkedLine(CGPoint(x: lx, y: ly + 1.0), lampTop, RGBA(0x8CA1BA), width: 1.2, inkExtra: 0.9)
            p.isoCircle(lampTop, rx: 1.9, ry: 1.6, Pal.softYellow, in: p.albedo)
            p.glowCircle(lampTop, radius: 11, Pal.amberGlow, peakAlpha: 0.82)
        }
        // Subtle cool cyan navigation light centered under main channel span
        let navPt = CGPoint(x: 128, y: deckY(128) - 7.8)
        p.isoCircle(navPt, rx: 2.4, ry: 2.0, Pal.emeraldGlow, in: p.albedo)
        p.glowCircle(navPt, radius: 12, Pal.cyanGlow, peakAlpha: 0.70)
    }

    // Hero 7: Seoul Namsan Tower (hero_namsan_tower) — x=1792, y=512
    hero(7, "hero_namsan_tower", "metroDowntown", 48, 120, 0.14) { p in
        let cx = p.cx
        let by = p.by // 35.84

        // Soft AO shadow safely beneath Namsan hilltop contour base
        p.groundShadow(66, 20, alpha: 0.60, offsetX: 0.16, offsetY: -0.02)

        // Lush dark pine-crowned Namsan hilltop contour mound (layered 3-tone topographic hills)
        let hillC = CGPoint(x: cx, y: by + 16)
        p.isoCircle(hillC, rx: 74, ry: 26, Pal.ink, in: p.albedo)
        p.isoCircle(hillC, rx: 71, ry: 24, RGBA(0x163124), in: p.albedo)
        p.isoCircle(CGPoint(x: cx - 3, y: by + 20), rx: 60, ry: 20, RGBA(0x204735), in: p.albedo)
        p.isoCircle(CGPoint(x: cx - 5, y: by + 23), rx: 46, ry: 15, RGBA(0x2B5E46), in: p.albedo)

        // Dark granite plaza retaining wall terrace crowning Namsan summit
        p.isoCylinder(oz: 20, rBottom: 42, rTop: 40, h: 10, leftCol: RGBA(0x5B6A7F), rightCol: RGBA(0x253040), topCol: RGBA(0x3D4C61))

        // Back pine foliage framing behind pavilion & tower base
        p.foliageCanopy([
            (-30, 32, 30, 12, 10, RGBA(0x22543C)),
            (28,  26, 30, 13, 11, RGBA(0x2A6648)),
            (38,  8,  28, 11, 9.5, RGBA(0x1E4A35)),
            (-42, 8,  28, 11, 9.5, RGBA(0x265C41))
        ])

        // Foreground Namsan pine canopy puffs framing the base corners (drawn behind the pavilion terrace!)
        p.foliageCanopy([
            (-50, -16, 22, 10.5, 8.8, RGBA(0x286347)),
            (18,  -30, 23, 12.5, 10.0, RGBA(0x23593F)),
            (36,  -18, 25, 11.0, 9.0, RGBA(0x1D4A34))
        ])

        // Miniature glowing hexagonal traditional roof pavilion (`남산 팔각정`) clearly visible on front-left terrace!
        let pavOX: CGFloat = -24
        let pavOY: CGFloat = -16
        let pavBaseZ: CGFloat = 30
        p.isoCylinder(ox: pavOX, oy: pavOY, oz: pavBaseZ, rBottom: 14.5, rTop: 13.5, h: 4.0, leftCol: Pal.graniteL, rightCol: Pal.graniteR, topCol: Pal.graniteTop, inkWidth: 1.2)
        // Vermilion timber hexagonal body with glowing warm traditional paper screens
        p.isoCylinder(ox: pavOX, oy: pavOY, oz: pavBaseZ + 4, rBottom: 10.5, rTop: 10.5, h: 11.5, leftCol: RGBA(0xB53E30), rightCol: RGBA(0x631F18), topCol: Pal.woodL, inkWidth: 1.25)
        let pavCenter = p.pt(pavOX, pavOY, pavBaseZ + 9.5)
        for wx: CGFloat in [-5.8, 0, 5.8] {
            let wp = CGPoint(x: pavCenter.x + wx, y: pavCenter.y - abs(wx) * 0.14)
            p.isoCircle(wp, rx: 2.0, ry: 2.5, Pal.softYellow, in: p.albedo)
            p.glowCircle(wp, radius: 8.5, Pal.amberGlow, peakAlpha: 0.78)
        }
        // Sweeping dark-slate conical *giwa* hexagonal roof (`팔각정`) + upturned eaves & golden finial
        p.isoCone(ox: pavOX, oy: pavOY, oz: pavBaseZ + 15.0, radius: 16.8, h: 13.0, leftCol: Pal.giwaHi, rightCol: Pal.giwaDark)
        let pavFinial = p.pt(pavOX, pavOY, pavBaseZ + 29.0)
        p.isoCircle(pavFinial, rx: 1.9, ry: 2.1, Pal.amberGlow, in: p.albedo)
        p.glowCircle(pavFinial, radius: 8.5, Pal.amberGlow, peakAlpha: 0.60)

        // Warm plaza promenade bollard lights
        for (bx, by) in [(16.0, -18.0), (26.0, -6.0), (-6.0, -26.0)] {
            let lp = p.pt(CGFloat(bx), CGFloat(by), 33.5)
            p.isoCircle(lp, rx: 2.1, ry: 1.8, Pal.ink, in: p.albedo)
            p.isoCircle(lp, rx: 1.4, ry: 1.2, Pal.softYellow, in: p.albedo)
            p.glowCircle(lp, radius: 8.5, Pal.amberGlow, peakAlpha: 0.68)
        }

        // Small concrete base podium supporting the cylindrical N Seoul Tower shaft
        p.isoCylinder(ox: 6, oy: 4, oz: 30, rBottom: 17, rTop: 14, h: 9, leftCol: RGBA(0x7C8C9E), rightCol: RGBA(0x313E4F), topCol: RGBA(0x52647A), inkWidth: 1.6)

        // Slender iconic cream-slate cylindrical tower shaft (offset subtly right so pavilion balances left!)
        let tx: CGFloat = 6
        let ty: CGFloat = 4
        let shaftCenterX = p.pt(tx, ty, 0).x
        p.isoCylinder(
            ox: tx, oy: ty, oz: 39, rBottom: 10.6, rTop: 8.2, h: 86,
            leftCol: RGBA(0xDFE5EC), rightCol: RGBA(0x47566B), topCol: RGBA(0x9BAAB9),
            inkWidth: p.inkW * 0.96
        )
        // Subtle vertical elevator structural seam lines & night uplight wash
        p.line(p.albedo, CGPoint(x: shaftCenterX - 3.0, y: by + 40), CGPoint(x: shaftCenterX - 2.2, y: by + 123), Pal.ink.alpha(0.38), width: 1.0)
        p.line(p.albedo, CGPoint(x: shaftCenterX + 3.2, y: by + 40), CGPoint(x: shaftCenterX + 2.4, y: by + 123), Pal.ink.alpha(0.38), width: 1.0)
        p.glowCircle(CGPoint(x: shaftCenterX, y: by + 48), radius: 18, Pal.cyanGlow, peakAlpha: 0.24)
        // Subtle cool cyan vertical accent pulse along lower-upper shaft
        p.line(p.emissive, CGPoint(x: shaftCenterX - 3.5, y: by + 48), CGPoint(x: shaftCenterX - 2.5, y: by + 118), Pal.cyanGlow.alpha(0.55), width: 1.8)

        // Bold multi-tiered crimson-cyan-gold neon observation deck pod (`N서울타워 전망대`)!
        let deckBaseZ: CGFloat = 122
        let deckYBase = by + deckBaseZ
        // Lower flared mechanical collar
        p.isoCylinder(ox: tx, oy: ty, oz: deckBaseZ, rBottom: 9.5, rTop: 23.0, h: 9, leftCol: RGBA(0x70849C), rightCol: RGBA(0x283445), topCol: RGBA(0x415269), inkWidth: 1.8)
        // Lower glowing cyan neon band wrapping deck drum
        let ringY1 = deckYBase + 10.5
        p.quadLine(p.albedo, CGPoint(x: shaftCenterX - 23.2, y: ringY1), CGPoint(x: shaftCenterX, y: ringY1 - 10.2), CGPoint(x: shaftCenterX + 23.2, y: ringY1), Pal.cyanGlow, width: 3.4)
        p.quadLine(p.emissive, CGPoint(x: shaftCenterX - 23.2, y: ringY1), CGPoint(x: shaftCenterX, y: ringY1 - 10.2), CGPoint(x: shaftCenterX + 23.2, y: ringY1), Pal.cyanGlow.alpha(0.95), width: 5.0)

        // Main cylindrical observation glass pod (dark glass + glowing gold/amber panoramic windows!)
        p.isoCylinder(ox: tx, oy: ty, oz: deckBaseZ + 9, rBottom: 23.5, rTop: 24.5, h: 15, leftCol: RGBA(0x294866), rightCol: RGBA(0x132233), topCol: RGBA(0x526A85), inkWidth: 1.9)
        let obsWinY = deckYBase + 17.5
        let winSegs = 16
        for i in 1..<(winSegs - 1) {
            let a0 = CGFloat.pi + CGFloat(i) / CGFloat(winSegs) * CGFloat.pi
            let a1 = CGFloat.pi + (CGFloat(i) + 0.70) / CGFloat(winSegs) * CGFloat.pi
            let w0 = CGPoint(x: shaftCenterX + cos(a0) * 23.8, y: obsWinY + sin(a0) * 10.4)
            let w1 = CGPoint(x: shaftCenterX + cos(a1) * 23.8, y: obsWinY + sin(a1) * 10.4)
            let wCol: RGBA = (i % 4 == 0) ? Pal.cyanGlow : ((i % 2 == 0) ? Pal.amberGlow : Pal.softYellow)
            p.line(p.albedo, w0, w1, wCol, width: 3.2)
            p.line(p.emissive, w0, w1, wCol.alpha(0.94), width: 4.2)
        }

        // Upper bold crimson-magenta signature neon tier collar
        p.isoCylinder(ox: tx, oy: ty, oz: deckBaseZ + 24, rBottom: 24.8, rTop: 19.5, h: 7, leftCol: RGBA(0xA83A44), rightCol: RGBA(0x4E1B24), topCol: RGBA(0x6E2936), inkWidth: 1.7)
        let ringY2 = deckYBase + 26.5
        p.quadLine(p.albedo, CGPoint(x: shaftCenterX - 24.2, y: ringY2), CGPoint(x: shaftCenterX, y: ringY2 - 10.5), CGPoint(x: shaftCenterX + 24.2, y: ringY2), Pal.crimsonGlow, width: 3.2)
        p.quadLine(p.emissive, CGPoint(x: shaftCenterX - 24.2, y: ringY2), CGPoint(x: shaftCenterX, y: ringY2 - 10.5), CGPoint(x: shaftCenterX + 24.2, y: ringY2), Pal.crimsonGlow.alpha(0.95), width: 4.8)

        // Soft balanced emissive halo blooms around the multi-tiered observation pod
        p.glowCircle(CGPoint(x: shaftCenterX, y: obsWinY), radius: 38, Pal.amberGlow, peakAlpha: 0.28)
        p.glowCircle(CGPoint(x: shaftCenterX - 18, y: ringY1), radius: 18, Pal.cyanGlow, peakAlpha: 0.34)
        p.glowCircle(CGPoint(x: shaftCenterX + 18, y: ringY2), radius: 18, Pal.crimsonGlow, peakAlpha: 0.34)

        // Upper white cupola dome cap
        p.isoCylinder(ox: tx, oy: ty, oz: deckBaseZ + 31, rBottom: 15.0, rTop: 8.5, h: 8, leftCol: RGBA(0xDCE4ED), rightCol: RGBA(0x4D5E73), topCol: RGBA(0xE8EEF5), inkWidth: 1.5)

        // Tall red-and-white striped broadcast antenna spire (top = 231.84, glow radius 18 -> 249.84 < 256!)
        let spireStartZ: CGFloat = deckBaseZ + 39 // 161 -> y = 196.84
        let bands = 6
        let bandH: CGFloat = 5.8
        for b in 0..<bands {
            let z0 = spireStartZ + CGFloat(b) * bandH
            let rb = 4.6 - CGFloat(b) * 0.42
            let rt = 4.6 - CGFloat(b + 1) * 0.42
            let isRed = (b % 2 == 0)
            p.isoCylinder(
                ox: tx, oy: ty, oz: z0, rBottom: rb, rTop: rt, h: bandH,
                leftCol: isRed ? RGBA(0xD93B34) : RGBA(0xEBF0F7),
                rightCol: isRed ? RGBA(0x6E1B18) : RGBA(0x7B8A9E),
                topCol: isRed ? RGBA(0xF0544D) : RGBA(0xF7FAFF),
                inkWidth: 1.1
            )
            // Small broadcast microwave dish fin on lower bands
            if b == 1 || b == 3 {
                let dY = by + z0 + bandH * 0.5
                p.line(p.albedo, CGPoint(x: shaftCenterX - rb - 4.2, y: dY), CGPoint(x: shaftCenterX + rb + 4.2, y: dY), Pal.ink, width: 2.2)
                p.line(p.albedo, CGPoint(x: shaftCenterX - rb - 3.8, y: dY), CGPoint(x: shaftCenterX + rb + 3.8, y: dY), RGBA(0xC5D2E0), width: 1.1)
            }
        }

        // Crowning crimson aviation beacon + soft halo bloom
        let tipPt = CGPoint(x: shaftCenterX, y: by + spireStartZ + CGFloat(bands) * bandH + 2.0)
        p.glowCircle(tipPt, radius: 18, Pal.crimsonGlow, peakAlpha: 0.96)
        p.isoCircle(tipPt, rx: 4.2, ry: 4.2, Pal.ink, in: p.albedo)
        p.isoCircle(tipPt, rx: 3.1, ry: 3.1, Pal.crimsonGlow, in: p.albedo)
        p.isoCircle(CGPoint(x: tipPt.x - 0.7, y: tipPt.y + 0.7), rx: 1.3, ry: 1.3, Pal.whiteGlow, in: p.albedo)
    }

    // --- NEW PROVINCE HERO LANDMARKS (256 × 256 cells at empty row y = 256) ---

    // Province Hero 0: Suwon Hwaseong Fortress & Paldalmun Gate (hero_suwon_hwaseong) — x=0, y=256
    provinceHero(0, "hero_suwon_hwaseong", "historicMarket", 88, 42, 0.14) { p in
        let cx = p.cx
        let moatC = CGPoint(x: cx, y: 74)

        // 1. Dark moat water rim with subtle ripples & golden lantern water reflections
        p.isoCircle(moatC, rx: 108, ry: 45, Pal.ink.alpha(0.78), in: p.albedo)
        p.albedo.saveGState()
        p.albedo.addEllipse(in: CGRect(x: moatC.x - 105, y: moatC.y - 42, width: 210, height: 84))
        p.albedo.clip()
        if let moatGrad = CGGradient(
            colorsSpace: CGColorSpaceCreateDeviceRGB(),
            colors: [RGBA(0x16465C).cg, RGBA(0x0B2536).cg, RGBA(0x06131F).cg] as CFArray,
            locations: [0.0, 0.62, 1.0]
        ) {
            p.albedo.drawRadialGradient(moatGrad, startCenter: CGPoint(x: cx, y: 68), startRadius: 6, endCenter: moatC, endRadius: 106, options: [])
        }
        p.albedo.restoreGState()
        // Crisp water rim ripple arcs
        p.strokeIsoCircle(moatC, rx: 99, ry: 38.5, RGBA(0x5EB6D9, 0.30), width: 1.2, in: p.albedo)
        p.strokeIsoCircle(CGPoint(x: cx, y: 71), rx: 86, ry: 33, RGBA(0x8DD6ED, 0.22), width: 1.0, in: p.albedo)

        // Subtle stone inner courtyard embankment inside the moat
        p.isoCircle(CGPoint(x: cx, y: 78), rx: 89, ry: 35, Pal.ink, in: p.albedo)
        p.isoCircle(CGPoint(x: cx, y: 79), rx: 86, ry: 33, RGBA(0x284735), in: p.albedo)
        p.isoCircle(CGPoint(x: cx - 3, y: 81), rx: 74, ry: 27, RGBA(0x365942), in: p.albedo)

        // Curved granite bastion wall helper (sweeping left/right wings + central *ongseong* rampart)
        func drawCurvedWallArc(aStart: CGFloat, aEnd: CGFloat, steps: Int, innerRX: CGFloat, outerRX: CGFloat, rScaleY: CGFloat, wallBaseY: CGFloat, wallH: CGFloat, crenellations: Bool) {
            var frontBot: [CGPoint] = []
            var frontTop: [CGPoint] = []
            var backTop: [CGPoint] = []
            for i in 0...steps {
                let a = aStart + (aEnd - aStart) * CGFloat(i) / CGFloat(steps)
                let ox = cx + cos(a) * outerRX
                let oy = wallBaseY + sin(a) * (outerRX * rScaleY)
                let ix = cx + cos(a) * innerRX
                let iy = wallBaseY + sin(a) * (innerRX * rScaleY)
                frontBot.append(CGPoint(x: ox, y: oy))
                frontTop.append(CGPoint(x: ox, y: oy + wallH))
                backTop.append(CGPoint(x: ix, y: iy + wallH))
            }
            // Top stone walkway deck
            var topPoly = frontTop
            topPoly.append(contentsOf: backTop.reversed())
            p.fillPolyGradient(p.albedo, topPoly, from: Pal.graniteTop.lighter(0.10), to: Pal.graniteTop.darker(0.18), start: CGPoint(x: cx - outerRX, y: wallBaseY + wallH), end: CGPoint(x: cx + outerRX, y: wallBaseY + wallH))
            p.strokePoly(p.albedo, topPoly, Pal.ink, width: 1.5, closed: true)

            // Outer curved battered granite face with 3-tone directional lighting
            var facePoly = frontBot
            facePoly.append(contentsOf: frontTop.reversed())
            p.fillPoly3Tone(
                p.albedo, facePoly,
                hi: Pal.graniteL.lighter(0.16), mid: Pal.graniteL.darker(0.08), lo: Pal.graniteR.darker(0.14),
                start: CGPoint(x: cx - outerRX, y: wallBaseY + wallH * 0.5),
                end: CGPoint(x: cx + outerRX, y: wallBaseY + wallH * 0.5),
                midLoc: 0.45
            )
            // Horizontal ashlar granite masonry courses along wall curve
            for cFrac: CGFloat in [0.28, 0.56, 0.80] {
                var cPts: [CGPoint] = []
                for i in 0...steps {
                    let ptB = frontBot[i]
                    cPts.append(CGPoint(x: ptB.x, y: ptB.y + wallH * cFrac))
                }
                p.strokePoly(p.albedo, cPts, Pal.ink.alpha(0.52), width: 0.9, closed: false)
            }
            // Staggered vertical stone seams
            for i in 1..<steps {
                let b = frontBot[i]
                let shift: CGFloat = (i % 2 == 0) ? 0.0 : 0.28
                p.line(p.albedo, CGPoint(x: b.x, y: b.y + wallH * shift), CGPoint(x: b.x, y: b.y + wallH * (shift + 0.28)), Pal.ink.alpha(0.45), width: 0.85)
                if shift + 0.56 <= 1.0 {
                    p.line(p.albedo, CGPoint(x: b.x, y: b.y + wallH * (shift + 0.56)), CGPoint(x: b.x, y: b.y + wallH * min(1.0, shift + 0.80)), Pal.ink.alpha(0.45), width: 0.85)
                }
            }
            // Outer comic ink wall contour
            p.strokePoly(p.albedo, facePoly, Pal.ink, width: 1.9, closed: true)

            // Stepped fortress crenellations (*여장*) with loophole slits (*총안*)
            if crenellations {
                for i in 0..<steps {
                    let b0 = frontTop[i]
                    let b1 = frontTop[i + 1]
                    let t0 = CGPoint(x: b0.x, y: b0.y + 7.5)
                    let t1 = CGPoint(x: b1.x, y: b1.y + 7.5)
                    let mx = (b0.x + b1.x) * 0.5
                    let my = (b0.y + b1.y) * 0.5
                    let sideTone = mx < cx ? Pal.graniteL.lighter(0.08) : Pal.graniteR.lighter(0.10)
                    let merlon = [b0, b1, t1, t0]
                    if i % 2 == 0 {
                        p.fillPoly(p.albedo, merlon, sideTone)
                        p.fillPoly(p.albedo, [t0, t1, CGPoint(x: t1.x, y: t1.y + 2.2), CGPoint(x: t0.x, y: t0.y + 2.2)], Pal.giwaTop)
                        p.strokePoly(p.albedo, [b0, b1, CGPoint(x: t1.x, y: t1.y + 2.2), CGPoint(x: t0.x, y: t0.y + 2.2)], Pal.ink, width: 1.25, closed: true)
                        // Small loophole slit
                        p.isoCircle(CGPoint(x: mx, y: my + 3.8), rx: 1.1, ry: 1.6, Pal.ink, in: p.albedo)
                    } else {
                        p.fillPoly(p.albedo, [b0, b1, CGPoint(x: b1.x, y: b1.y + 4.0), CGPoint(x: b0.x, y: b0.y + 4.0)], sideTone.darker(0.10))
                        p.strokePoly(p.albedo, [b0, b1, CGPoint(x: b1.x, y: b1.y + 4.0), CGPoint(x: b0.x, y: b0.y + 4.0)], Pal.ink, width: 1.15, closed: true)
                    }
                }
            }
        }

        // Flanking sweeping fortress wall wings (*성곽*) embracing the gatehouse
        drawCurvedWallArc(aStart: .pi * 0.68, aEnd: .pi * 1.10, steps: 6, innerRX: 78, outerRX: 92, rScaleY: 0.42, wallBaseY: 84, wallH: 34, crenellations: true)
        drawCurvedWallArc(aStart: .pi * 1.90, aEnd: .pi * 2.32, steps: 6, innerRX: 78, outerRX: 92, rScaleY: 0.42, wallBaseY: 84, wallH: 34, crenellations: true)

        // Dark Korean pine clusters tucked solidly inside the fortress embankment behind the wings
        let wingPines: [(CGFloat, CGFloat, CGFloat, CGFloat, RGBA)] = [
            (cx - 64, 106, 11.5, 8.5, RGBA(0x1E4D38)),
            (cx - 52, 114, 10.0, 7.5, RGBA(0x286348)),
            (cx + 64, 106, 11.5, 8.5, RGBA(0x194230)),
            (cx + 52, 114, 10.0, 7.5, RGBA(0x235940))
        ]
        for (px, py, rx, ry, _) in wingPines {
            p.isoCircle(CGPoint(x: px, y: py), rx: rx + 2.0, ry: ry + 2.0, Pal.ink, in: p.albedo)
        }
        for (px, py, rx, ry, col) in wingPines {
            p.isoCircle(CGPoint(x: px, y: py), rx: rx, ry: ry, col.darker(0.16), in: p.albedo)
            p.isoCircle(CGPoint(x: px - rx * 0.16, y: py + ry * 0.18), rx: rx * 0.72, ry: ry * 0.68, col, in: p.albedo)
        }

        // Low outer curved *ongseong* (옹성) semicircular bastion walls framing the front moat bridge
        drawCurvedWallArc(aStart: .pi * 1.07, aEnd: .pi * 1.37, steps: 6, innerRX: 64, outerRX: 76, rScaleY: 0.43, wallBaseY: 75, wallH: 25, crenellations: true)
        drawCurvedWallArc(aStart: .pi * 1.63, aEnd: .pi * 1.93, steps: 6, innerRX: 64, outerRX: 76, rScaleY: 0.43, wallBaseY: 75, wallH: 25, crenellations: true)

        // Subtle stone approach bridge crossing the moat directly in front of Paldalmun's arch
        let brPoly: [CGPoint] = [
            CGPoint(x: cx - 18, y: 38),
            CGPoint(x: cx + 18, y: 38),
            CGPoint(x: cx + 22, y: 62),
            CGPoint(x: cx - 22, y: 62)
        ]
        p.fillPolyGradient(p.albedo, brPoly, from: Pal.graniteTop.lighter(0.08), to: Pal.graniteR.darker(0.18), start: CGPoint(x: cx, y: 62), end: CGPoint(x: cx, y: 38))
        p.strokePoly(p.albedo, brPoly, Pal.ink, width: 1.75, closed: true)
        // Warm gateway light spill across the stone bridge
        p.fillPolyGradient(
            p.albedo,
            [CGPoint(x: cx - 14, y: 61), CGPoint(x: cx + 14, y: 61), CGPoint(x: cx + 11, y: 40), CGPoint(x: cx - 11, y: 40)],
            from: Pal.amberGlow.alpha(0.45), to: Pal.amberGlow.alpha(0.0),
            start: CGPoint(x: cx, y: 61), end: CGPoint(x: cx, y: 40)
        )
        p.glowCircle(CGPoint(x: cx, y: 50), radius: 22, Pal.amberGlow, peakAlpha: 0.30)

        // Central grand trapezoidal granite gate bastion plinth (*육축*)
        let plinthBotL = CGPoint(x: cx - 50, y: 62)
        let plinthBotR = CGPoint(x: cx + 50, y: 62)
        let plinthTopL = CGPoint(x: cx - 46, y: 106)
        let plinthTopR = CGPoint(x: cx + 46, y: 106)
        let plinthDeckL = CGPoint(x: cx - 42, y: 118)
        let plinthDeckR = CGPoint(x: cx + 42, y: 118)
        p.fillPoly3Tone(
            p.albedo, [plinthBotL, plinthBotR, plinthTopR, plinthTopL],
            hi: Pal.graniteL.lighter(0.18), mid: Pal.graniteL, lo: Pal.graniteR.darker(0.12),
            start: plinthBotL, end: plinthBotR, midLoc: 0.44
        )
        // Granite ashlar masonry lines on front plinth face
        for f: CGFloat in [0.24, 0.48, 0.72, 0.89] {
            let y = 62 + 44 * f
            let inset = f * 4.0
            p.line(p.albedo, CGPoint(x: cx - 50 + inset, y: y), CGPoint(x: cx + 50 - inset, y: y), Pal.ink.alpha(0.55), width: 1.0)
        }
        p.fillPoly(p.albedo, [plinthTopL, plinthTopR, plinthDeckR, plinthDeckL], Pal.graniteTop.darker(0.10))
        p.strokePoly(p.albedo, [plinthBotL, plinthBotR, plinthTopR, plinthTopL], Pal.ink, width: 2.1, closed: true)
        p.strokePoly(p.albedo, [plinthTopL, plinthDeckL, plinthDeckR, plinthTopR], Pal.ink, width: 1.8, closed: false)

        // Stone battlements flanking upper deck
        for sx in [-40, -30, 30, 40] {
            let bx = cx + CGFloat(sx)
            p.fillPoly(p.albedo, [CGPoint(x: bx - 4, y: 106), CGPoint(x: bx + 4, y: 106), CGPoint(x: bx + 4, y: 114), CGPoint(x: bx - 4, y: 114)], sx < 0 ? Pal.graniteL : Pal.graniteR.lighter(0.12))
            p.strokePoly(p.albedo, [CGPoint(x: bx - 4, y: 106), CGPoint(x: bx + 4, y: 106), CGPoint(x: bx + 4, y: 114), CGPoint(x: bx - 4, y: 114)], Pal.ink, width: 1.2, closed: true)
        }

        // Iconic arched stone gateway (*홍예문*) glowing warm amber!
        let archW: CGFloat = 17.5
        let archBaseY: CGFloat = 62.0
        let archSpringY: CGFloat = 79.0
        let archPath = CGMutablePath()
        archPath.move(to: CGPoint(x: cx - archW, y: archBaseY))
        archPath.addLine(to: CGPoint(x: cx - archW, y: archSpringY))
        archPath.addArc(center: CGPoint(x: cx, y: archSpringY), radius: archW, startAngle: .pi, endAngle: 0, clockwise: true)
        archPath.addLine(to: CGPoint(x: cx + archW, y: archBaseY))
        archPath.closeSubpath()

        // Thick radial granite voussoir ring framing the arch
        let ringPath = CGMutablePath()
        ringPath.move(to: CGPoint(x: cx - archW - 5.2, y: archBaseY))
        ringPath.addLine(to: CGPoint(x: cx - archW - 5.2, y: archSpringY))
        ringPath.addArc(center: CGPoint(x: cx, y: archSpringY), radius: archW + 5.2, startAngle: .pi, endAngle: 0, clockwise: true)
        ringPath.addLine(to: CGPoint(x: cx + archW + 5.2, y: archBaseY))
        ringPath.closeSubpath()
        p.albedo.saveGState()
        p.albedo.setFillColor(Pal.graniteTop.lighter(0.16).cg)
        p.albedo.addPath(ringPath); p.albedo.fillPath()
        p.albedo.setStrokeColor(Pal.ink.cg)
        p.albedo.setLineWidth(1.6)
        p.albedo.addPath(ringPath); p.albedo.strokePath()
        p.albedo.restoreGState()

        // Warm glowing golden arched passage interior
        p.albedo.saveGState()
        p.albedo.addPath(archPath); p.albedo.clip()
        if let aGrad = CGGradient(
            colorsSpace: CGColorSpaceCreateDeviceRGB(),
            colors: [Pal.softYellow.cg, Pal.amberGlow.cg, RGBA(0xC95C1F).cg, RGBA(0x471B0A).cg] as CFArray,
            locations: [0.0, 0.38, 0.78, 1.0]
        ) {
            p.albedo.drawRadialGradient(aGrad, startCenter: CGPoint(x: cx, y: 78), startRadius: 2, endCenter: CGPoint(x: cx, y: 76), endRadius: 26, options: [])
        }
        // Subtle recessed inner dark wooden gate door leaves silhouette
        p.albedo.setFillColor(RGBA(0x3D1D12, 0.36).cg)
        p.albedo.fill(CGRect(x: cx - archW, y: archBaseY, width: 5.5, height: 22))
        p.albedo.fill(CGRect(x: cx + archW - 5.5, y: archBaseY, width: 5.5, height: 22))
        p.albedo.restoreGState()
        p.albedo.saveGState()
        p.albedo.setStrokeColor(Pal.ink.cg)
        p.albedo.setLineWidth(1.85)
        p.albedo.addPath(archPath); p.albedo.strokePath()
        p.albedo.restoreGState()

        // Emissive warm gateway glow
        p.emissive.saveGState()
        p.emissive.addPath(archPath)
        p.emissive.setFillColor(Pal.amberGlow.alpha(0.95).cg)
        p.emissive.fillPath()
        p.emissive.restoreGState()
        p.glowCircle(CGPoint(x: cx, y: 76), radius: 28, Pal.amberGlow, peakAlpha: 0.72)

        // Helper for sweeping double-tiered concave Korean *giwa* gatehouse roofs
        func drawGateRoof(yEave: CGFloat, halfW: CGFloat, yRidge: CGFloat, ridgeHalfW: CGFloat, liftCorner: CGFloat) {
            let eL = CGPoint(x: cx - halfW, y: yEave + liftCorner)
            let eM = CGPoint(x: cx, y: yEave - 4.0)
            let eR = CGPoint(x: cx + halfW, y: yEave + liftCorner)
            let rL = CGPoint(x: cx - ridgeHalfW, y: yRidge)
            let rR = CGPoint(x: cx + ridgeHalfW, y: yRidge)

            // Deep dark under-eave shadow band
            p.fillPoly(p.albedo, [
                CGPoint(x: eL.x + 2, y: eL.y - 3.5),
                CGPoint(x: eM.x, y: eM.y - 4.0),
                CGPoint(x: eR.x - 2, y: eR.y - 3.5),
                eR, eM, eL
            ], Pal.ink.alpha(0.84))

            let roofPath = CGMutablePath()
            roofPath.move(to: eL)
            roofPath.addQuadCurve(to: eM, control: CGPoint(x: cx - halfW * 0.52, y: yEave - 5.2))
            roofPath.addQuadCurve(to: eR, control: CGPoint(x: cx + halfW * 0.52, y: yEave - 5.2))
            roofPath.addQuadCurve(to: rR, control: CGPoint(x: cx + (halfW + ridgeHalfW) * 0.48, y: (yEave + yRidge) * 0.5 - 3.0))
            roofPath.addLine(to: rL)
            roofPath.addQuadCurve(to: eL, control: CGPoint(x: cx - (halfW + ridgeHalfW) * 0.48, y: (yEave + yRidge) * 0.5 - 3.0))
            roofPath.closeSubpath()

            // 3-tone moonlit concave giwa shading
            p.albedo.saveGState()
            p.albedo.addPath(roofPath); p.albedo.clip()
            if let gGrad = CGGradient(
                colorsSpace: CGColorSpaceCreateDeviceRGB(),
                colors: [Pal.giwaHi.lighter(0.14).cg, Pal.giwaMid.cg, Pal.giwaDark.darker(0.18).cg] as CFArray,
                locations: [0.0, 0.48, 1.0]
            ) {
                p.albedo.drawLinearGradient(gGrad, start: eL, end: rR, options: [.drawsBeforeStartLocation, .drawsAfterEndLocation])
            }
            // Rhythmic curved *수키와* roof tile ribs radiating toward the ridge
            let ribs = 15
            for i in 1..<ribs {
                let t = CGFloat(i) / CGFloat(ribs)
                let bx = (cx - halfW) + (halfW * 2.0) * t
                let byCurve = yEave + liftCorner * pow(abs(t - 0.5) * 2.0, 1.8) - (1.0 - abs(t - 0.5) * 2.0) * 3.8
                let tx = (cx - ridgeHalfW) + (ridgeHalfW * 2.0) * t
                p.quadLine(p.albedo, CGPoint(x: bx, y: byCurve), CGPoint(x: (bx + tx) * 0.5, y: (byCurve + yRidge) * 0.5 - 3.2), CGPoint(x: tx, y: yRidge), Pal.ink.alpha(0.56), width: 1.0)
                p.quadLine(p.albedo, CGPoint(x: bx - 0.9, y: byCurve), CGPoint(x: (bx + tx) * 0.5 - 0.9, y: (byCurve + yRidge) * 0.5 - 3.2), CGPoint(x: tx - 0.9, y: yRidge), Pal.giwaEdge.alpha(0.36), width: 0.65)
            }
            p.albedo.restoreGState()

            // Crisp ink outline & cool moonlight eave edge rim
            p.albedo.saveGState()
            p.albedo.setStrokeColor(Pal.ink.cg)
            p.albedo.setLineWidth(2.2)
            p.albedo.setLineJoin(.round)
            p.albedo.addPath(roofPath); p.albedo.strokePath()
            p.albedo.restoreGState()

            p.quadLine(p.albedo, eL, CGPoint(x: cx - halfW * 0.52, y: yEave - 4.4), eM, Pal.giwaEdge.lighter(0.25), width: 1.45)
            p.quadLine(p.albedo, eM, CGPoint(x: cx + halfW * 0.52, y: yEave - 4.4), eR, Pal.giwaEdge.alpha(0.65), width: 1.2)

            // Main ridge beam (*용마루*) & ornamental upturned end caps (*취두*)
            p.inkedLine(rL, rR, Pal.giwaEdge.lighter(0.38), width: 3.6, inkExtra: 2.0)
            for cap in [rL, rR, eL, eR] {
                p.isoCircle(cap, rx: 3.0, ry: 2.5, Pal.ink, in: p.albedo)
                p.isoCircle(CGPoint(x: cap.x, y: cap.y + 0.5), rx: 1.7, ry: 1.4, Pal.giwaEdge.lighter(0.45), in: p.albedo)
            }
        }

        // LOWER TIER: crimson timber pavilion (*하층 문루*)
        let lBaseY: CGFloat = 109
        let lTopY: CGFloat = 136
        p.fillPoly3Tone(
            p.albedo, [CGPoint(x: cx - 34, y: lBaseY), CGPoint(x: cx + 34, y: lBaseY), CGPoint(x: cx + 34, y: lTopY), CGPoint(x: cx - 34, y: lTopY)],
            hi: RGBA(0xB83D30), mid: RGBA(0x8C2920), lo: RGBA(0x471410),
            start: CGPoint(x: cx - 34, y: lBaseY), end: CGPoint(x: cx + 34, y: lBaseY)
        )
        // Jade-green *dancheong* upper frieze lintel band
        p.fillPoly(p.albedo, [CGPoint(x: cx - 34, y: lTopY - 6.5), CGPoint(x: cx + 34, y: lTopY - 6.5), CGPoint(x: cx + 34, y: lTopY), CGPoint(x: cx - 34, y: lTopY)], RGBA(0x286B58))
        p.strokePoly(p.albedo, [CGPoint(x: cx - 34, y: lBaseY), CGPoint(x: cx + 34, y: lBaseY), CGPoint(x: cx + 34, y: lTopY), CGPoint(x: cx - 34, y: lTopY)], Pal.ink, width: 1.9, closed: true)
        // Warm glowing *hanji* inner windows between crimson columns
        for wx: CGFloat in [-21, -7, 7, 21] {
            let wRect = CGRect(x: cx + wx - 4.8, y: lBaseY + 6, width: 9.6, height: 12.5)
            p.albedo.saveGState()
            p.albedo.setFillColor(Pal.amberGlow.cg); p.albedo.fill(wRect)
            p.albedo.setStrokeColor(Pal.ink.cg); p.albedo.setLineWidth(1.0); p.albedo.stroke(wRect)
            p.albedo.restoreGState()
            p.emissive.saveGState()
            p.emissive.setFillColor(Pal.amberGlow.alpha(0.92).cg); p.emissive.fill(wRect)
            p.emissive.restoreGState()
        }
        // Bold crimson timber columns (*기둥*)
        for px: CGFloat in [-30, -14, 0, 14, 30] {
            p.inkedLine(CGPoint(x: cx + px, y: lBaseY), CGPoint(x: cx + px, y: lTopY - 3), RGBA(0xC94335), width: 3.1, inkExtra: 1.4)
        }
        // Lower sweeping concave *giwa* roof
        drawGateRoof(yEave: 135, halfW: 66, yRidge: 162, ridgeHalfW: 36, liftCorner: 11.5)

        // UPPER TIER: slightly narrower grand pavilion (*상층 문루*)
        let uBaseY: CGFloat = 158
        let uTopY: CGFloat = 180
        p.fillPoly3Tone(
            p.albedo, [CGPoint(x: cx - 25, y: uBaseY), CGPoint(x: cx + 25, y: uBaseY), CGPoint(x: cx + 25, y: uTopY), CGPoint(x: cx - 25, y: uTopY)],
            hi: RGBA(0xB83D30), mid: RGBA(0x8C2920), lo: RGBA(0x471410),
            start: CGPoint(x: cx - 25, y: uBaseY), end: CGPoint(x: cx + 25, y: uBaseY)
        )
        p.fillPoly(p.albedo, [CGPoint(x: cx - 25, y: uTopY - 5.5), CGPoint(x: cx + 25, y: uTopY - 5.5), CGPoint(x: cx + 25, y: uTopY), CGPoint(x: cx - 25, y: uTopY)], RGBA(0x2A705B))
        p.strokePoly(p.albedo, [CGPoint(x: cx - 25, y: uBaseY), CGPoint(x: cx + 25, y: uBaseY), CGPoint(x: cx + 25, y: uTopY), CGPoint(x: cx - 25, y: uTopY)], Pal.ink, width: 1.8, closed: true)
        for wx: CGFloat in [-14.5, 0, 14.5] {
            let wRect = CGRect(x: cx + wx - 4.5, y: uBaseY + 4.5, width: 9.0, height: 10.5)
            p.albedo.saveGState()
            p.albedo.setFillColor(Pal.softYellow.cg); p.albedo.fill(wRect)
            p.albedo.setStrokeColor(Pal.ink.cg); p.albedo.setLineWidth(1.0); p.albedo.stroke(wRect)
            p.albedo.restoreGState()
            p.emissive.saveGState()
            p.emissive.setFillColor(Pal.amberGlow.alpha(0.92).cg); p.emissive.fill(wRect)
            p.emissive.restoreGState()
        }
        for px: CGFloat in [-22, -7.5, 7.5, 22] {
            p.inkedLine(CGPoint(x: cx + px, y: uBaseY), CGPoint(x: cx + px, y: uTopY - 2), RGBA(0xC94335), width: 2.7, inkExtra: 1.3)
        }
        // Central illuminated hanging plaque (*팔달문 편액*)
        let plaque = CGRect(x: cx - 6.5, y: uBaseY + 12.5, width: 13, height: 5.5)
        p.albedo.saveGState()
        p.albedo.setFillColor(Pal.ink.cg); p.albedo.fill(plaque.insetBy(dx: -1, dy: -1))
        p.albedo.setFillColor(RGBA(0x162936).cg); p.albedo.fill(plaque)
        p.albedo.setFillColor(Pal.amberGlow.cg); p.albedo.fill(CGRect(x: cx - 4.0, y: uBaseY + 14.3, width: 8.0, height: 1.8))
        p.albedo.restoreGState()

        // Upper sweeping grand concave *giwa* roof (peak ridge y = 210, finial safe inside 256!)
        drawGateRoof(yEave: 180, halfW: 54, yRidge: 209, ridgeHalfW: 28, liftCorner: 11.0)
        // Subtle warm heritage roof ridge rim halo
        p.glowCircle(CGPoint(x: cx, y: 188), radius: 34, Pal.amberGlow, peakAlpha: 0.22)

        // Hanging warm amber/crimson paper lanterns (*청사초롱*) flanking arch & lower eaves
        let lanterns: [(CGFloat, CGFloat, CGFloat)] = [
            (cx - 26, 86, 11.5),
            (cx + 26, 86, 11.5),
            (cx - 52, 132, 12.0),
            (cx + 52, 132, 12.0)
        ]
        for (lx, ly, gr) in lanterns {
            let lp = CGPoint(x: lx, y: ly)
            p.line(p.albedo, CGPoint(x: lx, y: ly + 6), lp, Pal.ink, width: 1.1)
            p.isoCircle(lp, rx: 3.6, ry: 4.5, Pal.ink, in: p.albedo)
            p.isoCircle(lp, rx: 2.6, ry: 3.5, Pal.amberGlow, in: p.albedo)
            p.isoCircle(CGPoint(x: lx, y: ly + 0.6), rx: 1.2, ry: 1.6, Pal.whiteGlow, in: p.albedo)
            p.glowCircle(lp, radius: gr, Pal.amberGlow, peakAlpha: 0.88)
        }
    }

    // Province Hero 1: Yeosu Dolsan Bridge (hero_dolsan_bridge) — x=256, y=256
    provinceHero(1, "hero_dolsan_bridge", "harborCoast", 155, 78, 0.18) { p in
        let waterMid = CGPoint(x: p.cx, y: 72)

        // 1. Dark Yeosu night-sea ellipse with shimmering ripples & neon reflections
        p.isoCircle(waterMid, rx: 112, ry: 27, Pal.ink.alpha(0.80), in: p.albedo)
        p.albedo.saveGState()
        p.albedo.addEllipse(in: CGRect(x: waterMid.x - 109, y: waterMid.y - 24.5, width: 218, height: 49))
        p.albedo.clip()
        if let wGrad = CGGradient(
            colorsSpace: CGColorSpaceCreateDeviceRGB(),
            colors: [RGBA(0x163D5E).cg, RGBA(0x0B1E33).cg, RGBA(0x050E1C).cg] as CFArray,
            locations: [0.0, 0.56, 1.0]
        ) {
            p.albedo.drawRadialGradient(wGrad, startCenter: CGPoint(x: p.cx, y: 76), startRadius: 4, endCenter: waterMid, endRadius: 112, options: [])
        }
        p.albedo.restoreGState()
        p.strokeIsoCircle(waterMid, rx: 102, ry: 22, RGBA(0x4EA6D4, 0.28), width: 1.2, in: p.albedo)

        // Iconic neon LED reflections shimmering on Yeosu night sea
        let reflections: [(CGFloat, CGFloat, CGFloat, RGBA)] = [
            (72,  60, 14, Pal.crimsonGlow),
            (84,  54, 16, Pal.magentaGlow),
            (96,  64, 12, RGBA(0x9D4DFF)),
            (116, 58, 16, Pal.magentaGlow),
            (134, 62, 18, RGBA(0x8D5CFF)),
            (156, 56, 16, Pal.cyanGlow),
            (172, 62, 14, Pal.cyanGlow),
            (184, 54, 12, Pal.tealGlow)
        ]
        for (rx, ry, len, col) in reflections {
            p.line(p.albedo, CGPoint(x: rx - len * 0.5, y: ry), CGPoint(x: rx + len * 0.5, y: ry), col.alpha(0.55), width: 1.9)
            p.line(p.emissive, CGPoint(x: rx - len * 0.45, y: ry), CGPoint(x: rx + len * 0.45, y: ry), col.alpha(0.75), width: 2.6)
            p.glowCircle(CGPoint(x: rx, y: ry), radius: 10, col, peakAlpha: 0.26)
        }

        // Curved sleek wet-asphalt deck centerline
        func deckY(_ x: CGFloat) -> CGFloat {
            let u = (x - 128.0) / 106.0
            return 110.0 - u * u * 14.0
        }

        let violetGlow = RGBA(0xA44DFF)
        let pLeftX: CGFloat = 82
        let pRightX: CGFloat = 174
        let pBaseY: CGFloat = 68
        let pTopY: CGFloat = 216

        // 2. Luminous multicolored fan cable harp (drawn before front deck girder for clean anchoring!)
        func drawRainbowFan(px: CGFloat, topY: CGFloat, palette: [RGBA]) {
            let count = 8
            for i in 0..<count {
                let t = CGFloat(i) / CGFloat(count - 1)
                let anchorY = topY - 4.0 - t * 34.0
                let col = palette[i % palette.count]
                let lx = px - 14.0 - t * 44.0
                let rx = px + 14.0 + t * 44.0
                if lx >= 22 {
                    let ly = deckY(lx) + 3.0
                    p.line(p.albedo, CGPoint(x: px - 1.2, y: anchorY), CGPoint(x: lx, y: ly), Pal.ink.alpha(0.68), width: 1.9)
                    p.line(p.albedo, CGPoint(x: px - 1.2, y: anchorY), CGPoint(x: lx, y: ly), col.lighter(0.20), width: 1.1)
                    p.line(p.emissive, CGPoint(x: px - 1.2, y: anchorY), CGPoint(x: lx, y: ly), col.alpha(0.82), width: 1.6)
                }
                if rx <= 234 {
                    let ry = deckY(rx) + 3.0
                    p.line(p.albedo, CGPoint(x: px + 1.2, y: anchorY), CGPoint(x: rx, y: ry), Pal.ink.alpha(0.68), width: 1.9)
                    p.line(p.albedo, CGPoint(x: px + 1.2, y: anchorY), CGPoint(x: rx, y: ry), col.lighter(0.20), width: 1.1)
                    p.line(p.emissive, CGPoint(x: px + 1.2, y: anchorY), CGPoint(x: rx, y: ry), col.alpha(0.82), width: 1.6)
                }
            }
        }
        drawRainbowFan(px: pLeftX, topY: pTopY, palette: [Pal.crimsonGlow, Pal.magentaGlow, violetGlow, Pal.cyanGlow])
        drawRainbowFan(px: pRightX, topY: pTopY, palette: [Pal.cyanGlow, violetGlow, Pal.magentaGlow, Pal.crimsonGlow])

        // 3. Sleek wet-asphalt curved bridge deck spanning x = 20..236
        let segs = 28
        var roadBack: [CGPoint] = []
        var deckTop: [CGPoint] = []
        var deckBot: [CGPoint] = []
        for i in 0...segs {
            let x = 20.0 + CGFloat(i) / CGFloat(segs) * 216.0
            let y = deckY(x)
            roadBack.append(CGPoint(x: x, y: y + 8.5))
            deckTop.append(CGPoint(x: x, y: y))
            deckBot.append(CGPoint(x: x, y: y - 7.0))
        }
        var roadPoly = roadBack; roadPoly.append(contentsOf: deckTop.reversed())
        p.fillPoly3Tone(
            p.albedo, roadPoly,
            hi: RGBA(0x3B4C66), mid: RGBA(0x202A3B), lo: RGBA(0x131926),
            start: CGPoint(x: 128, y: 118), end: CGPoint(x: 128, y: 94)
        )
        p.strokePoly(p.albedo, roadPoly, Pal.ink, width: 1.75, closed: true)

        var girderPoly = deckTop; girderPoly.append(contentsOf: deckBot.reversed())
        p.fillPolyGradient(p.albedo, girderPoly, from: RGBA(0x5E728A), to: RGBA(0x222D3D), start: CGPoint(x: 128, y: 110), end: CGPoint(x: 128, y: 96))
        p.strokePoly(p.albedo, girderPoly, Pal.ink, width: 1.85, closed: true)

        // Iconic red-violet-cyan gradient neon LED trim ribbon along deck fascia
        for i in 0..<segs {
            let t = CGFloat(i) / CGFloat(segs)
            let x0 = 20.0 + t * 216.0
            let x1 = 20.0 + CGFloat(i + 1) / CGFloat(segs) * 216.0
            let y0 = deckY(x0) - 2.0
            let y1 = deckY(x1) - 2.0
            let ledCol: RGBA = t < 0.33
                ? Pal.crimsonGlow.tinted(Pal.magentaGlow, t / 0.33)
                : (t < 0.66 ? Pal.magentaGlow.tinted(violetGlow, (t - 0.33) / 0.33) : violetGlow.tinted(Pal.cyanGlow, (t - 0.66) / 0.34))
            p.line(p.albedo, CGPoint(x: x0, y: y0), CGPoint(x: x1, y: y1), ledCol, width: 2.2)
            p.line(p.emissive, CGPoint(x: x0, y: y0), CGPoint(x: x1, y: y1), ledCol.alpha(0.95), width: 3.4)
            if i % 2 == 0 {
                p.line(p.albedo, CGPoint(x: x0 + 1.0, y: deckY(x0) + 4.2), CGPoint(x: x1 - 1.0, y: deckY(x1) + 4.2), Pal.whiteGlow.alpha(0.75), width: 1.0)
            }
        }

        // 4. Twin bold A-frame steel pylons bathed in red-violet-cyan neon LED lighting
        func drawAFramePylon(px: CGFloat, cBase: RGBA, cMid: RGBA, cTop: RGBA) {
            let dY = deckY(px)
            let legSpanB: CGFloat = 29.0
            let legW: CGFloat = 7.5
            let apexHalfW: CGFloat = 5.5

            // Marine foam ring + hazard-banded pier footing
            p.isoCircle(CGPoint(x: px, y: pBaseY), rx: 33, ry: 8.5, RGBA(0x88D4EB, 0.36), in: p.albedo)
            p.isoCircle(CGPoint(x: px, y: pBaseY + 2), rx: 28, ry: 6.5, Pal.ink, in: p.albedo)
            p.hazardBandIso(a: CGPoint(x: px - 26, y: pBaseY + 2), b: CGPoint(x: px + 26, y: pBaseY + 2), height: 5.5, stripes: 6)

            // Crossbeams (lower portal beam & upper tie beam forming crisp "A")
            let midBeamY: CGFloat = dY + 24
            let upperBeamY: CGFloat = pTopY - 40
            let midW = legSpanB * (1.0 - (midBeamY - pBaseY) / (pTopY - pBaseY)) + 2.0
            let upW = legSpanB * (1.0 - (upperBeamY - pBaseY) / (pTopY - pBaseY)) + 2.0

            let lowerBeam = [CGPoint(x: px - midW, y: midBeamY - 3.5), CGPoint(x: px + midW, y: midBeamY - 3.5), CGPoint(x: px + midW, y: midBeamY + 3.5), CGPoint(x: px - midW, y: midBeamY + 3.5)]
            let upperBeam = [CGPoint(x: px - upW, y: upperBeamY - 3.0), CGPoint(x: px + upW, y: upperBeamY - 3.0), CGPoint(x: px + upW, y: upperBeamY + 3.0), CGPoint(x: px - upW, y: upperBeamY + 3.0)]

            p.fillPolyGradient(p.albedo, lowerBeam, from: cMid, to: cMid.darker(0.35), start: lowerBeam[0], end: lowerBeam[1])
            p.strokePoly(p.albedo, lowerBeam, Pal.ink, width: 1.7, closed: true)
            p.line(p.emissive, CGPoint(x: px - midW + 2, y: midBeamY), CGPoint(x: px + midW - 2, y: midBeamY), cMid.alpha(0.95), width: 3.0)

            p.fillPolyGradient(p.albedo, upperBeam, from: cTop, to: cMid.darker(0.25), start: upperBeam[0], end: upperBeam[1])
            p.strokePoly(p.albedo, upperBeam, Pal.ink, width: 1.6, closed: true)
            p.line(p.emissive, CGPoint(x: px - upW + 2, y: upperBeamY), CGPoint(x: px + upW - 2, y: upperBeamY), cTop.alpha(0.95), width: 2.6)

            // Left & right bold slanted A-frame steel legs
            let leftLeg = [
                CGPoint(x: px - legSpanB, y: pBaseY + 7),
                CGPoint(x: px - legSpanB + legW, y: pBaseY + 7),
                CGPoint(x: px, y: pTopY),
                CGPoint(x: px - apexHalfW, y: pTopY)
            ]
            let rightLeg = [
                CGPoint(x: px + legSpanB - legW, y: pBaseY + 7),
                CGPoint(x: px + legSpanB, y: pBaseY + 7),
                CGPoint(x: px + apexHalfW, y: pTopY),
                CGPoint(x: px, y: pTopY)
            ]

            p.fillPoly3Tone(
                p.albedo, leftLeg,
                hi: cTop.lighter(0.18), mid: cMid, lo: cBase.darker(0.20),
                start: CGPoint(x: px, y: pTopY), end: CGPoint(x: px - legSpanB, y: pBaseY), midLoc: 0.48
            )
            p.strokePoly(p.albedo, leftLeg, Pal.ink, width: 2.0, closed: true)

            p.fillPoly3Tone(
                p.albedo, rightLeg,
                hi: cTop.darker(0.08), mid: cMid.darker(0.24), lo: cBase.darker(0.42),
                start: CGPoint(x: px, y: pTopY), end: CGPoint(x: px + legSpanB, y: pBaseY), midLoc: 0.48
            )
            p.strokePoly(p.albedo, rightLeg, Pal.ink, width: 2.0, closed: true)

            // Crisp neon LED strip tubes racing up both inner leg flanks
            p.line(p.emissive, CGPoint(x: px - legSpanB + legW * 0.5, y: pBaseY + 12), CGPoint(x: px - 2.0, y: pTopY - 4), cBase.tinted(cTop, 0.5).alpha(0.92), width: 3.4)
            p.line(p.emissive, CGPoint(x: px + legSpanB - legW * 0.5, y: pBaseY + 12), CGPoint(x: px + 2.0, y: pTopY - 4), cMid.alpha(0.86), width: 3.0)
            p.glowCircle(CGPoint(x: px, y: dY + 46), radius: 34, cMid, peakAlpha: 0.28)

            // Apex pinnacle cap + twin glowing crimson aviation beacon
            let beacon = CGPoint(x: px, y: pTopY + 7.5)
            p.inkedLine(CGPoint(x: px, y: pTopY), beacon, RGBA(0xDCE6F2), width: 1.9, inkExtra: 1.3)
            p.glowCircle(beacon, radius: 16, Pal.crimsonGlow, peakAlpha: 0.96)
            p.isoCircle(beacon, rx: 3.6, ry: 3.6, Pal.ink, in: p.albedo)
            p.isoCircle(beacon, rx: 2.6, ry: 2.6, Pal.crimsonGlow, in: p.albedo)
            p.isoCircle(CGPoint(x: beacon.x - 0.6, y: beacon.y + 0.6), rx: 1.1, ry: 1.1, Pal.whiteGlow, in: p.albedo)
        }

        drawAFramePylon(px: pLeftX, cBase: Pal.crimsonGlow, cMid: Pal.magentaGlow, cTop: violetGlow)
        drawAFramePylon(px: pRightX, cBase: violetGlow, cMid: Pal.magentaGlow, cTop: Pal.cyanGlow)

        // Deck streetlamps softly punctuating the night span
        for lx: CGFloat in [34, 128, 222] {
            let ly = deckY(lx)
            let top = CGPoint(x: lx, y: ly + 12.0)
            p.inkedLine(CGPoint(x: lx, y: ly + 1.0), top, RGBA(0x8CA1BA), width: 1.2, inkExtra: 0.9)
            p.isoCircle(top, rx: 1.9, ry: 1.6, Pal.softYellow, in: p.albedo)
            p.glowCircle(top, radius: 10.5, Pal.amberGlow, peakAlpha: 0.80)
        }
    }

    // Province Hero 2: Seorak Ridge & Soyanggang Glass Skywalk (hero_seorak_cable) — x=512, y=256
    provinceHero(2, "hero_seorak_cable", "ruralStation", 92, 68, 0.14) { p in
        // 1. Deep turquoise lake edge beneath the jagged granite ridge
        let lakeC = CGPoint(x: 122, y: 66)
        p.isoCircle(lakeC, rx: 104, ry: 32, Pal.ink.alpha(0.75), in: p.albedo)
        p.albedo.saveGState()
        p.albedo.addEllipse(in: CGRect(x: lakeC.x - 101, y: lakeC.y - 29.5, width: 202, height: 59))
        p.albedo.clip()
        if let lGrad = CGGradient(
            colorsSpace: CGColorSpaceCreateDeviceRGB(),
            colors: [RGBA(0x1C8494).cg, RGBA(0x0E4E63).cg, RGBA(0x072636).cg] as CFArray,
            locations: [0.0, 0.56, 1.0]
        ) {
            p.albedo.drawRadialGradient(lGrad, startCenter: CGPoint(x: 86, y: 72), startRadius: 6, endCenter: lakeC, endRadius: 104, options: [])
        }
        p.albedo.restoreGState()
        p.strokeIsoCircle(CGPoint(x: 112, y: 66), rx: 88, ry: 25, RGBA(0x7DE8F2, 0.30), width: 1.2, in: p.albedo)
        p.line(p.albedo, CGPoint(x: 34, y: 58), CGPoint(x: 78, y: 58), RGBA(0x88F0FF, 0.36), width: 1.3)
        p.line(p.albedo, CGPoint(x: 68, y: 49), CGPoint(x: 126, y: 49), RGBA(0x6BD9EB, 0.28), width: 1.2)
        // Cyan reflection pool cast under the cantilevered glass skywalk
        p.glowCircle(CGPoint(x: 56, y: 60), radius: 20, Pal.cyanGlow, peakAlpha: 0.30)

        // 2. Jagged cel-shaded granite mountain ridge (*설악산*)
        let backPeakL = [
            CGPoint(x: 56, y: 80), CGPoint(x: 78, y: 128), CGPoint(x: 102, y: 162),
            CGPoint(x: 120, y: 138), CGPoint(x: 134, y: 80)
        ]
        p.fillPoly3Tone(
            p.albedo, backPeakL,
            hi: RGBA(0x88A0BD), mid: RGBA(0x52647A), lo: RGBA(0x283445),
            start: CGPoint(x: 76, y: 158), end: CGPoint(x: 132, y: 84)
        )
        p.strokePoly(p.albedo, backPeakL, Pal.ink, width: 2.0, closed: true)

        // Main towering granite peak (lit left facet + deep shadow right facet)
        let peakApex = CGPoint(x: 146, y: 204)
        let mainLitFacet = [
            CGPoint(x: 92, y: 74), CGPoint(x: 108, y: 124), CGPoint(x: 126, y: 156),
            CGPoint(x: 134, y: 184), peakApex,
            CGPoint(x: 148, y: 156), CGPoint(x: 142, y: 112), CGPoint(x: 154, y: 70)
        ]
        let mainShadowFacet = [
            peakApex, CGPoint(x: 166, y: 184), CGPoint(x: 184, y: 148),
            CGPoint(x: 204, y: 122), CGPoint(x: 218, y: 76), CGPoint(x: 154, y: 70),
            CGPoint(x: 142, y: 112), CGPoint(x: 148, y: 156)
        ]
        p.fillPoly3Tone(
            p.albedo, mainLitFacet,
            hi: RGBA(0xA6BACF), mid: RGBA(0x6D8096), lo: RGBA(0x3B495C),
            start: CGPoint(x: 114, y: 196), end: CGPoint(x: 144, y: 76)
        )
        p.fillPoly3Tone(
            p.albedo, mainShadowFacet,
            hi: RGBA(0x49596E), mid: RGBA(0x2B3747), lo: RGBA(0x161E29),
            start: peakApex, end: CGPoint(x: 212, y: 80)
        )
        // Secondary right granite shoulder crag
        let rightCrag = [
            CGPoint(x: 176, y: 86), CGPoint(x: 196, y: 150), CGPoint(x: 216, y: 128),
            CGPoint(x: 228, y: 80), CGPoint(x: 204, y: 66)
        ]
        p.fillPolyGradient(p.albedo, rightCrag, from: RGBA(0x5B6E85), to: RGBA(0x1B2433), start: CGPoint(x: 194, y: 148), end: CGPoint(x: 224, y: 74))
        p.strokePoly(p.albedo, rightCrag, Pal.ink, width: 2.0, closed: true)

        // Graphic-novel cliff contour ink cracks & cool moonlight ridge rim
        p.strokePoly(p.albedo, mainLitFacet, Pal.ink, width: 2.1, closed: true)
        p.strokePoly(p.albedo, mainShadowFacet, Pal.ink, width: 2.1, closed: true)
        p.line(p.albedo, CGPoint(x: 114, y: 136), CGPoint(x: 132, y: 114), Pal.ink.alpha(0.65), width: 1.3)
        p.line(p.albedo, CGPoint(x: 128, y: 162), CGPoint(x: 138, y: 140), Pal.ink.alpha(0.65), width: 1.2)
        p.line(p.albedo, CGPoint(x: 158, y: 176), CGPoint(x: 172, y: 132), Pal.ink.alpha(0.65), width: 1.3)
        p.strokePoly(p.albedo, [CGPoint(x: 102, y: 162), CGPoint(x: 126, y: 156), peakApex], RGBA(0xCFE2F5, 0.72), width: 1.4, closed: false)

        // Dark Korean pine canopy clusters clinging to rocky shoulders & lake shore
        func drawPineCluster(_ pts: [(CGFloat, CGFloat, CGFloat, CGFloat, RGBA)]) {
            for (x, y, rx, ry, _) in pts {
                p.isoCircle(CGPoint(x: x, y: y), rx: rx + 2.0, ry: ry + 2.0, Pal.ink, in: p.albedo)
            }
            for (x, y, rx, ry, col) in pts {
                p.isoCircle(CGPoint(x: x, y: y), rx: rx, ry: ry, col.darker(0.16), in: p.albedo)
                p.isoCircle(CGPoint(x: x - rx * 0.16, y: y + ry * 0.18), rx: rx * 0.72, ry: ry * 0.68, col, in: p.albedo)
            }
        }
        drawPineCluster([
            (84,  106, 11.5, 8.0, RGBA(0x215744)),
            (98,  98,  13.0, 8.5, RGBA(0x286B53)),
            (116, 94,  11.0, 7.5, RGBA(0x1D4A3A)),
            (156, 86,  12.0, 8.0, RGBA(0x225946)),
            (174, 80,  11.0, 7.5, RGBA(0x1A4536)),
            (126, 152, 8.5,  6.2, RGBA(0x26634D)),
            (184, 118, 9.5,  6.8, RGBA(0x1E4D3C)),
            (204, 102, 10.5, 7.2, RGBA(0x194234))
        ])

        // 3. Summit cable-car terminal cabin & crimson summit beacon
        let stL = CGPoint(x: 136, y: 186)
        let stR = CGPoint(x: 158, y: 186)
        let stPoly = [stL, stR, CGPoint(x: 158, y: 199), CGPoint(x: 136, y: 199)]
        p.fillPolyGradient(p.albedo, stPoly, from: RGBA(0x90A3B8), to: RGBA(0x3B495C), start: stL, end: stR)
        p.strokePoly(p.albedo, stPoly, Pal.ink, width: 1.7, closed: true)
        // Warm summit station window slit
        p.fillPoly(p.albedo, [CGPoint(x: 140, y: 191), CGPoint(x: 154, y: 191), CGPoint(x: 154, y: 195), CGPoint(x: 140, y: 195)], Pal.amberGlow)
        p.glowPoly([CGPoint(x: 140, y: 191), CGPoint(x: 154, y: 191), CGPoint(x: 154, y: 195), CGPoint(x: 140, y: 195)], Pal.amberGlow, alpha: 0.92)
        // Summit antenna & crimson aviation beacon (top glow strictly inside y < 240!)
        let beaconPt = CGPoint(x: 146, y: 222)
        p.inkedLine(CGPoint(x: 146, y: 199), beaconPt, RGBA(0xDCE6F2), width: 1.8, inkExtra: 1.3)
        p.glowCircle(beaconPt, radius: 15, Pal.crimsonGlow, peakAlpha: 0.96)
        p.isoCircle(beaconPt, rx: 3.5, ry: 3.5, Pal.ink, in: p.albedo)
        p.isoCircle(beaconPt, rx: 2.4, ry: 2.4, Pal.crimsonGlow, in: p.albedo)
        p.isoCircle(CGPoint(x: 145.3, y: 222.7), rx: 1.0, ry: 1.0, Pal.whiteGlow, in: p.albedo)

        // 4. Lower-right steel lattice cable-car tower + taut cable + warm amber gondola cabin!
        let towerBaseL = CGPoint(x: 196, y: 108)
        let towerBaseR = CGPoint(x: 210, y: 108)
        let towerTopL = CGPoint(x: 200, y: 156)
        let towerTopR = CGPoint(x: 206, y: 156)
        p.inkedLine(towerBaseL, towerTopL, RGBA(0x8CA1BA), width: 2.1, inkExtra: 1.3)
        p.inkedLine(towerBaseR, towerTopR, RGBA(0x52657A), width: 2.1, inkExtra: 1.3)
        p.line(p.albedo, towerBaseL, CGPoint(x: 208, y: 132), Pal.ink, width: 1.5)
        p.line(p.albedo, towerBaseR, CGPoint(x: 198, y: 132), Pal.ink, width: 1.5)
        p.line(p.albedo, CGPoint(x: 198, y: 132), towerTopR, RGBA(0x98AFC7), width: 1.1)
        p.line(p.albedo, CGPoint(x: 208, y: 132), towerTopL, RGBA(0x63788F), width: 1.1)
        // Crossarm sheave wheel bar
        p.inkedLine(CGPoint(x: 192, y: 156), CGPoint(x: 214, y: 156), RGBA(0xCFDCEB), width: 2.8, inkExtra: 1.4)

        // Taut diagonal steel haul cables spanning summit station <-> steel pylon
        let cabStart = CGPoint(x: 156, y: 191)
        let cabEnd = CGPoint(x: 203, y: 156)
        p.line(p.albedo, cabStart, cabEnd, Pal.ink, width: 2.3)
        p.line(p.albedo, cabStart, cabEnd, RGBA(0xCFDCEB), width: 1.0)
        p.line(p.albedo, CGPoint(x: 156, y: 188), CGPoint(x: 203, y: 153), Pal.ink.alpha(0.75), width: 1.5)

        // Warm amber glowing cable-car gondola cabin hanging cleanly mid-span!
        let gX: CGFloat = 180
        let gY: CGFloat = 172
        p.inkedLine(CGPoint(x: gX, y: gY + 1), CGPoint(x: gX, y: gY - 8), RGBA(0x9DB2C7), width: 1.6, inkExtra: 1.0)
        let cabinRect = CGRect(x: gX - 8.5, y: gY - 21, width: 17.0, height: 13.5)
        p.albedo.saveGState()
        let cabPath = CGPath(roundedRect: cabinRect, cornerWidth: 3.0, cornerHeight: 3.0, transform: nil)
        p.albedo.setFillColor(RGBA(0xB83A32).cg); p.albedo.addPath(cabPath); p.albedo.fillPath()
        p.albedo.setStrokeColor(Pal.ink.cg); p.albedo.setLineWidth(1.8); p.albedo.addPath(cabPath); p.albedo.strokePath()
        p.albedo.restoreGState()
        let cabWin = CGRect(x: gX - 6.2, y: gY - 17.5, width: 12.4, height: 7.0)
        p.albedo.saveGState()
        p.albedo.setFillColor(Pal.softYellow.cg); p.albedo.fill(cabWin)
        p.albedo.setStrokeColor(Pal.ink.cg); p.albedo.setLineWidth(0.9); p.albedo.stroke(cabWin)
        p.albedo.restoreGState()
        p.emissive.saveGState()
        p.emissive.setFillColor(Pal.amberGlow.alpha(0.96).cg); p.emissive.fill(cabWin)
        p.emissive.restoreGState()
        p.glowCircle(CGPoint(x: gX, y: gY - 14), radius: 18, Pal.amberGlow, peakAlpha: 0.72)

        // 5. Cantilevered glowing cyan glass observation skywalk jutting boldly over turquoise lake!
        // Sculpted concrete-and-granite cliffside abutment anchored cleanly into mountain flank
        let anchorPoly = [
            CGPoint(x: 78, y: 76), CGPoint(x: 96, y: 74),
            CGPoint(x: 108, y: 92), CGPoint(x: 94, y: 100), CGPoint(x: 76, y: 94)
        ]
        p.fillPolyGradient(p.albedo, anchorPoly, from: Pal.graniteL, to: Pal.graniteR.darker(0.15), start: CGPoint(x: 78, y: 98), end: CGPoint(x: 106, y: 76))
        p.strokePoly(p.albedo, anchorPoly, Pal.ink, width: 1.8, closed: true)
        // Diagonal cable-stay masts & steel truss brace supporting the cantilevered skywalk
        let mastTop = CGPoint(x: 84, y: 120)
        p.inkedLine(CGPoint(x: 84, y: 96), mastTop, RGBA(0xCFDCEB), width: 2.2, inkExtra: 1.4)
        p.line(p.albedo, mastTop, CGPoint(x: 40, y: 76), RGBA(0xB8E8F5), width: 1.1)
        p.line(p.albedo, mastTop, CGPoint(x: 56, y: 80), RGBA(0xB8E8F5), width: 1.1)
        p.inkedLine(CGPoint(x: 80, y: 76), CGPoint(x: 52, y: 69), RGBA(0x5B7187), width: 1.8, inkExtra: 1.1)

        // Cantilevered glass walkway deck jutting front-left
        let deckPoly = [
            CGPoint(x: 86, y: 89), CGPoint(x: 82, y: 80),
            CGPoint(x: 44, y: 69), CGPoint(x: 52, y: 78)
        ]
        p.fillPolyGradient(p.albedo, deckPoly, from: RGBA(0x63F0FF, 0.90), to: RGBA(0x1D8BA8, 0.90), start: CGPoint(x: 44, y: 69), end: CGPoint(x: 86, y: 89))
        p.strokePoly(p.albedo, deckPoly, Pal.ink, width: 1.8, closed: true)
        p.glowPoly(deckPoly, Pal.cyanGlow, alpha: 0.72)

        // Circular cyan glowing glass observation deck at skywalk tip over water
        let tipC = CGPoint(x: 44, y: 73)
        p.isoCircle(tipC, rx: 20.5, ry: 8.8, Pal.ink, in: p.albedo)
        p.isoCircle(tipC, rx: 18.0, ry: 7.4, RGBA(0x4DE8FF, 0.88), in: p.albedo)
        p.isoCircle(CGPoint(x: tipC.x - 2, y: tipC.y + 0.8), rx: 11.5, ry: 4.5, Pal.whiteGlow.alpha(0.55), in: p.albedo)
        p.strokeIsoCircle(tipC, rx: 18.0, ry: 7.4, Pal.cyanGlow, width: 2.0, in: p.albedo)
        p.strokeIsoCircle(tipC, rx: 18.0, ry: 7.4, Pal.cyanGlow.alpha(0.95), width: 3.2, in: p.emissive)
        // Curved transparent safety glass railing lip
        p.quadLine(p.albedo, CGPoint(x: 26, y: 79), CGPoint(x: 44, y: 65), CGPoint(x: 62, y: 79), RGBA(0xC9FAFF, 0.82), width: 1.6)
        p.glowCircle(tipC, radius: 22, Pal.cyanGlow, peakAlpha: 0.62)
    }

    // Province Hero 3: Jeju Seongsan Ilchulbong (hero_hallasan_seongsan) — x=768, y=256
    provinceHero(3, "hero_hallasan_seongsan", "harborCoast", 140, 82, 0.16) { p in
        // 1. Warm golden dawn / sunrise rim halo behind the eastern crater edge (strictly inside cell!)
        let dawnC = CGPoint(x: 182, y: 168)
        p.albedoGlowCircle(dawnC, radius: 48, Pal.amberGlow, peakAlpha: 0.34)
        p.albedoGlowCircle(CGPoint(x: 188, y: 162), radius: 28, RGBA(0xFF9447), peakAlpha: 0.30)
        p.glowCircle(dawnC, radius: 46, Pal.amberGlow, peakAlpha: 0.42)
        p.glowCircle(CGPoint(x: 190, y: 162), radius: 24, Pal.softYellow, peakAlpha: 0.36)

        // 2. Deep indigo Jeju sea ellipse with golden dawn path reflection
        let seaC = CGPoint(x: p.cx, y: 72)
        p.isoCircle(seaC, rx: 112, ry: 32, Pal.ink.alpha(0.80), in: p.albedo)
        p.albedo.saveGState()
        p.albedo.addEllipse(in: CGRect(x: seaC.x - 109, y: seaC.y - 29.5, width: 218, height: 59))
        p.albedo.clip()
        if let sGrad = CGGradient(
            colorsSpace: CGColorSpaceCreateDeviceRGB(),
            colors: [RGBA(0x164673).cg, RGBA(0x0B2442).cg, RGBA(0x051226).cg] as CFArray,
            locations: [0.0, 0.56, 1.0]
        ) {
            p.albedo.drawRadialGradient(sGrad, startCenter: CGPoint(x: 146, y: 74), startRadius: 6, endCenter: seaC, endRadius: 112, options: [])
        }
        p.albedo.restoreGState()
        p.strokeIsoCircle(seaC, rx: 102, ry: 26, RGBA(0x529CE0, 0.28), width: 1.2, in: p.albedo)
        // Golden sunrise reflections dancing across eastern Jeju sea
        for (rx, ry, len) in [(186.0, 62.0, 26.0), (194.0, 54.0, 20.0), (176.0, 50.0, 14.0), (168.0, 68.0, 18.0)] {
            p.line(p.albedo, CGPoint(x: CGFloat(rx - len * 0.5), y: CGFloat(ry)), CGPoint(x: CGFloat(rx + len * 0.5), y: CGFloat(ry)), Pal.amberGlow.alpha(0.55), width: 1.7)
            p.line(p.emissive, CGPoint(x: CGFloat(rx - len * 0.45), y: CGFloat(ry)), CGPoint(x: CGFloat(rx + len * 0.45), y: CGFloat(ry)), Pal.amberGlow.alpha(0.75), width: 2.2)
        }
        p.glowCircle(CGPoint(x: 184, y: 58), radius: 16, Pal.amberGlow, peakAlpha: 0.24)

        // 3. Dramatic sculpted volcanic tuff cone & jagged crown crater rim (*99봉*)
        let conePath = CGMutablePath()
        conePath.move(to: CGPoint(x: 42, y: 74))
        // Steep sculpted left western approach ridge climbing to crown
        conePath.addLine(to: CGPoint(x: 62, y: 112))
        conePath.addLine(to: CGPoint(x: 78, y: 138))
        conePath.addLine(to: CGPoint(x: 84, y: 164))
        // Jagged iconic crown crater rim spires across the summit
        let rimPts: [CGPoint] = [
            CGPoint(x: 92, y: 176), CGPoint(x: 100, y: 168),
            CGPoint(x: 112, y: 184), CGPoint(x: 122, y: 174),
            CGPoint(x: 136, y: 188), CGPoint(x: 148, y: 176),
            CGPoint(x: 162, y: 192), CGPoint(x: 174, y: 180),
            CGPoint(x: 186, y: 184), CGPoint(x: 194, y: 164)
        ]
        for pt in rimPts { conePath.addLine(to: pt) }
        // Sheer plunging eastern tuff sea-cliff dropping sharply into basalt sea
        conePath.addLine(to: CGPoint(x: 206, y: 122))
        conePath.addLine(to: CGPoint(x: 214, y: 74))
        conePath.addQuadCurve(to: CGPoint(x: 42, y: 74), control: CGPoint(x: 128, y: 56))
        conePath.closeSubpath()

        // Fill sculpted tuff body with dramatic diagonal cel-shaded moonlit-to-dawn cliff shading
        p.albedo.saveGState()
        p.albedo.addPath(conePath); p.albedo.clip()
        if let cGrad = CGGradient(
            colorsSpace: CGColorSpaceCreateDeviceRGB(),
            colors: [
                RGBA(0x1E2A3B).cg,  // cool indigo-slate shadow west flank
                RGBA(0x364252).cg,  // charcoal volcanic tuff center
                RGBA(0x595248).cg,  // warm earth-basalt mid
                RGBA(0xB57A45).cg   // warm golden dawn-kissed eastern cliff
            ] as CFArray,
            locations: [0.0, 0.44, 0.74, 1.0]
        ) {
            p.albedo.drawLinearGradient(cGrad, start: CGPoint(x: 42, y: 108), end: CGPoint(x: 214, y: 162), options: [.drawsBeforeStartLocation, .drawsAfterEndLocation])
        }
        // Subtle sculpted cel-shaded shadow facet planes down the volcanic face
        p.fillPoly(p.albedo, [CGPoint(x: 42, y: 74), CGPoint(x: 84, y: 164), CGPoint(x: 106, y: 152), CGPoint(x: 88, y: 66)], RGBA(0x151E2B, 0.42))
        p.fillPoly(p.albedo, [CGPoint(x: 112, y: 184), CGPoint(x: 122, y: 174), CGPoint(x: 118, y: 64), CGPoint(x: 96, y: 66)], RGBA(0x1B2533, 0.28))
        p.fillPoly(p.albedo, [CGPoint(x: 162, y: 192), CGPoint(x: 194, y: 164), CGPoint(x: 214, y: 74), CGPoint(x: 164, y: 68)], RGBA(0xD98B41, 0.22))

        // Lush emerald grass crown mantle draping organically in scalloped ridge valleys between flutes
        let grassPath = CGMutablePath()
        grassPath.move(to: CGPoint(x: 68, y: 124))
        grassPath.addLine(to: CGPoint(x: 84, y: 164))
        for pt in rimPts { grassPath.addLine(to: pt) }
        grassPath.addLine(to: CGPoint(x: 202, y: 136))
        // Scalloped organic valleys along lower grassy drape
        grassPath.addLine(to: CGPoint(x: 188, y: 146))
        grassPath.addLine(to: CGPoint(x: 176, y: 126))
        grassPath.addLine(to: CGPoint(x: 160, y: 148))
        grassPath.addLine(to: CGPoint(x: 142, y: 118))
        grassPath.addLine(to: CGPoint(x: 126, y: 144))
        grassPath.addLine(to: CGPoint(x: 108, y: 118))
        grassPath.addLine(to: CGPoint(x: 94, y: 136))
        grassPath.closeSubpath()
        p.albedo.addPath(grassPath); p.albedo.clip()
        if let gGrad = CGGradient(
            colorsSpace: CGColorSpaceCreateDeviceRGB(),
            colors: [RGBA(0x1A4D38).cg, RGBA(0x2B7350).cg, RGBA(0x529C64).cg, RGBA(0xD4B359).cg] as CFArray,
            locations: [0.0, 0.48, 0.80, 1.0]
        ) {
            p.albedo.drawLinearGradient(gGrad, start: CGPoint(x: 74, y: 158), end: CGPoint(x: 198, y: 172), options: [.drawsBeforeStartLocation, .drawsAfterEndLocation])
        }
        p.albedo.restoreGState()
        // Subtle inked contour tracing the scalloped grass-to-cliff transition
        p.strokePoly(p.albedo, [
            CGPoint(x: 74, y: 126), CGPoint(x: 94, y: 136), CGPoint(x: 108, y: 118),
            CGPoint(x: 126, y: 144), CGPoint(x: 142, y: 118), CGPoint(x: 160, y: 148),
            CGPoint(x: 176, y: 126), CGPoint(x: 188, y: 146), CGPoint(x: 202, y: 136)
        ], Pal.ink.alpha(0.45), width: 1.15, closed: false)

        // Vertical carved volcanic tuff erosion flutes / ribs across the sheer face
        let flutes: [(CGFloat, CGFloat, CGFloat, CGFloat)] = [
            (72,  82,  92,  148),
            (92,  76,  106, 152),
            (114, 72,  122, 156),
            (136, 70,  140, 160),
            (158, 72,  158, 160),
            (178, 74,  174, 156),
            (194, 78,  188, 146)
        ]
        for (bx, byF, tx, tyF) in flutes {
            p.line(p.albedo, CGPoint(x: bx, y: byF), CGPoint(x: tx, y: tyF), Pal.ink.alpha(0.58), width: 1.45)
            p.line(p.albedo, CGPoint(x: bx + 2.2, y: byF), CGPoint(x: tx + 1.8, y: tyF), (bx > 155 ? Pal.amberGlow : RGBA(0x8FA6B8)).alpha(0.28), width: 1.1)
        }

        // Crisp #070B14 comic ink silhouette + glowing golden dawn rim hugging eastern crater edge!
        p.albedo.saveGState()
        p.albedo.setStrokeColor(Pal.ink.cg)
        p.albedo.setLineWidth(2.2)
        p.albedo.setLineJoin(.round)
        p.albedo.addPath(conePath); p.albedo.strokePath()
        p.albedo.restoreGState()

        let eastRim = [
            CGPoint(x: 148, y: 176), CGPoint(x: 162, y: 192), CGPoint(x: 174, y: 180),
            CGPoint(x: 186, y: 184), CGPoint(x: 194, y: 164), CGPoint(x: 206, y: 122)
        ]
        p.strokePoly(p.albedo, eastRim, Pal.rimWarm.lighter(0.22), width: 2.1, closed: false)
        p.strokePoly(p.emissive, eastRim, Pal.amberGlow.alpha(0.86), width: 3.0, closed: false)

        // Subtle miniature glowing approach trail climbing the western emerald slope
        let trailDots: [(CGFloat, CGFloat)] = [(62, 108), (74, 124), (86, 140), (96, 154)]
        for (tx, ty) in trailDots {
            p.isoCircle(CGPoint(x: tx, y: ty), rx: 1.3, ry: 1.3, Pal.softYellow, in: p.albedo)
            p.glowCircle(CGPoint(x: tx, y: ty), radius: 5.5, Pal.amberGlow, peakAlpha: 0.65)
        }

        // 4. Dark basalt rock shoreline & curling white sea-foam arcs
        let rocks: [(CGFloat, CGFloat, CGFloat, CGFloat)] = [
            (46, 72, 16, 8.5), (72, 66, 14, 7.2), (104, 62, 18, 7.0),
            (142, 60, 17, 6.8), (178, 64, 16, 7.5), (206, 70, 15, 8.2)
        ]
        for (rx, ry, rw, rh) in rocks {
            p.isoCircle(CGPoint(x: rx, y: ry), rx: rw + 1.8, ry: rh + 1.8, Pal.ink, in: p.albedo)
            p.isoCircle(CGPoint(x: rx, y: ry), rx: rw, ry: rh, RGBA(0x222933), in: p.albedo)
            p.isoCircle(CGPoint(x: rx - rw * 0.2, y: ry + rh * 0.22), rx: rw * 0.56, ry: rh * 0.45, RGBA(0x3B4757), in: p.albedo)
        }
        // Crisp white crescent sea-foam arcs lapping the basalt base
        p.quadLine(p.albedo, CGPoint(x: 28, y: 70), CGPoint(x: 56, y: 58), CGPoint(x: 84, y: 60), RGBA(0xE8F8FF, 0.78), width: 1.8)
        p.quadLine(p.albedo, CGPoint(x: 88, y: 57), CGPoint(x: 128, y: 50), CGPoint(x: 170, y: 56), RGBA(0xE8F8FF, 0.72), width: 1.7)
        p.quadLine(p.albedo, CGPoint(x: 176, y: 59), CGPoint(x: 204, y: 60), CGPoint(x: 224, y: 70), RGBA(0xFFE8C2, 0.68), width: 1.7)

        // 5. Tiny coastal lighthouse perched on left basalt promontory with warm lantern dot
        let lhX: CGFloat = 52
        let lhBaseY: CGFloat = 76
        let lhBody = [CGPoint(x: lhX - 3.2, y: lhBaseY), CGPoint(x: lhX + 3.2, y: lhBaseY), CGPoint(x: lhX + 2.0, y: lhBaseY + 15), CGPoint(x: lhX - 2.0, y: lhBaseY + 15)]
        p.fillPoly(p.albedo, lhBody, RGBA(0xEBF0F7))
        p.fillPoly(p.albedo, [CGPoint(x: lhX - 2.6, y: lhBaseY + 6), CGPoint(x: lhX + 2.6, y: lhBaseY + 6), CGPoint(x: lhX + 2.3, y: lhBaseY + 10), CGPoint(x: lhX - 2.3, y: lhBaseY + 10)], Pal.steelRed)
        p.strokePoly(p.albedo, lhBody, Pal.ink, width: 1.4, closed: true)
        let lhLamp = CGPoint(x: lhX, y: lhBaseY + 17.5)
        p.isoCircle(lhLamp, rx: 3.1, ry: 3.1, Pal.ink, in: p.albedo)
        p.isoCircle(lhLamp, rx: 2.2, ry: 2.2, Pal.softYellow, in: p.albedo)
        p.glowCircle(lhLamp, radius: 13, Pal.amberGlow, peakAlpha: 0.96)
    }

    return specs
}

// Helper: diagonal moonlight specular slash across glass curtain wall
func fillSlash(_ p: IsoPainter, wx: CGFloat, wy: CGFloat, z0: CGFloat, z1: CGFloat, col: RGBA) {
    let fx = -wx * 0.5 - 0.05
    let hy = wy * 0.5
    p.fillPoly(p.albedo, [
        p.pt(fx, -hy * 0.85, z0),
        p.pt(fx, -hy * 0.35, z0),
        p.pt(fx, hy * 0.85, z1),
        p.pt(fx, hy * 0.35, z1)
    ], col)
}

// MARK: - Context Creation & PNG Export

func makeRGBAContext(width: Int, height: Int) -> CGContext {
    let cs = CGColorSpaceCreateDeviceRGB()
    let bitmapInfo = CGImageAlphaInfo.premultipliedLast.rawValue
    guard let ctx = CGContext(
        data: nil,
        width: width,
        height: height,
        bitsPerComponent: 8,
        bytesPerRow: width * 4,
        space: cs,
        bitmapInfo: bitmapInfo
    ) else {
        fatalError("Failed to create CGContext \(width)x\(height)")
    }
    ctx.setAllowsAntialiasing(true)
    ctx.setShouldAntialias(true)
    ctx.interpolationQuality = .high
    return ctx
}

func savePNG(_ ctx: CGContext, to url: URL) throws {
    guard let image = ctx.makeImage() else {
        throw NSError(domain: "TileAtlas", code: 1, userInfo: [NSLocalizedDescriptionKey: "makeImage failed"])
    }
    guard let dest = CGImageDestinationCreateWithURL(url as CFURL, UTType.png.identifier as CFString, 1, nil) else {
        throw NSError(domain: "TileAtlas", code: 2, userInfo: [NSLocalizedDescriptionKey: "CGImageDestinationCreateWithURL failed"])
    }
    CGImageDestinationAddImage(dest, image, nil)
    guard CGImageDestinationFinalize(dest) else {
        throw NSError(domain: "TileAtlas", code: 3, userInfo: [NSLocalizedDescriptionKey: "CGImageDestinationFinalize failed"])
    }
}

// MARK: - Main Execution

let outputDirPath: String
if let idx = CommandLine.arguments.firstIndex(of: "--output"), idx + 1 < CommandLine.arguments.count {
    outputDirPath = CommandLine.arguments[idx + 1]
} else {
    let scriptURL = URL(fileURLWithPath: CommandLine.arguments[0]).deletingLastPathComponent()
    outputDirPath = scriptURL.appendingPathComponent("../App/Resources/TileKit").standardizedFileURL.path
}
let skipManifest = CommandLine.arguments.contains("--skip-manifest")

let outputDir = URL(fileURLWithPath: outputDirPath, isDirectory: true)
try FileManager.default.createDirectory(at: outputDir, withIntermediateDirectories: true)

let albedoCtx = makeRGBAContext(width: atlasW, height: atlasH)
let emissiveCtx = makeRGBAContext(width: atlasW, height: atlasH)

// Pure transparent background so SKBlendMode.add emits crisp glow with zero muddiness.
albedoCtx.clear(CGRect(x: 0, y: 0, width: atlasW, height: atlasH))
emissiveCtx.clear(CGRect(x: 0, y: 0, width: atlasW, height: atlasH))

let specs = makeSpecs()
var defs: [TileAssetDef] = []

for spec in specs {
    let topX = spec.col * spec.cellSize
    let topY = spec.topOffsetY + spec.row * spec.cellSize
    let rect = TileRect(x: topX, y: topY, w: spec.cellSize, h: spec.cellSize)

    let cgY = atlasH - topY - spec.cellSize
    let cellRect = CGRect(x: topX, y: cgY, width: spec.cellSize, height: spec.cellSize)

    albedoCtx.saveGState()
    emissiveCtx.saveGState()
    albedoCtx.clip(to: cellRect)
    emissiveCtx.clip(to: cellRect)
    albedoCtx.translateBy(x: CGFloat(topX), y: CGFloat(cgY))
    emissiveCtx.translateBy(x: CGFloat(topX), y: CGFloat(cgY))

    let s = CGFloat(spec.cellSize)
    let painter = IsoPainter(
        albedo: albedoCtx,
        emissive: emissiveCtx,
        size: s,
        cx: s * 0.5,
        by: s * CGFloat(spec.anchorY)
    )
    spec.draw(painter)

    albedoCtx.restoreGState()
    emissiveCtx.restoreGState()

    defs.append(TileAssetDef(
        key: spec.key,
        biome: spec.biome,
        category: spec.category,
        albedoRect: rect,
        emissiveRect: rect,
        anchorX: 0.5,
        anchorY: spec.anchorY,
        widthMeters: spec.widthMeters,
        heightMeters: spec.heightMeters,
        isHero: spec.isHero
    ))
}

let albedoURL = outputDir.appendingPathComponent("atlas_korea_albedo.png")
let dayAlbedoURL = outputDir.appendingPathComponent("atlas_korea_day_albedo.png")
let emissiveURL = outputDir.appendingPathComponent("atlas_korea_emissive.png")
let manifestURL = outputDir.appendingPathComponent("atlas_manifest.json")

/// Generates a crisp sunlit Korean daylight tile atlas from the exact UV-aligned noir albedo + emissive buffers.
func buildDaylightAtlas(from nightCtx: CGContext, emissive emissiveCtx: CGContext) -> CGContext {
    let dayCtx = makeRGBAContext(width: atlasW, height: atlasH)
    dayCtx.clear(CGRect(x: 0, y: 0, width: atlasW, height: atlasH))

    guard let srcData = nightCtx.data?.assumingMemoryBound(to: UInt8.self),
          let emData = emissiveCtx.data?.assumingMemoryBound(to: UInt8.self),
          let dstData = dayCtx.data?.assumingMemoryBound(to: UInt8.self) else {
        return nightCtx
    }

    let pixelCount = atlasW * atlasH
    for i in 0..<pixelCount {
        let o = i * 4
        let a = srcData[o + 3]
        if a == 0 {
            dstData[o] = 0; dstData[o + 1] = 0; dstData[o + 2] = 0; dstData[o + 3] = 0
            continue
        }
        let af = CGFloat(a) / 255.0
        // Un-premultiply safely
        let r = min(1.0, (CGFloat(srcData[o]) / 255.0) / max(af, 0.001))
        let g = min(1.0, (CGFloat(srcData[o + 1]) / 255.0) / max(af, 0.001))
        let b = min(1.0, (CGFloat(srcData[o + 2]) / 255.0) / max(af, 0.001))
        let emA = CGFloat(emData[o + 3]) / 255.0

        let lum = 0.299 * r + 0.587 * g + 0.114 * b
        var dr = r, dg = g, db = b

        if lum < 0.095 {
            // Crisp comic ink outline softened slightly for sunlit daylight
            dr = 0.11 + r * 0.45
            dg = 0.15 + g * 0.45
            db = 0.21 + b * 0.45
        } else if emA > 0.32 {
            // Daytime windows & signboards: bright reflective sky glass / matte painted signs (zero neon blowout!)
            if b > r * 1.1 && b > g * 0.9 {
                dr = 0.56; dg = 0.78; db = 0.92
            } else if r > g * 1.1 && r > b * 1.1 {
                dr = r * 0.78 + 0.14; dg = g * 0.76 + 0.12; db = b * 0.72 + 0.10
            } else {
                dr = 0.48 + lum * 0.32; dg = 0.68 + lum * 0.22; db = 0.84 + lum * 0.12
            }
        } else if g > r * 1.12 && g > b * 1.04 {
            // Lush Korean foliage & iconic green urethane waterproof rooftops
            dr = min(1.0, r * 1.15 + 0.08)
            dg = min(1.0, g * 1.38 + 0.14)
            db = min(1.0, b * 1.12 + 0.08)
        } else if r > g * 1.18 && r > b * 1.15 {
            // Warm sunlit terracotta / brick / wood
            dr = min(1.0, r * 1.32 + 0.16)
            dg = min(1.0, g * 1.24 + 0.11)
            db = min(1.0, b * 1.18 + 0.08)
        } else {
            // Cool slate buildings -> crisp sunlit Korean limestone, ivory, and architectural steel-blue
            let lift = 0.34 + lum * 0.86
            let warmth = (lum > 0.24) ? CGFloat(0.055) : CGFloat(-0.025)
            dr = min(0.96, r * 0.55 + lift * 0.56 + warmth)
            dg = min(0.96, g * 0.55 + lift * 0.57 + warmth * 0.45)
            db = min(0.98, b * 0.52 + lift * 0.59 - warmth * 0.35)
        }

        // Re-premultiply cleanly
        dstData[o]     = UInt8(max(0, min(255, Int((dr * af * 255.0).rounded()))))
        dstData[o + 1] = UInt8(max(0, min(255, Int((dg * af * 255.0).rounded()))))
        dstData[o + 2] = UInt8(max(0, min(255, Int((db * af * 255.0).rounded()))))
        dstData[o + 3] = a
    }
    return dayCtx
}

let dayAlbedoCtx = buildDaylightAtlas(from: albedoCtx, emissive: emissiveCtx)

try savePNG(albedoCtx, to: albedoURL)
try savePNG(dayAlbedoCtx, to: dayAlbedoURL)
try savePNG(emissiveCtx, to: emissiveURL)

if !skipManifest {
    let manifest = TileAtlasManifest(
        version: 1,
        atlasWidth: atlasW,
        atlasHeight: atlasH,
        albedoFile: "atlas_korea_albedo.png",
        emissiveFile: "atlas_korea_emissive.png",
        tiles: defs
    )
    let encoder = JSONEncoder()
    encoder.outputFormatting = [.prettyPrinted, .sortedKeys]
    try encoder.encode(manifest).write(to: manifestURL)
}

print("✅ Generated \(defs.count) 2.5D graphic-novel K-Noir + Daylight tiles into \(outputDir.path)")
for file in [albedoURL, dayAlbedoURL, emissiveURL, manifestURL] {
    if let attrs = try? FileManager.default.attributesOfItem(atPath: file.path),
       let bytes = (attrs[.size] as? NSNumber)?.intValue {
        print(String(format: "   - %@: %.1f KB", file.lastPathComponent, Double(bytes) / 1024.0))
    }
}
