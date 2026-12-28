import Foundation
import CoreGraphics
import CoreImage
import ImageIO
import UniformTypeIdentifiers

// MARK: - Deterministic PRNG

struct SeededRNG {
    var state: UInt64
    init(seed: UInt64) { self.state = seed == 0 ? 0x9E3779B97F4A7C15 : seed }
    mutating func nextUInt64() -> UInt64 {
        state &+= 0x9E3779B97F4A7C15
        var z = state
        z = (z ^ (z >> 30)) &* 0xBF58476D1CE4E5B9
        z = (z ^ (z >> 27)) &* 0x94D049BB133111EB
        return z ^ (z >> 31)
    }
    mutating func next() -> CGFloat {
        CGFloat(nextUInt64() >> 11) / CGFloat(1 << 53)
    }
    mutating func range(_ a: CGFloat, _ b: CGFloat) -> CGFloat {
        a + (b - a) * next()
    }
    mutating func chance(_ p: CGFloat) -> Bool { next() < p }
}

// MARK: - Paths & Helpers

let rootURL = URL(fileURLWithPath: "/Users/u_mo_c/Documents/BOKKI Train")
let facilityMapURL = rootURL.appendingPathComponent("prototypes/dispatch/Sources/Assets.xcassets/FacilityMap.imageset/FacilityMap.png")
let facilitiesJSONURL = rootURL.appendingPathComponent("prototypes/dispatch/Sources/Assets.xcassets/Facilities.dataset/list.json")
let outDir = rootURL.appendingPathComponent("GagaGaga/App/Resources/Maps")

let srgb = CGColorSpace(name: CGColorSpace.sRGB)!
let ciContext = CIContext(options: [.workingColorSpace: srgb, .outputColorSpace: srgb])

func rgba(_ hex: UInt32, _ a: CGFloat = 1.0) -> CGColor {
    let r = CGFloat((hex >> 16) & 0xFF) / 255.0
    let g = CGFloat((hex >> 8) & 0xFF) / 255.0
    let b = CGFloat(hex & 0xFF) / 255.0
    return CGColor(colorSpace: srgb, components: [r, g, b, a])!
}

func makeContext(w: Int, h: Int) -> CGContext {
    let ctx = CGContext(
        data: nil,
        width: w,
        height: h,
        bitsPerComponent: 8,
        bytesPerRow: w * 4,
        space: srgb,
        bitmapInfo: CGImageAlphaInfo.premultipliedLast.rawValue
    )!
    ctx.setAllowsAntialiasing(true)
    ctx.setShouldAntialias(true)
    ctx.interpolationQuality = .high
    // Flip to top-left origin so drawing matches UIKit / normalized map coords intuitively
    ctx.translateBy(x: 0, y: CGFloat(h))
    ctx.scaleBy(x: 1, y: -1)
    return ctx
}

func saveJPEG(_ image: CGImage, to url: URL, quality: CGFloat = 0.88) {
    let dest = CGImageDestinationCreateWithURL(url as CFURL, UTType.jpeg.identifier as CFString, 1, nil)!
    let opts: [CFString: Any] = [kCGImageDestinationLossyCompressionQuality: quality]
    CGImageDestinationAddImage(dest, image, opts as CFDictionary)
    guard CGImageDestinationFinalize(dest) else { fatalError("Failed saving JPEG \(url.path)") }
}

func savePNG(_ image: CGImage, to url: URL) {
    let dest = CGImageDestinationCreateWithURL(url as CFURL, UTType.png.identifier as CFString, 1, nil)!
    CGImageDestinationAddImage(dest, image, nil)
    guard CGImageDestinationFinalize(dest) else { fatalError("Failed saving PNG \(url.path)") }
}

func fileSizeKB(_ url: URL) -> Double {
    let attrs = try! FileManager.default.attributesOfItem(atPath: url.path)
    return Double((attrs[.size] as? NSNumber)?.int64Value ?? 0) / 1024.0
}

func drawRadialGlow(_ ctx: CGContext, center: CGPoint, radius: CGFloat, hex: UInt32, alpha: CGFloat, coreAlpha: CGFloat? = nil) {
    let c0 = rgba(hex, coreAlpha ?? alpha)
    let c1 = rgba(hex, alpha * 0.45)
    let c2 = rgba(hex, alpha * 0.14)
    let c3 = rgba(hex, 0.0)
    let grad = CGGradient(colorsSpace: srgb, colors: [c0, c1, c2, c3] as CFArray, locations: [0.0, 0.25, 0.62, 1.0])!
    ctx.saveGState()
    ctx.drawRadialGradient(grad, startCenter: center, startRadius: 0, endCenter: center, endRadius: radius, options: [.drawsAfterEndLocation])
    ctx.restoreGState()
}

func drawEllipticalGlow(_ ctx: CGContext, center: CGPoint, rx: CGFloat, ry: CGFloat, angle: CGFloat = 0, hex: UInt32, alpha: CGFloat) {
    ctx.saveGState()
    ctx.translateBy(x: center.x, y: center.y)
    ctx.rotate(by: angle)
    ctx.scaleBy(x: 1.0, y: ry / max(0.001, rx))
    drawRadialGlow(ctx, center: .zero, radius: rx, hex: hex, alpha: alpha)
    ctx.restoreGState()
}

func drawLineGlow(_ ctx: CGContext, path: CGPath, width: CGFloat, hex: UInt32, alpha: CGFloat) {
    ctx.saveGState()
    ctx.setLineCap(.round)
    ctx.setLineJoin(.round)
    ctx.addPath(path)
    ctx.setStrokeColor(rgba(hex, alpha * 0.18))
    ctx.setLineWidth(width * 3.0)
    ctx.strokePath()
    ctx.addPath(path)
    ctx.setStrokeColor(rgba(hex, alpha * 0.38))
    ctx.setLineWidth(width * 1.4)
    ctx.strokePath()
    ctx.addPath(path)
    ctx.setStrokeColor(rgba(hex, alpha * 0.85))
    ctx.setLineWidth(max(1.2, width * 0.45))
    ctx.strokePath()
    ctx.restoreGState()
}

func addVignette(_ ctx: CGContext, w: CGFloat, h: CGFloat, strength: CGFloat = 0.56, tint: UInt32 = 0x070E1A) {
    let center = CGPoint(x: w * 0.5, y: h * 0.48)
    let outer = hypot(w, h) * 0.58
    let grad = CGGradient(
        colorsSpace: srgb,
        colors: [rgba(tint, 0.0), rgba(tint, strength * 0.25), rgba(tint, strength)] as CFArray,
        locations: [0.35, 0.72, 1.0]
    )!
    ctx.saveGState()
    ctx.drawRadialGradient(grad, startCenter: center, startRadius: 0, endCenter: center, endRadius: outer, options: [.drawsAfterEndLocation])
    ctx.restoreGState()
}

func addGrain(_ ctx: CGContext, w: Int, h: Int, seed: UInt64, strength: CGFloat = 0.038) {
    // Generate crisp tileable monochrome asphalt/paper noise image
    let tile = 256
    var pixels = [UInt8](repeating: 0, count: tile * tile * 4)
    var rng = SeededRNG(seed: seed)
    for i in 0..<(tile * tile) {
        let v = UInt8(rng.next() * 255.0)
        pixels[i * 4 + 0] = v
        pixels[i * 4 + 1] = v
        pixels[i * 4 + 2] = min(255, UInt8(min(255.0, Double(v) + 10.0)))
        pixels[i * 4 + 3] = 255
    }
    let data = Data(pixels)
    let provider = CGDataProvider(data: data as CFData)!
    let noiseImg = CGImage(
        width: tile, height: tile,
        bitsPerComponent: 8, bitsPerPixel: 32, bytesPerRow: tile * 4,
        space: srgb, bitmapInfo: CGBitmapInfo(rawValue: CGImageAlphaInfo.premultipliedLast.rawValue),
        provider: provider, decode: nil, shouldInterpolate: false, intent: .defaultIntent
    )!
    ctx.saveGState()
    ctx.setBlendMode(.overlay)
    ctx.setAlpha(strength)
    for yy in stride(from: 0, to: h, by: tile) {
        for xx in stride(from: 0, to: w, by: tile) {
            ctx.draw(noiseImg, in: CGRect(x: xx, y: yy, width: tile, height: tile))
        }
    }
    ctx.restoreGState()
}

// MARK: - Diorama Architectural Primitives

