import SpriteKit
import UIKit
import CoreGraphics

/// Pre-baked 3D-to-2.5D isometric vehicle & transit atlas renderer.
/// Projects sculpted multi-part 3D box/wedge/cylinder vehicle geometry at a ~38° isometric pitch
/// with directional key lighting, cool rim highlights, tinted angled windshields, roof lightbars,
/// and ground-locked ambient occlusion shadows across 48 directional headings (every 7.5°).
final class Vehicle25DRenderer {
    enum Vehicle25DKind: Int, CaseIterable {
        case policeCruiser = 0
        case policeMoto    = 1
        case yellowTaxi    = 2
        case allyCoupe     = 3
        case metroLeadCab  = 4
        case metroMidCar   = 5
        case ferryVessel   = 6
        case brtBus        = 7
        case civilianCar   = 8

        /// Display size in SpriteKit scene points (maintains crisp miniature diorama proportions).
        var sceneSize: CGSize {
            switch self {
            case .policeCruiser: return CGSize(width: 44, height: 44)
            case .policeMoto:    return CGSize(width: 36, height: 36)
            case .yellowTaxi:    return CGSize(width: 42, height: 42)
            case .allyCoupe:     return CGSize(width: 45, height: 45)
            case .metroLeadCab:  return CGSize(width: 44, height: 44)
            case .metroMidCar:   return CGSize(width: 40, height: 40)
            case .ferryVessel:   return CGSize(width: 52, height: 52)
            case .brtBus:        return CGSize(width: 44, height: 44)
            case .civilianCar:   return CGSize(width: 24, height: 24)
            }
        }
    }

    static let shared = Vehicle25DRenderer()

    static let angleCount: Int = 48 // 7.5° per frame
    private static let cellPx: Int = 84
    private static let cols: Int = 24
    private static let rows: Int = 18 // 9 kinds * 2 rows
    private static let atlasW: Int = cols * cellPx // 2016
    private static let atlasH: Int = rows * cellPx // 1512
    private static let isoPitchY: CGFloat = 0.62   // cos(~51°) = 39° tilt-shift ground foreshortening
    private static let isoHeightScale: CGFloat = 0.80 // vertical extrusion factor

    private let atlasTexture: SKTexture
    private var textureCache: [Int: SKTexture] = [:]

    private init() {
        let format = UIGraphicsImageRendererFormat()
        format.scale = 1.0
        format.opaque = false
        let renderer = UIGraphicsImageRenderer(size: CGSize(width: Self.atlasW, height: Self.atlasH), format: format)
        let img = renderer.image { ctx in
            let cg = ctx.cgContext
            cg.setAllowsAntialiasing(true)
            cg.setShouldAntialias(true)
            for kind in Vehicle25DKind.allCases {
                for angleIdx in 0..<Self.angleCount {
                    let row = kind.rawValue * 2 + (angleIdx / Self.cols)
                    let col = angleIdx % Self.cols
                    let originX = CGFloat(col * Self.cellPx)
                    let originY = CGFloat(row * Self.cellPx)
                    let center = CGPoint(x: originX + CGFloat(Self.cellPx) * 0.5,
                                         y: originY + CGFloat(Self.cellPx) * 0.5 + 3.0)
                    // Note: UIKit Y points downward; SpriteKit heading `0` points +X, `π/2` points +Y (upward on screen).
                    // Convert SpriteKit radians to UIKit screen-space yaw so the baked vehicle faces the exact map direction.
                    let skHeading = (CGFloat(angleIdx) / CGFloat(Self.angleCount)) * (.pi * 2.0)
                    Self.drawVehicle(cg: cg, kind: kind, center: center, skHeading: skHeading)
                }
            }
        }
        let tex = SKTexture(image: img)
        tex.filteringMode = .linear
        atlasTexture = tex
    }

    /// Returns the nearest pre-baked 2.5D isometric texture for `headingRadians` (SpriteKit convention: 0 = right, +π/2 = up)
    /// plus a tiny residual heading offset (within `±3.75°`) for silky continuous motion.
    func frame(for kind: Vehicle25DKind, headingRadians: CGFloat) -> (texture: SKTexture, angleIndex: Int, headingCos: CGFloat, headingSin: CGFloat) {
        let twoPi = CGFloat.pi * 2.0
        var norm = headingRadians.truncatingRemainder(dividingBy: twoPi)
        if norm < 0 { norm += twoPi }
        let idx = Int((norm / twoPi * CGFloat(Self.angleCount)).rounded()) % Self.angleCount
        let key = kind.rawValue * 64 + idx
        let tex: SKTexture
        if let cached = textureCache[key] {
            tex = cached
        } else {
            let rowFromTop = kind.rawValue * 2 + (idx / Self.cols)
            let col = idx % Self.cols
            let u = CGFloat(col * Self.cellPx) / CGFloat(Self.atlasW)
            // SpriteKit texture UV origin is bottom-left!
            let vFromTop = CGFloat((rowFromTop + 1) * Self.cellPx) / CGFloat(Self.atlasH)
            let v = 1.0 - vFromTop
            let w = CGFloat(Self.cellPx) / CGFloat(Self.atlasW)
            let h = CGFloat(Self.cellPx) / CGFloat(Self.atlasH)
            let sub = SKTexture(rect: CGRect(x: u, y: v, width: w, height: h), in: atlasTexture)
            sub.filteringMode = .linear
            textureCache[key] = sub
            tex = sub
        }
        return (tex, idx, cos(headingRadians), sin(headingRadians))
    }