func drawIsoBuilding(
    _ ctx: CGContext,
    rect: CGRect,
    height: CGFloat,
    roofHex: UInt32,
    wallHex: UInt32,
    sideHex: UInt32,
    rng: inout SeededRNG,
    windowLitChance: CGFloat = 0.22,
    sawtooth: Bool = false
) {
    let dx: CGFloat = height * 0.42
    let dy: CGFloat = -height * 0.72
    let r = rect

    // Cast ground drop shadow toward bottom-right
    ctx.saveGState()
    ctx.setFillColor(rgba(0x060C16, 0.46))
    let shPath = CGMutablePath()
    shPath.move(to: CGPoint(x: r.minX + 3, y: r.maxY))
    shPath.addLine(to: CGPoint(x: r.maxX + height * 0.55, y: r.maxY + height * 0.35))
    shPath.addLine(to: CGPoint(x: r.maxX + height * 0.65, y: r.minY + height * 0.42))
    shPath.addLine(to: CGPoint(x: r.maxX, y: r.minY))
    shPath.closeSubpath()
    ctx.addPath(shPath)
    ctx.fillPath()
    ctx.restoreGState()

    // South wall face
    ctx.saveGState()
    let south = CGMutablePath()
    south.move(to: CGPoint(x: r.minX, y: r.maxY))
    south.addLine(to: CGPoint(x: r.maxX, y: r.maxY))
    south.addLine(to: CGPoint(x: r.maxX + dx, y: r.maxY + dy))
    south.addLine(to: CGPoint(x: r.minX + dx, y: r.maxY + dy))
    south.closeSubpath()
    ctx.addPath(south)
    ctx.setFillColor(rgba(wallHex))
    ctx.fillPath()

    // East wall face
    let east = CGMutablePath()
    east.move(to: CGPoint(x: r.maxX, y: r.minY))
    east.addLine(to: CGPoint(x: r.maxX, y: r.maxY))
    east.addLine(to: CGPoint(x: r.maxX + dx, y: r.maxY + dy))
    east.addLine(to: CGPoint(x: r.maxX + dx, y: r.minY + dy))
    east.closeSubpath()
    ctx.addPath(east)
    ctx.setFillColor(rgba(sideHex))
    ctx.fillPath()

    // Subtle micro windows on south wall
    let cols = max(1, Int(r.width / 8.5))
    let rows = max(1, Int(height / 8.0))
    for rr in 0..<rows {
        let fy = (CGFloat(rr) + 0.5) / CGFloat(rows)
        for cc in 0..<cols {
            let fx = (CGFloat(cc) + 0.5) / CGFloat(cols)
            if rng.chance(windowLitChance) {
                let wx = r.minX + r.width * fx + dx * fy - 1.3
                let wy = r.maxY + dy * fy - 1.0
                let isWarm = rng.chance(0.72)
                ctx.setFillColor(rgba(isWarm ? 0xD9A45A : 0x6BB6D9, rng.range(0.32, 0.72)))
                ctx.fill(CGRect(x: wx, y: wy, width: 2.6, height: 1.8))
            }
        }
    }

    // Elevated roof plane
    let roof = r.offsetBy(dx: dx, dy: dy)
    ctx.setFillColor(rgba(roofHex))
    ctx.fill(roof)

    // Parapet highlight edge
    ctx.setStrokeColor(rgba(0x88A8CC, 0.22))
    ctx.setLineWidth(1.0)
    ctx.stroke(roof.insetBy(dx: 0.5, dy: 0.5))

    // Rooftop architectural details
    if sawtooth {
        let ridges = max(2, Int(roof.width / 12))
        ctx.setStrokeColor(rgba(0x0D192B, 0.45))
        ctx.setLineWidth(1.4)
        for i in 1..<ridges {
            let x = roof.minX + roof.width * CGFloat(i) / CGFloat(ridges)
            ctx.move(to: CGPoint(x: x, y: roof.minY + 1))
            ctx.addLine(to: CGPoint(x: x, y: roof.maxY - 1))
        }
        ctx.strokePath()
    } else if roof.width > 18 && roof.height > 14 {
        // Subtle recessed rooftop court & HVAC units
        ctx.setFillColor(rgba(0x111E31, 0.35))
        ctx.fill(roof.insetBy(dx: 3.5, dy: 3.5))
        if rng.chance(0.65) {
            let ux = rng.range(roof.minX + 5, roof.maxX - 9)
            let uy = rng.range(roof.minY + 5, roof.maxY - 9)
            ctx.setFillColor(rgba(0x475E7A, 0.85))
            ctx.fill(CGRect(x: ux, y: uy, width: 5, height: 4))
            ctx.setFillColor(rgba(0x89A8C8, 0.35))
            ctx.fill(CGRect(x: ux, y: uy, width: 5, height: 1.3))
        }
    }
    ctx.restoreGState()
}

func drawTree(_ ctx: CGContext, at p: CGPoint, radius: CGFloat, rng: inout SeededRNG, mossHex: UInt32 = 0x1E3A36) {
    ctx.saveGState()
    // Shadow
    ctx.setFillColor(rgba(0x050B14, 0.38))
    ctx.fillEllipse(in: CGRect(x: p.x - radius * 0.7 + 3, y: p.y - radius * 0.5 + 4, width: radius * 1.9, height: radius * 1.6))
    // Base canopy
    ctx.setFillColor(rgba(mossHex, 0.94))
    ctx.fillEllipse(in: CGRect(x: p.x - radius, y: p.y - radius, width: radius * 2, height: radius * 1.85))
    // Highlight crown shifted top-left
    let hiHex: UInt32 = rng.chance(0.5) ? 0x2F544B : 0x2A4B44
    ctx.setFillColor(rgba(hiHex, 0.88))
    ctx.fillEllipse(in: CGRect(x: p.x - radius * 0.78, y: p.y - radius * 0.82, width: radius * 1.3, height: radius * 1.15))
    ctx.restoreGState()
}

func drawRoadStroke(_ ctx: CGContext, path: CGPath, width: CGFloat, asphalt: UInt32 = 0x1D2D42, curb: UInt32 = 0x2D425E, dashed: Bool = true, doubleLine: Bool = false) {
    ctx.saveGState()
    ctx.setLineCap(.round)
    ctx.setLineJoin(.round)
    // Outer curb / shoulder
    ctx.addPath(path)
    ctx.setStrokeColor(rgba(curb, 0.85))
    ctx.setLineWidth(width + 5)
    ctx.strokePath()
    // Asphalt bed
    ctx.addPath(path)
    ctx.setStrokeColor(rgba(asphalt))
    ctx.setLineWidth(width)
    ctx.strokePath()
    // Subtle wet sheen highlight
    ctx.addPath(path)
    ctx.setStrokeColor(rgba(0x3B5373, 0.18))
    ctx.setLineWidth(width * 0.65)
    ctx.strokePath()
    // Lane markings
    if doubleLine {
        ctx.addPath(path)
        ctx.setStrokeColor(rgba(0xC9A052, 0.28))
        ctx.setLineWidth(1.4)
        ctx.strokePath()
    } else if dashed {
        ctx.addPath(path)
        ctx.setStrokeColor(rgba(0x9FB6D4, 0.26))
        ctx.setLineWidth(1.3)
        ctx.setLineDash(phase: 0, lengths: [10, 9])
        ctx.strokePath()
    }
    ctx.restoreGState()
}

func drawBridge(_ ctx: CGContext, from a: CGPoint, to b: CGPoint, width: CGFloat, glowCtx: CGContext? = nil, lampHex: UInt32 = 0xFFB85C) {
    let p = CGMutablePath()
    p.move(to: a); p.addLine(to: b)
    ctx.saveGState()
    // Shadow on water (flush butt cap)
    ctx.translateBy(x: 7, y: 11)
    ctx.setLineCap(.butt)
    ctx.addPath(p)
    ctx.setStrokeColor(rgba(0x030812, 0.52))
    ctx.setLineWidth(width + 4)
    ctx.strokePath()
    ctx.restoreGState()

    // Flush bridge deck with concrete parapets
    ctx.saveGState()
    ctx.setLineCap(.butt)
    ctx.addPath(p)
    ctx.setStrokeColor(rgba(0x526E91, 0.96))
    ctx.setLineWidth(width + 6)
    ctx.strokePath()
    ctx.addPath(p)
    ctx.setStrokeColor(rgba(0x223348))
    ctx.setLineWidth(width)
    ctx.strokePath()
    ctx.addPath(p)
    ctx.setStrokeColor(rgba(0x9FB6D4, 0.30))
    ctx.setLineWidth(1.3)
    ctx.setLineDash(phase: 0, lengths: [10, 9])
    ctx.strokePath()
    ctx.restoreGState()

    // Lamp dots along bridge
    if let g = glowCtx {
        let steps = 6
        for i in 1..<steps {
            let t = CGFloat(i) / CGFloat(steps)
            let pt = CGPoint(x: a.x + (b.x - a.x) * t, y: a.y + (b.y - a.y) * t)
            drawRadialGlow(g, center: pt, radius: 26, hex: lampHex, alpha: 0.38, coreAlpha: 0.62)
        }
    }
}

func drawCrosswalk(_ ctx: CGContext, center: CGPoint, width: CGFloat, vertical: Bool) {
    ctx.saveGState()
    ctx.setFillColor(rgba(0xB9CAE0, 0.24))
    let stripes = 5
    let span = width * 0.72
    let step = span / CGFloat(stripes)
    for i in 0..<stripes {
        let offset = -span * 0.5 + (CGFloat(i) + 0.5) * step
        if vertical {
            ctx.fill(CGRect(x: center.x - 6, y: center.y + offset - 1.5, width: 12, height: 3))
        } else {
            ctx.fill(CGRect(x: center.x + offset - 1.5, y: center.y - 6, width: 3, height: 12))
        }
    }
    ctx.restoreGState()
}

func drawRiver(_ ctx: CGContext, path: CGPath, width: CGFloat, glowCtx: CGContext? = nil, shimmerHex: UInt32 = 0x3AC8E8) {
    ctx.saveGState()
    ctx.setLineCap(.round)
    ctx.setLineJoin(.round)
    // Concrete levee embankment
    ctx.addPath(path)
    ctx.setStrokeColor(rgba(0x2B3D52, 0.95))
    ctx.setLineWidth(width + 26)
    ctx.strokePath()
    // Grass bank strip
    ctx.addPath(path)
    ctx.setStrokeColor(rgba(0x183234, 0.92))
    ctx.setLineWidth(width + 14)
    ctx.strokePath()
    // Outer shallow water
    ctx.addPath(path)
    ctx.setStrokeColor(rgba(0x12384F))
    ctx.setLineWidth(width)
    ctx.strokePath()
    // Mid channel
    ctx.addPath(path)
    ctx.setStrokeColor(rgba(0x0D2C42))
    ctx.setLineWidth(width * 0.76)
    ctx.strokePath()
    // Deep center channel
    ctx.addPath(path)
    ctx.setStrokeColor(rgba(0x081E30))
    ctx.setLineWidth(width * 0.48)
    ctx.strokePath()

    // Delicate multi-strand water current ripples (no chunky pill dashes!)
    let rippleOffsets: [(CGFloat, CGFloat, CGFloat, CGFloat)] = [
        (-width * 0.24, 1.4, 28, 92),
        (0.0,           1.8, 44, 118),
        (width * 0.22,  1.2, 22, 86),
        (-width * 0.10, 1.1, 18, 68),
    ]
    for (idx, spec) in rippleOffsets.enumerated() {
        ctx.saveGState()
        ctx.translateBy(x: spec.0 * 0.35, y: spec.0)
        ctx.addPath(path)
        ctx.setStrokeColor(rgba(shimmerHex, idx == 1 ? 0.20 : 0.13))
        ctx.setLineWidth(spec.1)
        ctx.setLineDash(phase: CGFloat(idx) * 29.0, lengths: [spec.2, spec.3])
        ctx.strokePath()
        ctx.restoreGState()
    }
    ctx.restoreGState()

    if let g = glowCtx {
        g.saveGState()
        g.setLineCap(.round)
        g.setLineJoin(.round)
        g.addPath(path)
        g.setStrokeColor(rgba(shimmerHex, 0.09))
        g.setLineWidth(width * 0.92)
        g.strokePath()
        g.restoreGState()
    }
}

// MARK: - CH.01 Jung-gu (Graded FacilityMap.png + Exact Facility Glow Pools)

struct FacilityEntry: Decodable {
    let kind: String
    let name: String
    let x: CGFloat
    let y: CGFloat
    let dx: CGFloat
    let dy: CGFloat
}

func buildCH01JungGu() {
    guard let src = CGImageSourceCreateWithURL(facilityMapURL as CFURL, nil),
          let cg = CGImageSourceCreateImageAtIndex(src, 0, nil) else {
        fatalError("Cannot load FacilityMap.png")
    }
    let srcW = cg.width
    let srcH = cg.height
    let outW = 1600
    let outH = Int(round(Double(outW) * Double(srcH) / Double(srcW))) // exact aspect preserve (~949)

    // Grade using CoreImage chain for crisp K-Noir blue-hour (#182942) hierarchy
    var ci = CIImage(cgImage: cg)
    // Scale cleanly first
    let sx = CGFloat(outW) / CGFloat(srcW)
    let sy = CGFloat(outH) / CGFloat(srcH)
    ci = ci.transformed(by: CGAffineTransform(scaleX: sx, y: sy))

    // Desaturate to ~0.42, darken slightly, modest contrast lift
    let controls = CIFilter(name: "CIColorControls")!
    controls.setValue(ci, forKey: kCIInputImageKey)
    controls.setValue(0.42, forKey: kCIInputSaturationKey)
    controls.setValue(-0.12, forKey: kCIInputBrightnessKey)
    controls.setValue(1.08, forKey: kCIInputContrastKey)
    ci = controls.outputImage!

    // Lower exposure for L1/L2 road & marker contrast
    let exp = CIFilter(name: "CIExposureAdjust")!
    exp.setValue(ci, forKey: kCIInputImageKey)
    exp.setValue(-0.78, forKey: kCIInputEVKey)
    ci = exp.outputImage!

    // Subtle cool blue-hour tint matrix leaning toward #182942
    let matrix = CIFilter(name: "CIColorMatrix")!
    matrix.setValue(ci, forKey: kCIInputImageKey)
    matrix.setValue(CIVector(x: 0.72, y: 0, z: 0, w: 0), forKey: "inputRVector")
    matrix.setValue(CIVector(x: 0, y: 0.84, z: 0, w: 0), forKey: "inputGVector")
    matrix.setValue(CIVector(x: 0, y: 0, z: 1.12, w: 0), forKey: "inputBVector")
    matrix.setValue(CIVector(x: 0.032, y: 0.056, z: 0.115, w: 0), forKey: "inputBiasVector")
    ci = matrix.outputImage!

    // Crisp unsharp mask on miniature architecture
    let sharp = CIFilter(name: "CIUnsharpMask")!
    sharp.setValue(ci, forKey: kCIInputImageKey)
    sharp.setValue(1.1, forKey: kCIInputRadiusKey)
    sharp.setValue(0.38, forKey: kCIInputIntensityKey)
    ci = sharp.outputImage!

    let graded = ciContext.createCGImage(ci, from: CGRect(x: 0, y: 0, width: outW, height: outH))!

    // Composite vignette + fine film grain + subtle blue-hour shadow wash
    let baseCtx = makeContext(w: outW, h: outH)
    baseCtx.saveGState()
    // Flip back to draw bottom-up CGImage right-side up
    baseCtx.translateBy(x: 0, y: CGFloat(outH))
    baseCtx.scaleBy(x: 1, y: -1)
    baseCtx.draw(graded, in: CGRect(x: 0, y: 0, width: outW, height: outH))
    baseCtx.restoreGState()

    // Soft #182942 multiply veil to unify highlights
    baseCtx.saveGState()
    baseCtx.setBlendMode(.multiply)
    baseCtx.setFillColor(rgba(0x8AA6CE, 0.78))
    baseCtx.fill(CGRect(x: 0, y: 0, width: outW, height: outH))
    baseCtx.restoreGState()

    addVignette(baseCtx, w: CGFloat(outW), h: CGFloat(outH), strength: 0.56, tint: 0x0A1324)
    addGrain(baseCtx, w: outW, h: outH, seed: 101, strength: 0.042)

    let baseURL = outDir.appendingPathComponent("map_ch01_junggu_base.jpg")
    saveJPEG(baseCtx.makeImage()!, to: baseURL, quality: 0.88)

    // Transparent glow layer aligned to real 13 facilities via App.swift formula:
    // nx = (400 + x + dx) / 5600, ny = (y + dy - 105) / 3320
    let data = try! Data(contentsOf: facilitiesJSONURL)
    let facilities = try! JSONDecoder().decode([FacilityEntry].self, from: data)
    let glowCtx = makeContext(w: outW, h: outH)

    // Cyan shimmer pools along Sincheon river edge on right side
    for ry in stride(from: CGFloat(60), to: CGFloat(outH - 30), by: 110) {
        drawEllipticalGlow(glowCtx, center: CGPoint(x: CGFloat(outW) * 0.985, y: ry), rx: 46, ry: 95, hex: 0x35C9F2, alpha: 0.22)
    }

    let warmKinds: Set<String> = ["전통시장", "식당", "카페", "찜질방", "백화점", "주유소", "모텔"]
    for f in facilities {
        let nx = (400.0 + f.x + f.dx) / 5600.0
        let ny = (f.y + f.dy - 105.0) / 3320.0
        let pt = CGPoint(x: CGFloat(outW) * nx, y: CGFloat(outH) * ny)
        if warmKinds.contains(f.kind) {
            drawRadialGlow(glowCtx, center: pt, radius: 118, hex: 0xFFA63D, alpha: 0.44, coreAlpha: 0.68)
            drawRadialGlow(glowCtx, center: pt, radius: 42, hex: 0xFFE29A, alpha: 0.46, coreAlpha: 0.65)
        } else {
            let color: UInt32 = (f.kind == "PC방") ? 0xA855F7 : (f.kind == "경찰서" ? 0x38BDF8 : 0x36E0D8)
            drawRadialGlow(glowCtx, center: pt, radius: 114, hex: color, alpha: 0.42, coreAlpha: 0.64)
            drawRadialGlow(glowCtx, center: pt, radius: 38, hex: 0xCCF4FF, alpha: 0.40, coreAlpha: 0.58)
        }
    }

    let glowURL = outDir.appendingPathComponent("map_ch01_junggu_glow.png")
    savePNG(glowCtx.makeImage()!, to: glowURL)
    print(String(format: "  [CH01] %dx%d | base=%.1f KB | glow=%.1f KB | facilities=%d", outW, outH, fileSizeKB(baseURL), fileSizeKB(glowURL), facilities.count))
}

// MARK: - CH.02 Dong-gu (Geumho River + Dongdaegu Rail Corridor + Station Plaza)