    /// Convenience helper for converting a 3D vehicle-local point `(forward, right, up)` into screen offset (SpriteKit coords).
    static func projectOffset(forward: CGFloat, right: CGFloat, up: CGFloat, headingRadians: CGFloat) -> CGPoint {
        let c = cos(headingRadians)
        let s = sin(headingRadians)
        // World XY on ground plane: forward=(c, s), right=(s, -c)
        let wx = forward * c + right * s
        let wy = forward * s - right * c
        return CGPoint(x: wx, y: wy * isoPitchY + up * isoHeightScale)
    }

    // MARK: - Lightweight 3D Painter's-Algorithm Software Rasterizer

    private struct Vec3 {
        var x: CGFloat // forward (+X in local vehicle frame)
        var y: CGFloat // right (+Y in local vehicle frame, negative = left side)
        var z: CGFloat // up (+Z vertical extrusion)
    }

    private struct Face {
        var pts: [Vec3]
        var baseColor: (CGFloat, CGFloat, CGFloat, CGFloat)
        var specular: CGFloat = 0.0
        var stroke: (CGFloat, CGFloat, CGFloat, CGFloat)? = nil
        var strokeWidth: CGFloat = 0.55
        var unlit: Bool = false
    }

    private static func addBox(
        _ faces: inout [Face],
        minX: CGFloat, maxX: CGFloat,
        minY: CGFloat, maxY: CGFloat,
        minZ: CGFloat, maxZ: CGFloat,
        topColor: (CGFloat, CGFloat, CGFloat, CGFloat),
        sideColor: (CGFloat, CGFloat, CGFloat, CGFloat),
        frontColor: (CGFloat, CGFloat, CGFloat, CGFloat)? = nil,
        backColor: (CGFloat, CGFloat, CGFloat, CGFloat)? = nil,
        stroke: (CGFloat, CGFloat, CGFloat, CGFloat)? = (0.04, 0.07, 0.13, 0.52),
        topTaperX: CGFloat = 0.0,
        topTaperY: CGFloat = 0.0,
        frontSlope: CGFloat = 0.0,
        rearSlope: CGFloat = 0.0
    ) {
        let b0 = Vec3(x: minX, y: minY, z: minZ)
        let b1 = Vec3(x: maxX, y: minY, z: minZ)
        let b2 = Vec3(x: maxX, y: maxY, z: minZ)
        let b3 = Vec3(x: minX, y: maxY, z: minZ)

        let t0 = Vec3(x: minX + topTaperX + rearSlope, y: minY + topTaperY, z: maxZ)
        let t1 = Vec3(x: maxX - topTaperX - frontSlope, y: minY + topTaperY, z: maxZ)
        let t2 = Vec3(x: maxX - topTaperX - frontSlope, y: maxY - topTaperY, z: maxZ)
        let t3 = Vec3(x: minX + topTaperX + rearSlope, y: maxY - topTaperY, z: maxZ)

        // Left (-Y), Right (+Y), Front (+X), Rear (-X), Top (+Z)
        faces.append(Face(pts: [b0, b1, t1, t0], baseColor: sideColor, stroke: stroke))
        faces.append(Face(pts: [b2, b3, t3, t2], baseColor: sideColor, stroke: stroke))
        faces.append(Face(pts: [b1, b2, t2, t1], baseColor: frontColor ?? sideColor, stroke: stroke))
        faces.append(Face(pts: [b3, b0, t0, t3], baseColor: backColor ?? sideColor, stroke: stroke))
        faces.append(Face(pts: [t0, t1, t2, t3], baseColor: topColor, specular: 0.14, stroke: stroke))
    }