func buildCH02DongGu() {
    let w = 1600, h = 1000
    var rng = SeededRNG(seed: 202602)
    let ctx = makeContext(w: w, h: h)
    let glow = makeContext(w: w, h: h)

    // Base nocturnal urban terrain gradient
    let bg = CGGradient(colorsSpace: srgb, colors: [rgba(0x132236), rgba(0x17283F), rgba(0x101C2E)] as CFArray, locations: [0, 0.55, 1])!
    ctx.drawLinearGradient(bg, start: .zero, end: CGPoint(x: 0, y: h), options: [])

    // Subtle parkland patches near north-east & riverbanks
    ctx.setFillColor(rgba(0x162C2E, 0.85))
    ctx.fillEllipse(in: CGRect(x: 1140, y: 70, width: 360, height: 220))
    ctx.fillEllipse(in: CGRect(x: 80, y: 690, width: 320, height: 200))

    // Geumho River sweeping east-west
    let river = CGMutablePath()
    river.move(to: CGPoint(x: -60, y: 645))
    river.addCurve(to: CGPoint(x: 680, y: 690), control1: CGPoint(x: 220, y: 580), control2: CGPoint(x: 450, y: 740))
    river.addCurve(to: CGPoint(x: 1660, y: 560), control1: CGPoint(x: 1020, y: 620), control2: CGPoint(x: 1320, y: 495))
    drawRiver(ctx, path: river, width: 112, glowCtx: glow, shimmerHex: 0x38B6E8)

    // Major boulevard grid
    let eastWestY: [CGFloat] = [170, 315, 455, 845]
    for y in eastWestY {
        let p = CGMutablePath()
        p.move(to: CGPoint(x: -20, y: y)); p.addLine(to: CGPoint(x: CGFloat(w + 20), y: y + (y == 455 ? -15 : 8)))
        drawRoadStroke(ctx, path: p, width: y == 455 ? 36 : 24, doubleLine: y == 455)
    }
    let northSouthX: [CGFloat] = [230, 520, 820, 1120, 1380]
    for x in northSouthX {
        let p = CGMutablePath()
        p.move(to: CGPoint(x: x, y: -20)); p.addLine(to: CGPoint(x: x + 12, y: CGFloat(h + 20)))
        drawRoadStroke(ctx, path: p, width: x == 820 ? 34 : 22)
    }

    // Bridges crossing Geumho River (flush with major avenues)
    drawBridge(ctx, from: CGPoint(x: 235, y: 558), to: CGPoint(x: 237, y: 726), width: 24, glowCtx: glow)
    drawBridge(ctx, from: CGPoint(x: 825, y: 584), to: CGPoint(x: 827, y: 752), width: 34, glowCtx: glow, lampHex: 0xFFCB6B)
    drawBridge(ctx, from: CGPoint(x: 1384, y: 492), to: CGPoint(x: 1386, y: 662), width: 26, glowCtx: glow)

    // Crosswalks at major intersections
    for ix in [230.0, 520.0, 820.0, 1120.0, 1380.0] as [CGFloat] {
        for iy in [170.0, 455.0, 845.0] as [CGFloat] {
            drawCrosswalk(ctx, center: CGPoint(x: ix, y: iy - 22), width: 24, vertical: false)
            drawCrosswalk(ctx, center: CGPoint(x: ix - 22, y: iy), width: 24, vertical: true)
        }
    }

    // Dongdaegu Railway Corridor (ballast bed + multi-track rails + sleepers)
    let railPath = CGMutablePath()
    railPath.move(to: CGPoint(x: -40, y: 365))
    railPath.addLine(to: CGPoint(x: 820, y: 340))
    railPath.addLine(to: CGPoint(x: 1640, y: 295))
    ctx.saveGState()
    ctx.addPath(railPath)
    ctx.setStrokeColor(rgba(0x232B38))
    ctx.setLineWidth(54)
    ctx.strokePath()
    // Sleepers
    ctx.addPath(railPath)
    ctx.setStrokeColor(rgba(0x3B4454, 0.7))
    ctx.setLineWidth(44)
    ctx.setLineDash(phase: 0, lengths: [3, 9])
    ctx.strokePath()
    // Twin shining steel rail pairs
    for offset in [-16.0, -8.0, 8.0, 16.0] as [CGFloat] {
        let tr = CGMutablePath()
        tr.move(to: CGPoint(x: -40, y: 365 + offset))
        tr.addLine(to: CGPoint(x: 820, y: 340 + offset))
        tr.addLine(to: CGPoint(x: 1640, y: 295 + offset))
        ctx.addPath(tr)
        ctx.setStrokeColor(rgba(0x7DA2C7, 0.52))
        ctx.setLineWidth(1.6)
        ctx.setLineDash(phase: 0, lengths: [])
        ctx.strokePath()
    }
    ctx.restoreGState()

    // Dense industrial/market blocks north of corridor & south of river
    let blockDefs: [(CGRect, Bool)] = [
        (CGRect(x: 50, y: 55, width: 150, height: 90), true),
        (CGRect(x: 270, y: 55, width: 220, height: 90), true),
        (CGRect(x: 560, y: 60, width: 220, height: 85), false),
        (CGRect(x: 860, y: 65, width: 220, height: 85), false),
        (CGRect(x: 55, y: 205, width: 145, height: 85), true),
        (CGRect(x: 265, y: 205, width: 220, height: 85), true),
        (CGRect(x: 555, y: 205, width: 185, height: 80), false),
        (CGRect(x: 920, y: 205, width: 170, height: 78), true),
        (CGRect(x: 1160, y: 360, width: 190, height: 70), true),
        (CGRect(x: 55, y: 495, width: 140, height: 75), false),
        (CGRect(x: 280, y: 490, width: 200, height: 75), true),
        (CGRect(x: 560, y: 495, width: 210, height: 80), false),
        (CGRect(x: 865, y: 490, width: 210, height: 70), false),
        (CGRect(x: 300, y: 745, width: 190, height: 75), true),
        (CGRect(x: 560, y: 745, width: 220, height: 78), false),
        (CGRect(x: 870, y: 725, width: 210, height: 95), false),
        (CGRect(x: 1160, y: 705, width: 190, height: 105), true),
        (CGRect(x: 80, y: 885, width: 390, height: 75), false),
        (CGRect(x: 560, y: 885, width: 490, height: 75), false),
        (CGRect(x: 1160, y: 880, width: 360, height: 75), true),
    ]
    for (area, isInd) in blockDefs {
        // Paving apron
        ctx.setFillColor(rgba(0x18263A, 0.72))
        ctx.fill(area.insetBy(dx: -5, dy: -5))
        var cx = area.minX + 6
        while cx < area.maxX - 24 {
            var cy = area.minY + 6
            while cy < area.maxY - 20 {
                let bw = min(area.maxX - cx - 6, rng.range(isInd ? 42 : 26, isInd ? 78 : 54))
                let bh = min(area.maxY - cy - 6, rng.range(isInd ? 28 : 22, isInd ? 48 : 38))
                if bw > 18 && bh > 15 {
                    let hgt = rng.range(isInd ? 10 : 18, isInd ? 20 : 42)
                    let roof: UInt32 = isInd ? (rng.chance(0.5) ? 0x2B3D52 : 0x354457) : (rng.chance(0.5) ? 0x304560 : 0x3C4B60)
                    drawIsoBuilding(ctx, rect: CGRect(x: cx, y: cy, width: bw, height: bh), height: hgt, roofHex: roof, wallHex: 0x1F3046, sideHex: 0x162336, rng: &rng, windowLitChance: isInd ? 0.14 : 0.30, sawtooth: isInd)
                }
                cy += bh + rng.range(8, 14)
            }
            cx += rng.range(42, 68)
        }
    }

    // Grand Dongdaegu Station Canopy & Forecourt Plaza
    let plaza = CGRect(x: 685, y: 382, width: 280, height: 68)
    ctx.setFillColor(rgba(0x23344A))
    ctx.fill(plaza)
    // Radial tile pattern in plaza
    ctx.setStrokeColor(rgba(0x4E6A8C, 0.25))
    ctx.setLineWidth(1)
    for px in stride(from: plaza.minX, through: plaza.maxX, by: 20) {
        ctx.move(to: CGPoint(x: px, y: plaza.minY)); ctx.addLine(to: CGPoint(x: px, y: plaza.maxY))
    }
    ctx.strokePath()
    // Curved iconic Dongdaegu Station terminal hall
    let stationRect = CGRect(x: 705, y: 292, width: 245, height: 92)
    drawIsoBuilding(ctx, rect: stationRect, height: 34, roofHex: 0x395575, wallHex: 0x253C58, sideHex: 0x182A42, rng: &rng, windowLitChance: 0.62)
    // Glowing skylight rib stripes on station roof
    ctx.setStrokeColor(rgba(0xA4DCFA, 0.45))
    ctx.setLineWidth(2.4)
    for rx in stride(from: 730, through: 930, by: 28) {
        ctx.move(to: CGPoint(x: CGFloat(rx), y: 274))
        ctx.addLine(to: CGPoint(x: CGFloat(rx) + 12, y: 356))
    }
    ctx.strokePath()

    // Trees lining riverbanks & NE park
    for _ in 0..<85 {
        let tx = rng.range(40, 1560)
        let ty = rng.chance(0.55) ? rng.range(85, 250) : rng.range(545, 760)
        if tx > 1130 || (ty > 545 && abs(ty - 640) > 62) {
            drawTree(ctx, at: CGPoint(x: tx, y: ty), radius: rng.range(8, 16), rng: &rng)
        }
    }

    // Glow Pools: warm station plaza + market glow + cyan rail signals
    drawEllipticalGlow(glow, center: CGPoint(x: 825, y: 372), rx: 220, ry: 120, hex: 0xFFB347, alpha: 0.50)
    drawRadialGlow(glow, center: CGPoint(x: 825, y: 340), radius: 95, hex: 0x67E8F9, alpha: 0.34, coreAlpha: 0.52)
    // Market warm amber pools (west & east corridors)
    for pt in [CGPoint(x: 370, y: 245), CGPoint(x: 380, y: 530), CGPoint(x: 1255, y: 395), CGPoint(x: 1250, y: 755)] {
        drawRadialGlow(glow, center: pt, radius: 115, hex: 0xFF9F38, alpha: 0.40, coreAlpha: 0.58)
    }
    // Rail signal cyan beacons
    for rx in stride(from: CGFloat(90), through: 1520, by: 230) {
        let ry: CGFloat = 360 - rx * 0.038
        drawRadialGlow(glow, center: CGPoint(x: rx, y: ry), radius: 42, hex: 0x38BDF8, alpha: 0.36, coreAlpha: 0.65)
    }

    addVignette(ctx, w: CGFloat(w), h: CGFloat(h), strength: 0.58, tint: 0x070E1A)
    addGrain(ctx, w: w, h: h, seed: 202, strength: 0.04)

    let baseURL = outDir.appendingPathComponent("map_ch02_donggu_base.jpg")
    let glowURL = outDir.appendingPathComponent("map_ch02_donggu_glow.png")
    saveJPEG(ctx.makeImage()!, to: baseURL, quality: 0.88)
    savePNG(glow.makeImage()!, to: glowURL)
    print(String(format: "  [CH02] %dx%d | base=%.1f KB | glow=%.1f KB", w, h, fileSizeKB(baseURL), fileSizeKB(glowURL)))
}

// MARK: - CH.03 Suseong-gu (Suseong Lake + Fountain + Upscale Residential Grid)

func buildCH03SuseongGu() {
    let w = 1600, h = 1000
    var rng = SeededRNG(seed: 202603)
    let ctx = makeContext(w: w, h: h)
    let glow = makeContext(w: w, h: h)

    let bg = CGGradient(colorsSpace: srgb, colors: [rgba(0x132539), rgba(0x112132), rgba(0x0E1B28)] as CFArray, locations: [0, 0.6, 1])!
    ctx.drawLinearGradient(bg, start: .zero, end: CGPoint(x: 0, y: h), options: [])

    // Park hillside contours framing Suseong Lake
    for (i, expand) in [235.0, 175.0, 118.0, 72.0].enumerated() {
        let hex: UInt32 = i % 2 == 0 ? 0x162E2E : 0x1B3634
        ctx.setFillColor(rgba(hex, 0.88))
        ctx.fillEllipse(in: CGRect(x: 410 - expand * 0.7, y: 270 - expand * 0.52, width: 780 + expand * 1.4, height: 470 + expand * 1.04))
    }

    // Residential avenue grid around lake perimeter
    let hRoads: [CGFloat] = [115, 225, 815, 920]
    for y in hRoads {
        let p = CGMutablePath()
        p.move(to: CGPoint(x: -20, y: y)); p.addLine(to: CGPoint(x: CGFloat(w + 20), y: y))
        drawRoadStroke(ctx, path: p, width: (y == 225 || y == 815) ? 30 : 22, doubleLine: y == 225)
    }
    let vRoads: [CGFloat] = [175, 340, 1260, 1435]
    for x in vRoads {
        let p = CGMutablePath()
        p.move(to: CGPoint(x: x, y: -20)); p.addLine(to: CGPoint(x: x, y: CGFloat(h + 20)))
        drawRoadStroke(ctx, path: p, width: (x == 340 || x == 1260) ? 28 : 20)
    }

    // Sculptural Suseong Lake basin with stepped depth bathymetry
    let lakeCenter = CGPoint(x: 800, y: 520)
    func drawLakeShape(_ rx: CGFloat, _ ry: CGFloat, fill: CGColor) {
        ctx.saveGState()
        let p = CGMutablePath()
        p.move(to: CGPoint(x: lakeCenter.x - rx, y: lakeCenter.y + 12))
        p.addCurve(to: CGPoint(x: lakeCenter.x - 10, y: lakeCenter.y - ry), control1: CGPoint(x: lakeCenter.x - rx * 0.92, y: lakeCenter.y - ry * 0.95), control2: CGPoint(x: lakeCenter.x - rx * 0.35, y: lakeCenter.y - ry * 1.06))
        p.addCurve(to: CGPoint(x: lakeCenter.x + rx, y: lakeCenter.y - 14), control1: CGPoint(x: lakeCenter.x + rx * 0.48, y: lakeCenter.y - ry * 0.96), control2: CGPoint(x: lakeCenter.x + rx * 1.02, y: lakeCenter.y - ry * 0.72))
        p.addCurve(to: CGPoint(x: lakeCenter.x + 25, y: lakeCenter.y + ry), control1: CGPoint(x: lakeCenter.x + rx * 0.98, y: lakeCenter.y + ry * 0.85), control2: CGPoint(x: lakeCenter.x + rx * 0.45, y: lakeCenter.y + ry * 1.04))
        p.addCurve(to: CGPoint(x: lakeCenter.x - rx, y: lakeCenter.y + 12), control1: CGPoint(x: lakeCenter.x - rx * 0.42, y: lakeCenter.y + ry * 1.05), control2: CGPoint(x: lakeCenter.x - rx * 0.96, y: lakeCenter.y + ry * 0.74))
        ctx.addPath(p)
        ctx.setFillColor(fill)
        ctx.fillPath()
        ctx.restoreGState()
    }
    // Stone promenade ring
    drawLakeShape(376, 232, fill: rgba(0x36495E))
    // Outer boardwalk shadow / shallows
    drawLakeShape(360, 218, fill: rgba(0x11364A))
    drawLakeShape(312, 186, fill: rgba(0x0D2C3F))
    drawLakeShape(235, 138, fill: rgba(0x091F30))

    // Promenade wooden deck outline & North/South plazas
    ctx.setFillColor(rgba(0x2F4156))
    ctx.fill(CGRect(x: 690, y: 266, width: 220, height: 34)) // North plaza
    ctx.fill(CGRect(x: 705, y: 742, width: 190, height: 36)) // South plaza

    // Ripples & circular fountain jets in center of Suseong Lake
    for r in [32.0, 56.0, 84.0] as [CGFloat] {
        ctx.setStrokeColor(rgba(0x52D8F5, r == 32 ? 0.55 : 0.24))
        ctx.setLineWidth(r == 32 ? 2.2 : 1.2)
        ctx.strokeEllipse(in: CGRect(x: lakeCenter.x - r, y: lakeCenter.y - r * 0.65, width: r * 2, height: r * 1.3))
    }
    ctx.setFillColor(rgba(0xA6EEFF, 0.72))
    ctx.fillEllipse(in: CGRect(x: lakeCenter.x - 10, y: lakeCenter.y - 7, width: 20, height: 14))

    // Surrounding apartment blocks & lakefront café strip
    let zones: [(CGRect, Bool)] = [
        (CGRect(x: 20, y: 20, width: 130, height: 75), true),
        (CGRect(x: 205, y: 20, width: 110, height: 75), true),
        (CGRect(x: 375, y: 20, width: 855, height: 72), true),
        (CGRect(x: 1295, y: 20, width: 115, height: 72), true),
        (CGRect(x: 1465, y: 20, width: 115, height: 72), true),
        (CGRect(x: 375, y: 140, width: 855, height: 62), false), // café strip north
        (CGRect(x: 20, y: 145, width: 130, height: 220), true),
        (CGRect(x: 20, y: 405, width: 130, height: 370), true),
        (CGRect(x: 1295, y: 145, width: 115, height: 635), true),
        (CGRect(x: 1465, y: 145, width: 115, height: 635), true),
        (CGRect(x: 375, y: 845, width: 855, height: 55), false),
        (CGRect(x: 20, y: 845, width: 130, height: 130), true),
        (CGRect(x: 1295, y: 845, width: 280, height: 130), true),
    ]
    for (zone, isTower) in zones {
        var x = zone.minX + 6
        while x < zone.maxX - 24 {
            var y = zone.minY + 6
            while y < zone.maxY - 22 {
                let bw = min(zone.maxX - x - 6, rng.range(isTower ? 30 : 28, isTower ? 58 : 48))
                let bh = min(zone.maxY - y - 6, rng.range(isTower ? 22 : 20, isTower ? 38 : 32))
                if bw > 16 && bh > 14 {
                    let hgt = isTower ? rng.range(24, 52) : rng.range(10, 20)
                    let roof: UInt32 = isTower ? 0x354B66 : 0x3E4658
                    drawIsoBuilding(ctx, rect: CGRect(x: x, y: y, width: bw, height: bh), height: hgt, roofHex: roof, wallHex: 0x22364F, sideHex: 0x162436, rng: &rng, windowLitChance: isTower ? 0.34 : 0.45)
                }
                y += bh + rng.range(10, 18)
            }
            x += rng.range(42, 72)
        }
    }

    // Lush park trees wrapping the lake
    for i in 0..<110 {
        let ang = CGFloat(i) / 110.0 * .pi * 2 + rng.range(-0.08, 0.08)
        let rr = rng.range(1.06, 1.32)
        let tx = lakeCenter.x + cos(ang) * 375 * rr
        let ty = lakeCenter.y + sin(ang) * 228 * rr
        if tx > 210 && tx < 1245 && ty > 235 && ty < 805 {
            drawTree(ctx, at: CGPoint(x: tx, y: ty), radius: rng.range(8, 17), rng: &rng, mossHex: 0x1B3B35)
        }
    }

    // Iconic Suseong Lake Fountain & Lakeside Amber Glows
    drawEllipticalGlow(glow, center: lakeCenter, rx: 165, ry: 112, hex: 0x2DD4FF, alpha: 0.50)
    drawRadialGlow(glow, center: lakeCenter, radius: 68, hex: 0xE0F7FF, alpha: 0.48, coreAlpha: 0.78)
    // North & South plaza warm lights
    drawEllipticalGlow(glow, center: CGPoint(x: 800, y: 278), rx: 160, ry: 68, hex: 0xFFB347, alpha: 0.46)
    drawEllipticalGlow(glow, center: CGPoint(x: 800, y: 760), rx: 145, ry: 62, hex: 0xFFA23B, alpha: 0.42)
    // Lakeside boardwalk lantern dots
    for i in 0..<18 {
        let ang = CGFloat(i) / 18.0 * .pi * 2
        let pt = CGPoint(x: lakeCenter.x + cos(ang) * 366, y: lakeCenter.y + sin(ang) * 224)
        drawRadialGlow(glow, center: pt, radius: 34, hex: 0xFFBC64, alpha: 0.30, coreAlpha: 0.52)
    }

    addVignette(ctx, w: CGFloat(w), h: CGFloat(h), strength: 0.54, tint: 0x06101B)
    addGrain(ctx, w: w, h: h, seed: 303, strength: 0.036)

    let baseURL = outDir.appendingPathComponent("map_ch03_suseong_base.jpg")
    let glowURL = outDir.appendingPathComponent("map_ch03_suseong_glow.png")
    saveJPEG(ctx.makeImage()!, to: baseURL, quality: 0.88)
    savePNG(glow.makeImage()!, to: glowURL)
    print(String(format: "  [CH03] %dx%d | base=%.1f KB | glow=%.1f KB", w, h, fileSizeKB(baseURL), fileSizeKB(glowURL)))
}

// MARK: - CH.04 Buk-gu (Chilseong Market Alleyways + Sincheon Stream + CCTV Glows)