    private static func addStripe(
        _ faces: inout [Face],
        minX: CGFloat, maxX: CGFloat,
        y: CGFloat, minZ: CGFloat, maxZ: CGFloat,
        color: (CGFloat, CGFloat, CGFloat, CGFloat),
        unlit: Bool = false
    ) {
        let off: CGFloat = y < 0 ? -0.14 : 0.14
        let pts = y < 0
            ? [Vec3(x: minX, y: y + off, z: minZ), Vec3(x: maxX, y: y + off, z: minZ), Vec3(x: maxX, y: y + off, z: maxZ), Vec3(x: minX, y: y + off, z: maxZ)]
            : [Vec3(x: maxX, y: y + off, z: minZ), Vec3(x: minX, y: y + off, z: minZ), Vec3(x: minX, y: y + off, z: maxZ), Vec3(x: maxX, y: y + off, z: maxZ)]
        faces.append(Face(pts: pts, baseColor: color, stroke: nil, unlit: unlit))
    }

    private static func addWheel(_ faces: inout [Face], x: CGFloat, y: CGFloat, r: CGFloat, width: CGFloat) {
        let dark = (CGFloat(0.06), CGFloat(0.07), CGFloat(0.10), CGFloat(1.0))
        let rim = (CGFloat(0.72), CGFloat(0.76), CGFloat(0.82), CGFloat(1.0))
        let y0 = y < 0 ? y - width : y
        let y1 = y < 0 ? y : y + width
        addBox(&faces, minX: x - r, maxX: x + r, minY: y0, maxY: y1, minZ: 0.0, maxZ: r * 1.85,
               topColor: dark, sideColor: dark, stroke: nil)
        let ry = y < 0 ? y0 - 0.10 : y1 + 0.10
        let hr = r * 0.48
        addStripe(&faces, minX: x - hr, maxX: x + hr, y: ry, minZ: r * 0.45, maxZ: r * 1.40, color: rim, unlit: true)
    }

    private static func addHeadTailLights(
        _ faces: inout [Face],
        frontX: CGFloat, rearX: CGFloat,
        spanY: CGFloat, z0: CGFloat, z1: CGFloat,
        headColor: (CGFloat, CGFloat, CGFloat, CGFloat) = (1.0, 0.98, 0.86, 1.0),
        tailColor: (CGFloat, CGFloat, CGFloat, CGFloat) = (0.98, 0.22, 0.24, 1.0),
        fullTailBar: Bool = false
    ) {
        for sy in [CGFloat(-1), CGFloat(1)] {
            let yA = sy < 0 ? -spanY : spanY - 3.6
            let yB = sy < 0 ? -spanY + 3.6 : spanY
            faces.append(Face(pts: [
                Vec3(x: frontX + 0.18, y: yA, z: z0),
                Vec3(x: frontX + 0.18, y: yB, z: z0),
                Vec3(x: frontX + 0.18, y: yB, z: z1),
                Vec3(x: frontX + 0.18, y: yA, z: z1)
            ], baseColor: headColor, stroke: nil, unlit: true))
        }
        if fullTailBar {
            faces.append(Face(pts: [
                Vec3(x: rearX - 0.18, y: -spanY, z: z0),
                Vec3(x: rearX - 0.18, y: spanY, z: z0),
                Vec3(x: rearX - 0.18, y: spanY, z: z1),
                Vec3(x: rearX - 0.18, y: -spanY, z: z1)
            ], baseColor: tailColor, stroke: nil, unlit: true))
        } else {
            for sy in [CGFloat(-1), CGFloat(1)] {
                let yA = sy < 0 ? -spanY : spanY - 3.8
                let yB = sy < 0 ? -spanY + 3.8 : spanY
                faces.append(Face(pts: [
                    Vec3(x: rearX - 0.18, y: yA, z: z0),
                    Vec3(x: rearX - 0.18, y: yB, z: z0),
                    Vec3(x: rearX - 0.18, y: yB, z: z1),
                    Vec3(x: rearX - 0.18, y: yA, z: z1)
                ], baseColor: tailColor, stroke: nil, unlit: true))
            }
        }
    }