func buildCH04BukGu() {
    let w = 1600, h = 1000
    var rng = SeededRNG(seed: 202604)
    let ctx = makeContext(w: w, h: h)
    let glow = makeContext(w: w, h: h)

    let bg = CGGradient(colorsSpace: srgb, colors: [rgba(0x111E2F), rgba(0x142235), rgba(0x0E1929)] as CFArray, locations: [0, 0.5, 1])!
    ctx.drawLinearGradient(bg, start: .zero, end: CGPoint(x: w, y: h), options: [])

    // Sincheon Stream running south-to-north along east edge
    let stream = CGMutablePath()
    stream.move(to: CGPoint(x: 1320, y: 1050))
    stream.addCurve(to: CGPoint(x: 1345, y: 480), control1: CGPoint(x: 1275, y: 800), control2: CGPoint(x: 1390, y: 660))
    stream.addCurve(to: CGPoint(x: 1285, y: -50), control1: CGPoint(x: 1305, y: 280), control2: CGPoint(x: 1325, y: 120))
    drawRiver(ctx, path: stream, width: 92, glowCtx: glow, shimmerHex: 0x35C9E8)

    // Wide arterial avenues bordering Chilseong Market
    let majorH: [CGFloat] = [210, 510, 810]
    for y in majorH {
        let p = CGMutablePath()
        p.move(to: CGPoint(x: -20, y: y)); p.addLine(to: CGPoint(x: CGFloat(w + 20), y: y))
        drawRoadStroke(ctx, path: p, width: 32, doubleLine: y == 510)
    }
    let majorV: [CGFloat] = [215, 585, 965, 1175, 1495]
    for x in majorV {
        let p = CGMutablePath()
        p.move(to: CGPoint(x: x, y: -20)); p.addLine(to: CGPoint(x: x, y: CGFloat(h + 20)))
        drawRoadStroke(ctx, path: p, width: x == 585 ? 28 : 22)
    }

    // Bridges crossing Sincheon (flush with major avenues)
    for by in [210.0, 510.0, 810.0] as [CGFloat] {
        drawBridge(ctx, from: CGPoint(x: 1246, y: by), to: CGPoint(x: 1412, y: by), width: 30, glowCtx: glow, lampHex: 0x7CE7FF)
    }

    // Split Chilseong Market into 4 clean quadrants around the central cross avenues (x=585, y=510)
    let marketQuadrants: [CGRect] = [
        CGRect(x: 245, y: 242, width: 312, height: 238),
        CGRect(x: 612, y: 242, width: 325, height: 238),
        CGRect(x: 245, y: 538, width: 312, height: 242),
        CGRect(x: 612, y: 538, width: 325, height: 242),
    ]
    for q in marketQuadrants {
        ctx.setFillColor(rgba(0x162436))
        ctx.fill(q)
        // Narrow interior market service lanes
        for ay in stride(from: q.minY + 76, to: q.maxY - 26, by: 78) {
            let p = CGMutablePath()
            p.move(to: CGPoint(x: q.minX, y: ay)); p.addLine(to: CGPoint(x: q.maxX, y: ay))
            drawRoadStroke(ctx, path: p, width: 9, asphalt: 0x0F1826, curb: 0x25374D, dashed: false)
        }
        for ax in stride(from: q.minX + 98, to: q.maxX - 30, by: 102) {
            let p = CGMutablePath()
            p.move(to: CGPoint(x: ax, y: q.minY)); p.addLine(to: CGPoint(x: ax, y: q.maxY))
            drawRoadStroke(ctx, path: p, width: 9, asphalt: 0x0F1826, curb: 0x25374D, dashed: false)
        }
        // Populate dense low-rise corrugated market stalls cleanly inside each sub-row
        var ry = q.minY + 8
        while ry < q.maxY - 24 {
            let bandBottom = min(q.maxY - 8, ry + 60)
            var rx = q.minX + 8
            while rx < q.maxX - 24 {
                let bw = min(q.maxX - rx - 8, rng.range(24, 42))
                let bh = min(bandBottom - ry, rng.range(22, 34))
                let nearestV = (rx - q.minX + bw * 0.5).truncatingRemainder(dividingBy: 102)
                if bw > 18 && bh > 16 && !(nearestV > 86 && nearestV < 110) {
                    let stallHex: UInt32 = rng.chance(0.35) ? 0x3D394C : (rng.chance(0.5) ? 0x2A3F55 : 0x33485E)
                    drawIsoBuilding(ctx, rect: CGRect(x: rx, y: ry, width: bw, height: bh), height: rng.range(9, 16), roofHex: stallHex, wallHex: 0x1D2C40, sideHex: 0x131F30, rng: &rng, windowLitChance: 0.44, sawtooth: rng.chance(0.45))
                }
                rx += bw + rng.range(6, 11)
            }
            ry += 78
        }
    }

    // Crosswalks at key CCTV intersections
    for ix in [215.0, 585.0, 965.0] as [CGFloat] {
        for iy in [210.0, 510.0, 810.0] as [CGFloat] {
            drawCrosswalk(ctx, center: CGPoint(x: ix, y: iy - 22), width: 26, vertical: false)
            drawCrosswalk(ctx, center: CGPoint(x: ix - 22, y: iy), width: 26, vertical: true)
        }
    }

    // Surrounding industrial blocks (west, north, south, east of stream)
    let indZones: [CGRect] = [
        CGRect(x: 20, y: 20, width: 170, height: 165),
        CGRect(x: 245, y: 20, width: 315, height: 165),
        CGRect(x: 615, y: 20, width: 320, height: 165),
        CGRect(x: 995, y: 20, width: 155, height: 165),
        CGRect(x: 20, y: 245, width: 170, height: 240),
        CGRect(x: 20, y: 540, width: 170, height: 240),
        CGRect(x: 995, y: 245, width: 155, height: 240),
        CGRect(x: 995, y: 540, width: 155, height: 240),
        CGRect(x: 20, y: 840, width: 535, height: 140),
        CGRect(x: 615, y: 840, width: 535, height: 140),
        CGRect(x: 1525, y: 25, width: 65, height: 950),
    ]
    for z in indZones {
        var cx = z.minX + 6
        while cx < z.maxX - 24 {
            var cy = z.minY + 6
            while cy < z.maxY - 22 {
                let bw = min(z.maxX - cx - 6, rng.range(36, 74))
                let bh = min(z.maxY - cy - 6, rng.range(28, 52))
                if bw > 18 && bh > 16 {
                    drawIsoBuilding(ctx, rect: CGRect(x: cx, y: cy, width: bw, height: bh), height: rng.range(12, 26), roofHex: 0x2B3D54, wallHex: 0x1D2D42, sideHex: 0x132030, rng: &rng, windowLitChance: 0.18, sawtooth: true)
                }
                cy += bh + rng.range(10, 18)
            }
            cx += rng.range(48, 82)
        }
    }

    // Riverside trees along Sincheon embankment
    for y in stride(from: CGFloat(40), to: 980, by: 46) {
        if abs(y - 210) > 36 && abs(y - 510) > 36 && abs(y - 810) > 36 {
            drawTree(ctx, at: CGPoint(x: 1246 + rng.range(-6, 12), y: y), radius: rng.range(7, 12), rng: &rng)
            drawTree(ctx, at: CGPoint(x: 1412 + rng.range(-8, 8), y: y + 14), radius: rng.range(7, 12), rng: &rng)
        }
    }

    // Cool teal CCTV glow pools at strategic intersections & alley mouths
    let cctvPoints = [
        CGPoint(x: 215, y: 210), CGPoint(x: 585, y: 210), CGPoint(x: 965, y: 210),
        CGPoint(x: 215, y: 510), CGPoint(x: 585, y: 510), CGPoint(x: 965, y: 510),
        CGPoint(x: 215, y: 810), CGPoint(x: 585, y: 810), CGPoint(x: 965, y: 810),
        CGPoint(x: 418, y: 375), CGPoint(x: 775, y: 642),
    ]
    for pt in cctvPoints {
        drawRadialGlow(glow, center: pt, radius: 98, hex: 0x22E3D0, alpha: 0.42, coreAlpha: 0.72)
    }
    // Warm amber pockets inside Chilseong market core
    for pt in [CGPoint(x: 340, y: 315), CGPoint(x: 480, y: 615), CGPoint(x: 720, y: 345), CGPoint(x: 840, y: 455)] {
        drawRadialGlow(glow, center: pt, radius: 85, hex: 0xFFA43B, alpha: 0.34, coreAlpha: 0.48)
    }

    addVignette(ctx, w: CGFloat(w), h: CGFloat(h), strength: 0.58, tint: 0x060E18)
    addGrain(ctx, w: w, h: h, seed: 404, strength: 0.044)

    let baseURL = outDir.appendingPathComponent("map_ch04_bukgu_base.jpg")
    let glowURL = outDir.appendingPathComponent("map_ch04_bukgu_glow.png")
    saveJPEG(ctx.makeImage()!, to: baseURL, quality: 0.88)
    savePNG(glow.makeImage()!, to: glowURL)
    print(String(format: "  [CH04] %dx%d | base=%.1f KB | glow=%.1f KB", w, h, fileSizeKB(baseURL), fileSizeKB(glowURL)))
}

// MARK: - CH.05 Dalseo/Dalseong (Duryu Park Oval + IC Highway Loops + Festival Glow)

func buildCH05Dalseo() {
    let w = 1600, h = 1000
    var rng = SeededRNG(seed: 202605)
    let ctx = makeContext(w: w, h: h)
    let glow = makeContext(w: w, h: h)

    let bg = CGGradient(colorsSpace: srgb, colors: [rgba(0x142136), rgba(0x132032), rgba(0x0E1826)] as CFArray, locations: [0, 0.55, 1])!
    ctx.drawLinearGradient(bg, start: .zero, end: CGPoint(x: w, y: h), options: [])

    // Grand oval Duryu Park (upper-center-left)
    let parkCenter = CGPoint(x: 685, y: 345)
    for (i, scale) in [1.0, 0.82, 0.62, 0.42].enumerated() {
        let rx = 385 * scale, ry = 238 * scale
        ctx.setFillColor(rgba(i % 2 == 0 ? 0x183030 : 0x1D3936))
        ctx.fillEllipse(in: CGRect(x: parkCenter.x - rx, y: parkCenter.y - ry, width: rx * 2, height: ry * 2))
        // Walking contour path
        ctx.setStrokeColor(rgba(0x3D5960, 0.35))
        ctx.setLineWidth(i == 0 ? 5 : 2.5)
        ctx.strokeEllipse(in: CGRect(x: parkCenter.x - rx + 6, y: parkCenter.y - ry + 6, width: rx * 2 - 12, height: ry * 2 - 12))
    }

    // Outdoor Festival Stage & Amphitheater plaza inside Duryu Park
    let stagePt = CGPoint(x: 785, y: 390)
    for r in [95.0, 72.0, 50.0, 30.0] as [CGFloat] {
        ctx.setStrokeColor(rgba(0x526478, 0.42))
        ctx.setLineWidth(3)
        ctx.addArc(center: stagePt, radius: r, startAngle: 0.2, endAngle: .pi - 0.2, clockwise: false)
        ctx.strokePath()
    }
    ctx.setFillColor(rgba(0x3B2F4A))
    ctx.fill(CGRect(x: stagePt.x - 42, y: stagePt.y - 26, width: 84, height: 26))

    // 83-Tower octagonal hilltop monument silhouette (west crest of park)
    let towerPt = CGPoint(x: 560, y: 270)
    ctx.setFillColor(rgba(0x09111E, 0.48))
    ctx.fillEllipse(in: CGRect(x: towerPt.x - 10, y: towerPt.y + 8, width: 120, height: 24))
    ctx.setFillColor(rgba(0x374C66))
    ctx.fillEllipse(in: CGRect(x: towerPt.x - 28, y: towerPt.y - 22, width: 56, height: 44))
    ctx.setFillColor(rgba(0x6488B0))
    ctx.fillEllipse(in: CGRect(x: towerPt.x - 12, y: towerPt.y - 10, width: 24, height: 20))

    // Surrounding urban blocks with internal collector streets (east & north-west edges)
    let streetP1 = CGMutablePath()
    streetP1.move(to: CGPoint(x: 1100, y: 310)); streetP1.addLine(to: CGPoint(x: 1620, y: 310))
    let streetP2 = CGMutablePath()
    streetP2.move(to: CGPoint(x: 1350, y: -20)); streetP2.addLine(to: CGPoint(x: 1350, y: 1020))
    let streetP3 = CGMutablePath()
    streetP3.move(to: CGPoint(x: -20, y: 420)); streetP3.addLine(to: CGPoint(x: 340, y: 420))
    drawRoadStroke(ctx, path: streetP1, width: 18)
    drawRoadStroke(ctx, path: streetP2, width: 18)
    drawRoadStroke(ctx, path: streetP3, width: 16)

    // Moss-green park lawns inside the 4 IC cloverleaf loops
    let icCenter = CGPoint(x: 345, y: 740)
    for (ox, oy, rad) in [(-82.0, -78.0, 62.0), (88.0, -74.0, 62.0), (-82.0, 80.0, 60.0), (88.0, 82.0, 60.0)] as [(CGFloat, CGFloat, CGFloat)] {
        ctx.setFillColor(rgba(0x162F2F, 0.92))
        ctx.fillEllipse(in: CGRect(x: icCenter.x + ox - rad, y: icCenter.y + oy - rad, width: rad * 2, height: rad * 2))
    }

    let blocks: [CGRect] = [
        CGRect(x: 20, y: 20, width: 235, height: 375),
        CGRect(x: 1115, y: 20, width: 210, height: 265),
        CGRect(x: 1378, y: 20, width: 202, height: 265),
        CGRect(x: 1115, y: 335, width: 210, height: 260),
        CGRect(x: 1378, y: 335, width: 202, height: 260),
        CGRect(x: 1115, y: 695, width: 210, height: 280),
        CGRect(x: 1378, y: 695, width: 202, height: 280),
        CGRect(x: 690, y: 710, width: 380, height: 265),
    ]
    for z in blocks {
        ctx.setFillColor(rgba(0x162436, 0.55))
        ctx.fill(z.insetBy(dx: -4, dy: -4))
        var cx = z.minX + 8
        while cx < z.maxX - 24 {
            var cy = z.minY + 8
            while cy < z.maxY - 22 {
                let bw = min(z.maxX - cx - 8, rng.range(28, 56))
                let bh = min(z.maxY - cy - 8, rng.range(22, 40))
                if bw > 18 && bh > 16 {
                    drawIsoBuilding(ctx, rect: CGRect(x: cx, y: cy, width: bw, height: bh), height: rng.range(14, 34), roofHex: rng.chance(0.35) ? 0x3A3F58 : 0x2F435C, wallHex: 0x1E2F45, sideHex: 0x142030, rng: &rng, windowLitChance: 0.30)
                }
                cy += bh + rng.range(10, 16)
            }
            cx += rng.range(42, 70)
        }
    }

    // Sweeping Highway Interchange / Cloverleaf IC Loops (bottom-west!)
    // Main elevated highways
    let hwEastWest = CGMutablePath()
    hwEastWest.move(to: CGPoint(x: -40, y: 755))
    hwEastWest.addCurve(to: CGPoint(x: 1640, y: 635), control1: CGPoint(x: 420, y: 740), control2: CGPoint(x: 980, y: 660))
    let hwNorthSouth = CGMutablePath()
    hwNorthSouth.move(to: CGPoint(x: 290, y: 1050))
    hwNorthSouth.addCurve(to: CGPoint(x: 390, y: -40), control1: CGPoint(x: 340, y: 720), control2: CGPoint(x: 260, y: 310))

    // IC cloverleaf loop ramps
    var loops: [CGPath] = []
    for (ox, oy, rad) in [(-82.0, -78.0, 74.0), (88.0, -74.0, 74.0), (-82.0, 80.0, 72.0), (88.0, 82.0, 72.0)] as [(CGFloat, CGFloat, CGFloat)] {
        let lp = CGMutablePath()
        lp.addEllipse(in: CGRect(x: icCenter.x + ox - rad, y: icCenter.y + oy - rad, width: rad * 2, height: rad * 2))
        loops.append(lp)
        drawRoadStroke(ctx, path: lp, width: 18, asphalt: 0x203146, curb: 0x3D5572, dashed: true)
    }

    // Draw shadow under elevated viaducts
    ctx.saveGState()
    ctx.translateBy(x: 8, y: 12)
    ctx.addPath(hwEastWest); ctx.setStrokeColor(rgba(0x040912, 0.55)); ctx.setLineWidth(50); ctx.strokePath()
    ctx.addPath(hwNorthSouth); ctx.setStrokeColor(rgba(0x040912, 0.55)); ctx.setLineWidth(44); ctx.strokePath()
    ctx.restoreGState()

    drawRoadStroke(ctx, path: hwNorthSouth, width: 34, asphalt: 0x24364E, curb: 0x526E90, doubleLine: true)
    drawRoadStroke(ctx, path: hwEastWest, width: 40, asphalt: 0x263952, curb: 0x587699, doubleLine: true)

    // Trees filling Duryu Park perimeter
    for _ in 0..<125 {
        let ang = rng.range(0, .pi * 2)
        let d = rng.range(0.44, 0.96)
        let tx = parkCenter.x + cos(ang) * 372 * d
        let ty = parkCenter.y + sin(ang) * 226 * d
        if hypot(tx - stagePt.x, ty - stagePt.y) > 95 && hypot(tx - towerPt.x, ty - towerPt.y) > 48 {
            drawTree(ctx, at: CGPoint(x: tx, y: ty), radius: rng.range(7, 15), rng: &rng, mossHex: 0x1D3D35)
        }
    }

    // Glow Pools: Festival stage amber + magenta/violet wash, highway streaks, 83 tower cyan beacon
    drawEllipticalGlow(glow, center: stagePt, rx: 195, ry: 135, hex: 0xFF9F43, alpha: 0.48)
    drawEllipticalGlow(glow, center: CGPoint(x: stagePt.x + 60, y: stagePt.y - 30), rx: 165, ry: 110, hex: 0xD946EF, alpha: 0.34)
    drawRadialGlow(glow, center: towerPt, radius: 105, hex: 0x38BDF8, alpha: 0.44, coreAlpha: 0.72)

    // Highway amber sweep streaks on IC & main east-west viaduct
    for lp in loops {
        drawLineGlow(glow, path: lp, width: 4.5, hex: 0xFFA94D, alpha: 0.32)
    }
    drawLineGlow(glow, path: hwEastWest, width: 6.5, hex: 0xFFBA66, alpha: 0.36)
    drawLineGlow(glow, path: hwNorthSouth, width: 5.5, hex: 0x67E8F9, alpha: 0.24)

    addVignette(ctx, w: CGFloat(w), h: CGFloat(h), strength: 0.56, tint: 0x060C18)
    addGrain(ctx, w: w, h: h, seed: 505, strength: 0.04)

    let baseURL = outDir.appendingPathComponent("map_ch05_dalseo_base.jpg")
    let glowURL = outDir.appendingPathComponent("map_ch05_dalseo_glow.png")
    saveJPEG(ctx.makeImage()!, to: baseURL, quality: 0.88)
    savePNG(glow.makeImage()!, to: glowURL)
    print(String(format: "  [CH05] %dx%d | base=%.1f KB | glow=%.1f KB", w, h, fileSizeKB(baseURL), fileSizeKB(glowURL)))
}

// MARK: - CH.06 Daegu Finale (Night-Rain Citywide Basin + Palgongsan/Apsan + Crimson/Cyan Pulses)