    private static func drawVehicle(cg: CGContext, kind: Vehicle25DKind, center: CGPoint, skHeading: CGFloat) {
        let c = cos(skHeading)
        let s = sin(skHeading)

        // Note: UIKit Y grows DOWNWARD, so subtract wy and up from center.y
        func project(_ v: Vec3) -> CGPoint {
            let wx = v.x * c + v.y * s
            let wy = v.x * s - v.y * c
            return CGPoint(x: center.x + wx, y: center.y - wy * isoPitchY - v.z * isoHeightScale)
        }

        // Ground-locked ambient occlusion shadow (stays beneath chassis regardless of heading!)
        let (shadowL, shadowW): (CGFloat, CGFloat) = {
            switch kind {
            case .policeCruiser, .yellowTaxi, .allyCoupe: return (25.0, 12.2)
            case .policeMoto: return (18.5, 7.6)
            case .metroLeadCab, .metroMidCar: return (25.0, 12.8)
            case .ferryVessel: return (28.0, 13.5)
            case .brtBus: return (27.0, 12.4)
            case .civilianCar: return (20.0, 10.6)
            }
        }()
        let shadowPath = CGMutablePath()
        let shadowSteps = 18
        for i in 0..<shadowSteps {
            let ang = (CGFloat(i) / CGFloat(shadowSteps)) * .pi * 2.0
            let sp = project(Vec3(x: cos(ang) * shadowL, y: sin(ang) * shadowW, z: -0.6))
            let pt = CGPoint(x: sp.x + 1.8, y: sp.y + 3.6)
            if i == 0 { shadowPath.move(to: pt) } else { shadowPath.addLine(to: pt) }
        }
        shadowPath.closeSubpath()
        cg.setFillColor(UIColor.black.withAlphaComponent(0.46).cgColor)
        cg.addPath(shadowPath)
        cg.fillPath()

        var faces: [Face] = []
        switch kind {
        case .policeCruiser:
            let white = (CGFloat(0.95), CGFloat(0.97), CGFloat(0.99), CGFloat(1.0))
            let whiteSide = (CGFloat(0.84), CGFloat(0.88), CGFloat(0.94), CGFloat(1.0))
            let navy = (CGFloat(0.11), CGFloat(0.31), CGFloat(0.76), CGFloat(1.0))
            let gold = (CGFloat(0.98), CGFloat(0.80), CGFloat(0.12), CGFloat(1.0))
            let glass = (CGFloat(0.08), CGFloat(0.15), CGFloat(0.28), CGFloat(0.98))
            let bumper = (CGFloat(0.16), CGFloat(0.20), CGFloat(0.28), CGFloat(1.0))

            for wx in [CGFloat(-12.5), CGFloat(12.5)] {
                addWheel(&faces, x: wx, y: -9.8, r: 3.6, width: 1.4)
                addWheel(&faces, x: wx, y: 9.8, r: 3.6, width: 1.4)
            }
            // Lower chassis + sculpted hood/trunk
            addBox(&faces, minX: -21.0, maxX: 21.0, minY: -9.8, maxY: 9.8, minZ: 1.8, maxZ: 8.8,
                   topColor: white, sideColor: whiteSide, frontColor: whiteSide, backColor: whiteSide,
                   frontSlope: 1.2, rearSlope: 0.9)
            // Dark front & rear bumpers
            addBox(&faces, minX: 19.6, maxX: 21.8, minY: -9.6, maxY: 9.6, minZ: 1.5, maxZ: 4.5,
                   topColor: bumper, sideColor: bumper, stroke: nil)
            addBox(&faces, minX: -21.8, maxX: -19.6, minY: -9.6, maxY: 9.6, minZ: 1.5, maxZ: 4.6,
                   topColor: bumper, sideColor: bumper, stroke: nil)
            // Korean Police Royal Blue side doors + gold stripe + hood badge stripe
            addStripe(&faces, minX: -11.5, maxX: 10.5, y: -9.8, minZ: 3.4, maxZ: 7.4, color: navy)
            addStripe(&faces, minX: -11.5, maxX: 10.5, y: 9.8, minZ: 3.4, maxZ: 7.4, color: navy)
            addStripe(&faces, minX: -11.5, maxX: 10.5, y: -9.9, minZ: 7.3, maxZ: 8.1, color: gold, unlit: true)
            addStripe(&faces, minX: -11.5, maxX: 10.5, y: 9.9, minZ: 7.3, maxZ: 8.1, color: gold, unlit: true)
            faces.append(Face(pts: [Vec3(x: 11.2, y: -5.4, z: 8.95), Vec3(x: 18.8, y: -4.2, z: 8.95), Vec3(x: 18.8, y: 4.2, z: 8.95), Vec3(x: 11.2, y: 5.4, z: 8.95)], baseColor: navy, stroke: nil))
            // Greenhouse cabin with sloped front & rear glass
            addBox(&faces, minX: -12.4, maxX: 8.8, minY: -8.2, maxY: 8.2, minZ: 8.7, maxZ: 14.8,
                   topColor: white, sideColor: glass, frontColor: glass, backColor: glass,
                   topTaperY: 1.1, frontSlope: 3.6, rearSlope: 2.8)
            // Elevated roof LED lightbar (Red left / Blue right)
            addBox(&faces, minX: -2.6, maxX: 1.4, minY: -6.2, maxY: 0.0, minZ: 14.8, maxZ: 17.6,
                   topColor: (1.0, 0.20, 0.24, 1.0), sideColor: (0.95, 0.14, 0.18, 1.0), stroke: (0.08, 0.10, 0.15, 0.8))
            addBox(&faces, minX: -2.6, maxX: 1.4, minY: 0.0, maxY: 6.2, minZ: 14.8, maxZ: 17.6,
                   topColor: (0.20, 0.62, 1.0, 1.0), sideColor: (0.14, 0.48, 0.96, 1.0), stroke: (0.08, 0.10, 0.15, 0.8))
            addHeadTailLights(&faces, frontX: 21.0, rearX: -21.0, spanY: 8.2, z0: 5.2, z1: 7.4)

        case .yellowTaxi:
            let taxiTop = (CGFloat(0.99), CGFloat(0.82), CGFloat(0.14), CGFloat(1.0))
            let taxiSide = (CGFloat(0.90), CGFloat(0.68), CGFloat(0.06), CGFloat(1.0))
            let glass = (CGFloat(0.09), CGFloat(0.14), CGFloat(0.24), CGFloat(0.98))
            let dark = (CGFloat(0.08), CGFloat(0.10), CGFloat(0.14), CGFloat(1.0))
            for wx in [CGFloat(-11.8), CGFloat(11.8)] {
                addWheel(&faces, x: wx, y: -9.4, r: 3.4, width: 1.3)
                addWheel(&faces, x: wx, y: 9.4, r: 3.4, width: 1.3)
            }
            addBox(&faces, minX: -20.0, maxX: 20.0, minY: -9.4, maxY: 9.4, minZ: 1.8, maxZ: 8.6,
                   topColor: taxiTop, sideColor: taxiSide, frontSlope: 1.2, rearSlope: 1.0)
            // Classic checkered door stripe
            for i in 0..<5 {
                let cx = CGFloat(-9.5 + Double(i) * 4.2)
                let col = (i % 2 == 0) ? dark : (0.98, 0.98, 0.98, 1.0)
                addStripe(&faces, minX: cx, maxX: cx + 3.8, y: -9.4, minZ: 4.5, maxZ: 6.4, color: col, unlit: true)
                addStripe(&faces, minX: cx, maxX: cx + 3.8, y: 9.4, minZ: 4.5, maxZ: 6.4, color: col, unlit: true)
            }
            addBox(&faces, minX: -11.5, maxX: 8.2, minY: -7.9, maxY: 7.9, minZ: 8.5, maxZ: 14.5,
                   topColor: taxiTop, sideColor: glass, frontColor: glass, backColor: glass,
                   topTaperY: 1.1, frontSlope: 3.4, rearSlope: 2.6)
            // Illuminated yellow TAXI lantern cap
            addBox(&faces, minX: -2.6, maxX: 1.8, minY: -4.2, maxY: 4.2, minZ: 14.5, maxZ: 17.5,
                   topColor: (1.0, 0.96, 0.65, 1.0), sideColor: (0.99, 0.90, 0.42, 1.0), stroke: (0.55, 0.25, 0.04, 0.9))
            addHeadTailLights(&faces, frontX: 20.0, rearX: -20.0, spanY: 7.8, z0: 5.0, z1: 7.2)

        case .allyCoupe:
            let obsTop = (CGFloat(0.18), CGFloat(0.20), CGFloat(0.26), CGFloat(1.0))
            let obsSide = (CGFloat(0.10), CGFloat(0.11), CGFloat(0.16), CGFloat(1.0))
            let crimson = (CGFloat(0.92), CGFloat(0.16), CGFloat(0.22), CGFloat(1.0))
            let amber = (CGFloat(0.98), CGFloat(0.68), CGFloat(0.14), CGFloat(1.0))
            let glass = (CGFloat(0.05), CGFloat(0.08), CGFloat(0.14), CGFloat(0.98))
            for wx in [CGFloat(-13.2), CGFloat(13.2)] {
                addWheel(&faces, x: wx, y: -10.4, r: 3.8, width: 1.6)
                addWheel(&faces, x: wx, y: 10.4, r: 3.8, width: 1.6)
            }
            addBox(&faces, minX: -22.2, maxX: 22.0, minY: -10.4, maxY: 10.4, minZ: 1.6, maxZ: 7.8,
                   topColor: obsTop, sideColor: obsSide, stroke: (0.96, 0.62, 0.14, 0.42), frontSlope: 2.2, rearSlope: 1.2)
            // Center racing crimson stripe
            faces.append(Face(pts: [Vec3(x: -20.5, y: -2.0, z: 7.95), Vec3(x: 19.8, y: -2.0, z: 7.95), Vec3(x: 19.8, y: 2.0, z: 7.95), Vec3(x: -20.5, y: 2.0, z: 7.95)], baseColor: crimson, stroke: nil, unlit: true))
            // Low fastback cabin
            addBox(&faces, minX: -12.8, maxX: 7.0, minY: -8.0, maxY: 8.0, minZ: 7.7, maxZ: 12.8,
                   topColor: obsTop, sideColor: glass, frontColor: glass, backColor: glass,
                   topTaperY: 1.4, frontSlope: 4.5, rearSlope: 5.5)
            // Rear aero spoiler wing
            addBox(&faces, minX: -22.0, maxX: -18.5, minY: -9.8, maxY: 9.8, minZ: 9.2, maxZ: 10.6,
                   topColor: crimson, sideColor: obsSide, stroke: amber)
            addHeadTailLights(&faces, frontX: 22.0, rearX: -22.2, spanY: 8.8, z0: 4.4, z1: 6.4,
                              headColor: (1.0, 0.90, 0.56, 1.0), tailColor: (1.0, 0.18, 0.22, 1.0), fullTailBar: true)

        case .policeMoto:
            let white = (CGFloat(0.96), CGFloat(0.98), CGFloat(1.0), CGFloat(1.0))
            let navy = (CGFloat(0.11), CGFloat(0.32), CGFloat(0.80), CGFloat(1.0))
            let tire = (CGFloat(0.06), CGFloat(0.07), CGFloat(0.10), CGFloat(1.0))
            let rider = (CGFloat(0.12), CGFloat(0.19), CGFloat(0.36), CGFloat(1.0))
            let neon = (CGFloat(0.28), CGFloat(0.86), CGFloat(1.0), CGFloat(1.0))
            // Front & rear tires
            addBox(&faces, minX: 7.8, maxX: 16.5, minY: -2.0, maxY: 2.0, minZ: 0.0, maxZ: 6.8, topColor: tire, sideColor: tire, stroke: nil)
            addBox(&faces, minX: -16.2, maxX: -7.5, minY: -2.2, maxY: 2.2, minZ: 0.0, maxZ: 6.8, topColor: tire, sideColor: tire, stroke: nil)
            // Fairing body & twin panniers
            addBox(&faces, minX: -11.5, maxX: 12.8, minY: -4.2, maxY: 4.2, minZ: 3.4, maxZ: 10.6,
                   topColor: white, sideColor: navy, frontColor: white, frontSlope: 2.8)
            addBox(&faces, minX: -14.8, maxX: -5.2, minY: -6.2, maxY: -3.6, minZ: 4.0, maxZ: 9.2, topColor: white, sideColor: white)
            addBox(&faces, minX: -14.8, maxX: -5.2, minY: 3.6, maxY: 6.2, minZ: 4.0, maxZ: 9.2, topColor: white, sideColor: white)
            // Rider torso + high-vis helmet + rear strobe
            addBox(&faces, minX: -6.0, maxX: 3.0, minY: -4.6, maxY: 4.6, minZ: 10.2, maxZ: 16.5,
                   topColor: neon, sideColor: rider, topTaperY: 0.8)
            addBox(&faces, minX: -3.2, maxX: 2.8, minY: -3.2, maxY: 3.2, minZ: 16.4, maxZ: 21.8,
                   topColor: white, sideColor: white, topTaperX: 0.7, topTaperY: 0.7)
            // Rear red/blue patrol strobe pole
            addBox(&faces, minX: -15.4, maxX: -13.0, minY: -2.6, maxY: 0.0, minZ: 11.2, maxZ: 15.0,
                   topColor: (1.0, 0.22, 0.24, 1.0), sideColor: (1.0, 0.22, 0.24, 1.0), stroke: nil)
            addBox(&faces, minX: -15.4, maxX: -13.0, minY: 0.0, maxY: 2.6, minZ: 11.2, maxZ: 15.0,
                   topColor: (0.24, 0.62, 1.0, 1.0), sideColor: (0.24, 0.62, 1.0, 1.0), stroke: nil)

        case .metroLeadCab, .metroMidCar:
            let isLead = (kind == .metroLeadCab)
            let silverTop = (CGFloat(0.88), CGFloat(0.92), CGFloat(0.96), CGFloat(1.0))
            let silverSide = (CGFloat(0.70), CGFloat(0.76), CGFloat(0.84), CGFloat(1.0))
            let bogie = (CGFloat(0.10), CGFloat(0.13), CGFloat(0.19), CGFloat(1.0))
            let livery = (CGFloat(0.10), CGFloat(0.76), CGFloat(0.58), CGFloat(1.0)) // Emerald-teal transit band (tinted by line!)
            let winGlow = (CGFloat(0.99), CGFloat(0.92), CGFloat(0.56), CGFloat(1.0))
            let acPod = (CGFloat(0.58), CGFloat(0.64), CGFloat(0.72), CGFloat(1.0))
            let glass = (CGFloat(0.06), CGFloat(0.10), CGFloat(0.18), CGFloat(1.0))

            // Dark undercarriage bogies
            addBox(&faces, minX: -18.5, maxX: -8.5, minY: -8.4, maxY: 8.4, minZ: 0.0, maxZ: 2.8, topColor: bogie, sideColor: bogie, stroke: nil)
            addBox(&faces, minX: 8.5, maxX: 18.5, minY: -8.4, maxY: 8.4, minZ: 0.0, maxZ: 2.8, topColor: bogie, sideColor: bogie, stroke: nil)

            // Main sculpted stainless steel railcar body
            addBox(&faces, minX: -21.0, maxX: isLead ? 22.8 : 21.0, minY: -9.8, maxY: 9.8, minZ: 2.6, maxZ: 15.6,
                   topColor: silverTop, sideColor: silverSide,
                   frontColor: isLead ? glass : bogie,
                   backColor: bogie,
                   topTaperY: 0.9,
                   frontSlope: isLead ? 5.2 : 0.0)

            // Signature horizontal livery ribbon on both sides
            addStripe(&faces, minX: -20.2, maxX: isLead ? 18.5 : 20.2, y: -9.8, minZ: 4.8, maxZ: 7.4, color: livery, unlit: true)
            addStripe(&faces, minX: -20.2, maxX: isLead ? 18.5 : 20.2, y: 9.8, minZ: 4.8, maxZ: 7.4, color: livery, unlit: true)

            // Illuminated passenger side windows
            let winXs: [CGFloat] = isLead ? [-16.5, -8.5, -0.5, 7.5] : [-15.8, -7.8, 0.2, 8.2, 14.2]
            for wx in winXs {
                addStripe(&faces, minX: wx, maxX: wx + 5.2, y: -9.85, minZ: 9.0, maxZ: 13.0, color: winGlow, unlit: true)
                addStripe(&faces, minX: wx, maxX: wx + 5.2, y: 9.85, minZ: 9.0, maxZ: 13.0, color: winGlow, unlit: true)
            }

            // Roof HVAC units (+ pantograph frame on mid car)
            for ax in [CGFloat(-10.5), CGFloat(6.5)] {
                addBox(&faces, minX: ax - 4.4, maxX: ax + 4.4, minY: -4.8, maxY: 4.8, minZ: 15.6, maxZ: 17.8,
                       topColor: acPod, sideColor: silverSide)
            }
            if !isLead {
                addBox(&faces, minX: -2.6, maxX: 2.6, minY: -6.0, maxY: 6.0, minZ: 17.8, maxZ: 19.6,
                       topColor: (0.28, 0.34, 0.42, 1.0), sideColor: (0.58, 0.65, 0.74, 1.0))
            }
            if isLead {
                addHeadTailLights(&faces, frontX: 22.8, rearX: -21.0, spanY: 7.2, z0: 4.4, z1: 6.4)
            }

        case .ferryVessel:
            let hullWhite = (CGFloat(0.95), CGFloat(0.98), CGFloat(1.0), CGFloat(1.0))
            let hullRed = (CGFloat(0.08), CGFloat(0.42), CGFloat(0.76), CGFloat(1.0))
            let deck = (CGFloat(0.76), CGFloat(0.84), CGFloat(0.92), CGFloat(1.0))
            let glass = (CGFloat(0.08), CGFloat(0.18), CGFloat(0.32), CGFloat(1.0))
            // Lower hull tapering sharply toward bow (+X)
            addBox(&faces, minX: -24.0, maxX: 25.0, minY: -10.8, maxY: 10.8, minZ: 0.4, maxZ: 6.2,
                   topColor: deck, sideColor: hullRed, frontColor: hullWhite, topTaperY: 0.8, frontSlope: 7.5)
            // White upper passenger superstructure
            addBox(&faces, minX: -16.5, maxX: 11.5, minY: -8.6, maxY: 8.6, minZ: 6.2, maxZ: 13.0,
                   topColor: hullWhite, sideColor: hullWhite, frontColor: glass, frontSlope: 2.2)
            // Wheelhouse bridge + radar mast
            addBox(&faces, minX: -5.5, maxX: 6.8, minY: -6.4, maxY: 6.4, minZ: 13.0, maxZ: 18.2,
                   topColor: hullWhite, sideColor: glass, frontColor: glass)
            addBox(&faces, minX: -1.6, maxX: 1.4, minY: -1.4, maxY: 1.4, minZ: 18.2, maxZ: 22.8,
                   topColor: (0.98, 0.72, 0.14, 1.0), sideColor: hullWhite, stroke: nil)

        case .brtBus:
            let bodyTop = (CGFloat(0.96), CGFloat(0.98), CGFloat(1.0), CGFloat(1.0))
            let emerald = (CGFloat(0.06), CGFloat(0.68), CGFloat(0.52), CGFloat(1.0))
            let glass = (CGFloat(0.07), CGFloat(0.12), CGFloat(0.20), CGFloat(1.0))
            for wx in [CGFloat(-14.5), CGFloat(13.5)] {
                addWheel(&faces, x: wx, y: -9.8, r: 3.6, width: 1.4)
                addWheel(&faces, x: wx, y: 9.8, r: 3.6, width: 1.4)
            }
            addBox(&faces, minX: -23.5, maxX: 23.5, minY: -9.6, maxY: 9.6, minZ: 2.0, maxZ: 15.8,
                   topColor: bodyTop, sideColor: emerald, frontColor: glass, backColor: emerald, frontSlope: 1.2)
            addStripe(&faces, minX: -19.5, maxX: 19.5, y: -9.65, minZ: 8.6, maxZ: 13.4, color: glass)
            addStripe(&faces, minX: -19.5, maxX: 19.5, y: 9.65, minZ: 8.6, maxZ: 13.4, color: glass)
            addBox(&faces, minX: -8.0, maxX: 8.0, minY: -4.6, maxY: 4.6, minZ: 15.8, maxZ: 17.8, topColor: (0.82, 0.87, 0.92, 1.0), sideColor: emerald)
            addHeadTailLights(&faces, frontX: 23.5, rearX: -23.5, spanY: 8.0, z0: 4.2, z1: 6.4)

        case .civilianCar:
            let top = (CGFloat(0.82), CGFloat(0.86), CGFloat(0.92), CGFloat(1.0))
            let side = (CGFloat(0.62), CGFloat(0.68), CGFloat(0.76), CGFloat(1.0))
            let glass = (CGFloat(0.12), CGFloat(0.18), CGFloat(0.28), CGFloat(1.0))
            addBox(&faces, minX: -16.5, maxX: 16.5, minY: -8.0, maxY: 8.0, minZ: 1.5, maxZ: 7.4,
                   topColor: top, sideColor: side, frontSlope: 1.0, rearSlope: 1.0)
            addBox(&faces, minX: -9.0, maxX: 6.5, minY: -6.8, maxY: 6.8, minZ: 7.4, maxZ: 12.6,
                   topColor: top, sideColor: glass, frontColor: glass, backColor: glass, topTaperY: 1.0, frontSlope: 2.8, rearSlope: 2.2)
            addHeadTailLights(&faces, frontX: 16.5, rearX: -16.5, spanY: 6.8, z0: 4.4, z1: 6.4)
        }

        // Key light from upper-left (-0.55, -0.45, +0.70) normalized
        let lx: CGFloat = -0.555, ly: CGFloat = -0.454, lz: CGFloat = 0.698

        // Painter's depth sort using centroid view depth (smaller wy means farther back in +Y screen space; z breaks ties)
        let sorted = faces.compactMap { face -> (depth: CGFloat, shade: CGFloat, poly: [CGPoint], face: Face)? in
            guard face.pts.count >= 3 else { return nil }
            let a = face.pts[0], b = face.pts[1], d = face.pts[2]
            let ux = b.x - a.x, uy = b.y - a.y, uz = b.z - a.z
            let vx = d.x - a.x, vy = d.y - a.y, vz = d.z - a.z
            let nx = uy * vz - uz * vy
            let ny = uz * vx - ux * vz
            let nz = ux * vy - uy * vx
            let nLen = max(sqrt(nx * nx + ny * ny + nz * nz), 0.0001)
            let unx = nx / nLen, uny = ny / nLen, unz = nz / nLen

            // Compute average world position for painter depth
            var avgX: CGFloat = 0, avgY: CGFloat = 0, avgZ: CGFloat = 0
            for p in face.pts { avgX += p.x; avgY += p.y; avgZ += p.z }
            let inv = 1.0 / CGFloat(face.pts.count)
            avgX *= inv; avgY *= inv; avgZ *= inv

            let worldDepthY = avgX * s - avgY * c // larger = closer to viewer's bottom edge
            let depth = -worldDepthY + avgZ * 0.42
            // Backface check relative to viewer vector `(sin, -cos, 1.25)` rotated into vehicle frame
            let dotLight = max(0.0, unx * lx + uny * ly + unz * lz)
            let shade = face.unlit ? 1.0 : (0.58 + 0.48 * dotLight + (unz > 0.5 ? face.specular : 0.0))
            let poly = face.pts.map(project)
            return (depth, shade, poly, face)
        }.sorted { $0.depth < $1.depth }

        for item in sorted {
            let path = CGMutablePath()
            path.move(to: item.poly[0])
            for p in item.poly.dropFirst() { path.addLine(to: p) }
            path.closeSubpath()

            let (r, g, b, a) = item.face.baseColor
            cg.setFillColor(UIColor(
                red: min(1.0, r * item.shade),
                green: min(1.0, g * item.shade),
                blue: min(1.0, b * item.shade),
                alpha: a
            ).cgColor)
            cg.addPath(path)
            cg.fillPath()

            if let (sr, sg, sb, sa) = item.face.stroke {
                cg.setStrokeColor(UIColor(red: sr, green: sg, blue: sb, alpha: sa).cgColor)
                cg.setLineWidth(item.face.strokeWidth)
                cg.setLineJoin(.round)
                cg.addPath(path)
                cg.strokePath()
            }
        }
    }
}