func buildCH06Finale() {
    let w = 1600, h = 1000
    var rng = SeededRNG(seed: 202606)
    let ctx = makeContext(w: w, h: h)
    let glow = makeContext(w: w, h: h)

    // Deep dramatic nocturnal navy basin base
    let bg = CGGradient(colorsSpace: srgb, colors: [rgba(0x0B1526), rgba(0x0F1F36), rgba(0x0A1322)] as CFArray, locations: [0, 0.5, 1])!
    ctx.drawLinearGradient(bg, start: .zero, end: CGPoint(x: 0, y: h), options: [])

    // Subtle topographic basin rings centered around Daegu downtown
    let hub = CGPoint(x: 785, y: 505)
    let basinRadii: [CGFloat] = [640.0, 500.0, 360.0, 230.0]
    for (i, r) in basinRadii.enumerated() {
        ctx.setStrokeColor(rgba(0x2B486E, 0.14 + CGFloat(i) * 0.04))
        ctx.setLineWidth(1.5)
        ctx.strokeEllipse(in: CGRect(x: hub.x - r * 1.15, y: hub.y - r * 0.72, width: r * 2.3, height: r * 1.44))
    }

    // Northern mountain range silhouette: Palgongsan
    func drawRidge(points: [CGPoint], closeY: CGFloat, hex: UInt32, rimHex: UInt32) {
        let p = CGMutablePath()
        p.move(to: CGPoint(x: points.first!.x, y: closeY))
        for pt in points { p.addLine(to: pt) }
        p.addLine(to: CGPoint(x: points.last!.x, y: closeY))
        p.closeSubpath()
        ctx.addPath(p)
        ctx.setFillColor(rgba(hex, 0.96))
        ctx.fillPath()
        let rim = CGMutablePath()
        rim.move(to: points[0])
        for pt in points.dropFirst() { rim.addLine(to: pt) }
        ctx.addPath(rim)
        ctx.setStrokeColor(rgba(rimHex, 0.28))
        ctx.setLineWidth(2.0)
        ctx.strokePath()
    }
    let palgongBack = (0...16).map { i -> CGPoint in
        let x = CGFloat(i) * 105 - 30
        let peak = sin(CGFloat(i) * 0.75) * 48 + cos(CGFloat(i) * 1.7) * 24 + 135
        return CGPoint(x: x, y: peak)
    }
    let palgongFront = (0...18).map { i -> CGPoint in
        let x = CGFloat(i) * 95 - 30
        let peak = sin(CGFloat(i) * 0.9 + 1.2) * 32 + 95
        return CGPoint(x: x, y: peak)
    }
    drawRidge(points: palgongBack, closeY: -20, hex: 0x0A1424, rimHex: 0x3D628F)
    drawRidge(points: palgongFront, closeY: -20, hex: 0x070E1A, rimHex: 0x2A476B)

    // Geumho River winding across the north-central basin
    let geumho = CGMutablePath()
    geumho.move(to: CGPoint(x: -50, y: 315))
    geumho.addCurve(to: CGPoint(x: 820, y: 270), control1: CGPoint(x: 240, y: 400), control2: CGPoint(x: 520, y: 195))
    geumho.addCurve(to: CGPoint(x: 1650, y: 365), control1: CGPoint(x: 1120, y: 350), control2: CGPoint(x: 1380, y: 235))
    drawRiver(ctx, path: geumho, width: 66, glowCtx: glow, shimmerHex: 0x29B6F6)

    // Sincheon Stream curving north from Apsan into Geumho
    let sincheon = CGMutablePath()
    sincheon.move(to: CGPoint(x: 785, y: 890))
    sincheon.addCurve(to: CGPoint(x: 850, y: 505), control1: CGPoint(x: 730, y: 740), control2: CGPoint(x: 910, y: 630))
    sincheon.addCurve(to: CGPoint(x: 825, y: 270), control1: CGPoint(x: 800, y: 400), control2: CGPoint(x: 850, y: 330))
    drawRiver(ctx, path: sincheon, width: 38, glowCtx: glow, shimmerHex: 0x38D3F0)

    // Dense metropolitan micro-block cityscape filling the valley floor (city glow feel)
    drawEllipticalGlow(ctx, center: hub, rx: 460, ry: 220, hex: 0x1E3A5F, alpha: 0.35)
    for _ in 0..<760 {
        let ang = rng.range(0, .pi * 2)
        let rad = pow(rng.next(), 0.78) * 720
        let x = hub.x + cos(ang) * rad * 1.18
        let y = hub.y + sin(ang) * rad * 0.56
        if y < 140 || y > 828 || x < 10 || x > 1590 { continue }
        let densityScale: CGFloat = max(0.35, 1.0 - rad / 740.0)
        let bw = rng.range(8, 22) * (0.65 + 0.55 * densityScale)
        let bh = rng.range(7, 17) * (0.65 + 0.55 * densityScale)
        let hgt = rng.range(4, 14 + 24 * densityScale)
        drawIsoBuilding(ctx, rect: CGRect(x: x, y: y, width: bw, height: bh), height: hgt, roofHex: rng.chance(0.5) ? 0x1D314C : 0x273D5C, wallHex: 0x132339, sideHex: 0x0B1626, rng: &rng, windowLitChance: 0.42 * densityScale + 0.14)
    }

    // Soft urban ring beltway enclosing central Daegu
    let beltway = CGMutablePath()
    beltway.addEllipse(in: CGRect(x: hub.x - 365, y: hub.y - 178, width: 730, height: 356))
    drawRoadStroke(ctx, path: beltway, width: 12, asphalt: 0x1A2C44, curb: 0x385376, dashed: true)
    drawLineGlow(glow, path: beltway, width: 2.6, hex: 0x38BDF8, alpha: 0.28)

    // Radial Expressways curving cleanly off-canvas (no abrupt floating endpoints!)
    let expressways: [(CGPath, UInt32)] = [
        ({ let p = CGMutablePath(); p.move(to: CGPoint(x: -60, y: 542)); p.addQuadCurve(to: CGPoint(x: 1660, y: 482), control: CGPoint(x: 800, y: 505)); return p }(), 0xFFB04A), // Dalgubeol-daero
        ({ let p = CGMutablePath(); p.move(to: CGPoint(x: -60, y: 255)); p.addCurve(to: CGPoint(x: 1660, y: 285), control1: CGPoint(x: 520, y: 222), control2: CGPoint(x: 1080, y: 318)); return p }(), 0x38BDF8), // Gyeongbu north
        ({ let p = CGMutablePath(); p.move(to: CGPoint(x: -60, y: 920)); p.addQuadCurve(to: CGPoint(x: 1660, y: 905), control: CGPoint(x: 800, y: 695)); return p }(), 0xFF4D6D), // Apsan southern loop
        ({ let p = CGMutablePath(); p.move(to: CGPoint(x: -60, y: 80)); p.addCurve(to: CGPoint(x: 1660, y: 860), control1: CGPoint(x: 420, y: 300), control2: CGPoint(x: 1120, y: 680)); return p }(), 0x38D9F5), // NW-SE arterial
        ({ let p = CGMutablePath(); p.move(to: CGPoint(x: 1660, y: 95)); p.addCurve(to: CGPoint(x: -60, y: 870), control1: CGPoint(x: 1160, y: 340), control2: CGPoint(x: 460, y: 650)); return p }(), 0xFF4D6D), // NE-SW arterial
    ]
    for (path, hex) in expressways {
        drawRoadStroke(ctx, path: path, width: 16, asphalt: 0x1A2B42, curb: 0x3B5678, dashed: true)
        drawLineGlow(glow, path: path, width: 3.4, hex: hex, alpha: 0.42)
    }

    // Southern mountain range silhouette: Apsan framing the bottom
    let apsanBack = (0...16).map { i -> CGPoint in
        let x = CGFloat(i) * 105 - 30
        let peak = 835 + sin(CGFloat(i) * 0.65 + 0.5) * 42 + cos(CGFloat(i) * 1.4) * 20
        return CGPoint(x: x, y: peak)
    }
    let apsanFront = (0...18).map { i -> CGPoint in
        let x = CGFloat(i) * 95 - 30
        let peak = 890 + sin(CGFloat(i) * 0.85 + 2.0) * 30
        return CGPoint(x: x, y: peak)
    }
    drawRidge(points: apsanBack, closeY: 1020, hex: 0x0A1322, rimHex: 0x45628A)
    drawRidge(points: apsanFront, closeY: 1020, hex: 0x060C16, rimHex: 0x2A4366)

    // Delicate diagonal night-rain streaks across base plate
    ctx.saveGState()
    ctx.setStrokeColor(rgba(0x9ED8FF, 0.08))
    ctx.setLineWidth(1.0)
    for _ in 0..<260 {
        let rx = rng.range(0, CGFloat(w))
        let ry = rng.range(0, CGFloat(h))
        let len = rng.range(24, 62)
        ctx.move(to: CGPoint(x: rx, y: ry))
        ctx.addLine(to: CGPoint(x: rx - len * 0.24, y: ry + len))
    }
    ctx.strokePath()
    ctx.restoreGState()

    // High-drama Crimson & Cyan Intersection Glows + Golden Downtown Core
    drawEllipticalGlow(glow, center: hub, rx: 280, ry: 150, hex: 0xFF9F43, alpha: 0.42)
    let crimsonNodes = [CGPoint(x: 785, y: 505), CGPoint(x: 495, y: 512), CGPoint(x: 1125, y: 496), CGPoint(x: 560, y: 745), CGPoint(x: 1045, y: 735)]
    let cyanNodes = [CGPoint(x: 825, y: 270), CGPoint(x: 515, y: 256), CGPoint(x: 1095, y: 276), CGPoint(x: 785, y: 695), CGPoint(x: 1315, y: 310), CGPoint(x: 275, y: 335)]
    for pt in crimsonNodes {
        drawRadialGlow(glow, center: pt, radius: 112, hex: 0xFF3358, alpha: 0.48, coreAlpha: 0.78)
    }
    for pt in cyanNodes {
        drawRadialGlow(glow, center: pt, radius: 104, hex: 0x22E4FF, alpha: 0.44, coreAlpha: 0.72)
    }
    // Distant summit beacon glows (Palgongsan & Apsan)
    drawRadialGlow(glow, center: CGPoint(x: 790, y: 112), radius: 52, hex: 0xFF4D6D, alpha: 0.34, coreAlpha: 0.65)
    drawRadialGlow(glow, center: CGPoint(x: 775, y: 855), radius: 56, hex: 0x38BDF8, alpha: 0.36, coreAlpha: 0.65)

    addVignette(ctx, w: CGFloat(w), h: CGFloat(h), strength: 0.60, tint: 0x040812)
    addGrain(ctx, w: w, h: h, seed: 606, strength: 0.045)

    let baseURL = outDir.appendingPathComponent("map_ch06_finale_base.jpg")
    let glowURL = outDir.appendingPathComponent("map_ch06_finale_glow.png")
    saveJPEG(ctx.makeImage()!, to: baseURL, quality: 0.88)
    savePNG(glow.makeImage()!, to: glowURL)
    print(String(format: "  [CH06] %dx%d | base=%.1f KB | glow=%.1f KB", w, h, fileSizeKB(baseURL), fileSizeKB(glowURL)))
}

// MARK: - Main

try FileManager.default.createDirectory(at: outDir, withIntermediateDirectories: true)
print("Generating commercial K-Noir 3-layer diorama maps...")
buildCH01JungGu()
buildCH02DongGu()
buildCH03SuseongGu()
buildCH04BukGu()
buildCH05Dalseo()
buildCH06Finale()
print("All 6 chapter diorama pairs complete!")
