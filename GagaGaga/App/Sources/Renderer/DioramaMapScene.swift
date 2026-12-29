import SpriteKit
import UIKit
import GagaCore
import NationalTileKit

/// 60fps SpriteKit 2.5D K-Noir Tilt-Shift Diorama renderer powered by `NationalTileKit`.
/// Strict 3-layer hierarchy + Y-sorted isometric Korean biome tiles + Hero Landmarks + Dopamine Juice:
///   L1: RegionPack biome base/water/park polygons (or legacy OSM graded plate for CH.01) + animated traffic dots + rain
///   L2: Chunk-culled 3-LOD 2.5D Albedo + Additive Emissive tiles + Hero Landmarks (`83타워`, `수성못 분수`, `영도대교`, `첨성대`) + playable roads
///   L3: High-luminance units, alternating red/blue sirens, stunned `?!` bubble, instinct arrow, Hit-Stop zoom, Hot/Cold Treasure Radar
final class DioramaMapScene: SKScene {
    var onSelectNode: ((Int) -> Void)?
    var onCommandOrder: ((Int, Int) -> Void)?       // (unitId, targetNodeId)
    var onCommandBlockEdge: ((Int, Int) -> Void)?   // (unitId, edgeId)
    var onSlowMoChanged: ((Bool) -> Void)?
    var onHoverNodeChanged: ((Int?) -> Void)?

    private weak var engine: ChaseEngine?
    private var selectedUnitId: Int = 0
    private var highlightedNodeId: Int?
    private var isBlockTargetingMode: Bool = false
    private var isTaxiBookingMode: Bool = false

    // Shared NationalTileKit Atlas Resources
    private static var cachedManifest: TileAtlasManifest?
    private static var cachedAlbedoAtlas: SKTexture?
    private static var cachedDayAlbedoAtlas: SKTexture?
    private static var cachedEmissiveAtlas: SKTexture?
    private var activeRegionPack: RegionPack?
    private var activeStreamer: TileChunkStreamer?

    // Layers
    private let mapRoot = SKNode()
    private let baseSprite = SKSpriteNode()
    private let glowSprite = SKSpriteNode()
    private let daylightScreenNode = SKSpriteNode()
    private let tilePolyLayer = SKNode()
    private let tileRoadLayer = SKNode()
    private let trafficLayer = SKNode()
    private let tileBuildingLayer = SKNode()
    private let tintOverlay = SKSpriteNode()
    private let atmosphereLayer = SKNode()
    private let roadLayer = SKNode()
    private let edgeOverlayLayer = SKNode()
    private let nodeLayer = SKNode()
    private let heatTrailLayer = SKNode()
    private let treasureLayer = SKNode()
    private let effectLayer = SKNode()
    private let pincerBeamLayer = SKNode()
    private let unitLayer = SKNode()
    private let dragLayer = SKNode()
    private let vignetteLayer = SKNode()
    private let cityBloomLayer = SKNode()
    private let rainSplashLayer = SKNode()
    private let speedLinesLayer = SKNode()
    private var rainEmitter: SKEmitterNode?
    private var rainMistEmitter: SKEmitterNode?
    private var cityBloomNodes: [(node: SKSpriteNode, baseAlpha: CGFloat, phase: Double, speed: Double)] = []
    private var trafficLightNodes: [(node: SKShapeNode, phase: Double)] = []
    private var activeCityEventKind: DynamicCityEventKind?
    private var lastRainSplashTime: TimeInterval = 0
    private var lastLightningTime: TimeInterval = 0
    private var dragPathGlowNode: SKShapeNode?
    private var dragReticleNode: SKNode?
    private var activeTimeOfDay: TimeOfDay = .nightRain
    private var dawnFogNodes: [(node: SKShapeNode, speed: CGFloat, baseY: CGFloat)] = []
    private var cloudShadowNodes: [(node: SKShapeNode, speed: CGFloat, baseY: CGFloat)] = []

    // Cached layout
    private var mapRect: CGRect = .zero
    private var loadedChapterId: String?
    private var cameraZoom: CGFloat = 1.0
    private var lastLOD: LODLevel = .lod1Tactical

    // Dynamic node caches
    private var unitNodes: [Int: SKNode] = [:]
    private var unitCarNodes: [Int: SKNode] = [:]
    private var unitMotoNodes: [Int: SKNode] = [:]
    private var unitAllyCarNodes: [Int: SKNode] = [:]
    private var unitMetroHaloNodes: [Int: SKNode] = [:]
    private var unitPortraitGroups: [Int: SKNode] = [:]
    private var unitLightbarRed: [Int: SKShapeNode] = [:]
    private var unitLightbarBlue: [Int: SKShapeNode] = [:]
    private var unitHeadlightCones: [Int: SKShapeNode] = [:]
    private var unitStealthRings: [Int: SKShapeNode] = [:]
    private var lastUnitHeadings: [Int: CGFloat] = [:]
    private var dispatchTaxiNode: SKNode?
    private var sirenLeftNodes: [Int: SKSpriteNode] = [:]
    private var sirenRightNodes: [Int: SKSpriteNode] = [:]
    private var stunBubbles: [Int: SKLabelNode] = [:]
    private var trafficDots: [(node: SKShapeNode, path: [TilePoint], phase: CGFloat, speed: CGFloat)] = []
    private var metroTrainRoot: SKNode?
    private var metroCarNodes: [SKNode] = []
    private var metroCouplerNodes: [SKNode] = []
    private var metroHeadlightCone: SKShapeNode?
    private var brokerNode: SKNode?
    private var lastKnownThiefMarker: SKNode?
    private var instinctMarker: SKShapeNode?
    private var feverRing: SKShapeNode?
    private var droneRing: SKShapeNode?
    private var searchlightNode: SKNode?
    private var bridgeBeaconNode: SKNode?
    private var routeChevronLayer = SKNode()
    private var trailLayer = SKNode()
    private var unitTrailHistory: [Int: [CGPoint]] = [:]
    private var sirenConeLeftNodes: [Int: SKShapeNode] = [:]
    private var sirenConeRightNodes: [Int: SKShapeNode] = [:]
    private var waterShaders: [SKShader] = []
    private var treasureNodes: [String: SKNode] = [:]
    private var nodeMarkers: [Int: SKShapeNode] = [:]
    private var nodeRings: [Int: SKShapeNode] = [:]
    private var blockLines: [Int: SKShapeNode] = [:]
    private var dispatchLine: SKShapeNode?
    private var dragPreviewLine: SKShapeNode?
    private var radarPulseRing: SKShapeNode?
    private var fogFlashNodes: [String: SKShapeNode] = [:]
    private var fieldDropNodes: [String: SKNode] = [:]
    private var chopperLockBeam: SKShapeNode?

    // Drag & Juice state
    private var draggingUnitId: Int?
    private var hoverTargetNodeId: Int?
    private var pulseTime: Double = 0
    private var isTruthRevealMode: Bool = false
    private var customReplaySnapshot: ReplaySnapshot?
    private var hitStopFlashNode: SKSpriteNode?

    private static let radialGlowTexture: SKTexture = {
        let size = 128
        let renderer = UIGraphicsImageRenderer(size: CGSize(width: size, height: size))
        let img = renderer.image { ctx in
            let cg = ctx.cgContext
            let colors = [UIColor.white.withAlphaComponent(0.95).cgColor,
                          UIColor.white.withAlphaComponent(0.35).cgColor,
                          UIColor.clear.cgColor] as CFArray
            let locs: [CGFloat] = [0.0, 0.38, 1.0]
            if let grad = CGGradient(colorsSpace: CGColorSpaceCreateDeviceRGB(), colors: colors, locations: locs) {
                let c = CGPoint(x: size / 2, y: size / 2)
                cg.drawRadialGradient(grad, startCenter: c, startRadius: 0, endCenter: c, endRadius: CGFloat(size / 2), options: [])
            }
        }
        return SKTexture(image: img)
    }()

    override init(size: CGSize) {
        super.init(size: size)
        scaleMode = .resizeFill
        backgroundColor = UIColor(red: 0.039, green: 0.055, blue: 0.098, alpha: 1)
        Self.ensureAtlasLoaded()
        setupLayers()
    }

    required init?(coder aDecoder: NSCoder) {
        fatalError("init(coder:) has not been implemented")
    }

    private static func ensureAtlasLoaded() {
        guard cachedManifest == nil else { return }
        if let manifestURL = Bundle.main.url(forResource: "atlas_manifest", withExtension: "json", subdirectory: "TileKit"),
           let manifest = try? RegionPackLoader.loadManifest(from: manifestURL) {
            cachedManifest = manifest
        }
        if let albedoURL = Bundle.main.url(forResource: "atlas_korea_albedo", withExtension: "png", subdirectory: "TileKit"),
           let img = UIImage(contentsOfFile: albedoURL.path) {
            cachedAlbedoAtlas = SKTexture(image: img)
        }
        if let dayURL = Bundle.main.url(forResource: "atlas_korea_day_albedo", withExtension: "png", subdirectory: "TileKit"),
           let dayImg = UIImage(contentsOfFile: dayURL.path) {
            cachedDayAlbedoAtlas = SKTexture(image: dayImg)
        }
        if let emissiveURL = Bundle.main.url(forResource: "atlas_korea_emissive", withExtension: "png", subdirectory: "TileKit"),
           let img = UIImage(contentsOfFile: emissiveURL.path) {
            cachedEmissiveAtlas = SKTexture(image: img)
        }
    }

    private func loadRegionPack(id: String) -> RegionPack? {
        guard let url = Bundle.main.url(forResource: "\(id).regionpack", withExtension: "json", subdirectory: "TileKit/Regions")
                ?? Bundle.main.url(forResource: "\(id).regionpack", withExtension: "json", subdirectory: "TileKit") else {
            return nil
        }
        return try? RegionPackLoader.loadPack(from: url)
    }

    private func setupLayers() {
        addChild(mapRoot)
        baseSprite.zPosition = 0
        glowSprite.zPosition = 1
        glowSprite.blendMode = .add
        glowSprite.alpha = 0.72
        daylightScreenNode.zPosition = 1.5
        daylightScreenNode.blendMode = .screen
        daylightScreenNode.isHidden = true
        tilePolyLayer.zPosition = 2
        tileRoadLayer.zPosition = 3
        trafficLayer.zPosition = 4
        cityBloomLayer.zPosition = 5.5
        tileBuildingLayer.zPosition = 6
        tintOverlay.zPosition = 8
        atmosphereLayer.zPosition = 9
        rainSplashLayer.zPosition = 10.5
        roadLayer.zPosition = 12
        edgeOverlayLayer.zPosition = 14
        heatTrailLayer.zPosition = 16
        nodeLayer.zPosition = 18
        treasureLayer.zPosition = 22
        effectLayer.zPosition = 25
        pincerBeamLayer.zPosition = 26
        routeChevronLayer.zPosition = 20
        trailLayer.zPosition = 28
        unitLayer.zPosition = 32
        dragLayer.zPosition = 45
        vignetteLayer.zPosition = 48

        mapRoot.addChild(baseSprite)
        mapRoot.addChild(glowSprite)
        mapRoot.addChild(daylightScreenNode)
        mapRoot.addChild(tilePolyLayer)
        mapRoot.addChild(tileRoadLayer)
        mapRoot.addChild(trafficLayer)
        mapRoot.addChild(cityBloomLayer)
        mapRoot.addChild(tileBuildingLayer)
        mapRoot.addChild(tintOverlay)
        mapRoot.addChild(atmosphereLayer)
        mapRoot.addChild(rainSplashLayer)
        mapRoot.addChild(roadLayer)
        mapRoot.addChild(edgeOverlayLayer)
        mapRoot.addChild(heatTrailLayer)
        mapRoot.addChild(nodeLayer)
        mapRoot.addChild(routeChevronLayer)
        mapRoot.addChild(treasureLayer)
        mapRoot.addChild(effectLayer)
        mapRoot.addChild(pincerBeamLayer)
        mapRoot.addChild(trailLayer)
        mapRoot.addChild(unitLayer)
        mapRoot.addChild(dragLayer)
        mapRoot.addChild(vignetteLayer)

        let flash = SKSpriteNode(color: .white, size: CGSize(width: 2048, height: 2048))
        flash.alpha = 0
        flash.zPosition = 60
        addChild(flash)
        hitStopFlashNode = flash

        speedLinesLayer.zPosition = 52
        addChild(speedLinesLayer)
    }

    override func didChangeSize(_ oldSize: CGSize) {
        super.didChangeSize(oldSize)
        guard let chapter = engine?.chapter else {
            buildTiltShiftVignette()
            return
        }
        layoutMap(for: chapter)
        configureAtmosphere(for: chapter.timeOfDay)
        buildTiltShiftVignette()
        rebuildRegionTiles(for: chapter)
        rebuildStaticGraph(for: chapter)
        if let engine {
            syncState(engine: engine, selectedUnitId: selectedUnitId, highlightedNodeId: highlightedNodeId, blockMode: isBlockTargetingMode, taxiMode: isTaxiBookingMode)
        }
    }

    func triggerDispatchRipple(nodeId: Int, isPolice: Bool) {
        guard let node = engine?.chapter.node(id: nodeId) else { return }
        let pt = scenePoint(normX: node.x, normY: node.y)
        let color = isPolice
            ? UIColor(red: 0.22, green: 0.74, blue: 0.97, alpha: 0.95)
            : UIColor(red: 0.98, green: 0.80, blue: 0.08, alpha: 0.95)
        for ringIdx in 0..<2 {
            let ring = SKShapeNode(circleOfRadius: 10)
            ring.position = pt
            ring.fillColor = .clear
            ring.strokeColor = color
            ring.lineWidth = ringIdx == 0 ? 3.2 : 1.8
            ring.zPosition = 27
            effectLayer.addChild(ring)
            let delay = SKAction.wait(forDuration: Double(ringIdx) * 0.11)
            let expand = SKAction.group([
                SKAction.scale(to: ringIdx == 0 ? 3.8 : 4.8, duration: 0.55),
                SKAction.fadeOut(withDuration: 0.55)
            ])
            expand.timingMode = .easeOut
            ring.run(SKAction.sequence([delay, expand, SKAction.removeFromParent()]))
        }
    }

    func triggerClutchZoomPunch(normPoint: NormPoint? = nil, intensity: CGFloat = 1.14) {
        let anchorPt: CGPoint
        if let normPoint {
            anchorPt = scenePoint(normX: normPoint.x, normY: normPoint.y)
        } else {
            anchorPt = CGPoint(x: size.width * 0.5, y: size.height * 0.5)
        }
        let targetPos = CGPoint(
            x: (size.width * 0.5 - anchorPt.x) * (intensity - 1.0) * 0.55,
            y: (size.height * 0.5 - anchorPt.y) * (intensity - 1.0) * 0.55
        )
        mapRoot.removeAction(forKey: "clutchZoom")
        let zoomIn = SKAction.group([
            SKAction.scale(to: intensity, duration: 0.14),
            SKAction.move(to: targetPos, duration: 0.14)
        ])
        zoomIn.timingMode = .easeOut
        let hold = SKAction.wait(forDuration: 0.22)
        let zoomOut = SKAction.group([
            SKAction.scale(to: 1.0, duration: 0.42),
            SKAction.move(to: .zero, duration: 0.42)
        ])
        zoomOut.timingMode = .easeInEaseOut
        mapRoot.run(SKAction.sequence([zoomIn, hold, zoomOut]), withKey: "clutchZoom")

        // Subtle impact flash
        hitStopFlashNode?.size = size
        hitStopFlashNode?.position = CGPoint(x: size.width * 0.5, y: size.height * 0.5)
        hitStopFlashNode?.removeAllActions()
        hitStopFlashNode?.run(SKAction.sequence([
            SKAction.fadeAlpha(to: 0.18, duration: 0.04),
            SKAction.fadeAlpha(to: 0.0, duration: 0.26)
        ]))
    }

    func triggerCameraShake(amplitude: CGFloat = 7.0, duration: Double = 0.24) {
        mapRoot.removeAction(forKey: "camShake")
        let steps = 7
        let stepDur = duration / Double(steps)
        var actions: [SKAction] = []
        for i in 0..<steps {
            let decay = CGFloat(1.0 - Double(i) / Double(steps))
            let dx = (i % 2 == 0 ? 1.0 : -1.0) * amplitude * decay
            let dy = (i % 3 == 0 ? 0.6 : -0.6) * amplitude * decay
            actions.append(SKAction.move(to: CGPoint(x: dx, y: dy), duration: stepDur))
        }
        actions.append(SKAction.move(to: .zero, duration: stepDur))
        mapRoot.run(SKAction.sequence(actions), withKey: "camShake")
    }

    func triggerSprintBurst(unitId: Int, isPolice: Bool) {
        guard let uNode = unitNodes[unitId] else { return }
        let pt = uNode.position
        let accent = isPolice
            ? UIColor(red: 0.22, green: 0.74, blue: 0.97, alpha: 0.95)
            : UIColor(red: 0.98, green: 0.80, blue: 0.08, alpha: 0.95)
        for idx in 0..<2 {
            let ring = SKShapeNode(circleOfRadius: 12)
            ring.position = pt
            ring.fillColor = .clear
            ring.strokeColor = idx == 0 ? accent : .white
            ring.lineWidth = idx == 0 ? 3.5 : 2.0
            ring.zPosition = 34
            effectLayer.addChild(ring)
            let anim = SKAction.group([
                SKAction.scale(to: idx == 0 ? 3.6 : 2.4, duration: 0.36),
                SKAction.fadeOut(withDuration: 0.36)
            ])
            anim.timingMode = .easeOut
            ring.run(SKAction.sequence([SKAction.wait(forDuration: Double(idx) * 0.06), anim, SKAction.removeFromParent()]))
        }
        let burst = SKLabelNode(fontNamed: "AppleSDGothicNeo-Heavy")
        burst.text = isPolice ? "폭주!" : "질주!"
        burst.fontSize = 13
        burst.fontColor = accent
        burst.position = CGPoint(x: pt.x, y: pt.y + 24)
        burst.zPosition = 36
        effectLayer.addChild(burst)
        burst.run(SKAction.sequence([
            SKAction.group([SKAction.moveBy(x: 0, y: 22, duration: 0.55), SKAction.fadeOut(withDuration: 0.55)]),
            SKAction.removeFromParent()
        ]))
        triggerCameraShake(amplitude: 5.5, duration: 0.18)
    }

    func triggerFieldItemVFX(role: GameRole, item: FieldItemKind, normPoint: NormPoint) {
        let pt = scenePoint(normX: normPoint.x, normY: normPoint.y)
        let fxRoot = SKNode()
        fxRoot.position = pt
        fxRoot.zPosition = 37
        effectLayer.addChild(fxRoot)

        switch item {
        case .empPulse:
            for idx in 0..<3 {
                let ring = SKShapeNode(circleOfRadius: 18)
                ring.fillColor = .clear
                ring.strokeColor = UIColor(red: 0.15, green: 0.88, blue: 1.0, alpha: 0.95)
                ring.lineWidth = idx == 0 ? 4.0 : 2.2
                fxRoot.addChild(ring)
                let expand = SKAction.group([
                    SKAction.scale(to: CGFloat(5.5 + Double(idx) * 2.4), duration: 0.55),
                    SKAction.fadeOut(withDuration: 0.55)
                ])
                expand.timingMode = .easeOut
                ring.run(SKAction.sequence([SKAction.wait(forDuration: Double(idx) * 0.08), expand, SKAction.removeFromParent()]))
            }
            triggerCameraShake(amplitude: 8.5, duration: 0.28)

        case .chopperBeam:
            let ring = SKShapeNode(circleOfRadius: 34)
            ring.fillColor = UIColor(white: 1.0, alpha: 0.18)
            ring.strokeColor = UIColor(red: 0.55, green: 0.88, blue: 1.0, alpha: 0.95)
            ring.lineWidth = 3.0
            fxRoot.addChild(ring)
            ring.run(SKAction.sequence([
                SKAction.group([SKAction.scale(to: 2.2, duration: 0.45), SKAction.fadeOut(withDuration: 0.45)]),
                SKAction.removeFromParent()
            ]))

        case .flashRoadblock:
            let burst = SKShapeNode(circleOfRadius: 20)
            burst.fillColor = UIColor(red: 0.98, green: 0.22, blue: 0.26, alpha: 0.30)
            burst.strokeColor = UIColor(red: 0.98, green: 0.22, blue: 0.26, alpha: 0.95)
            burst.lineWidth = 4.0
            fxRoot.addChild(burst)
            burst.run(SKAction.sequence([
                SKAction.group([SKAction.scale(to: 3.4, duration: 0.42), SKAction.fadeOut(withDuration: 0.42)]),
                SKAction.removeFromParent()
            ]))
            triggerCameraShake(amplitude: 7.0, duration: 0.22)

        case .smokeBomb:
            for i in 0..<10 {
                let ang = CGFloat(i) * (.pi * 2.0 / 10.0)
                let puff = SKShapeNode(circleOfRadius: 12 + CGFloat(i % 3) * 4)
                puff.fillColor = i % 3 == 0
                    ? UIColor(red: 0.96, green: 0.62, blue: 0.08, alpha: 0.48)
                    : UIColor(red: 0.55, green: 0.62, blue: 0.72, alpha: 0.68)
                puff.strokeColor = .clear
                fxRoot.addChild(puff)
                let mv = SKAction.move(by: CGVector(dx: cos(ang) * 46, dy: sin(ang) * 46), duration: 0.85)
                mv.timingMode = .easeOut
                puff.run(SKAction.sequence([
                    SKAction.group([mv, SKAction.scale(to: 2.3, duration: 0.85), SKAction.fadeOut(withDuration: 0.85)]),
                    SKAction.removeFromParent()
                ]))
            }
            triggerCameraShake(amplitude: 6.0, duration: 0.20)

        case .phantomSiren:
            for idx in 0..<2 {
                let ring = SKShapeNode(circleOfRadius: 16)
                ring.fillColor = .clear
                ring.strokeColor = idx == 0 ? UIColor(red: 0.98, green: 0.80, blue: 0.08, alpha: 0.95) : UIColor(red: 0.98, green: 0.25, blue: 0.25, alpha: 0.95)
                ring.lineWidth = 3.0
                fxRoot.addChild(ring)
                ring.run(SKAction.sequence([
                    SKAction.wait(forDuration: Double(idx) * 0.14),
                    SKAction.group([SKAction.scale(to: 4.5, duration: 0.6), SKAction.fadeOut(withDuration: 0.6)]),
                    SKAction.removeFromParent()
                ]))
            }

        case .nitroBoost:
            for idx in 0..<2 {
                let ring = SKShapeNode(circleOfRadius: 14)
                ring.fillColor = .clear
                ring.strokeColor = idx == 0 ? UIColor(red: 0.98, green: 0.80, blue: 0.08, alpha: 1.0) : UIColor(red: 1.0, green: 0.42, blue: 0.12, alpha: 0.95)
                ring.lineWidth = 3.5
                fxRoot.addChild(ring)
                ring.run(SKAction.sequence([
                    SKAction.wait(forDuration: Double(idx) * 0.07),
                    SKAction.group([SKAction.scale(to: 3.8, duration: 0.4), SKAction.fadeOut(withDuration: 0.4)]),
                    SKAction.removeFromParent()
                ]))
            }
            triggerCameraShake(amplitude: 6.0, duration: 0.20)
        }

        let tag = SKLabelNode(fontNamed: "AppleSDGothicNeo-Heavy")
        tag.text = item.displayName + "!"
        tag.fontSize = 13.5
        tag.fontColor = role == .police ? UIColor(red: 0.45, green: 0.90, blue: 1.0, alpha: 1.0) : UIColor(red: 0.99, green: 0.88, blue: 0.35, alpha: 1.0)
        tag.position = CGPoint(x: 0, y: 26)
        fxRoot.addChild(tag)
        tag.run(SKAction.sequence([
            SKAction.group([SKAction.moveBy(x: 0, y: 24, duration: 0.72), SKAction.fadeOut(withDuration: 0.72)]),
            SKAction.removeFromParent()
        ]))
        fxRoot.run(SKAction.sequence([SKAction.wait(forDuration: 0.95), SKAction.removeFromParent()]))
    }

    func setZoomLevel(_ zoom: CGFloat) {
        let clamped = max(0.75, min(2.0, zoom))
        cameraZoom = clamped
        guard let chapter = engine?.chapter else { return }
        let newLOD = TileChunkStreamer.lodLevel(forZoom: Double(clamped))
        if newLOD != lastLOD {
            lastLOD = newLOD
            rebuildRegionTiles(for: chapter)
        }
    }

    func configure(with engine: ChaseEngine) {
        self.engine = engine
        self.customReplaySnapshot = nil
        self.isTruthRevealMode = false
        let chapter = engine.chapter
        if loadedChapterId != chapter.id {
            loadedChapterId = chapter.id
            activeRegionPack = loadRegionPack(id: chapter.regionPackId)
            activeStreamer = activeRegionPack.map { TileChunkStreamer(pack: $0) }
            loadTextures(for: chapter)
            configureAtmosphere(for: chapter.timeOfDay)
            buildTiltShiftVignette()
            layoutMap(for: chapter)
            rebuildRegionTiles(for: chapter)
            rebuildStaticGraph(for: chapter)
        }
        syncState(engine: engine, selectedUnitId: selectedUnitId, highlightedNodeId: highlightedNodeId, blockMode: isBlockTargetingMode, taxiMode: isTaxiBookingMode)
    }

    func configureReplay(chapter: ChapterDefinition, snapshot: ReplaySnapshot, showTruth: Bool) {
        let switchedToReplay = (customReplaySnapshot == nil)
        self.customReplaySnapshot = snapshot
        self.isTruthRevealMode = showTruth
        if loadedChapterId != chapter.id || switchedToReplay {
            loadedChapterId = chapter.id
            activeRegionPack = loadRegionPack(id: chapter.regionPackId)
            activeStreamer = activeRegionPack.map { TileChunkStreamer(pack: $0) }
            loadTextures(for: chapter)
            configureAtmosphere(for: chapter.timeOfDay)
            buildTiltShiftVignette()
            layoutMap(for: chapter)
            rebuildRegionTiles(for: chapter)
            rebuildStaticGraph(for: chapter)
        }
        renderReplaySnapshot(chapter: chapter, snapshot: snapshot, showTruth: showTruth)
    }

    private func loadTextures(for chapter: ChapterDefinition) {
        // Use graded OSM raster plate for CH.01 Jung-gu (with TileKit hero/overlays on top!)
        // For national chapters (Busan, Gyeongju) & TileKit districts without legacy raster assets, use crisp biome canvas!
        if UIImage(named: chapter.mapBaseAsset) != nil {
            baseSprite.texture = SKTexture(image: UIImage(named: chapter.mapBaseAsset)!)
            baseSprite.isHidden = false
            glowSprite.texture = UIImage(named: chapter.mapGlowAsset).map { SKTexture(image: $0) }
            glowSprite.isHidden = (glowSprite.texture == nil)
        } else {
            baseSprite.texture = nil
            baseSprite.isHidden = true
            glowSprite.texture = nil
            glowSprite.isHidden = true
        }
    }

    private func configureAtmosphere(for timeOfDay: TimeOfDay) {
        activeTimeOfDay = timeOfDay
        rainEmitter?.removeFromParent()
        rainEmitter = nil
        rainMistEmitter?.removeFromParent()
        rainMistEmitter = nil
        rainSplashLayer.removeAllChildren()
        atmosphereLayer.removeAllChildren()
        dawnFogNodes.removeAll()
        cloudShadowNodes.removeAll()

        let viewW = max(size.width, 1)
        let viewH = max(size.height, 1)

        switch timeOfDay {
        case .dawn:
            backgroundColor = UIColor(red: 0.14, green: 0.17, blue: 0.28, alpha: 1.0)
            tintOverlay.color = UIColor(red: 0.36, green: 0.25, blue: 0.42, alpha: 0.12)
            glowSprite.alpha = 0.58
            daylightScreenNode.isHidden = true

            // Peach-amber dawn horizon glow on upper right
            let horizonGlow = SKSpriteNode(texture: Self.radialGlowTexture)
            horizonGlow.size = CGSize(width: viewW * 1.15, height: viewH * 0.95)
            horizonGlow.position = CGPoint(x: viewW * 0.80, y: viewH * 0.84)
            horizonGlow.color = UIColor(red: 0.96, green: 0.62, blue: 0.42, alpha: 1.0)
            horizonGlow.colorBlendFactor = 1.0
            horizonGlow.blendMode = .add
            horizonGlow.alpha = 0.20
            atmosphereLayer.addChild(horizonGlow)

            // 5 drifting translucent morning mist ribbons
            for idx in 0..<5 {
                let w = viewW * (0.36 + CGFloat(idx % 3) * 0.14)
                let h = 44 + CGFloat(idx % 2) * 26
                let fog = SKShapeNode(ellipseOf: CGSize(width: w, height: h))
                let baseY = viewH * (0.16 + CGFloat(idx) * 0.16)
                fog.position = CGPoint(x: viewW * CGFloat(idx) * 0.25, y: baseY)
                fog.fillColor = UIColor(red: 0.80, green: 0.84, blue: 0.88, alpha: 0.08 + CGFloat(idx % 3) * 0.022)
                fog.strokeColor = .clear
                atmosphereLayer.addChild(fog)
                dawnFogNodes.append((node: fog, speed: 9.0 + CGFloat(idx % 3) * 4.5, baseY: baseY))
            }

        case .day:
            backgroundColor = UIColor(red: 0.62, green: 0.72, blue: 0.80, alpha: 1.0)
            tintOverlay.color = UIColor(red: 1.0, green: 0.95, blue: 0.84, alpha: 0.09)
            glowSprite.alpha = 0.0
            if !baseSprite.isHidden {
                daylightScreenNode.color = UIColor(red: 0.52, green: 0.54, blue: 0.55, alpha: 0.36)
                daylightScreenNode.colorBlendFactor = 1.0
                daylightScreenNode.isHidden = false
            } else {
                daylightScreenNode.isHidden = true
            }

            // Soft warm top-left sunlit wash + 3 subtle drifting cloud shadows for living daytime depth
            let sunGlow = SKSpriteNode(texture: Self.radialGlowTexture)
            sunGlow.size = CGSize(width: viewW * 1.15, height: viewH * 1.15)
            sunGlow.position = CGPoint(x: viewW * 0.14, y: viewH * 0.90)
            sunGlow.color = UIColor(red: 1.0, green: 0.95, blue: 0.80, alpha: 1.0)
            sunGlow.colorBlendFactor = 1.0
            sunGlow.blendMode = .add
            sunGlow.alpha = 0.10
            atmosphereLayer.addChild(sunGlow)

            for idx in 0..<3 {
                let cw = viewW * (0.28 + CGFloat(idx) * 0.08)
                let ch = 78 + CGFloat(idx % 2) * 34
                let cloud = SKShapeNode(ellipseOf: CGSize(width: cw, height: ch))
                let baseY = viewH * (0.24 + CGFloat(idx) * 0.28)
                cloud.position = CGPoint(x: viewW * CGFloat(idx) * 0.36, y: baseY)
                cloud.fillColor = UIColor(red: 0.16, green: 0.26, blue: 0.38, alpha: 0.055)
                cloud.strokeColor = .clear
                atmosphereLayer.addChild(cloud)
                cloudShadowNodes.append((node: cloud, speed: 6.5 + CGFloat(idx) * 2.4, baseY: baseY))
            }

        case .nightRain:
            backgroundColor = UIColor(red: 0.039, green: 0.055, blue: 0.098, alpha: 1.0)
            tintOverlay.color = UIColor(red: 0.04, green: 0.07, blue: 0.16, alpha: 0.24)
            glowSprite.alpha = 0.95
            daylightScreenNode.isHidden = true
            addRainEffect()
        }
    }

    private func buildTiltShiftVignette() {
        vignetteLayer.removeAllChildren()
        guard size.width > 10, size.height > 10 else { return }
        let bandH = size.height * 0.14

        let (topAlpha, botAlpha, edgeColor, grainAlpha): (CGFloat, CGFloat, UIColor, CGFloat) = {
            switch activeTimeOfDay {
            case .day:
                return (0.14, 0.20, UIColor(red: 0.12, green: 0.23, blue: 0.37, alpha: 1.0), 0.02)
            case .dawn:
                return (0.34, 0.40, UIColor(red: 0.06, green: 0.09, blue: 0.16, alpha: 1.0), 0.04)
            case .nightRain:
                return (0.50, 0.58, UIColor(red: 0.012, green: 0.020, blue: 0.039, alpha: 1.0), 0.06)
            }
        }()

        let topGrad = makeLinearBandTexture(topAlpha: topAlpha, bottomAlpha: 0.0, tint: edgeColor)
        let top = SKSpriteNode(texture: topGrad, size: CGSize(width: size.width, height: bandH))
        top.anchorPoint = CGPoint(x: 0.5, y: 1.0)
        top.position = CGPoint(x: size.width * 0.5, y: size.height)
        vignetteLayer.addChild(top)

        let botGrad = makeLinearBandTexture(topAlpha: 0.0, bottomAlpha: botAlpha, tint: edgeColor)
        let bot = SKSpriteNode(texture: botGrad, size: CGSize(width: size.width, height: bandH))
        bot.anchorPoint = CGPoint(x: 0.5, y: 0.0)
        bot.position = CGPoint(x: size.width * 0.5, y: 0)
        vignetteLayer.addChild(bot)

        // Subtle film-grain & wet-lens sheen texture (procedural, ultra-light)
        let grainNode = SKSpriteNode(texture: Self.filmGrainTexture, size: size)
        grainNode.position = CGPoint(x: size.width * 0.5, y: size.height * 0.5)
        grainNode.alpha = grainAlpha
        vignetteLayer.addChild(grainNode)
    }

    private static let filmGrainTexture: SKTexture = {
        let sz = 128
        let img = UIGraphicsImageRenderer(size: CGSize(width: sz, height: sz)).image { ctx in
            let cg = ctx.cgContext
            var seed: UInt64 = 0x517CC1B727220A95
            for y in stride(from: 0, to: sz, by: 2) {
                for x in stride(from: 0, to: sz, by: 2) {
                    seed = seed &* 6364136223846793005 &+ 1442695040888963407
                    let v = CGFloat((seed >> 32) & 0xFF) / 255.0
                    if v > 0.56 {
                        cg.setFillColor(UIColor(white: v, alpha: 0.35).cgColor)
                        cg.fill(CGRect(x: x, y: y, width: 2, height: 2))
                    }
                }
            }
        }
        return SKTexture(image: img)
    }()

    private func makeWaterShimmerShader(isSea: Bool, timeOfDay: TimeOfDay, aspect: CGFloat = 1.0) -> SKShader {
        let source: String
        switch timeOfDay {
        case .day:
            let baseR = isSea ? "0.14" : "0.20"
            let baseG = isSea ? "0.52" : "0.62"
            let baseB = isSea ? "0.78" : "0.86"
            source = """
            void main() {
                vec2 uv = vec2(v_tex_coord.x * u_aspect, v_tex_coord.y);
                float t = u_time * 1.25;
                float w1 = sin(uv.x * 16.0 + t + uv.y * 8.0) * 0.5 + 0.5;
                float w2 = sin(uv.y * 22.0 - t * 0.80 + uv.x * 10.0) * 0.5 + 0.5;
                float shimmer = pow(w1 * w2, 2.8);
                vec3 baseCol = vec3(\(baseR), \(baseG), \(baseB));
                vec3 sunGlint = vec3(1.0, 0.98, 0.90) * shimmer * 0.44;
                float waveBand = smoothstep(0.76, 0.96, w1) * 0.06;
                gl_FragColor = vec4(baseCol + sunGlint + vec3(0.45, 0.82, 0.96) * waveBand, 0.97);
            }
            """
        case .dawn:
            let baseR = isSea ? "0.08" : "0.12"
            let baseG = isSea ? "0.24" : "0.30"
            let baseB = isSea ? "0.40" : "0.46"
            source = """
            void main() {
                vec2 uv = vec2(v_tex_coord.x * u_aspect, v_tex_coord.y);
                float t = u_time * 1.10;
                float w1 = sin(uv.x * 15.0 + t + uv.y * 7.0) * 0.5 + 0.5;
                float w2 = sin(uv.y * 20.0 - t * 0.72 + uv.x * 9.0) * 0.5 + 0.5;
                float shimmer = pow(w1 * w2, 2.9);
                vec3 baseCol = vec3(\(baseR), \(baseG), \(baseB));
                vec3 dawnGlint = vec3(0.96, 0.68, 0.46) * shimmer * 0.36;
                float mist = smoothstep(0.68, 1.0, w2) * 0.06;
                gl_FragColor = vec4(baseCol + dawnGlint + vec3(0.55, 0.68, 0.82) * mist, 0.96);
            }
            """
        case .nightRain:
            let baseR = isSea ? "0.035" : "0.055"
            let baseG = isSea ? "0.105" : "0.145"
            let baseB = isSea ? "0.195" : "0.245"
            source = """
            void main() {
                vec2 uv = vec2(v_tex_coord.x * u_aspect, v_tex_coord.y);
                float t = u_time * 1.35;
                float w1 = sin(uv.x * 16.0 + t + uv.y * 8.0) * 0.5 + 0.5;
                float w2 = sin(uv.y * 22.0 - t * 0.80 + uv.x * 10.0) * 0.5 + 0.5;
                float shimmer = pow(w1 * w2, 2.9);
                vec3 baseCol = vec3(\(baseR), \(baseG), \(baseB));
                vec3 glint = vec3(0.32, 0.72, 0.92) * shimmer * 0.36;
                float neon = smoothstep(0.90, 1.0, w1 * (0.6 + 0.4 * sin(t * 1.7 + uv.x * 5.0)));
                vec3 sirenRefl = mix(vec3(0.96, 0.24, 0.32), vec3(0.20, 0.62, 1.0), sin(t * 2.2) * 0.5 + 0.5) * neon * 0.14;
                gl_FragColor = vec4(baseCol + glint + sirenRefl, 0.96);
            }
            """
        }
        let shader = SKShader(source: source, uniforms: [
            SKUniform(name: "u_aspect", float: Float(max(0.18, min(5.5, aspect))))
        ])
        shader.attributes = []
        waterShaders.append(shader)
        return shader
    }

    private func groundColor(for biome: NationalTileKit.BiomeKind, timeOfDay: TimeOfDay) -> UIColor {
        switch timeOfDay {
        case .nightRain:
            return uiColor(hex: biome.basePaletteHex)
        case .dawn:
            return blendColor(uiColor(hex: biome.basePaletteHex), with: uiColor(hex: "#334155"), fraction: 0.28)
        case .day:
            switch biome {
            case .harborCoast: return uiColor(hex: "#CEDAE2")
            case .historicMarket: return uiColor(hex: "#DDD4C0")
            case .ruralStation: return uiColor(hex: "#C5D7C6")
            case .metroDowntown, .industrialHighway: return uiColor(hex: "#CFD8E0")
            }
        }
    }

    private func blendColor(_ c1: UIColor, with c2: UIColor, fraction: CGFloat) -> UIColor {
        var r1: CGFloat = 0, g1: CGFloat = 0, b1: CGFloat = 0, a1: CGFloat = 0
        var r2: CGFloat = 0, g2: CGFloat = 0, b2: CGFloat = 0, a2: CGFloat = 0
        c1.getRed(&r1, green: &g1, blue: &b1, alpha: &a1)
        c2.getRed(&r2, green: &g2, blue: &b2, alpha: &a2)
        let f = max(0, min(1, fraction))
        return UIColor(
            red: r1 + (r2 - r1) * f,
            green: g1 + (g2 - g1) * f,
            blue: b1 + (b2 - b1) * f,
            alpha: a1 + (a2 - a1) * f
        )
    }

    private func makeSirenConeNode(color: UIColor, facingRight: Bool) -> SKShapeNode {
        let path = CGMutablePath()
        path.move(to: .zero)
        let dir: CGFloat = facingRight ? 1.0 : -1.0
        path.addLine(to: CGPoint(x: dir * 82, y: 28))
        path.addLine(to: CGPoint(x: dir * 82, y: -28))
        path.closeSubpath()
        let cone = SKShapeNode(path: path)
        cone.fillColor = color.withAlphaComponent(0.22)
        cone.strokeColor = .clear
        cone.blendMode = .add
        cone.zPosition = -1
        return cone
    }

    private func makeLinearBandTexture(topAlpha: CGFloat, bottomAlpha: CGFloat, tint: UIColor = UIColor(red: 0.03, green: 0.05, blue: 0.10, alpha: 1.0)) -> SKTexture {
        let img = UIGraphicsImageRenderer(size: CGSize(width: 8, height: 64)).image { ctx in
            let cg = ctx.cgContext
            let cols = [tint.withAlphaComponent(topAlpha).cgColor,
                        tint.withAlphaComponent(bottomAlpha).cgColor] as CFArray
            if let grad = CGGradient(colorsSpace: CGColorSpaceCreateDeviceRGB(), colors: cols, locations: [0, 1]) {
                cg.drawLinearGradient(grad, start: CGPoint(x: 0, y: 0), end: CGPoint(x: 0, y: 64), options: [])
            }
        }
        return SKTexture(image: img)
    }

    private func addRainEffect() {
        let streak = UIGraphicsImageRenderer(size: CGSize(width: 2, height: 22)).image { ctx in
            UIColor.white.setFill()
            ctx.fill(CGRect(x: 0, y: 0, width: 1.6, height: 22))
        }
        let streakTex = SKTexture(image: streak)

        // Distant soft mist-rain layer for atmospheric parallax depth
        let mist = SKEmitterNode()
        mist.particleBirthRate = 75
        mist.particleLifetime = 1.45
        mist.particleLifetimeRange = 0.30
        mist.particlePositionRange = CGVector(dx: size.width * 1.45, dy: 40)
        mist.position = CGPoint(x: size.width * 0.55, y: size.height + 24)
        mist.emissionAngle = -.pi * 0.62
        mist.emissionAngleRange = 0.06
        mist.particleSpeed = 420
        mist.particleSpeedRange = 90
        mist.particleAlpha = 0.12
        mist.particleAlphaRange = 0.06
        mist.particleScale = 0.62
        mist.particleColor = UIColor(red: 0.62, green: 0.78, blue: 0.96, alpha: 1.0)
        mist.particleColorBlendFactor = 1.0
        mist.particleTexture = streakTex
        mist.zRotation = -0.32
        mist.zPosition = 41
        addChild(mist)
        rainMistEmitter = mist

        // Foreground crisp diagonal rain streaks
        let emitter = SKEmitterNode()
        emitter.particleBirthRate = 140
        emitter.particleLifetime = 0.95
        emitter.particleLifetimeRange = 0.22
        emitter.particlePositionRange = CGVector(dx: size.width * 1.45, dy: 40)
        emitter.position = CGPoint(x: size.width * 0.55, y: size.height + 24)
        emitter.emissionAngle = -.pi * 0.62
        emitter.emissionAngleRange = 0.05
        emitter.particleSpeed = 680
        emitter.particleSpeedRange = 150
        emitter.particleAlpha = 0.28
        emitter.particleAlphaRange = 0.12
        emitter.particleScale = 0.92
        emitter.particleColor = UIColor(red: 0.72, green: 0.88, blue: 1.0, alpha: 1.0)
        emitter.particleColorBlendFactor = 1.0
        emitter.particleTexture = streakTex
        emitter.zRotation = -0.32
        emitter.zPosition = 42
        addChild(emitter)
        rainEmitter = emitter
    }

    private func layoutMap(for chapter: ChapterDefinition) {
        let viewW = max(size.width, 1)
        let viewH = max(size.height, 1)
        let texSize = baseSprite.texture?.size() ?? CGSize(width: 1600, height: 1000)
        let imgAspect = texSize.width / max(texSize.height, 1)
        let viewAspect = viewW / viewH

        let targetSize: CGSize
        if viewAspect > imgAspect {
            let w = viewW
            let h = w / imgAspect
            targetSize = CGSize(width: w, height: min(h, viewH * 1.18))
        } else {
            let h = viewH
            let w = h * imgAspect
            targetSize = CGSize(width: min(w, viewW * 1.18), height: h)
        }

        let isReplay = (customReplaySnapshot != nil)
        let padX: CGFloat = isReplay ? 32 : 34
        let padTop: CGFloat = isReplay ? 42 : 58
        let padBottom: CGFloat = isReplay ? 24 : 96
        let availW = max(viewW - padX * 2, 100)
        let availH = max(viewH - padTop - padBottom, 100)
        let safeW = min(availW, targetSize.width)
        let safeH = min(availH, targetSize.height)
        mapRect = CGRect(
            x: (viewW - safeW) * 0.5,
            y: padBottom + (availH - safeH) * 0.5,
            width: safeW,
            height: safeH
        )

        let fullCenter = CGPoint(x: viewW * 0.5, y: viewH * 0.5)
        baseSprite.position = fullCenter
        baseSprite.size = targetSize
        glowSprite.position = fullCenter
        glowSprite.size = targetSize
        daylightScreenNode.position = fullCenter
        daylightScreenNode.size = targetSize
        tintOverlay.position = fullCenter
        tintOverlay.size = CGSize(width: viewW, height: viewH)
    }

    private func scenePoint(normX: Double, normY: Double) -> CGPoint {
        CGPoint(
            x: mapRect.minX + CGFloat(normX) * mapRect.width,
            y: mapRect.maxY - CGFloat(normY) * mapRect.height
        )
    }

    private func fullScenePoint(normX: Double, normY: Double) -> CGPoint {
        CGPoint(
            x: CGFloat(normX) * size.width,
            y: size.height - CGFloat(normY) * size.height
        )
    }

    // MARK: - NationalTileKit 2.5D Layer Rendering

    private func rebuildRegionTiles(for chapter: ChapterDefinition) {
        tilePolyLayer.removeAllChildren()
        tileRoadLayer.removeAllChildren()
        trafficLayer.removeAllChildren()
        tileBuildingLayer.removeAllChildren()
        trafficDots.removeAll()
        waterShaders.removeAll()

        guard let pack = activeRegionPack,
              let streamer = activeStreamer,
              let manifest = Self.cachedManifest,
              let nightAlbedoAtlas = Self.cachedAlbedoAtlas else { return }

        let emissiveAtlas = Self.cachedEmissiveAtlas
        let hasRasterBase = !baseSprite.isHidden
        let tod = chapter.timeOfDay
        let isDay = (tod == .day)
        // Use dedicated crisp sunlit Korean daylight tile atlas on .day!
        let albedoAtlas = (isDay ? Self.cachedDayAlbedoAtlas : nil) ?? nightAlbedoAtlas
        let viewW = max(size.width, 1)
        let viewH = max(size.height, 1)

        // L1: For TileKit-native chapters, paint rich biome ground, water, parks & roads keyed to TimeOfDay!
        if !hasRasterBase {
            let bg = SKSpriteNode(color: groundColor(for: pack.biome, timeOfDay: tod), size: CGSize(width: viewW, height: viewH))
            bg.position = CGPoint(x: viewW * 0.5, y: viewH * 0.5)
            tilePolyLayer.addChild(bg)

            // Fine subtle architectural grid backdrop
            let gridPath = CGMutablePath()
            for gx in stride(from: CGFloat(0), through: viewW, by: 56) {
                gridPath.move(to: CGPoint(x: gx, y: 0))
                gridPath.addLine(to: CGPoint(x: gx, y: viewH))
            }
            for gy in stride(from: CGFloat(0), through: viewH, by: 56) {
                gridPath.move(to: CGPoint(x: 0, y: gy))
                gridPath.addLine(to: CGPoint(x: viewW, y: gy))
            }
            let grid = SKShapeNode(path: gridPath)
            grid.strokeColor = isDay
                ? UIColor(red: 0.22, green: 0.30, blue: 0.40, alpha: 0.07)
                : UIColor.white.withAlphaComponent(0.035)
            grid.lineWidth = 1
            tilePolyLayer.addChild(grid)

            // Water, Park & Plaza polygons
            for poly in pack.polygons where poly.points.count >= 3 {
                let path = CGMutablePath()
                let first = fullScenePoint(normX: poly.points[0].x, normY: poly.points[0].y)
                path.move(to: first)
                for p in poly.points.dropFirst() {
                    path.addLine(to: fullScenePoint(normX: p.x, normY: p.y))
                }
                path.closeSubpath()
                let shape = SKShapeNode(path: path)
                switch poly.kind {
                case .water, .sea:
                    let bounds = path.boundingBoxOfPath
                    if bounds.width > 12 && bounds.height > 12 {
                        let crop = SKCropNode()
                        let mask = SKShapeNode(path: path)
                        mask.fillColor = .white
                        mask.strokeColor = .clear
                        crop.maskNode = mask

                        let waterFallbackColor: UIColor = isDay
                            ? uiColor(hex: poly.kind == .sea ? "#1F7ABD" : "#2E94D1")
                            : (tod == .dawn ? uiColor(hex: "#1A476B") : uiColor(hex: pack.biome.waterTintHex))
                        let waterSprite = SKSpriteNode(color: waterFallbackColor, size: bounds.size)
                        waterSprite.position = CGPoint(x: bounds.midX, y: bounds.midY)
                        let waterAspect = bounds.width / max(bounds.height, 1.0)
                        waterSprite.shader = makeWaterShimmerShader(isSea: poly.kind == .sea, timeOfDay: tod, aspect: waterAspect)
                        crop.addChild(waterSprite)
                        tilePolyLayer.addChild(crop)

                        // Shoreline highlight edge (+ crisp coastal foam on sea)
                        if poly.kind == .sea {
                            let foam = SKShapeNode(path: path)
                            foam.fillColor = .clear
                            foam.strokeColor = UIColor.white.withAlphaComponent(isDay ? 0.55 : 0.22)
                            foam.lineWidth = 5.5
                            tilePolyLayer.addChild(foam)
                        }
                        shape.fillColor = .clear
                        shape.strokeColor = isDay
                            ? uiColor(hex: "#7DD3FC").withAlphaComponent(0.75)
                            : uiColor(hex: pack.biome.accentHex).withAlphaComponent(tod == .dawn ? 0.50 : 0.45)
                        shape.lineWidth = poly.kind == .sea ? 2.4 : 2.0
                        tilePolyLayer.addChild(shape)
                    } else {
                        shape.fillColor = isDay ? uiColor(hex: "#2E94D1") : uiColor(hex: pack.biome.waterTintHex)
                        shape.strokeColor = isDay ? uiColor(hex: "#7DD3FC").withAlphaComponent(0.6) : uiColor(hex: pack.biome.accentHex).withAlphaComponent(0.32)
                        shape.lineWidth = 2.0
                        tilePolyLayer.addChild(shape)
                    }
                    continue
                case .park:
                    switch tod {
                    case .day:
                        shape.fillColor = uiColor(hex: "#569968").withAlphaComponent(0.92)
                        shape.strokeColor = uiColor(hex: "#3E7A50").withAlphaComponent(0.65)
                    case .dawn:
                        shape.fillColor = uiColor(hex: "#264A3B").withAlphaComponent(0.90)
                        shape.strokeColor = uiColor(hex: "#456B57").withAlphaComponent(0.50)
                    case .nightRain:
                        shape.fillColor = pack.biome == .historicMarket
                            ? UIColor(red: 0.14, green: 0.24, blue: 0.17, alpha: 0.92)
                            : UIColor(red: 0.10, green: 0.21, blue: 0.18, alpha: 0.88)
                        shape.strokeColor = UIColor(red: 0.22, green: 0.36, blue: 0.26, alpha: 0.45)
                    }
                    shape.lineWidth = 1.4
                case .tumuli:
                    switch tod {
                    case .day:
                        shape.fillColor = uiColor(hex: "#6BA862").withAlphaComponent(0.96)
                        shape.strokeColor = uiColor(hex: "#4C8244").withAlphaComponent(0.75)
                    case .dawn:
                        shape.fillColor = uiColor(hex: "#325236").withAlphaComponent(0.95)
                        shape.strokeColor = uiColor(hex: "#557D53").withAlphaComponent(0.62)
                    case .nightRain:
                        shape.fillColor = UIColor(red: 0.16, green: 0.25, blue: 0.16, alpha: 0.96)
                        shape.strokeColor = UIColor(red: 0.42, green: 0.56, blue: 0.34, alpha: 0.6)
                    }
                    shape.lineWidth = 2.0
                case .plaza:
                    switch tod {
                    case .day:
                        shape.fillColor = uiColor(hex: "#DDD6C4").withAlphaComponent(0.86)
                        shape.strokeColor = uiColor(hex: "#94A3B8").withAlphaComponent(0.35)
                    case .dawn:
                        shape.fillColor = uiColor(hex: "#334155").withAlphaComponent(0.62)
                        shape.strokeColor = UIColor.white.withAlphaComponent(0.14)
                    case .nightRain:
                        shape.fillColor = UIColor(white: 0.16, alpha: 0.55)
                        shape.strokeColor = UIColor.white.withAlphaComponent(0.10)
                    }
                    shape.lineWidth = 1.0
                }
                tilePolyLayer.addChild(shape)
            }

            // Ambient city block texture roads softened so playable streets stand out cleanly
            tileRoadLayer.alpha = isDay ? 0.34 : 0.44
            for road in pack.roads where road.points.count >= 2 {
                let path = CGMutablePath()
                path.move(to: fullScenePoint(normX: road.points[0].x, normY: road.points[0].y))
                for p in road.points.dropFirst() {
                    path.addLine(to: fullScenePoint(normX: p.x, normY: p.y))
                }
                let rNode = SKShapeNode(path: path)
                rNode.lineCap = .round
                switch road.kind {
                case .highway:
                    rNode.strokeColor = isDay ? uiColor(hex: "#526378").withAlphaComponent(0.88) : UIColor(red: 0.18, green: 0.26, blue: 0.38, alpha: 0.85)
                    rNode.lineWidth = 14
                    tileRoadLayer.addChild(rNode)
                    let center = SKShapeNode(path: path)
                    center.strokeColor = uiColor(hex: "#FACC15").withAlphaComponent(isDay ? 0.65 : 0.45)
                    center.lineWidth = 1.4
                    tileRoadLayer.addChild(center)
                    continue
                case .arterial:
                    rNode.strokeColor = isDay ? uiColor(hex: "#7A8CA0").withAlphaComponent(0.82) : UIColor(red: 0.15, green: 0.21, blue: 0.31, alpha: 0.82)
                    rNode.lineWidth = 9
                case .rail:
                    rNode.strokeColor = isDay ? uiColor(hex: "#5B4A8A").withAlphaComponent(0.55) : UIColor(red: 0.34, green: 0.28, blue: 0.46, alpha: 0.65)
                    rNode.lineWidth = 4.5
                case .road, .alley:
                    rNode.strokeColor = isDay ? uiColor(hex: "#9AAABB").withAlphaComponent(0.75) : UIColor(red: 0.13, green: 0.17, blue: 0.25, alpha: 0.7)
                    rNode.lineWidth = 5
                }
                tileRoadLayer.addChild(rNode)
            }
        }

        // L2: Y-Sorted Chunk-Culled 2.5D Isometric Tiles!
        let vp = TileViewport(minX: 0, minY: 0, maxX: 1, maxY: 1, zoom: Double(cameraZoom))
        let instances = streamer.sortedInstances(in: vp)
        let tileBaseAlpha: CGFloat = hasRasterBase ? 0.34 : 0.94

        for inst in instances {
            guard let def = manifest.tile(key: inst.tileKey) else { continue }
            let uv = def.albedoRect.spriteKitRect(atlasWidth: manifest.atlasWidth, atlasHeight: manifest.atlasHeight)
            let rect = CGRect(x: uv.u, y: uv.v, width: uv.width, height: uv.height)
            let tex = SKTexture(rect: rect, in: albedoAtlas)
            let px = CGFloat(hasRasterBase ? 40.0 : 58.0) * CGFloat(inst.scale)
            // Directional cast shadow anchored under each building for crisp 2.5D depth
            if !hasRasterBase {
                let sOffX: CGFloat = isDay ? px * 0.14 : (tod == .dawn ? px * 0.22 : px * 0.06)
                let sOffY: CGFloat = isDay ? -px * 0.08 : (tod == .dawn ? -px * 0.11 : -px * 0.04)
                let castShadow = SKShapeNode(ellipseOf: CGSize(width: px * 0.62, height: px * 0.28))
                castShadow.position = fullScenePoint(normX: inst.x, normY: inst.y)
                castShadow.position.x += sOffX
                castShadow.position.y += sOffY
                castShadow.fillColor = (tod == .dawn
                    ? UIColor(red: 0.12, green: 0.09, blue: 0.22, alpha: 0.30)
                    : UIColor(red: 0.08, green: 0.13, blue: 0.22, alpha: isDay ? 0.20 : 0.34))
                castShadow.strokeColor = .clear
                castShadow.zPosition = CGFloat(inst.sortY) * 10.0 - 0.25
                tileBuildingLayer.addChild(castShadow)
            }
            let node = SKSpriteNode(texture: tex, size: CGSize(width: px, height: px))
            node.anchorPoint = CGPoint(x: CGFloat(def.anchorX), y: CGFloat(def.anchorY))
            node.position = fullScenePoint(normX: inst.x, normY: inst.y)
            node.alpha = tileBaseAlpha
            node.zPosition = CGFloat(inst.sortY) * 10.0
            tileBuildingLayer.addChild(node)

            // Disable emissive night window glow during daytime!
            if !isDay, let emAtlas = emissiveAtlas {
                let euv = def.emissiveRect.spriteKitRect(atlasWidth: manifest.atlasWidth, atlasHeight: manifest.atlasHeight)
                let eTex = SKTexture(rect: CGRect(x: euv.u, y: euv.v, width: euv.width, height: euv.height), in: emAtlas)
                let eNode = SKSpriteNode(texture: eTex, size: node.size)
                eNode.anchorPoint = node.anchorPoint
                eNode.position = node.position
                eNode.blendMode = SKBlendMode.add
                eNode.alpha = tod == .nightRain ? 0.94 : 0.46
                eNode.zPosition = node.zPosition + 0.05
                tileBuildingLayer.addChild(eNode)
            }
        }

        // Signature Hero Landmarks (`83타워`, `수성못 분수`, `영도대교`, `첨성대`, etc.)
        for hero in pack.heroLandmarks {
            guard let def = manifest.tile(key: hero.tileKey) else { continue }
            let uv = def.albedoRect.spriteKitRect(atlasWidth: manifest.atlasWidth, atlasHeight: manifest.atlasHeight)
            let tex = SKTexture(rect: CGRect(x: uv.u, y: uv.v, width: uv.width, height: uv.height), in: albedoAtlas)
            let heroPx = CGFloat(hasRasterBase ? 92.0 : 128.0) * CGFloat(hero.scale)
            let hNode = SKSpriteNode(texture: tex, size: CGSize(width: heroPx, height: heroPx))
            hNode.anchorPoint = CGPoint(x: 0.5, y: 0.5)
            hNode.position = fullScenePoint(normX: hero.x, normY: hero.y)
            if isDay {
                hNode.color = UIColor(red: 0.96, green: 0.98, blue: 1.0, alpha: 1.0)
                hNode.colorBlendFactor = 0.10
            }
            hNode.zPosition = 12
            tileBuildingLayer.addChild(hNode)

            if let emAtlas = emissiveAtlas {
                let euv = def.emissiveRect.spriteKitRect(atlasWidth: manifest.atlasWidth, atlasHeight: manifest.atlasHeight)
                let eTex = SKTexture(rect: CGRect(x: euv.u, y: euv.v, width: euv.width, height: euv.height), in: emAtlas)
                let eNode = SKSpriteNode(texture: eTex, size: hNode.size)
                eNode.position = hNode.position
                eNode.blendMode = SKBlendMode.add
                eNode.alpha = isDay ? 0.15 : (tod == .dawn ? 0.65 : 0.96)
                eNode.zPosition = 12.1
                tileBuildingLayer.addChild(eNode)
                if !isDay {
                    let lowAlpha: CGFloat = (tod == .dawn) ? 0.42 : 0.64
                    let highAlpha: CGFloat = (tod == .dawn) ? 0.72 : 1.0
                    eNode.run(SKAction.repeatForever(SKAction.sequence([
                        SKAction.fadeAlpha(to: lowAlpha, duration: 1.6),
                        SKAction.fadeAlpha(to: highAlpha, duration: 1.6)
                    ])))
                }
            }

            let hTag = SKLabelNode(fontNamed: "AppleSDGothicNeo-Bold")
            hTag.text = hero.name
            hTag.fontSize = 9.5
            hTag.fontColor = UIColor(red: 0.98, green: 0.88, blue: 0.45, alpha: 0.98)
            hTag.verticalAlignmentMode = .center
            hTag.horizontalAlignmentMode = .center
            let pillW = hTag.frame.width + 10
            let hPill = SKShapeNode(rectOf: CGSize(width: pillW, height: 14), cornerRadius: 4)
            hPill.position = CGPoint(x: hNode.position.x, y: hNode.position.y - heroPx * 0.42)
            hPill.fillColor = UIColor(red: 0.04, green: 0.06, blue: 0.11, alpha: isDay ? 0.78 : 0.55)
            hPill.strokeColor = UIColor(red: 0.98, green: 0.80, blue: 0.25, alpha: 0.35)
            hPill.lineWidth = 0.8
            hPill.zPosition = 12.5
            hPill.addChild(hTag)
            tileBuildingLayer.addChild(hPill)
        }

        // Ambient Micro-Traffic Dots (daytime car capsules vs glowing night headlights/taillights)
        for (idx, path) in pack.ambientTrafficPaths.enumerated() where path.count >= 2 {
            let dot: SKShapeNode
            if isDay {
                dot = SKShapeNode(rectOf: CGSize(width: 4.5, height: 2.6), cornerRadius: 1.0)
                let dayColors = [
                    UIColor(white: 0.96, alpha: 0.92),
                    UIColor(red: 0.76, green: 0.81, blue: 0.86, alpha: 0.90),
                    UIColor(red: 0.35, green: 0.44, blue: 0.55, alpha: 0.88)
                ]
                dot.fillColor = dayColors[idx % dayColors.count]
                dot.strokeColor = UIColor(red: 0.15, green: 0.20, blue: 0.28, alpha: 0.55)
                dot.lineWidth = 0.5
            } else {
                dot = SKShapeNode(circleOfRadius: 2.4)
                dot.fillColor = (idx % 2 == 0)
                    ? UIColor(red: 0.98, green: 0.84, blue: 0.42, alpha: 0.88)
                    : UIColor(red: 0.95, green: 0.42, blue: 0.42, alpha: 0.82)
                dot.strokeColor = .clear
            }
            trafficLayer.addChild(dot)
            trafficDots.append((node: dot, path: path, phase: CGFloat(idx) * 0.27, speed: 0.055 + CGFloat(idx % 3) * 0.018))
        }
    }

    // MARK: - Playable Graph (Roads + Nodes + Markers)

    private func rebuildStaticGraph(for chapter: ChapterDefinition) {
        roadLayer.removeAllChildren()
        edgeOverlayLayer.removeAllChildren()
        heatTrailLayer.removeAllChildren()
        nodeLayer.removeAllChildren()
        treasureLayer.removeAllChildren()
        effectLayer.removeAllChildren()
        pincerBeamLayer.removeAllChildren()
        unitLayer.removeAllChildren()
        routeChevronLayer.removeAllChildren()
        trailLayer.removeAllChildren()
        dragLayer.removeAllChildren()
        cityBloomLayer.removeAllChildren()
        cityBloomNodes.removeAll()
        trafficLightNodes.removeAll()
        dragPathGlowNode = nil
        dragReticleNode = nil

        // Procedural city-light bloom pools (wet-asphalt K-Noir glow at night/dawn, crisp sparkle at day)
        let palette: [UIColor] = [
            UIColor(red: 0.96, green: 0.62, blue: 0.04, alpha: 1.0), // sodium amber
            UIColor(red: 0.13, green: 0.83, blue: 0.93, alpha: 1.0), // electric cyan
            uiColor(hex: chapter.transitLineHex),                     // transit line signature
            UIColor(red: 0.93, green: 0.28, blue: 0.60, alpha: 1.0)  // subtle magenta neon
        ]
        for (idx, n) in chapter.nodes.enumerated() {
            let pt = scenePoint(normX: n.x, normY: n.y)
            let isMajor = (n.kind == .gate || n.kind == .station || idx % 3 == 0)
            switch chapter.timeOfDay {
            case .nightRain, .dawn:
                let glow = SKSpriteNode(texture: Self.radialGlowTexture)
                let diameter: CGFloat = isMajor ? 116 : 78
                glow.size = CGSize(width: diameter, height: diameter)
                glow.position = pt
                glow.color = n.kind == .gate ? palette[3] : (n.kind == .station ? palette[2] : palette[idx % 2])
                glow.colorBlendFactor = 1.0
                glow.blendMode = .add
                let baseAlpha: CGFloat = chapter.timeOfDay == .nightRain
                    ? (isMajor ? 0.30 : 0.19)
                    : (isMajor ? 0.17 : 0.10)
                glow.alpha = baseAlpha
                cityBloomLayer.addChild(glow)
                cityBloomNodes.append((node: glow, baseAlpha: baseAlpha, phase: Double(idx) * 0.85, speed: 1.4 + Double(idx % 4) * 0.35))
            case .day:
                if isMajor {
                    let glint = SKSpriteNode(texture: Self.radialGlowTexture)
                    glint.size = CGSize(width: 44, height: 44)
                    glint.position = CGPoint(x: pt.x + 12, y: pt.y + 10)
                    glint.color = UIColor(red: 1.0, green: 0.96, blue: 0.82, alpha: 1.0)
                    glint.colorBlendFactor = 1.0
                    glint.blendMode = .add
                    let baseAlpha: CGFloat = 0.20
                    glint.alpha = baseAlpha
                    cityBloomLayer.addChild(glint)
                    cityBloomNodes.append((node: glint, baseAlpha: baseAlpha, phase: Double(idx) * 1.1, speed: 1.8))
                }
            }
            // Living urban micro traffic signal dot on key arterial/highway intersections
            if n.kind == .junction || n.kind == .gate {
                let signal = SKShapeNode(circleOfRadius: 2.3)
                signal.position = CGPoint(x: pt.x + 8.5, y: pt.y - 7.5)
                signal.fillColor = uiColor(hex: "#22C55E")
                signal.strokeColor = UIColor.black.withAlphaComponent(0.7)
                signal.lineWidth = 0.6
                edgeOverlayLayer.addChild(signal)
                trafficLightNodes.append((node: signal, phase: Double(idx) * 1.37))
            }
        }

        unitNodes.removeAll()
        unitCarNodes.removeAll()
        unitMotoNodes.removeAll()
        unitAllyCarNodes.removeAll()
        unitMetroHaloNodes.removeAll()
        unitPortraitGroups.removeAll()
        unitLightbarRed.removeAll()
        unitLightbarBlue.removeAll()
        unitHeadlightCones.removeAll()
        unitStealthRings.removeAll()
        lastUnitHeadings.removeAll()
        dispatchTaxiNode = nil
        sirenLeftNodes.removeAll()
        sirenRightNodes.removeAll()
        sirenConeLeftNodes.removeAll()
        sirenConeRightNodes.removeAll()
        unitTrailHistory.removeAll()
        stunBubbles.removeAll()
        searchlightNode = nil
        bridgeBeaconNode = nil
        treasureNodes.removeAll()
        nodeMarkers.removeAll()
        nodeRings.removeAll()
        blockLines.removeAll()
        fogFlashNodes.removeAll()
        fieldDropNodes.removeAll()
        chopperLockBeam = nil
        metroTrainRoot = nil
        metroCarNodes.removeAll()
        metroCouplerNodes.removeAll()
        metroHeadlightCone = nil
        brokerNode = nil
        lastKnownThiefMarker = nil
        instinctMarker = nil
        feverRing = nil
        droneRing = nil
        dispatchLine = nil
        radarPulseRing = nil

        let isDay = (chapter.timeOfDay == .day)

        for edge in chapter.edges {
            guard let a = chapter.node(id: edge.from),
                  let b = chapter.node(id: edge.to) else { continue }
            let p1 = scenePoint(normX: a.x, normY: a.y)
            let p2 = scenePoint(normX: b.x, normY: b.y)
            let dx = p2.x - p1.x
            let dy = p2.y - p1.y
            let segLen = hypot(dx, dy)
            let path = CGMutablePath()
            path.move(to: p1)
            path.addLine(to: p2)

            switch edge.roadKind {
            case .highway:
                // 1) Drop shadow (elevated viaduct feel)
                let shadowPath = CGMutablePath()
                shadowPath.move(to: CGPoint(x: p1.x, y: p1.y - 2.5))
                shadowPath.addLine(to: CGPoint(x: p2.x, y: p2.y - 2.5))
                let shadow = SKShapeNode(path: shadowPath)
                shadow.strokeColor = UIColor.black.withAlphaComponent(isDay ? 0.28 : 0.50)
                shadow.lineWidth = 15.5
                shadow.lineCap = .round
                roadLayer.addChild(shadow)

                // 2) Concrete viaduct / guardrail casing
                let casing = SKShapeNode(path: path)
                casing.strokeColor = uiColor(hex: isDay ? "#475569" : "#1E293B")
                casing.lineWidth = 13.0
                casing.lineCap = .round
                roadLayer.addChild(casing)

                // 3) Wide highway asphalt deck
                let deck = SKShapeNode(path: path)
                deck.strokeColor = uiColor(hex: isDay ? "#334155" : "#1E324B")
                deck.lineWidth = 9.8
                deck.lineCap = .round
                roadLayer.addChild(deck)

                // 4) Crisp white outer shoulder lines
                addOffsetLine(to: roadLayer, from: p1, to: p2, offset: 3.9, color: UIColor.white.withAlphaComponent(0.78), width: 1.0)
                addOffsetLine(to: roadLayer, from: p1, to: p2, offset: -3.9, color: UIColor.white.withAlphaComponent(0.78), width: 1.0)

                // 5) Double solid golden-yellow median
                let gold = uiColor(hex: "#FACC15").withAlphaComponent(0.95)
                addOffsetLine(to: roadLayer, from: p1, to: p2, offset: 0.95, color: gold, width: 1.05)
                addOffsetLine(to: roadLayer, from: p1, to: p2, offset: -0.95, color: gold, width: 1.05)

            case .arterial:
                let casing = SKShapeNode(path: path)
                casing.strokeColor = uiColor(hex: isDay ? "#334155" : "#0B1120").withAlphaComponent(0.90)
                casing.lineWidth = 8.4
                casing.lineCap = .round
                roadLayer.addChild(casing)

                let deck = SKShapeNode(path: path)
                deck.strokeColor = uiColor(hex: isDay ? "#64748B" : "#3B4D66")
                deck.lineWidth = 5.8
                deck.lineCap = .round
                roadLayer.addChild(deck)

                let centerDash = SKShapeNode(path: path.copy(dashingWithPhase: 0, lengths: [7, 7]))
                centerDash.strokeColor = UIColor.white.withAlphaComponent(isDay ? 0.85 : 0.55)
                centerDash.lineWidth = 1.2
                roadLayer.addChild(centerDash)

            case .road:
                let casing = SKShapeNode(path: path)
                casing.strokeColor = uiColor(hex: isDay ? "#475569" : "#0B1120").withAlphaComponent(0.82)
                casing.lineWidth = 5.2
                casing.lineCap = .round
                roadLayer.addChild(casing)

                let deck = SKShapeNode(path: path)
                deck.strokeColor = uiColor(hex: isDay ? "#8A9BB0" : "#475569")
                deck.lineWidth = 3.2
                deck.lineCap = .round
                roadLayer.addChild(deck)

            case .metro:
                let lineHex = chapter.transitLineHex
                let lineColor = uiColor(hex: lineHex)
                switch chapter.transitKind {
                case .ferry:
                    // Maritime shipping lane (cyan-teal dashed lane + subtle wake chevrons)
                    let wake = SKShapeNode(path: path)
                    wake.strokeColor = lineColor.withAlphaComponent(isDay ? 0.20 : 0.24)
                    wake.lineWidth = 10.0
                    wake.lineCap = .round
                    roadLayer.addChild(wake)

                    let seaDash = SKShapeNode(path: path.copy(dashingWithPhase: 0, lengths: [9, 6]))
                    seaDash.strokeColor = UIColor.white.withAlphaComponent(isDay ? 0.85 : 0.72)
                    seaDash.lineWidth = 2.0
                    seaDash.lineCap = .round
                    roadLayer.addChild(seaDash)

                    let railColor = lineColor.withAlphaComponent(0.95)
                    addOffsetLine(to: roadLayer, from: p1, to: p2, offset: 3.4, color: railColor, width: 1.1, dashed: [5, 7])
                    addOffsetLine(to: roadLayer, from: p1, to: p2, offset: -3.4, color: railColor, width: 1.1, dashed: [5, 7])

                case .brt:
                    // Dedicated BRT bus-only emerald/amber corridor
                    let curb = SKShapeNode(path: path)
                    curb.strokeColor = uiColor(hex: isDay ? "#0F172A" : "#022C22").withAlphaComponent(0.75)
                    curb.lineWidth = 10.0
                    curb.lineCap = .round
                    roadLayer.addChild(curb)

                    let lane = SKShapeNode(path: path)
                    lane.strokeColor = lineColor.withAlphaComponent(isDay ? 0.90 : 0.72)
                    lane.lineWidth = 6.8
                    lane.lineCap = .round
                    roadLayer.addChild(lane)

                    let dash = SKShapeNode(path: path.copy(dashingWithPhase: 0, lengths: [8, 6]))
                    dash.strokeColor = UIColor.white.withAlphaComponent(0.88)
                    dash.lineWidth = 1.4
                    roadLayer.addChild(dash)

                case .subway, .rail:
                    // 1) Line-colored aura
                    let aura = SKShapeNode(path: path)
                    aura.strokeColor = lineColor.withAlphaComponent(isDay ? 0.24 : 0.30)
                    aura.lineWidth = 10.5
                    aura.lineCap = .round
                    roadLayer.addChild(aura)

                    // 2) Dark gravel ballast bed
                    let bed = SKShapeNode(path: path)
                    bed.strokeColor = uiColor(hex: isDay ? "#1E293B" : "#111827").withAlphaComponent(0.92)
                    bed.lineWidth = 8.6
                    bed.lineCap = .round
                    roadLayer.addChild(bed)

                    // 3) Procedural perpendicular railroad ties / sleepers (침목)
                    if segLen > 2 {
                        let nx = -dy / segLen
                        let ny = dx / segLen
                        let tiePath = CGMutablePath()
                        let step: CGFloat = chapter.transitKind == .rail ? 6.5 : 7.5
                        let halfTie: CGFloat = 4.6
                        var dist: CGFloat = 4.0
                        while dist < segLen - 3.0 {
                            let t = dist / segLen
                            let cx = p1.x + dx * t
                            let cy = p1.y + dy * t
                            tiePath.move(to: CGPoint(x: cx + nx * halfTie, y: cy + ny * halfTie))
                            tiePath.addLine(to: CGPoint(x: cx - nx * halfTie, y: cy - ny * halfTie))
                            dist += step
                        }
                        let ties = SKShapeNode(path: tiePath)
                        ties.strokeColor = lineColor.withAlphaComponent(isDay ? 0.72 : 0.80)
                        ties.lineWidth = 1.9
                        ties.lineCap = .butt
                        roadLayer.addChild(ties)
                    }

                    // 4) Twin parallel metallic rails
                    let railColor = uiColor(hex: chapter.transitKind == .rail ? "#E2E8F0" : "#F8FAFC")
                    addOffsetLine(to: roadLayer, from: p1, to: p2, offset: 2.3, color: railColor, width: 1.45)
                    addOffsetLine(to: roadLayer, from: p1, to: p2, offset: -2.3, color: railColor, width: 1.45)
                }

            case .alley:
                // Secret passage / clandestine shortcut!
                let halo = SKShapeNode(path: path.copy(dashingWithPhase: 0, lengths: [4, 5]))
                halo.strokeColor = uiColor(hex: "#F59E0B").withAlphaComponent(isDay ? 0.22 : 0.20)
                halo.lineWidth = 6.0
                halo.lineCap = .round
                roadLayer.addChild(halo)

                let recessed = SKShapeNode(path: path.copy(dashingWithPhase: 0, lengths: [4, 5]))
                recessed.strokeColor = uiColor(hex: "#291507").withAlphaComponent(0.55)
                recessed.lineWidth = 4.4
                recessed.lineCap = .round
                roadLayer.addChild(recessed)

                let secret = SKShapeNode(path: path.copy(dashingWithPhase: 0, lengths: [3.5, 5.5]))
                secret.strokeColor = uiColor(hex: isDay ? "#D97706" : "#FB923C").withAlphaComponent(0.96)
                secret.lineWidth = 2.6
                secret.lineCap = .round
                roadLayer.addChild(secret)

                if segLen > 48 {
                    for frac in [CGFloat(0.16), CGFloat(0.84)] {
                        let portal = SKShapeNode(rectOf: CGSize(width: 5.0, height: 5.0), cornerRadius: 0.8)
                        portal.position = CGPoint(x: p1.x + dx * frac, y: p1.y + dy * frac)
                        portal.zRotation = .pi / 4
                        portal.fillColor = uiColor(hex: "#F59E0B")
                        portal.strokeColor = uiColor(hex: "#291507")
                        portal.lineWidth = 1.0
                        roadLayer.addChild(portal)
                    }
                }
            }

            if edge.hasCCTV {
                let mid = CGPoint(x: (p1.x + p2.x) * 0.5, y: (p1.y + p2.y) * 0.5)
                let cam = SKShapeNode(circleOfRadius: 4.5)
                cam.position = mid
                cam.fillColor = UIColor(red: 0.98, green: 0.80, blue: 0.08, alpha: 0.95)
                cam.strokeColor = UIColor(red: 0.06, green: 0.08, blue: 0.14, alpha: 1)
                cam.lineWidth = 1.2
                edgeOverlayLayer.addChild(cam)
            }
        }

        for node in chapter.nodes {
            let pt = scenePoint(normX: node.x, normY: node.y)

            let ring = SKShapeNode(circleOfRadius: node.kind == .gate ? 15 : 12)
            ring.position = pt
            ring.strokeColor = .clear
            ring.fillColor = .clear
            ring.lineWidth = 2.2
            nodeLayer.addChild(ring)
            nodeRings[node.id] = ring

            let markerRadius: CGFloat = (node.kind == .landmark || node.kind == .gate || node.kind == .station) ? 7.2 : 5.8
            let marker = SKShapeNode(circleOfRadius: markerRadius)
            marker.position = pt
            marker.fillColor = nodeColor(node.kind)
            marker.strokeColor = UIColor(red: 0.05, green: 0.07, blue: 0.12, alpha: 1)
            marker.lineWidth = 1.8
            nodeLayer.addChild(marker)
            nodeMarkers[node.id] = marker

            // Crisp transit badge ('M' subway, 'R' KTX rail, '항' ferry port, 'B' BRT stop)
            if node.kind == .station || node.connectsToMetro {
                let mBadge = SKShapeNode(circleOfRadius: 6.8)
                mBadge.position = CGPoint(x: pt.x + 9, y: pt.y + 9)
                mBadge.fillColor = uiColor(hex: chapter.transitLineHex)
                mBadge.strokeColor = .white
                mBadge.lineWidth = 1.2
                mBadge.zPosition = 2.0
                let mLbl = SKLabelNode(fontNamed: "AppleSDGothicNeo-Bold")
                mLbl.text = chapter.transitKind.badgeText
                mLbl.fontSize = 7.2
                mLbl.fontColor = .white
                mLbl.verticalAlignmentMode = .center
                mLbl.horizontalAlignmentMode = .center
                mBadge.addChild(mLbl)
                nodeLayer.addChild(mBadge)
            }

            let label = SKLabelNode(fontNamed: "AppleSDGothicNeo-Bold")
            label.text = node.name
            label.fontSize = 10.5
            label.fontColor = UIColor(white: 0.97, alpha: 1)
            label.verticalAlignmentMode = .center
            label.horizontalAlignmentMode = .center
            let pillW = label.frame.width + 9
            let pillY = pt.y - (node.y > 0.84 ? -18 : 17)
            let pill = SKShapeNode(rectOf: CGSize(width: pillW, height: 15), cornerRadius: 4)
            pill.position = CGPoint(x: pt.x, y: pillY)
            pill.fillColor = UIColor(red: 0.04, green: 0.06, blue: 0.11, alpha: 0.88)
            pill.strokeColor = UIColor(white: 1.0, alpha: 0.22)
            pill.lineWidth = 0.8
            nodeLayer.addChild(pill)
            pill.addChild(label)
        }

        let radar = SKShapeNode(circleOfRadius: 18)
        radar.fillColor = .clear
        radar.strokeColor = .clear
        radar.lineWidth = 2.6
        effectLayer.addChild(radar)
        radarPulseRing = radar

        let drone = SKShapeNode(circleOfRadius: 78)
        drone.fillColor = UIColor(red: 0.08, green: 0.72, blue: 0.65, alpha: 0.12)
        drone.strokeColor = UIColor(red: 0.22, green: 0.86, blue: 0.78, alpha: 0.9)
        drone.lineWidth = 2.4
        drone.isHidden = true
        effectLayer.addChild(drone)
        droneRing = drone

        let instNode = SKShapeNode(circleOfRadius: 18)
        instNode.strokeColor = UIColor(red: 0.22, green: 0.74, blue: 0.97, alpha: 0.95)
        instNode.fillColor = UIColor(red: 0.22, green: 0.74, blue: 0.97, alpha: 0.18)
        instNode.lineWidth = 2.8
        instNode.isHidden = true
        effectLayer.addChild(instNode)
        instinctMarker = instNode

        let fever = SKShapeNode(circleOfRadius: 28)
        fever.strokeColor = UIColor(red: 0.98, green: 0.80, blue: 0.08, alpha: 0.95)
        fever.fillColor = UIColor(red: 0.98, green: 0.80, blue: 0.08, alpha: 0.14)
        fever.lineWidth = 3.2
        fever.isHidden = true
        effectLayer.addChild(fever)
        feverRing = fever

        let lkm = SKNode()
        let pulse = SKShapeNode(circleOfRadius: 16)
        pulse.fillColor = UIColor(red: 0.96, green: 0.25, blue: 0.57, alpha: 0.22)
        pulse.strokeColor = UIColor(red: 0.96, green: 0.25, blue: 0.57, alpha: 0.95)
        pulse.lineWidth = 2.2
        lkm.addChild(pulse)
        let qMark = SKLabelNode(fontNamed: "AppleSDGothicNeo-Heavy")
        qMark.text = "목격"
        qMark.fontSize = 9.5
        qMark.fontColor = .white
        qMark.verticalAlignmentMode = .center
        lkm.addChild(qMark)
        lkm.isHidden = true
        effectLayer.addChild(lkm)
        lastKnownThiefMarker = lkm

        if !chapter.metroLoopNodeIds.isEmpty {
            let root = makeMetroTrainNodes(
                timeOfDay: chapter.timeOfDay,
                transitKind: chapter.transitKind,
                lineHex: chapter.transitLineHex
            )
            root.zPosition = 26.5
            effectLayer.addChild(root)
            metroTrainRoot = root
        }

        let broker = SKNode()
        let bGlow = SKSpriteNode(texture: Self.radialGlowTexture)
        bGlow.size = CGSize(width: 58, height: 58)
        bGlow.color = UIColor(red: 0.98, green: 0.80, blue: 0.08, alpha: 1)
        bGlow.colorBlendFactor = 1.0
        bGlow.blendMode = .add
        bGlow.alpha = 0.75
        broker.addChild(bGlow)
        let bBody = SKShapeNode(rectOf: CGSize(width: 24, height: 14), cornerRadius: 4)
        bBody.fillColor = UIColor(red: 0.98, green: 0.80, blue: 0.08, alpha: 1)
        bBody.strokeColor = UIColor(red: 0.08, green: 0.09, blue: 0.14, alpha: 1)
        bBody.lineWidth = 1.8
        broker.addChild(bBody)
        let bTag = SKLabelNode(fontNamed: "AppleSDGothicNeo-Heavy")
        bTag.text = "합류차"
        bTag.fontSize = 8
        bTag.fontColor = UIColor(red: 0.08, green: 0.09, blue: 0.14, alpha: 1)
        bTag.verticalAlignmentMode = .center
        broker.addChild(bTag)
        broker.isHidden = true
        broker.zPosition = 29
        effectLayer.addChild(broker)
        brokerNode = broker

        let dLine = SKShapeNode()
        dLine.strokeColor = UIColor(red: 0.98, green: 0.80, blue: 0.08, alpha: 0.92)
        dLine.lineWidth = 3.2
        dLine.isHidden = true
        edgeOverlayLayer.addChild(dLine)
        dispatchLine = dLine

        // Moving Yellow Dispatch Taxi along activeTaxiBooking dashed route
        let dTaxi = makeYellowTaxiNode(timeOfDay: chapter.timeOfDay)
        dTaxi.isHidden = true
        dTaxi.zPosition = 27
        effectLayer.addChild(dTaxi)
        dispatchTaxiNode = dTaxi

        // Sweeping helicopter/precinct searchlight cone (activates in Act 3 / surround >= 50% / Fever)
        let slRoot = SKNode()
        slRoot.position = CGPoint(x: size.width * 0.5, y: size.height * 0.5)
        let beamPath = CGMutablePath()
        beamPath.move(to: .zero)
        beamPath.addLine(to: CGPoint(x: max(size.width, 900) * 0.48, y: 82))
        beamPath.addLine(to: CGPoint(x: max(size.width, 900) * 0.48, y: -82))
        beamPath.closeSubpath()
        let beam = SKShapeNode(path: beamPath)
        beam.fillColor = UIColor(red: 0.78, green: 0.92, blue: 1.0, alpha: 0.09)
        beam.strokeColor = UIColor(red: 0.55, green: 0.84, blue: 1.0, alpha: 0.14)
        beam.lineWidth = 1.2
        beam.blendMode = .add
        slRoot.addChild(beam)
        slRoot.isHidden = true
        effectLayer.addChild(slRoot)
        searchlightNode = slRoot

        // Yeongdo drawbridge hazard warning beacon (when bridgeOpen == false)
        if chapter.gimmick == .bridgeLift,
           let n2 = chapter.node(id: 2), let n3 = chapter.node(id: 3) {
            let bp1 = scenePoint(normX: n2.x, normY: n2.y)
            let bp2 = scenePoint(normX: n3.x, normY: n3.y)
            let mid = CGPoint(x: (bp1.x + bp2.x) * 0.5, y: (bp1.y + bp2.y) * 0.5)
            let bHolder = SKNode()
            bHolder.position = mid
            let hazardLine = CGMutablePath()
            hazardLine.move(to: CGPoint(x: bp1.x - mid.x, y: bp1.y - mid.y))
            hazardLine.addLine(to: CGPoint(x: bp2.x - mid.x, y: bp2.y - mid.y))
            let hl = SKShapeNode(path: hazardLine.copy(dashingWithPhase: 0, lengths: [6, 5]))
            hl.strokeColor = UIColor(red: 0.98, green: 0.25, blue: 0.25, alpha: 0.95)
            hl.lineWidth = 6.0
            bHolder.addChild(hl)
            let bGlow = SKSpriteNode(texture: Self.radialGlowTexture)
            bGlow.size = CGSize(width: 64, height: 64)
            bGlow.color = UIColor(red: 1.0, green: 0.22, blue: 0.22, alpha: 1.0)
            bGlow.colorBlendFactor = 1.0
            bGlow.blendMode = .add
            bHolder.addChild(bGlow)
            let bLbl = SKLabelNode(fontNamed: "AppleSDGothicNeo-Heavy")
            bLbl.text = "도개 중"
            bLbl.fontSize = 10
            bLbl.fontColor = .white
            bLbl.position = CGPoint(x: 0, y: 12)
            bHolder.addChild(bLbl)
            bHolder.isHidden = true
            edgeOverlayLayer.addChild(bHolder)
            bridgeBeaconNode = bHolder
        }
    }

    private func addOffsetLine(
        to parent: SKNode,
        from p1: CGPoint,
        to p2: CGPoint,
        offset: CGFloat,
        color: UIColor,
        width: CGFloat,
        dashed: [CGFloat]? = nil
    ) {
        let dx = p2.x - p1.x
        let dy = p2.y - p1.y
        let len = hypot(dx, dy)
        guard len > 0.5 else { return }
        let nx = -dy / len
        let ny = dx / len
        let path = CGMutablePath()
        path.move(to: CGPoint(x: p1.x + nx * offset, y: p1.y + ny * offset))
        path.addLine(to: CGPoint(x: p2.x + nx * offset, y: p2.y + ny * offset))
        let finalPath = dashed.map { path.copy(dashingWithPhase: 0, lengths: $0) } ?? path
        let node = SKShapeNode(path: finalPath)
        node.strokeColor = color
        node.lineWidth = width
        node.lineCap = .round
        parent.addChild(node)
    }

    private func makeMetroTrainNodes(timeOfDay: TimeOfDay, transitKind: TransitKind = .subway, lineHex: String = "#8B5CF6") -> SKNode {
        let root = SKNode()
        metroCarNodes.removeAll()
        metroCouplerNodes.removeAll()
        metroHeadlightCone = nil

        let isDay = (timeOfDay == .day)
        let windowColor = isDay ? uiColor(hex: "#38BDF8") : uiColor(hex: "#FEF08A")
        let liveryColor = uiColor(hex: lineHex)
        let bodyFill = transitKind == .rail ? uiColor(hex: "#F1F5F9") : uiColor(hex: "#E2E8F0")
        let bodyStroke = uiColor(hex: "#334155")
        let acColor = uiColor(hex: "#94A3B8")

        // Coastal Ferry (for islands/harbors like Ulleungdo/Dokdo/Tongyeong/Geoje/Ulsan Dong-gu/Jeju Finale!)
        if transitKind == .ferry {
            let ferry = SKNode()
            ferry.zPosition = 1.0
            let wakePath = CGMutablePath()
            wakePath.move(to: CGPoint(x: -10, y: 0))
            wakePath.addLine(to: CGPoint(x: -36, y: 12))
            wakePath.addLine(to: CGPoint(x: -36, y: -12))
            wakePath.closeSubpath()
            let wake = SKShapeNode(path: wakePath)
            wake.fillColor = UIColor.white.withAlphaComponent(isDay ? 0.50 : 0.34)
            wake.strokeColor = .clear
            wake.zPosition = -0.3
            ferry.addChild(wake)

            let hullPath = CGMutablePath()
            hullPath.move(to: CGPoint(x: -14, y: -6.5))
            hullPath.addLine(to: CGPoint(x: 6, y: -6.5))
            hullPath.addQuadCurve(to: CGPoint(x: 16, y: 0), control: CGPoint(x: 13, y: -5.5))
            hullPath.addQuadCurve(to: CGPoint(x: 6, y: 6.5), control: CGPoint(x: 13, y: 5.5))
            hullPath.addLine(to: CGPoint(x: -14, y: 6.5))
            hullPath.closeSubpath()
            let hull = SKShapeNode(path: hullPath)
            hull.fillColor = .white
            hull.strokeColor = uiColor(hex: "#0F172A")
            hull.lineWidth = 1.1
            ferry.addChild(hull)

            let stripe = SKShapeNode(rectOf: CGSize(width: 19, height: 3.4), cornerRadius: 1.0)
            stripe.position = CGPoint(x: -2, y: 0)
            stripe.fillColor = liveryColor
            stripe.strokeColor = .clear
            ferry.addChild(stripe)

            let cabin = SKShapeNode(rectOf: CGSize(width: 12, height: 7.4), cornerRadius: 1.6)
            cabin.position = CGPoint(x: -2, y: 0)
            cabin.fillColor = uiColor(hex: "#E2E8F0")
            cabin.strokeColor = uiColor(hex: "#1E293B")
            cabin.lineWidth = 0.8
            ferry.addChild(cabin)

            let bridge = SKShapeNode(rectOf: CGSize(width: 3.0, height: 5.8), cornerRadius: 0.8)
            bridge.position = CGPoint(x: 3.2, y: 0)
            bridge.fillColor = uiColor(hex: "#0F172A")
            bridge.strokeColor = .clear
            ferry.addChild(bridge)

            let conePath = CGMutablePath()
            conePath.move(to: CGPoint(x: 15, y: 0))
            conePath.addLine(to: CGPoint(x: 54, y: 14))
            conePath.addLine(to: CGPoint(x: 54, y: -14))
            conePath.closeSubpath()
            let cone = SKShapeNode(path: conePath)
            cone.fillColor = uiColor(hex: "#FFFBEB").withAlphaComponent(timeOfDay == .nightRain ? 0.30 : (timeOfDay == .dawn ? 0.16 : 0.04))
            cone.strokeColor = .clear
            cone.blendMode = .add
            cone.zPosition = -0.8
            ferry.addChild(cone)
            metroHeadlightCone = cone

            root.addChild(ferry)
            metroCarNodes.append(ferry)
            return root
        }

        // Express BRT Bus (for Sejong Barota, Damyang, Taean, Sokcho, Jeju/Seogwipo, Ulleung Bus!)
        if transitKind == .brt {
            let bus = SKNode()
            bus.zPosition = 1.0
            let shadow = SKShapeNode(rectOf: CGSize(width: 22, height: 10), cornerRadius: 2.8)
            shadow.position = CGPoint(x: 0, y: -1.6)
            shadow.fillColor = UIColor.black.withAlphaComponent(0.35)
            shadow.strokeColor = .clear
            bus.addChild(shadow)

            let body = SKShapeNode(rectOf: CGSize(width: 22, height: 9.6), cornerRadius: 2.4)
            body.fillColor = liveryColor
            body.strokeColor = uiColor(hex: "#0F172A")
            body.lineWidth = 1.0
            bus.addChild(body)

            let roof = SKShapeNode(rectOf: CGSize(width: 17, height: 6.2), cornerRadius: 1.4)
            roof.position = CGPoint(x: -1, y: 0)
            roof.fillColor = .white.withAlphaComponent(0.92)
            roof.strokeColor = .clear
            bus.addChild(roof)

            let ws = SKShapeNode(rectOf: CGSize(width: 2.8, height: 7.4), cornerRadius: 0.9)
            ws.position = CGPoint(x: 8.6, y: 0)
            ws.fillColor = uiColor(hex: "#0F172A")
            ws.strokeColor = .clear
            bus.addChild(ws)

            let conePath = CGMutablePath()
            conePath.move(to: CGPoint(x: 11, y: 0))
            conePath.addLine(to: CGPoint(x: 42, y: 12))
            conePath.addLine(to: CGPoint(x: 42, y: -12))
            conePath.closeSubpath()
            let cone = SKShapeNode(path: conePath)
            cone.fillColor = uiColor(hex: "#FFFBEB").withAlphaComponent(timeOfDay == .nightRain ? 0.28 : (timeOfDay == .dawn ? 0.14 : 0.04))
            cone.strokeColor = .clear
            cone.blendMode = .add
            cone.zPosition = -0.8
            bus.addChild(cone)
            metroHeadlightCone = cone

            root.addChild(bus)
            metroCarNodes.append(bus)
            return root
        }

        // 2 Accordion Gangway Couplers behind cars
        for _ in 0..<2 {
            let coupler = SKShapeNode(rectOf: CGSize(width: 6.5, height: 7.5), cornerRadius: 1.0)
            coupler.fillColor = uiColor(hex: "#1E293B")
            coupler.strokeColor = uiColor(hex: "#475569")
            coupler.lineWidth = 0.8
            coupler.zPosition = -0.5
            let rib = SKShapeNode(rectOf: CGSize(width: 1.0, height: 7.0))
            rib.fillColor = uiColor(hex: "#475569")
            rib.strokeColor = .clear
            coupler.addChild(rib)
            root.addChild(coupler)
            metroCouplerNodes.append(coupler)
        }

        // Helper for building a single sleek Korean metro car pointing +X
        func makeCar(index: Int) -> SKNode {
            let car = SKNode()
            car.zPosition = CGFloat(3 - index) * 0.1

            let h: CGFloat = 10.5
            let hh = h * 0.5
            let bodyPath = CGMutablePath()
            let shadowPath: CGMutablePath

            if index == 0 {
                // Lead car (22 x 10.5) with aerodynamic bullet nose at +X
                let halfL: CGFloat = 11.0
                bodyPath.move(to: CGPoint(x: -halfL, y: -hh + 1.5))
                bodyPath.addQuadCurve(to: CGPoint(x: -halfL + 1.5, y: -hh), control: CGPoint(x: -halfL, y: -hh))
                bodyPath.addLine(to: CGPoint(x: halfL - 5.2, y: -hh))
                bodyPath.addQuadCurve(to: CGPoint(x: halfL, y: 0), control: CGPoint(x: halfL - 0.6, y: -hh + 0.6))
                bodyPath.addQuadCurve(to: CGPoint(x: halfL - 5.2, y: hh), control: CGPoint(x: halfL - 0.6, y: hh - 0.6))
                bodyPath.addLine(to: CGPoint(x: -halfL + 1.5, y: hh))
                bodyPath.addQuadCurve(to: CGPoint(x: -halfL, y: hh - 1.5), control: CGPoint(x: -halfL, y: hh))
                bodyPath.closeSubpath()
                shadowPath = bodyPath.mutableCopy()!

                // Volumetric headlight cone
                let conePath = CGMutablePath()
                conePath.move(to: CGPoint(x: halfL - 1, y: 0))
                conePath.addLine(to: CGPoint(x: halfL + 44, y: 15))
                conePath.addLine(to: CGPoint(x: halfL + 44, y: -15))
                conePath.closeSubpath()
                let cone = SKShapeNode(path: conePath)
                cone.fillColor = uiColor(hex: "#FFFBEB").withAlphaComponent(timeOfDay == .nightRain ? 0.34 : (timeOfDay == .dawn ? 0.20 : 0.06))
                cone.strokeColor = .clear
                cone.blendMode = .add
                cone.zPosition = -1.0
                car.addChild(cone)
                metroHeadlightCone = cone
            } else if index == 1 {
                // Middle car (19 x 10.5)
                let rect = CGRect(x: -9.5, y: -hh, width: 19.0, height: h)
                bodyPath.addRoundedRect(in: rect, cornerWidth: 1.6, cornerHeight: 1.6)
                shadowPath = bodyPath.mutableCopy()!
            } else {
                // Tail car (21 x 10.5) tapered at -X
                let halfL: CGFloat = 10.5
                bodyPath.move(to: CGPoint(x: halfL, y: -hh + 1.5))
                bodyPath.addQuadCurve(to: CGPoint(x: halfL - 1.5, y: -hh), control: CGPoint(x: halfL, y: -hh))
                bodyPath.addLine(to: CGPoint(x: -halfL + 4.8, y: -hh))
                bodyPath.addQuadCurve(to: CGPoint(x: -halfL, y: 0), control: CGPoint(x: -halfL + 0.6, y: -hh + 0.6))
                bodyPath.addQuadCurve(to: CGPoint(x: -halfL + 4.8, y: hh), control: CGPoint(x: -halfL + 0.6, y: hh - 0.6))
                bodyPath.addLine(to: CGPoint(x: halfL - 1.5, y: hh))
                bodyPath.addQuadCurve(to: CGPoint(x: halfL, y: hh - 1.5), control: CGPoint(x: halfL, y: hh))
                bodyPath.closeSubpath()
                shadowPath = bodyPath.mutableCopy()!
            }

            let shadow = SKShapeNode(path: shadowPath)
            shadow.position = CGPoint(x: 0, y: -1.6)
            shadow.setScale(1.06)
            shadow.fillColor = UIColor.black.withAlphaComponent(0.45)
            shadow.strokeColor = .clear
            shadow.zPosition = -0.2
            car.addChild(shadow)

            let body = SKShapeNode(path: bodyPath)
            body.fillColor = bodyFill
            body.strokeColor = bodyStroke
            body.lineWidth = 1.0
            car.addChild(body)

            // Signature Korean metro purple side livery stripes
            let stripeW: CGFloat = (index == 1) ? 17.5 : 14.0
            let stripeX: CGFloat = (index == 0) ? -2.0 : ((index == 2) ? 1.8 : 0.0)
            for sy in [CGFloat(hh - 1.5), CGFloat(-hh + 1.5)] {
                let stripe = SKShapeNode(rectOf: CGSize(width: stripeW, height: 1.9), cornerRadius: 0.4)
                stripe.position = CGPoint(x: stripeX, y: sy)
                stripe.fillColor = liveryColor
                stripe.strokeColor = .clear
                car.addChild(stripe)
            }

            // Passenger side windows along both flanks
            let winXs: [CGFloat] = (index == 1) ? [-6.3, -2.1, 2.1, 6.3] : (index == 0 ? [-7.2, -3.2, 0.8] : [-0.8, 3.2, 7.0])
            for wx in winXs {
                for wy in [CGFloat(hh - 2.2), CGFloat(-hh + 2.2)] {
                    let win = SKShapeNode(rectOf: CGSize(width: 2.6, height: 1.5), cornerRadius: 0.3)
                    win.position = CGPoint(x: wx, y: wy)
                    win.fillColor = windowColor
                    win.strokeColor = .clear
                    car.addChild(win)
                }
            }

            // Roof AC pods
            for ax in [CGFloat(-4.2), CGFloat(3.4)] {
                let ac = SKShapeNode(rectOf: CGSize(width: 4.0, height: 4.2), cornerRadius: 1.0)
                ac.position = CGPoint(x: ax + (index == 0 ? -1.4 : (index == 2 ? 1.4 : 0)), y: 0)
                ac.fillColor = acColor
                ac.strokeColor = uiColor(hex: "#64748B")
                ac.lineWidth = 0.6
                car.addChild(ac)
            }

            if index == 0 {
                // Dark curved front windshield + cyan glint + twin white LED headlights
                let glass = SKShapeNode(rectOf: CGSize(width: 3.2, height: 6.2), cornerRadius: 1.2)
                glass.position = CGPoint(x: 6.8, y: 0)
                glass.fillColor = uiColor(hex: "#0F172A")
                glass.strokeColor = uiColor(hex: "#38BDF8").withAlphaComponent(0.55)
                glass.lineWidth = 0.6
                car.addChild(glass)

                for hy in [CGFloat(2.4), CGFloat(-2.4)] {
                    let hl = SKShapeNode(circleOfRadius: 1.25)
                    hl.position = CGPoint(x: 9.8, y: hy)
                    hl.fillColor = uiColor(hex: "#FFFBEB")
                    hl.strokeColor = .clear
                    car.addChild(hl)
                }
            } else if index == 1 {
                // Center roof pantograph detail
                let panto = SKShapeNode(rectOf: CGSize(width: 2.2, height: 5.0), cornerRadius: 0.4)
                panto.fillColor = uiColor(hex: "#334155")
                panto.strokeColor = uiColor(hex: "#CBD5E1")
                panto.lineWidth = 0.6
                car.addChild(panto)
            } else {
                // Rear cab window + twin red LED taillights
                let glass = SKShapeNode(rectOf: CGSize(width: 2.6, height: 5.8), cornerRadius: 1.0)
                glass.position = CGPoint(x: -6.6, y: 0)
                glass.fillColor = uiColor(hex: "#0F172A")
                glass.strokeColor = .clear
                car.addChild(glass)

                for ty in [CGFloat(2.4), CGFloat(-2.4)] {
                    let tl = SKShapeNode(circleOfRadius: 1.2)
                    tl.position = CGPoint(x: -9.4, y: ty)
                    tl.fillColor = uiColor(hex: "#EF4444")
                    tl.strokeColor = .clear
                    car.addChild(tl)
                }
            }

            return car
        }

        for idx in 0..<3 {
            let car = makeCar(index: idx)
            root.addChild(car)
            metroCarNodes.append(car)
        }
        return root
    }

    private func nodeColor(_ kind: NodeKind) -> UIColor {
        switch kind {
        case .gate: return UIColor(red: 0.98, green: 0.80, blue: 0.08, alpha: 1)
        case .station: return UIColor(red: 0.66, green: 0.44, blue: 0.98, alpha: 1)
        case .landmark: return UIColor(red: 0.96, green: 0.62, blue: 0.04, alpha: 1)
        case .facility: return UIColor(red: 0.08, green: 0.72, blue: 0.65, alpha: 1)
        case .junction: return UIColor(red: 0.84, green: 0.90, blue: 0.97, alpha: 1)
        }
    }

    // MARK: - Live Sync

    func syncState(engine: ChaseEngine, selectedUnitId: Int, highlightedNodeId: Int?, blockMode: Bool, taxiMode: Bool) {
        self.engine = engine
        self.selectedUnitId = selectedUnitId
        self.highlightedNodeId = highlightedNodeId
        self.isBlockTargetingMode = blockMode
        self.isTaxiBookingMode = taxiMode
        guard customReplaySnapshot == nil else { return }

        let chapter = engine.chapter
        let obs = engine.makeObservation(for: engine.playerRole)
        let activeBlocks = Set(engine.activeBlockedEdgeIds)
        let prepBlocks = Set(engine.preparingBlockedEdgeIds)

        for edge in chapter.edges {
            if activeBlocks.contains(edge.id) || prepBlocks.contains(edge.id) {
                let isActive = activeBlocks.contains(edge.id)
                let bLine = blockLines[edge.id] ?? {
                    guard let a = chapter.node(id: edge.from), let b = chapter.node(id: edge.to) else { return SKShapeNode() }
                    let p = CGMutablePath()
                    p.move(to: scenePoint(normX: a.x, normY: a.y))
                    p.addLine(to: scenePoint(normX: b.x, normY: b.y))
                    let s = SKShapeNode(path: p)
                    s.lineCap = .round
                    edgeOverlayLayer.addChild(s)
                    blockLines[edge.id] = s
                    return s
                }()
                let alpha = isActive ? 0.95 : (0.45 + 0.4 * abs(sin(pulseTime * 8)))
                bLine.strokeColor = isActive
                    ? UIColor(red: 0.94, green: 0.27, blue: 0.27, alpha: CGFloat(alpha))
                    : UIColor(red: 0.98, green: 0.62, blue: 0.04, alpha: CGFloat(alpha))
                bLine.lineWidth = isActive ? 7.0 : 5.5
                bLine.isHidden = false
            } else {
                blockLines[edge.id]?.isHidden = true
            }
        }

        let exitSet = Set(engine.activeExtractionNodeIds)
        for node in chapter.nodes {
            guard let ring = nodeRings[node.id] else { continue }
            if hoverTargetNodeId == node.id {
                ring.strokeColor = UIColor(red: 0.22, green: 0.74, blue: 0.97, alpha: 1.0)
                ring.fillColor = UIColor(red: 0.22, green: 0.74, blue: 0.97, alpha: 0.25)
                ring.setScale(1.35)
            } else if highlightedNodeId == node.id {
                let pulse = 1.0 + 0.22 * sin(pulseTime * 5.0)
                ring.strokeColor = UIColor(red: 0.08, green: 0.72, blue: 0.65, alpha: 0.95)
                ring.fillColor = UIColor(red: 0.08, green: 0.72, blue: 0.65, alpha: 0.16)
                ring.setScale(CGFloat(pulse))
            } else if exitSet.contains(node.id) {
                ring.strokeColor = UIColor(red: 0.98, green: 0.80, blue: 0.08, alpha: engine.brokerArrived || engine.isFeverTime ? 1.0 : 0.55)
                ring.fillColor = UIColor(red: 0.98, green: 0.80, blue: 0.08, alpha: engine.brokerArrived || engine.isFeverTime ? 0.24 : 0.05)
                ring.setScale(engine.brokerArrived || engine.isFeverTime ? CGFloat(1.12 + 0.22 * sin(pulseTime * 7)) : 1.0)
            } else if isBlockTargetingMode || isTaxiBookingMode {
                ring.strokeColor = isTaxiBookingMode
                    ? UIColor(red: 0.98, green: 0.80, blue: 0.08, alpha: 0.65)
                    : UIColor(red: 0.94, green: 0.27, blue: 0.27, alpha: 0.65)
                ring.fillColor = .clear
                ring.setScale(1.0)
            } else {
                ring.strokeColor = .clear
                ring.fillColor = .clear
                ring.setScale(1.0)
            }
        }

        // Dispatch dashed bluff line + Moving Yellow Dispatch Taxi
        if let booking = engine.activeTaxiBooking, !booking.cancelled,
           (engine.playerRole == .thief || booking.dispatchSentToPolice),
           let a = chapter.node(id: booking.fromNodeId),
           let b = chapter.node(id: booking.toNodeId) {
            let pA = scenePoint(normX: a.x, normY: a.y)
            let pB = scenePoint(normX: b.x, normY: b.y)
            let path = CGMutablePath()
            path.move(to: pA)
            path.addLine(to: pB)
            dispatchLine?.path = path.copy(dashingWithPhase: CGFloat(-pulseTime * 28), lengths: [8, 6])
            dispatchLine?.isHidden = false

            if let dTaxi = dispatchTaxiNode {
                let frac = CGFloat((pulseTime * 0.24).truncatingRemainder(dividingBy: 1.0))
                dTaxi.position = CGPoint(x: pA.x + (pB.x - pA.x) * frac, y: pA.y + (pB.y - pA.y) * frac)
                dTaxi.zRotation = atan2(pB.y - pA.y, pB.x - pA.x)
                dTaxi.isHidden = false
            }
        } else {
            dispatchLine?.isHidden = true
            dispatchTaxiNode?.isHidden = true
        }

        // Police Drone Recon scan ring
        if engine.droneReconTimer > 0, let dUnitId = engine.droneReconUnitId, let dUnit = engine.unit(id: dUnitId) {
            droneRing?.position = scenePoint(normX: engine.unitPosition(dUnit).x, normY: engine.unitPosition(dUnit).y)
            droneRing?.setScale(CGFloat(0.75 + 0.35 * abs(sin(pulseTime * 4))))
            droneRing?.isHidden = false
        } else {
            droneRing?.isHidden = true
        }

        // Police Near-Miss Instinct arrow target
        if engine.instinctTimer > 0, let targetId = engine.instinctTargetNodeId, let tNode = chapter.node(id: targetId) {
            instinctMarker?.position = scenePoint(normX: tNode.x, normY: tNode.y)
            instinctMarker?.setScale(CGFloat(1.0 + 0.32 * abs(sin(pulseTime * 9))))
            instinctMarker?.isHidden = false
        } else {
            instinctMarker?.isHidden = true
        }

        // Fever golden aura around Thief
        if engine.isFeverTime {
            feverRing?.position = scenePoint(normX: engine.unitPosition(engine.thiefUnit).x, normY: engine.unitPosition(engine.thiefUnit).y)
            feverRing?.setScale(CGFloat(0.95 + 0.28 * abs(sin(pulseTime * 8))))
            feverRing?.isHidden = false
        } else {
            feverRing?.isHidden = true
        }

        // Broker extraction car + crimson/gold danger pulse ring
        if engine.brokerArrived, let bNodeId = engine.brokerNodeId, let bNode = chapter.node(id: bNodeId) {
            let bPt = scenePoint(normX: bNode.x, normY: bNode.y)
            brokerNode?.position = bPt
            brokerNode?.isHidden = false
            let ringPulse = 1.0 + 0.35 * abs(sin(pulseTime * 8.5))
            let dangerRing = SKShapeNode(circleOfRadius: 24 * CGFloat(ringPulse))
            dangerRing.position = bPt
            dangerRing.fillColor = UIColor(red: 0.94, green: 0.27, blue: 0.27, alpha: 0.10)
            dangerRing.strokeColor = (Int(pulseTime * 6) % 2 == 0)
                ? UIColor(red: 0.94, green: 0.27, blue: 0.27, alpha: 0.95)
                : UIColor(red: 0.98, green: 0.80, blue: 0.08, alpha: 0.95)
            dangerRing.lineWidth = 2.6
            pincerBeamLayer.removeAllChildren()
            pincerBeamLayer.addChild(dangerRing)
        } else {
            brokerNode?.isHidden = true
            pincerBeamLayer.removeAllChildren()
        }

        // Fading amber-crimson Heat Trail footprints (visible to police player)
        heatTrailLayer.removeAllChildren()
        if engine.playerRole == .police || isTruthRevealMode {
            for fp in engine.heatTrail where fp.intensity > 0.04 {
                let pt = scenePoint(normX: fp.x, normY: fp.y)
                let dot = SKShapeNode(circleOfRadius: 4.0 + CGFloat(fp.intensity) * 3.8)
                dot.position = pt
                dot.fillColor = UIColor(
                    red: 0.98,
                    green: CGFloat(0.24 + 0.44 * fp.intensity),
                    blue: 0.12,
                    alpha: CGFloat(fp.intensity) * 0.65
                )
                dot.strokeColor = UIColor(red: 0.98, green: 0.80, blue: 0.08, alpha: CGFloat(fp.intensity) * 0.45)
                dot.lineWidth = 1.0
                heatTrailLayer.addChild(dot)
            }
        }

        // Pincer Lock-On laser beams when surround >= 22%
        if engine.surroundPercent >= 22 {
            let tPt = scenePoint(normX: engine.unitPosition(engine.thiefUnit).x, normY: engine.unitPosition(engine.thiefUnit).y)
            let locked = engine.isPincerLocked
            let beamColor = locked
                ? UIColor(red: 0.96, green: 0.22, blue: 0.26, alpha: CGFloat(0.68 + 0.28 * abs(sin(pulseTime * 11))))
                : UIColor(red: 0.98, green: 0.68, blue: 0.12, alpha: 0.65)
            for p in engine.policeUnits {
                let pPt = scenePoint(normX: engine.unitPosition(p).x, normY: engine.unitPosition(p).y)
                let path = CGMutablePath()
                path.move(to: pPt)
                path.addLine(to: tPt)
                let beam = SKShapeNode(path: locked ? path : path.copy(dashingWithPhase: CGFloat(-pulseTime * 30), lengths: [8, 6]))
                beam.strokeColor = beamColor
                beam.lineWidth = locked ? 3.2 : 2.0
                beam.blendMode = .add
                pincerBeamLayer.addChild(beam)
            }
            if locked {
                let reticle = SKShapeNode(circleOfRadius: 24 + CGFloat(4 * sin(pulseTime * 12)))
                reticle.position = tPt
                reticle.fillColor = .clear
                reticle.strokeColor = beamColor
                reticle.lineWidth = 2.4
                pincerBeamLayer.addChild(reticle)
            }
        }

        // Instant Hot Pursuit siren tether + spinning target ring
        if engine.isHotPursuitActive && !engine.isThiefVanished {
            let tPt = scenePoint(normX: engine.unitPosition(engine.thiefUnit).x, normY: engine.unitPosition(engine.thiefUnit).y)
            let isRedPhase = Int(pulseTime * 9.0) % 2 == 0
            let sirenColor = isRedPhase
                ? UIColor(red: 0.96, green: 0.18, blue: 0.24, alpha: 0.92)
                : UIColor(red: 0.20, green: 0.56, blue: 1.0, alpha: 0.92)
            for oid in engine.hotPursuitOfficerIds {
                guard let officer = engine.unit(id: oid) else { continue }
                let pPt = scenePoint(normX: engine.unitPosition(officer).x, normY: engine.unitPosition(officer).y)
                let path = CGMutablePath()
                path.move(to: pPt)
                path.addLine(to: tPt)
                let tether = SKShapeNode(path: path.copy(dashingWithPhase: CGFloat(-pulseTime * 54), lengths: [10, 6]))
                tether.strokeColor = sirenColor
                tether.lineWidth = 3.4
                tether.blendMode = .add
                pincerBeamLayer.addChild(tether)
            }
            let ringPath = CGMutablePath()
            for k in 0..<3 {
                let baseAngle = CGFloat(pulseTime * 4.5) + CGFloat(k) * (.pi * 2.0 / 3.0)
                ringPath.addArc(center: .zero, radius: 26, startAngle: baseAngle, endAngle: baseAngle + 1.15, clockwise: false)
            }
            let spinRing = SKShapeNode(path: ringPath)
            spinRing.position = tPt
            spinRing.strokeColor = sirenColor
            spinRing.lineWidth = 2.8
            spinRing.lineCap = .round
            pincerBeamLayer.addChild(spinRing)
        }

        // Transit vehicle: 3-car articulated train (.subway/.rail) OR single vessel/bus (.ferry/.brt)
        let carCount = max(1, metroCarNodes.count)
        let samples = engine.metroCarSamples(carCount: carCount, spacingNorm: 0.032)
        if samples.count == carCount, !metroCarNodes.isEmpty, let root = metroTrainRoot {
            root.isHidden = false
            var carPts: [CGPoint] = []
            carPts.reserveCapacity(carCount)
            for idx in 0..<carCount {
                let s = samples[idx]
                let pt = scenePoint(normX: s.point.x, normY: s.point.y)
                carPts.append(pt)
                metroCarNodes[idx].position = pt
                // Account for inverted Y axis in scenePoint when converting normalized tangent to scene radians
                metroCarNodes[idx].zRotation = atan2(-CGFloat(s.tangentY) * mapRect.height, CGFloat(s.tangentX) * mapRect.width)
            }
            if carCount == 3, metroCouplerNodes.count == 2 {
                for cIdx in 0..<2 {
                    let front = carPts[cIdx]
                    let rear = carPts[cIdx + 1]
                    metroCouplerNodes[cIdx].position = CGPoint(x: (front.x + rear.x) * 0.5, y: (front.y + rear.y) * 0.5)
                    metroCouplerNodes[cIdx].zRotation = atan2(front.y - rear.y, front.x - rear.x)
                }
            }
        } else {
            metroTrainRoot?.isHidden = true
        }

        // Treasure Spots
        let radar = engine.radarReading(for: engine.playerRole, unitId: selectedUnitId)
        for spot in engine.treasureSpots {
            guard let node = chapter.node(id: spot.nodeId) else { continue }
            let pt = scenePoint(normX: node.x, normY: node.y)
            let shouldShowIcon = spot.claimedBy != nil ||
                engine.mode == .treasureRaid ||
                spot.revealedPulseTimer > 0 ||
                (radar.nearestSpotId == spot.id && radar.heat >= 0.62)

            if shouldShowIcon {
                let tNode = treasureNodes[spot.id] ?? makeTreasureMarker(for: spot)
                tNode.position = CGPoint(x: pt.x, y: pt.y + 16)
                tNode.alpha = spot.claimedBy != nil ? 0.38 : 1.0
                tNode.setScale(spot.revealedPulseTimer > 0 ? CGFloat(1.15 + 0.25 * sin(pulseTime * 10)) : 1.0)
                tNode.isHidden = false
                treasureNodes[spot.id] = tNode
            } else {
                treasureNodes[spot.id]?.isHidden = true
            }

            if spot.revealedPulseTimer > 0 {
                let f = fogFlashNodes[spot.id] ?? {
                    let s = SKShapeNode(circleOfRadius: 28)
                    s.strokeColor = UIColor(red: 0.98, green: 0.80, blue: 0.08, alpha: 0.95)
                    s.fillColor = UIColor(red: 0.98, green: 0.80, blue: 0.08, alpha: 0.16)
                    s.lineWidth = 3.0
                    effectLayer.addChild(s)
                    fogFlashNodes[spot.id] = s
                    return s
                }()
                f.position = pt
                let s = 0.8 + (1.0 - CGFloat(spot.revealedPulseTimer / ChaseEngine.treasurePulseDuration)) * 1.4
                f.setScale(s)
                f.alpha = CGFloat(min(1, spot.revealedPulseTimer))
                f.isHidden = false
            } else {
                fogFlashNodes[spot.id]?.isHidden = true
            }
        }

        // Tactical Field Item Supply Crates on the map (both Police & Thief can pick up!)
        let activeDropIds = Set(engine.fieldItemDrops.map(\.id))
        for (dropId, node) in Array(fieldDropNodes) where !activeDropIds.contains(dropId) {
            node.removeFromParent()
            fieldDropNodes.removeValue(forKey: dropId)
        }
        for drop in engine.fieldItemDrops {
            guard let mapNode = chapter.node(id: drop.nodeId) else { continue }
            let pt = scenePoint(normX: mapNode.x, normY: mapNode.y)
            let dNode = fieldDropNodes[drop.id] ?? {
                let holder = SKNode()
                let glow = SKSpriteNode(texture: Self.radialGlowTexture)
                glow.size = CGSize(width: 44, height: 44)
                glow.color = UIColor(red: 0.18, green: 0.88, blue: 1.0, alpha: 1.0)
                glow.colorBlendFactor = 1.0
                glow.blendMode = .add
                glow.alpha = 0.72
                holder.addChild(glow)

                let crate = SKShapeNode(rectOf: CGSize(width: 15, height: 15), cornerRadius: 3)
                crate.zRotation = .pi / 4
                crate.fillColor = UIColor(red: 0.06, green: 0.72, blue: 0.86, alpha: 0.98)
                crate.strokeColor = UIColor(red: 0.98, green: 0.88, blue: 0.35, alpha: 1.0)
                crate.lineWidth = 1.8
                crate.name = "crateBody"
                holder.addChild(crate)

                let lbl = SKLabelNode(fontNamed: "AppleSDGothicNeo-Heavy")
                lbl.text = "ITEM"
                lbl.fontSize = 7.0
                lbl.fontColor = UIColor(red: 0.04, green: 0.07, blue: 0.12, alpha: 1.0)
                lbl.verticalAlignmentMode = .center
                lbl.horizontalAlignmentMode = .center
                holder.addChild(lbl)

                treasureLayer.addChild(holder)
                fieldDropNodes[drop.id] = holder
                return holder
            }()
            dNode.position = CGPoint(x: pt.x + 18, y: pt.y + 18 + CGFloat(sin(pulseTime * 4.5) * 3.0))
            if let crate = dNode.childNode(withName: "crateBody") {
                crate.zRotation = .pi / 4 + CGFloat(sin(pulseTime * 2.2) * 0.18)
            }
        }

        // Chopper Spotlight locked onto thief when active
        if engine.chopperSpotTimer > 0 {
            let tPt = scenePoint(normX: engine.unitPosition(engine.thiefUnit).x, normY: engine.unitPosition(engine.thiefUnit).y)
            let beam = chopperLockBeam ?? {
                let c = SKShapeNode(circleOfRadius: 44)
                c.fillColor = UIColor(red: 0.86, green: 0.96, blue: 1.0, alpha: 0.24)
                c.strokeColor = UIColor(red: 0.38, green: 0.86, blue: 1.0, alpha: 0.95)
                c.lineWidth = 2.6
                c.blendMode = .add
                c.zPosition = 31
                effectLayer.addChild(c)
                chopperLockBeam = c
                return c
            }()
            beam.position = tPt
            beam.setScale(CGFloat(0.92 + 0.18 * sin(pulseTime * 9.0)))
            beam.isHidden = false
        } else {
            chopperLockBeam?.isHidden = true
        }

        // Radar ring around selected unit
        if let selUnit = engine.unit(id: selectedUnitId) ?? engine.units.first, radar.nearestSpotId != nil {
            let pt = scenePoint(normX: engine.unitPosition(selUnit).x, normY: engine.unitPosition(selUnit).y)
            radarPulseRing?.position = pt
            let cycle = (pulseTime * (0.7 + radar.heat * 1.9)).truncatingRemainder(dividingBy: 1.0)
            radarPulseRing?.setScale(0.7 + CGFloat(cycle) * 2.1)
            radarPulseRing?.strokeColor = radarColor(radar.tier).withAlphaComponent(CGFloat((1.0 - cycle) * (0.35 + radar.heat * 0.55)))
            radarPulseRing?.isHidden = false
        } else {
            radarPulseRing?.isHidden = true
        }

        // Last-known thief clue ring
        if engine.playerRole == .police, let knownId = obs.knownThiefNodeId, let kNode = chapter.node(id: knownId) {
            lastKnownThiefMarker?.position = scenePoint(normX: kNode.x, normY: kNode.y)
            lastKnownThiefMarker?.isHidden = false
            lastKnownThiefMarker?.setScale(CGFloat(1.0 + 0.15 * sin(pulseTime * 5.0)))
        } else {
            lastKnownThiefMarker?.isHidden = true
        }

        // Units, sirens, and `?!` bluffed stun bubble!
        for unit in engine.units {
            let uPos = engine.unitPosition(unit)
            let uNode = unitNodes[unit.id] ?? makeUnitToken(for: unit)
            unitNodes[unit.id] = uNode
            uNode.position = scenePoint(normX: uPos.x, normY: uPos.y)

            let isHiddenThief: Bool
            if unit.role == .thief && engine.playerRole == .police {
                if engine.isHotPursuitActive && !engine.isThiefVanished {
                    isHiddenThief = false
                } else {
                    let age = obs.knownThiefAge ?? 99
                    isHiddenThief = engine.isThiefVanished || (engine.surroundPercent <= 0 && age > 1.2)
                }
            } else {
                isHiddenThief = false
            }
            uNode.isHidden = isHiddenThief

            // Thief translucent ghost stealth feedback in thief-view
            if unit.role == .thief && engine.playerRole == .thief {
                let vanished = engine.isThiefVanished
                uNode.alpha = vanished ? 0.28 : 1.0
                if let sRing = unitStealthRings[unit.id] {
                    sRing.isHidden = !vanished
                    if vanished {
                        sRing.setScale(CGFloat(0.95 + 0.20 * abs(sin(pulseTime * 6.0))))
                        sRing.zRotation = CGFloat(pulseTime * 1.4)
                    }
                }
            } else {
                uNode.alpha = 1.0
                unitStealthRings[unit.id]?.isHidden = true
            }

            // Switch between Police Patrol Car / Police Moto / Yellow Taxi / Ally Getaway Car / Subway Rider / Foot
            let showPrimaryCar: Bool = (unit.role == .police && unit.transport == .car)
                || (unit.role == .thief && unit.transport == .taxi)
            let showMoto: Bool = (unit.role == .police && unit.transport == .moto)
            let showAllyCar: Bool = (unit.role == .thief && unit.transport == .allyCar)
            let showMetroRider: Bool = (unit.transport == .metro)
            let showAnyVehicle = showPrimaryCar || showMoto || showAllyCar

            let targetAngle: CGFloat? = {
                if let heading = engine.unitHeading(for: unit) {
                    let a = atan2(-CGFloat(heading.y) * mapRect.height, CGFloat(heading.x) * mapRect.width)
                    lastUnitHeadings[unit.id] = a
                    return a
                }
                return lastUnitHeadings[unit.id]
            }()

            if let carNode = unitCarNodes[unit.id] {
                carNode.isHidden = !showPrimaryCar
                if showPrimaryCar, let a = targetAngle { carNode.zRotation = a }
            }
            if let motoNode = unitMotoNodes[unit.id] {
                motoNode.isHidden = !showMoto
                if showMoto, let a = targetAngle { motoNode.zRotation = a }
            }
            if let allyNode = unitAllyCarNodes[unit.id] {
                allyNode.isHidden = !showAllyCar
                if showAllyCar, let a = targetAngle { allyNode.zRotation = a }
            }
            if let portrait = unitPortraitGroups[unit.id] {
                portrait.isHidden = showAnyVehicle
            }
            if let metroHalo = unitMetroHaloNodes[unit.id] {
                metroHalo.isHidden = !showMetroRider
                if showMetroRider {
                    metroHalo.setScale(CGFloat(1.0 + 0.12 * sin(pulseTime * 7.0)))
                    if let sub = metroHalo.childNode(withName: "metroUTurnPill") {
                        sub.isHidden = !unit.pendingMetroUTurn
                    }
                }
            }

            if let selRing = uNode.childNode(withName: "selRing") as? SKShapeNode {
                selRing.isHidden = (unit.id != selectedUnitId)
            }

            // Show `?!` bubble above stunned officer
            if let stunLbl = stunBubbles[unit.id] {
                let isStunned = (engine.stunnedUnitTimers[unit.id] ?? 0) > 0
                stunLbl.isHidden = !isStunned
                if isStunned {
                    stunLbl.position = CGPoint(x: 0, y: 24 + 3 * sin(pulseTime * 16))
                }
            }

            if unit.role == .police, let left = sirenLeftNodes[unit.id], let right = sirenRightNodes[unit.id] {
                let isHighAlert = unit.isBlocking || engine.surroundPercent >= 50 || engine.currentAct >= 3 || engine.isFeverTime
                let phase = sin(pulseTime * (isHighAlert ? 13.0 : 5.5) + Double(unit.id))
                left.alpha = CGFloat(0.28 + 0.65 * max(0, phase))
                right.alpha = CGFloat(0.28 + 0.65 * max(0, -phase))
                let coneScale: CGFloat = unit.isBlocking ? 1.50 : (isHighAlert ? 1.25 : 1.0)
                left.setScale(coneScale)
                right.setScale(coneScale)

                // Sync roof LED lightbar on top-down police patrol car
                unitLightbarRed[unit.id]?.alpha = CGFloat(0.32 + 0.68 * max(0, phase))
                unitLightbarBlue[unit.id]?.alpha = CGFloat(0.32 + 0.68 * max(0, -phase))

                if let cL = sirenConeLeftNodes[unit.id], let cR = sirenConeRightNodes[unit.id] {
                    cL.isHidden = !isHighAlert
                    cR.isHidden = !isHighAlert
                    if isHighAlert {
                        let rot = CGFloat(pulseTime * 2.4 + Double(unit.id) * 1.1)
                        cL.zRotation = rot
                        cR.zRotation = rot + .pi
                        cL.alpha = CGFloat(0.45 + 0.45 * max(0, phase))
                        cR.alpha = CGFloat(0.45 + 0.45 * max(0, -phase))
                    }
                }
            }
        }

        // Animated sweeping searchlight on Act 3 / surround >= 50% / Fever
        if let sl = searchlightNode {
            let active = engine.surroundPercent >= 50 || engine.currentAct >= 3 || engine.isFeverTime
            sl.isHidden = !active
            if active {
                sl.zRotation = CGFloat(pulseTime * 0.55)
            }
        }

        // Yeongdo drawbridge lifted hazard beacon
        if let bb = bridgeBeaconNode {
            bb.isHidden = engine.bridgeOpen
            if !engine.bridgeOpen {
                bb.alpha = CGFloat(0.65 + 0.35 * sin(pulseTime * 9.0))
            }
        }

        // Animated route chevrons along active player unit queues + unit motion trails
        routeChevronLayer.removeAllChildren()
        trailLayer.removeAllChildren()
        for unit in engine.units {
            let uPos = engine.unitPosition(unit)
            let curPt = scenePoint(normX: uPos.x, normY: uPos.y)
            let visibleToPlayer = (unit.role == engine.playerRole) || !((unitNodes[unit.id]?.isHidden) ?? true)

            if visibleToPlayer {
                var hist = unitTrailHistory[unit.id] ?? []
                if let last = hist.last {
                    if hypot(curPt.x - last.x, curPt.y - last.y) > 4.5 {
                        hist.append(curPt)
                        if hist.count > 10 { hist.removeFirst(hist.count - 10) }
                    }
                } else {
                    hist = [curPt]
                }
                unitTrailHistory[unit.id] = hist

                if hist.count >= 2 {
                    let tColor = unit.role == .police
                        ? UIColor(red: 0.22, green: 0.74, blue: 0.97, alpha: 1.0)
                        : UIColor(red: 0.98, green: 0.68, blue: 0.14, alpha: 1.0)
                    for idx in 0..<(hist.count - 1) {
                        let frac = CGFloat(idx + 1) / CGFloat(hist.count)
                        let p = CGMutablePath()
                        p.move(to: hist[idx])
                        p.addLine(to: hist[idx + 1])
                        let boosted = unit.speedBoostTimer > 0
                        let seg = SKShapeNode(path: p)
                        seg.strokeColor = (boosted
                            ? (unit.role == .police ? UIColor(red: 0.30, green: 0.92, blue: 1.0, alpha: 1.0) : UIColor(red: 1.0, green: 0.86, blue: 0.16, alpha: 1.0))
                            : tColor).withAlphaComponent(frac * (boosted ? 0.85 : 0.42))
                        seg.lineWidth = (1.5 + frac * 3.8) * (boosted ? 1.65 : 1.0)
                        seg.lineCap = .round
                        if boosted { seg.blendMode = .add }
                        trailLayer.addChild(seg)
                    }
                    if unit.speedBoostTimer > 0, let lastPt = hist.last {
                        let spark = SKShapeNode(circleOfRadius: 2.6)
                        spark.position = CGPoint(x: lastPt.x + CGFloat.random(in: -7...7), y: lastPt.y + CGFloat.random(in: -7...7))
                        spark.fillColor = unit.role == .police ? UIColor(red: 0.55, green: 0.95, blue: 1.0, alpha: 0.9) : UIColor(red: 1.0, green: 0.88, blue: 0.25, alpha: 0.9)
                        spark.strokeColor = .clear
                        spark.blendMode = .add
                        trailLayer.addChild(spark)
                    }
                }
            }

            if unit.role == engine.playerRole && !unit.targetQueue.isEmpty {
                let chevColor = unit.role == .police
                    ? UIColor(red: 0.22, green: 0.74, blue: 0.97, alpha: 0.75)
                    : UIColor(red: 0.98, green: 0.80, blue: 0.08, alpha: 0.80)
                var prev = curPt
                for targetId in unit.targetQueue {
                    guard let tNode = chapter.node(id: targetId) else { continue }
                    let next = scenePoint(normX: tNode.x, normY: tNode.y)
                    let dx = next.x - prev.x, dy = next.y - prev.y
                    let dist = hypot(dx, dy)
                    if dist > 18 {
                        let angle = atan2(dy, dx)
                        let line = CGMutablePath()
                        line.move(to: prev); line.addLine(to: next)
                        let pathNode = SKShapeNode(path: line.copy(dashingWithPhase: CGFloat(-pulseTime * 22), lengths: [5, 7]))
                        pathNode.strokeColor = chevColor.withAlphaComponent(0.55)
                        pathNode.lineWidth = 2.0
                        routeChevronLayer.addChild(pathNode)

                        let phase = CGFloat((pulseTime * 0.9).truncatingRemainder(dividingBy: 1.0))
                        let cx = prev.x + dx * phase
                        let cy = prev.y + dy * phase
                        let arrow = CGMutablePath()
                        arrow.move(to: CGPoint(x: -5, y: 4.5))
                        arrow.addLine(to: CGPoint(x: 4, y: 0))
                        arrow.addLine(to: CGPoint(x: -5, y: -4.5))
                        let cNode = SKShapeNode(path: arrow)
                        cNode.position = CGPoint(x: cx, y: cy)
                        cNode.zRotation = angle
                        cNode.strokeColor = chevColor
                        cNode.lineWidth = 2.2
                        cNode.lineCap = .round
                        cNode.lineJoin = .round
                        routeChevronLayer.addChild(cNode)
                    }
                    prev = next
                }
            }
        }
    }

    private func renderReplaySnapshot(chapter: ChapterDefinition, snapshot: ReplaySnapshot, showTruth: Bool) {
        radarPulseRing?.isHidden = true
        dispatchLine?.isHidden = true
        dispatchTaxiNode?.isHidden = true
        brokerNode?.isHidden = true
        metroTrainRoot?.isHidden = true
        lastKnownThiefMarker?.isHidden = true
        droneRing?.isHidden = true
        instinctMarker?.isHidden = true
        feverRing?.isHidden = true

        let blocks = Set(snapshot.blockedEdgeIds)
        for edge in chapter.edges {
            if blocks.contains(edge.id),
               let a = chapter.node(id: edge.from),
               let b = chapter.node(id: edge.to) {
                let bl = blockLines[edge.id] ?? {
                    let p = CGMutablePath()
                    p.move(to: scenePoint(normX: a.x, normY: a.y))
                    p.addLine(to: scenePoint(normX: b.x, normY: b.y))
                    let s = SKShapeNode(path: p)
                    s.lineCap = .round
                    s.strokeColor = UIColor(red: 0.94, green: 0.27, blue: 0.27, alpha: 0.9)
                    s.lineWidth = 6.5
                    edgeOverlayLayer.addChild(s)
                    blockLines[edge.id] = s
                    return s
                }()
                bl.isHidden = false
            } else {
                blockLines[edge.id]?.isHidden = true
            }
        }

        for (pid, pos) in snapshot.policePositions {
            let token = unitNodes[pid] ?? makeUnitToken(for: UnitState(id: pid, role: .police, label: "\(pid + 1)", speaker: .taesu, currentNodeId: 0, transport: .car))
            unitNodes[pid] = token
            token.position = scenePoint(normX: pos.x, normY: pos.y)
            token.isHidden = false
        }

        let thiefId = 999
        let tToken = unitNodes[thiefId] ?? makeUnitToken(for: UnitState(id: thiefId, role: .thief, label: "K", speaker: .donggu, currentNodeId: 0, transport: .walk))
        unitNodes[thiefId] = tToken
        tToken.position = scenePoint(normX: snapshot.thiefPosition.x, normY: snapshot.thiefPosition.y)
        tToken.isHidden = !showTruth && !snapshot.thiefVisibleToPolice
    }

    private func makeUnitToken(for unit: UnitState) -> SKNode {
        let container = SKNode()

        // Soft 2.5D ground contact shadow
        let shadow = SKShapeNode(ellipseOf: CGSize(width: 28, height: 12))
        shadow.position = CGPoint(x: 0, y: -14)
        shadow.fillColor = UIColor.black.withAlphaComponent(0.46)
        shadow.strokeColor = .clear
        shadow.zPosition = -2
        container.addChild(shadow)

        let sel = SKShapeNode(circleOfRadius: 21)
        sel.name = "selRing"
        sel.strokeColor = unit.role == .police
            ? UIColor(red: 0.22, green: 0.74, blue: 0.97, alpha: 0.95)
            : UIColor(red: 0.96, green: 0.62, blue: 0.04, alpha: 0.95)
        sel.fillColor = .clear
        sel.lineWidth = 2.4
        sel.isHidden = true
        container.addChild(sel)

        if unit.role == .police {
            let left = SKSpriteNode(texture: Self.radialGlowTexture)
            left.size = CGSize(width: 58, height: 58)
            left.position = CGPoint(x: -10, y: 2)
            left.color = UIColor(red: 0.98, green: 0.18, blue: 0.22, alpha: 1)
            left.colorBlendFactor = 1.0
            left.blendMode = .add
            container.addChild(left)
            sirenLeftNodes[unit.id] = left

            let right = SKSpriteNode(texture: Self.radialGlowTexture)
            right.size = CGSize(width: 58, height: 58)
            right.position = CGPoint(x: 10, y: 2)
            right.color = UIColor(red: 0.18, green: 0.62, blue: 1.0, alpha: 1)
            right.colorBlendFactor = 1.0
            right.blendMode = .add
            container.addChild(right)
            sirenRightNodes[unit.id] = right

            let coneL = makeSirenConeNode(color: UIColor(red: 0.98, green: 0.18, blue: 0.22, alpha: 1), facingRight: false)
            coneL.isHidden = true
            container.addChild(coneL)
            sirenConeLeftNodes[unit.id] = coneL

            let coneR = makeSirenConeNode(color: UIColor(red: 0.18, green: 0.62, blue: 1.0, alpha: 1), facingRight: true)
            coneR.isHidden = true
            container.addChild(coneR)
            sirenConeRightNodes[unit.id] = coneR
        } else {
            let glow = SKSpriteNode(texture: Self.radialGlowTexture)
            glow.size = CGSize(width: 52, height: 52)
            glow.color = UIColor(red: 0.96, green: 0.62, blue: 0.04, alpha: 1)
            glow.colorBlendFactor = 1.0
            glow.blendMode = .add
            glow.alpha = 0.65
            container.addChild(glow)
        }

        let portraitGroup = SKNode()
        let body = SKShapeNode(circleOfRadius: 15)
        body.fillColor = unit.role == .police
            ? UIColor(red: 0.11, green: 0.30, blue: 0.68, alpha: 1)
            : UIColor(red: 0.68, green: 0.20, blue: 0.16, alpha: 1)
        body.strokeColor = unit.role == .police
            ? UIColor(red: 0.98, green: 0.80, blue: 0.08, alpha: 1)
            : .white
        body.lineWidth = unit.role == .police ? 2.4 : 2.0
        portraitGroup.addChild(body)

        if let pImg = UIImage(named: unit.resolvedPortraitAssetName) ?? UIImage(named: unit.speaker.portraitAssetName) {
            let crop = SKCropNode()
            let mask = SKShapeNode(circleOfRadius: 13)
            mask.fillColor = .white
            crop.maskNode = mask
            let sprite = SKSpriteNode(texture: SKTexture(image: pImg))
            sprite.size = CGSize(width: 28, height: 28)
            crop.addChild(sprite)
            portraitGroup.addChild(crop)
        }
        container.addChild(portraitGroup)
        unitPortraitGroups[unit.id] = portraitGroup

        // Role-specific rotating top-down vehicle (Police Patrol Car / Thief Yellow Taxi)
        let carNode: SKNode
        if unit.role == .police {
            carNode = makePoliceCarNode(unitId: unit.id, timeOfDay: activeTimeOfDay)
            carNode.isHidden = (unit.transport != .car)
            portraitGroup.isHidden = !carNode.isHidden
        } else {
            carNode = makeYellowTaxiNode(timeOfDay: activeTimeOfDay)
            carNode.isHidden = (unit.transport != .taxi)
            portraitGroup.isHidden = !carNode.isHidden

            // Dashed stealth halo shown in thief-view when vanished
            let sPath = CGMutablePath()
            sPath.addEllipse(in: CGRect(x: -22, y: -22, width: 44, height: 44))
            let sRing = SKShapeNode(path: sPath.copy(dashingWithPhase: 0, lengths: [5, 5]))
            sRing.strokeColor = uiColor(hex: "#FDE047").withAlphaComponent(0.92)
            sRing.fillColor = uiColor(hex: "#06B6D4").withAlphaComponent(0.14)
            sRing.lineWidth = 1.8
            sRing.isHidden = true
            container.addChild(sRing)
            unitStealthRings[unit.id] = sRing
        }
        container.addChild(carNode)
        unitCarNodes[unit.id] = carNode

        // Secondary role vehicles: Police Motorcycle & Thief Ally Getaway Car
        if unit.role == .police {
            let moto = makePoliceMotoNode(timeOfDay: activeTimeOfDay)
            moto.isHidden = (unit.transport != .moto)
            container.addChild(moto)
            unitMotoNodes[unit.id] = moto
        } else {
            let allyCar = makeAllyCarNode(timeOfDay: activeTimeOfDay)
            allyCar.isHidden = (unit.transport != .allyCar)
            container.addChild(allyCar)
            unitAllyCarNodes[unit.id] = allyCar
        }

        // Subway rider pulsing transit ring + "역유턴" badge when next-station U-turn is armed
        let metroHalo = makeMetroRiderHalo(isPolice: unit.role == .police)
        metroHalo.isHidden = (unit.transport != .metro)
        container.addChild(metroHalo)
        unitMetroHaloNodes[unit.id] = metroHalo

        let badge = SKShapeNode(rectOf: CGSize(width: unit.role == .police ? 26 : 22, height: 11), cornerRadius: 4)
        badge.position = CGPoint(x: 0, y: -16)
        badge.zPosition = 2.0
        badge.fillColor = unit.role == .police
            ? UIColor(red: 0.11, green: 0.31, blue: 0.78, alpha: 1)
            : UIColor(red: 0.94, green: 0.27, blue: 0.27, alpha: 1)
        badge.strokeColor = unit.role == .police
            ? UIColor(red: 0.98, green: 0.80, blue: 0.08, alpha: 1)
            : .white
        badge.lineWidth = 1.1
        let bLabel = SKLabelNode(fontNamed: "AppleSDGothicNeo-Heavy")
        let policeBadgeNum = unit.id == 0 ? 1 : (unit.id == 1 ? 2 : 3)
        bLabel.text = unit.role == .police ? "P\(policeBadgeNum)" : "K"
        bLabel.fontSize = 8
        bLabel.fontColor = .white
        bLabel.verticalAlignmentMode = .center
        badge.addChild(bLabel)
        container.addChild(badge)

        // Bluffed `?!` stun indicator
        let stun = SKLabelNode(fontNamed: "AppleSDGothicNeo-Heavy")
        stun.text = "?!"
        stun.fontSize = 15
        stun.fontColor = UIColor(red: 0.98, green: 0.80, blue: 0.08, alpha: 1)
        stun.isHidden = true
        container.addChild(stun)
        stunBubbles[unit.id] = stun

        unitLayer.addChild(container)
        return container
    }

    // MARK: - Top-Down Korean Vehicles (Police Patrol Car & Yellow Taxi) + "슉!" Vanish VFX

    private func makePoliceCarNode(unitId: Int, timeOfDay: TimeOfDay) -> SKNode {
        let car = SKNode()

        // 1) Additive front headlight beam cone
        let conePath = CGMutablePath()
        conePath.move(to: CGPoint(x: 14, y: 0))
        conePath.addLine(to: CGPoint(x: 52, y: 14))
        conePath.addLine(to: CGPoint(x: 52, y: -14))
        conePath.closeSubpath()
        let cone = SKShapeNode(path: conePath)
        cone.fillColor = uiColor(hex: "#FFFBEB").withAlphaComponent(timeOfDay == .nightRain ? 0.28 : (timeOfDay == .dawn ? 0.16 : 0.05))
        cone.strokeColor = .clear
        cone.blendMode = .add
        cone.zPosition = -1.2
        car.addChild(cone)
        unitHeadlightCones[unitId] = cone

        // 2) Soft drop shadow
        let shadow = SKShapeNode(rectOf: CGSize(width: 31, height: 16.5), cornerRadius: 5.5)
        shadow.position = CGPoint(x: 0, y: -2.0)
        shadow.fillColor = UIColor.black.withAlphaComponent(0.45)
        shadow.strokeColor = .clear
        shadow.zPosition = -0.5
        car.addChild(shadow)

        // 3) Crisp white Korean Police patrol sedan chassis (30 x 15 pointing +X)
        let body = SKShapeNode(rectOf: CGSize(width: 30, height: 15), cornerRadius: 4.8)
        body.fillColor = uiColor(hex: "#F8FAFC")
        body.strokeColor = uiColor(hex: "#1E293B")
        body.lineWidth = 1.15
        car.addChild(body)

        // 4) Korean Police Royal Blue side & hood livery stripes + gold trim
        for sy in [CGFloat(5.2), CGFloat(-5.2)] {
            let stripe = SKShapeNode(rectOf: CGSize(width: 22, height: 2.8), cornerRadius: 0.6)
            stripe.position = CGPoint(x: -0.5, y: sy)
            stripe.fillColor = uiColor(hex: "#1D4ED8")
            stripe.strokeColor = .clear
            car.addChild(stripe)
        }
        let hoodStripe = SKShapeNode(rectOf: CGSize(width: 5.8, height: 8.6), cornerRadius: 1.0)
        hoodStripe.position = CGPoint(x: 10.6, y: 0)
        hoodStripe.fillColor = uiColor(hex: "#1D4ED8")
        hoodStripe.strokeColor = .clear
        car.addChild(hoodStripe)

        let goldLine = SKShapeNode(rectOf: CGSize(width: 22, height: 0.9))
        goldLine.position = CGPoint(x: -0.5, y: 0)
        goldLine.fillColor = uiColor(hex: "#FACC15")
        goldLine.strokeColor = .clear
        car.addChild(goldLine)

        // 5) Dark tinted front windshield & rear window
        let frontGlass = SKShapeNode(rectOf: CGSize(width: 4.6, height: 10.8), cornerRadius: 1.5)
        frontGlass.position = CGPoint(x: 5.2, y: 0)
        frontGlass.fillColor = uiColor(hex: "#0F172A")
        frontGlass.strokeColor = uiColor(hex: "#38BDF8").withAlphaComponent(0.55)
        frontGlass.lineWidth = 0.6
        car.addChild(frontGlass)

        let rearGlass = SKShapeNode(rectOf: CGSize(width: 3.4, height: 10.0), cornerRadius: 1.2)
        rearGlass.position = CGPoint(x: -8.6, y: 0)
        rearGlass.fillColor = uiColor(hex: "#0F172A")
        rearGlass.strokeColor = .clear
        car.addChild(rearGlass)

        // 6) Roof Red / Blue LED Lightbar (경광등)
        let mount = SKShapeNode(rectOf: CGSize(width: 3.6, height: 11.4), cornerRadius: 1.0)
        mount.position = CGPoint(x: -0.8, y: 0)
        mount.fillColor = uiColor(hex: "#0F172A")
        mount.strokeColor = uiColor(hex: "#94A3B8")
        mount.lineWidth = 0.6
        car.addChild(mount)

        let redLED = SKShapeNode(rectOf: CGSize(width: 2.8, height: 4.8), cornerRadius: 0.8)
        redLED.position = CGPoint(x: -0.8, y: 3.0)
        redLED.fillColor = uiColor(hex: "#EF4444")
        redLED.strokeColor = .clear
        car.addChild(redLED)
        unitLightbarRed[unitId] = redLED

        let blueLED = SKShapeNode(rectOf: CGSize(width: 2.8, height: 4.8), cornerRadius: 0.8)
        blueLED.position = CGPoint(x: -0.8, y: -3.0)
        blueLED.fillColor = uiColor(hex: "#3B82F6")
        blueLED.strokeColor = .clear
        car.addChild(blueLED)
        unitLightbarBlue[unitId] = blueLED

        // 7) Twin front LED headlights & rear red brake lights
        for ly in [CGFloat(4.2), CGFloat(-4.2)] {
            let hl = SKShapeNode(circleOfRadius: 1.35)
            hl.position = CGPoint(x: 14.2, y: ly)
            hl.fillColor = uiColor(hex: "#FFFBEB")
            hl.strokeColor = .clear
            car.addChild(hl)

            let tl = SKShapeNode(circleOfRadius: 1.2)
            tl.position = CGPoint(x: -14.2, y: ly)
            tl.fillColor = uiColor(hex: "#EF4444")
            tl.strokeColor = .clear
            car.addChild(tl)
        }

        return car
    }

    private func makeYellowTaxiNode(timeOfDay: TimeOfDay) -> SKNode {
        let taxi = SKNode()

        // 1) Additive front headlight beam cone
        let conePath = CGMutablePath()
        conePath.move(to: CGPoint(x: 13.5, y: 0))
        conePath.addLine(to: CGPoint(x: 48, y: 13))
        conePath.addLine(to: CGPoint(x: 48, y: -13))
        conePath.closeSubpath()
        let cone = SKShapeNode(path: conePath)
        cone.fillColor = uiColor(hex: "#FFFBEB").withAlphaComponent(timeOfDay == .nightRain ? 0.26 : (timeOfDay == .dawn ? 0.15 : 0.05))
        cone.strokeColor = .clear
        cone.blendMode = .add
        cone.zPosition = -1.2
        taxi.addChild(cone)

        // 2) Soft drop shadow
        let shadow = SKShapeNode(rectOf: CGSize(width: 30, height: 16), cornerRadius: 5.2)
        shadow.position = CGPoint(x: 0, y: -2.0)
        shadow.fillColor = UIColor.black.withAlphaComponent(0.45)
        shadow.strokeColor = .clear
        shadow.zPosition = -0.5
        taxi.addChild(shadow)

        // 3) Vivid Korean Yellow Taxi chassis (29 x 15 pointing +X)
        let body = SKShapeNode(rectOf: CGSize(width: 29, height: 15), cornerRadius: 4.8)
        body.fillColor = uiColor(hex: "#FACC15")
        body.strokeColor = uiColor(hex: "#713F12")
        body.lineWidth = 1.15
        taxi.addChild(body)

        // 4) Classic black/white checkered door trim along flanks
        for idx in 0..<5 {
            let cx = CGFloat(-7.0 + Double(idx) * 3.5)
            for cy in [CGFloat(5.6), CGFloat(-5.6)] {
                let sq = SKShapeNode(rectOf: CGSize(width: 2.6, height: 1.8))
                sq.position = CGPoint(x: cx, y: cy)
                sq.fillColor = (idx % 2 == 0) ? uiColor(hex: "#0F172A") : .white
                sq.strokeColor = .clear
                taxi.addChild(sq)
            }
        }

        // 5) Dark tinted front windshield & rear window
        let frontGlass = SKShapeNode(rectOf: CGSize(width: 4.4, height: 10.6), cornerRadius: 1.4)
        frontGlass.position = CGPoint(x: 5.2, y: 0)
        frontGlass.fillColor = uiColor(hex: "#0F172A")
        frontGlass.strokeColor = .clear
        taxi.addChild(frontGlass)

        let rearGlass = SKShapeNode(rectOf: CGSize(width: 3.2, height: 9.8), cornerRadius: 1.2)
        rearGlass.position = CGPoint(x: -8.2, y: 0)
        rearGlass.fillColor = uiColor(hex: "#0F172A")
        rearGlass.strokeColor = .clear
        taxi.addChild(rearGlass)

        // 6) Luminous roof "TAXI" sign cap
        let signGlow = SKSpriteNode(texture: Self.radialGlowTexture)
        signGlow.size = CGSize(width: 22, height: 18)
        signGlow.position = CGPoint(x: -0.8, y: 0)
        signGlow.color = uiColor(hex: "#FEF08A")
        signGlow.colorBlendFactor = 1.0
        signGlow.blendMode = .add
        signGlow.alpha = timeOfDay == .day ? 0.25 : 0.72
        taxi.addChild(signGlow)

        let roofCap = SKShapeNode(rectOf: CGSize(width: 4.6, height: 7.4), cornerRadius: 1.2)
        roofCap.position = CGPoint(x: -0.8, y: 0)
        roofCap.fillColor = uiColor(hex: "#FEF08A")
        roofCap.strokeColor = uiColor(hex: "#92400E")
        roofCap.lineWidth = 0.85
        taxi.addChild(roofCap)

        // 7) Twin front LED headlights & rear red taillights
        for ly in [CGFloat(4.2), CGFloat(-4.2)] {
            let hl = SKShapeNode(circleOfRadius: 1.3)
            hl.position = CGPoint(x: 13.8, y: ly)
            hl.fillColor = uiColor(hex: "#FFFBEB")
            hl.strokeColor = .clear
            taxi.addChild(hl)

            let tl = SKShapeNode(circleOfRadius: 1.2)
            tl.position = CGPoint(x: -13.8, y: ly)
            tl.fillColor = uiColor(hex: "#EF4444")
            tl.strokeColor = .clear
            taxi.addChild(tl)
        }

        return taxi
    }

    private func makePoliceMotoNode(timeOfDay: TimeOfDay) -> SKNode {
        let moto = SKNode()

        // Single tight additive pursuit headlight beam
        let conePath = CGMutablePath()
        conePath.move(to: CGPoint(x: 11, y: 0))
        conePath.addLine(to: CGPoint(x: 46, y: 10))
        conePath.addLine(to: CGPoint(x: 46, y: -10))
        conePath.closeSubpath()
        let cone = SKShapeNode(path: conePath)
        cone.fillColor = UIColor(red: 0.72, green: 0.92, blue: 1.0, alpha: timeOfDay == .day ? 0.14 : 0.30)
        cone.strokeColor = .clear
        cone.blendMode = .add
        moto.addChild(cone)

        // Contact shadow
        let shadow = SKShapeNode(rectOf: CGSize(width: 24, height: 10), cornerRadius: 4)
        shadow.position = CGPoint(x: 0, y: -1.5)
        shadow.fillColor = UIColor.black.withAlphaComponent(0.42)
        shadow.strokeColor = .clear
        moto.addChild(shadow)

        // Sleek narrow police fairing body
        let body = SKShapeNode(rectOf: CGSize(width: 22, height: 8.6), cornerRadius: 4)
        body.fillColor = uiColor(hex: "#F8FAFC")
        body.strokeColor = uiColor(hex: "#1E3A8A")
        body.lineWidth = 1.6
        moto.addChild(body)

        // Blue side stripes
        let stripe = SKShapeNode(rectOf: CGSize(width: 14, height: 4.4), cornerRadius: 2)
        stripe.fillColor = uiColor(hex: "#1D4ED8")
        stripe.strokeColor = .clear
        moto.addChild(stripe)

        // Wide pursuit handlebars
        let bar = SKShapeNode(rectOf: CGSize(width: 2.2, height: 14), cornerRadius: 1)
        bar.position = CGPoint(x: 6.5, y: 0)
        bar.fillColor = uiColor(hex: "#94A3B8")
        bar.strokeColor = .clear
        moto.addChild(bar)

        // Officer white helmet
        let helmet = SKShapeNode(circleOfRadius: 4.2)
        helmet.position = CGPoint(x: -1, y: 0)
        helmet.fillColor = uiColor(hex: "#FFFFFF")
        helmet.strokeColor = uiColor(hex: "#0F172A")
        helmet.lineWidth = 1.2
        moto.addChild(helmet)

        // Mini rear red/blue strobe pods
        let redPod = SKShapeNode(circleOfRadius: 2.0)
        redPod.position = CGPoint(x: -9.5, y: 2.8)
        redPod.fillColor = uiColor(hex: "#EF4444")
        redPod.strokeColor = .clear
        moto.addChild(redPod)

        let bluePod = SKShapeNode(circleOfRadius: 2.0)
        bluePod.position = CGPoint(x: -9.5, y: -2.8)
        bluePod.fillColor = uiColor(hex: "#38BDF8")
        bluePod.strokeColor = .clear
        moto.addChild(bluePod)

        return moto
    }

    private func makeAllyCarNode(timeOfDay: TimeOfDay) -> SKNode {
        let coupe = SKNode()

        // Twin wide xenon headlight cones
        for sy in [CGFloat(5.5), CGFloat(-5.5)] {
            let cp = CGMutablePath()
            cp.move(to: CGPoint(x: 15, y: sy))
            cp.addLine(to: CGPoint(x: 56, y: sy + 9))
            cp.addLine(to: CGPoint(x: 56, y: sy - 9))
            cp.closeSubpath()
            let cone = SKShapeNode(path: cp)
            cone.fillColor = UIColor(red: 1.0, green: 0.90, blue: 0.56, alpha: timeOfDay == .day ? 0.14 : 0.30)
            cone.strokeColor = .clear
            cone.blendMode = .add
            coupe.addChild(cone)
        }

        // Shadow
        let shadow = SKShapeNode(rectOf: CGSize(width: 32, height: 18), cornerRadius: 6)
        shadow.position = CGPoint(x: 0, y: -2)
        shadow.fillColor = UIColor.black.withAlphaComponent(0.50)
        shadow.strokeColor = .clear
        coupe.addChild(shadow)

        // Sleek dark obsidian & crimson getaway body
        let body = SKShapeNode(rectOf: CGSize(width: 30, height: 15.2), cornerRadius: 5.5)
        body.fillColor = uiColor(hex: "#18181B")
        body.strokeColor = uiColor(hex: "#F59E0B")
        body.lineWidth = 1.6
        coupe.addChild(body)

        // Racing crimson center stripe
        let stripe = SKShapeNode(rectOf: CGSize(width: 28, height: 3.4), cornerRadius: 1)
        stripe.fillColor = uiColor(hex: "#DC2626")
        stripe.strokeColor = .clear
        coupe.addChild(stripe)

        // Tinted windshield & cabin roof
        let glass = SKShapeNode(rectOf: CGSize(width: 11, height: 11.4), cornerRadius: 2.5)
        glass.position = CGPoint(x: 1.5, y: 0)
        glass.fillColor = uiColor(hex: "#09090B")
        glass.strokeColor = uiColor(hex: "#52525B")
        glass.lineWidth = 0.8
        coupe.addChild(glass)

        // Full-width glowing crimson rear lightbar
        let tailbar = SKShapeNode(rectOf: CGSize(width: 2.0, height: 11.8), cornerRadius: 1)
        tailbar.position = CGPoint(x: -14.2, y: 0)
        tailbar.fillColor = uiColor(hex: "#EF4444")
        tailbar.strokeColor = .clear
        tailbar.glowWidth = 2.0
        coupe.addChild(tailbar)

        // Twin amber LED headlights
        for ly in [CGFloat(4.5), CGFloat(-4.5)] {
            let hl = SKShapeNode(circleOfRadius: 1.5)
            hl.position = CGPoint(x: 14.2, y: ly)
            hl.fillColor = uiColor(hex: "#FEF08A")
            hl.strokeColor = .clear
            coupe.addChild(hl)
        }

        return coupe
    }

    private func makeMetroRiderHalo(isPolice: Bool) -> SKNode {
        let holder = SKNode()
        let ringPath = CGMutablePath()
        ringPath.addEllipse(in: CGRect(x: -20, y: -20, width: 40, height: 40))
        let ring = SKShapeNode(path: ringPath.copy(dashingWithPhase: 0, lengths: [6, 4]))
        ring.strokeColor = isPolice ? uiColor(hex: "#38BDF8") : uiColor(hex: "#2DD4BF")
        ring.fillColor = (isPolice ? uiColor(hex: "#0284C7") : uiColor(hex: "#0D9488")).withAlphaComponent(0.16)
        ring.lineWidth = 2.2
        holder.addChild(ring)

        let badge = SKShapeNode(circleOfRadius: 7.5)
        badge.position = CGPoint(x: 14, y: 14)
        badge.fillColor = uiColor(hex: "#7C3AED")
        badge.strokeColor = .white
        badge.lineWidth = 1.2
        let mLbl = SKLabelNode(fontNamed: "AppleSDGothicNeo-Heavy")
        mLbl.text = "M"
        mLbl.fontSize = 8.5
        mLbl.fontColor = .white
        mLbl.verticalAlignmentMode = .center
        badge.addChild(mLbl)
        holder.addChild(badge)

        let pill = SKShapeNode(rectOf: CGSize(width: 44, height: 15), cornerRadius: 6)
        pill.name = "metroUTurnPill"
        pill.position = CGPoint(x: 0, y: 24)
        pill.fillColor = uiColor(hex: "#0F172A").withAlphaComponent(0.92)
        pill.strokeColor = uiColor(hex: "#2DD4BF")
        pill.lineWidth = 1.2
        let pLbl = SKLabelNode(fontNamed: "AppleSDGothicNeo-Heavy")
        pLbl.text = "역유턴"
        pLbl.fontSize = 8.5
        pLbl.fontColor = uiColor(hex: "#5EEAD4")
        pLbl.verticalAlignmentMode = .center
        pill.addChild(pLbl)
        pill.isHidden = true
        holder.addChild(pill)

        return holder
    }

    func triggerUTurnVFX(unitId: Int, isMetro: Bool, isPolice: Bool, normPoint: NormPoint, remainingTickets: Int) {
        let pt = scenePoint(normX: normPoint.x, normY: normPoint.y)
        let fxRoot = SKNode()
        fxRoot.position = pt
        fxRoot.zPosition = 38
        effectLayer.addChild(fxRoot)

        if isMetro {
            for idx in 0..<2 {
                let ring = SKShapeNode(circleOfRadius: 16)
                ring.fillColor = .clear
                ring.strokeColor = uiColor(hex: "#2DD4BF")
                ring.lineWidth = 3.0
                fxRoot.addChild(ring)
                ring.run(SKAction.sequence([
                    SKAction.wait(forDuration: Double(idx) * 0.12),
                    SKAction.group([SKAction.scale(to: 3.4, duration: 0.55), SKAction.fadeOut(withDuration: 0.55)]),
                    SKAction.removeFromParent()
                ]))
            }
            spawnFloatingPop(text: "다음 역 유턴! 🚇", subtext: "반대 노선 전환", colorHex: "#2DD4BF", at: normPoint, scale: 1.12)
        } else {
            // Curved tire skid arc
            let arc = CGMutablePath()
            arc.addArc(center: .zero, radius: 18, startAngle: 0.2, endAngle: .pi + 0.2, clockwise: false)
            let skid = SKShapeNode(path: arc)
            skid.strokeColor = UIColor.black.withAlphaComponent(0.72)
            skid.lineWidth = 4.2
            skid.lineCap = .round
            fxRoot.addChild(skid)
            skid.run(SKAction.sequence([SKAction.wait(forDuration: 0.8), SKAction.fadeOut(withDuration: 0.6), SKAction.removeFromParent()]))

            // Drift tire smoke puffs
            for i in 0..<6 {
                let ang = CGFloat(i) * (.pi / 3.0)
                let puff = SKShapeNode(circleOfRadius: 7.5 + CGFloat(i % 2) * 2.5)
                puff.fillColor = UIColor(white: 0.92, alpha: 0.55)
                puff.strokeColor = .clear
                fxRoot.addChild(puff)
                puff.run(SKAction.sequence([
                    SKAction.group([
                        SKAction.moveBy(x: cos(ang) * 26, y: sin(ang) * 26, duration: 0.48),
                        SKAction.scale(to: 1.9, duration: 0.48),
                        SKAction.fadeOut(withDuration: 0.48)
                    ]),
                    SKAction.removeFromParent()
                ]))
            }

            if let uNode = unitNodes[unitId] {
                uNode.removeAction(forKey: "uturnPop")
                uNode.run(SKAction.sequence([
                    SKAction.scale(to: 1.26, duration: 0.08),
                    SKAction.scale(to: 1.0, duration: 0.14)
                ]), withKey: "uturnPop")
            }
            triggerCameraShake(amplitude: 6.5, duration: 0.22)
            spawnFloatingPop(
                text: "유턴! ↩",
                subtext: "남은 유턴권 \(remainingTickets)장",
                colorHex: isPolice ? "#38BDF8" : "#FACC15",
                at: normPoint,
                scale: 1.15
            )
        }
        fxRoot.run(SKAction.sequence([SKAction.wait(forDuration: 1.5), SKAction.removeFromParent()]))
    }

    func triggerThiefVanishEffect(normPoint: NormPoint, reason: String) {
        let pt = scenePoint(normX: normPoint.x, normY: normPoint.y)
        let fxRoot = SKNode()
        fxRoot.position = pt
        fxRoot.zPosition = 36
        effectLayer.addChild(fxRoot)

        // 1) Ghost afterimage snap-streak ("슉!")
        let ghost = SKShapeNode(circleOfRadius: 15)
        ghost.fillColor = uiColor(hex: "#F59E0B").withAlphaComponent(0.55)
        ghost.strokeColor = uiColor(hex: "#FEF08A").withAlphaComponent(0.85)
        ghost.lineWidth = 1.6
        fxRoot.addChild(ghost)
        ghost.run(SKAction.sequence([
            SKAction.group([
                SKAction.scaleX(to: 2.3, y: 0.25, duration: 0.26),
                SKAction.fadeOut(withDuration: 0.26)
            ]),
            SKAction.removeFromParent()
        ]))

        // 2) 7 expanding smoke / shadow puffs
        for i in 0..<7 {
            let angle = CGFloat(i) * (.pi * 2.0 / 7.0) + 0.2
            let dist: CGFloat = 16 + CGFloat(i % 3) * 9
            let radius: CGFloat = 7 + CGFloat(i % 3) * 3
            let puff = SKShapeNode(circleOfRadius: radius)
            let isAmber = (i % 3 == 0)
            puff.fillColor = isAmber
                ? uiColor(hex: "#F59E0B").withAlphaComponent(0.65)
                : uiColor(hex: i % 2 == 0 ? "#CBD5E1" : "#94A3B8").withAlphaComponent(0.62)
            puff.strokeColor = .clear
            fxRoot.addChild(puff)
            let move = SKAction.move(by: CGVector(dx: cos(angle) * dist, dy: sin(angle) * dist), duration: 0.56)
            move.timingMode = .easeOut
            puff.run(SKAction.sequence([
                SKAction.group([
                    move,
                    SKAction.scale(to: 1.85, duration: 0.56),
                    SKAction.fadeOut(withDuration: 0.56)
                ]),
                SKAction.removeFromParent()
            ]))
        }

        // 3) 3 curved speed-slash whoosh arcs
        for i in 0..<3 {
            let arcAngle = CGFloat(i) * (.pi * 2.0 / 3.0) - 0.35
            let arcPath = CGMutablePath()
            arcPath.addArc(center: .zero, radius: 18 + CGFloat(i) * 5, startAngle: arcAngle - 0.55, endAngle: arcAngle + 0.55, clockwise: false)
            let arc = SKShapeNode(path: arcPath)
            arc.strokeColor = uiColor(hex: i == 0 ? "#FEF08A" : "#FFFFFF").withAlphaComponent(0.92)
            arc.lineWidth = 2.4
            arc.lineCap = .round
            fxRoot.addChild(arc)
            arc.run(SKAction.sequence([
                SKAction.group([
                    SKAction.scale(to: 1.9, duration: 0.32),
                    SKAction.fadeOut(withDuration: 0.32)
                ]),
                SKAction.removeFromParent()
            ]))
        }

        // 4) Floating pop label ("슉!" + reason pill)
        let popHolder = SKNode()
        popHolder.position = CGPoint(x: 0, y: 12)
        let shukLbl = SKLabelNode(fontNamed: "AppleSDGothicNeo-Bold")
        shukLbl.text = "슉!"
        shukLbl.fontSize = 17
        shukLbl.fontColor = uiColor(hex: "#FEF08A")
        shukLbl.verticalAlignmentMode = .center
        shukLbl.horizontalAlignmentMode = .center
        let shukBg = SKShapeNode(rectOf: CGSize(width: 46, height: 24), cornerRadius: 8)
        shukBg.fillColor = uiColor(hex: "#0F172A").withAlphaComponent(0.90)
        shukBg.strokeColor = uiColor(hex: "#F59E0B")
        shukBg.lineWidth = 1.6
        shukBg.addChild(shukLbl)
        popHolder.addChild(shukBg)

        let subLbl = SKLabelNode(fontNamed: "AppleSDGothicNeo-Bold")
        subLbl.text = reason
        subLbl.fontSize = 9.5
        subLbl.fontColor = .white
        subLbl.verticalAlignmentMode = .center
        subLbl.horizontalAlignmentMode = .center
        let subBg = SKShapeNode(rectOf: CGSize(width: subLbl.frame.width + 12, height: 15), cornerRadius: 5)
        subBg.position = CGPoint(x: 0, y: -18)
        subBg.fillColor = uiColor(hex: "#0F172A").withAlphaComponent(0.84)
        subBg.strokeColor = UIColor.white.withAlphaComponent(0.28)
        subBg.lineWidth = 0.8
        subBg.addChild(subLbl)
        popHolder.addChild(subBg)

        fxRoot.addChild(popHolder)
        let rise = SKAction.moveBy(x: 0, y: 30, duration: 0.95)
        rise.timingMode = .easeOut
        popHolder.run(SKAction.sequence([
            SKAction.group([rise, SKAction.sequence([SKAction.wait(forDuration: 0.55), SKAction.fadeOut(withDuration: 0.40)])]),
            SKAction.removeFromParent()
        ]))

        fxRoot.run(SKAction.sequence([SKAction.wait(forDuration: 1.05), SKAction.removeFromParent()]))
    }

    func triggerHotPursuitFlash(normPoint: NormPoint) {
        let pt = scenePoint(normX: normPoint.x, normY: normPoint.y)
        let fxRoot = SKNode()
        fxRoot.position = pt
        fxRoot.zPosition = 38
        effectLayer.addChild(fxRoot)

        for (idx, colorHex) in ["#EF4444", "#3B82F6"].enumerated() {
            let ring = SKShapeNode(circleOfRadius: 16 + CGFloat(idx * 6))
            ring.fillColor = .clear
            ring.strokeColor = uiColor(hex: colorHex)
            ring.lineWidth = 3.5
            fxRoot.addChild(ring)
            ring.run(SKAction.sequence([
                SKAction.wait(forDuration: Double(idx) * 0.08),
                SKAction.group([
                    SKAction.scale(to: 3.4, duration: 0.42),
                    SKAction.fadeOut(withDuration: 0.42)
                ]),
                SKAction.removeFromParent()
            ]))
        }

        let lbl = SKLabelNode(fontNamed: "AppleSDGothicNeo-Bold")
        lbl.text = "발각! 추격전!"
        lbl.fontSize = 14.5
        lbl.fontColor = uiColor(hex: "#FEF08A")
        lbl.verticalAlignmentMode = .center
        lbl.horizontalAlignmentMode = .center
        let bg = SKShapeNode(rectOf: CGSize(width: lbl.frame.width + 18, height: 24), cornerRadius: 8)
        bg.position = CGPoint(x: 0, y: 28)
        bg.fillColor = uiColor(hex: "#991B1B").withAlphaComponent(0.92)
        bg.strokeColor = uiColor(hex: "#FEF08A")
        bg.lineWidth = 1.6
        bg.addChild(lbl)
        fxRoot.addChild(bg)
        bg.run(SKAction.sequence([
            SKAction.group([
                SKAction.moveBy(x: 0, y: 22, duration: 0.72),
                SKAction.sequence([SKAction.wait(forDuration: 0.30), SKAction.fadeOut(withDuration: 0.42)])
            ]),
            SKAction.removeFromParent()
        ]))

        triggerCameraShake(amplitude: 8.5, duration: 0.26)
        fxRoot.run(SKAction.sequence([SKAction.wait(forDuration: 0.85), SKAction.removeFromParent()]))
    }

    func triggerDisguiseSlipPop(normPoint: NormPoint) {
        let pt = scenePoint(normX: normPoint.x, normY: normPoint.y)
        let fxRoot = SKNode()
        fxRoot.position = pt
        fxRoot.zPosition = 37
        effectLayer.addChild(fxRoot)

        let ring = SKShapeNode(circleOfRadius: 14)
        ring.fillColor = uiColor(hex: "#2DD4BF").withAlphaComponent(0.18)
        ring.strokeColor = uiColor(hex: "#FBBF24")
        ring.lineWidth = 2.2
        fxRoot.addChild(ring)
        ring.run(SKAction.sequence([
            SKAction.group([
                SKAction.scale(to: 2.3, duration: 0.48),
                SKAction.fadeOut(withDuration: 0.48)
            ]),
            SKAction.removeFromParent()
        ]))

        let lbl = SKLabelNode(fontNamed: "AppleSDGothicNeo-Bold")
        lbl.text = "변장 통과!"
        lbl.fontSize = 13.0
        lbl.fontColor = uiColor(hex: "#5EEAD4")
        lbl.verticalAlignmentMode = .center
        lbl.horizontalAlignmentMode = .center
        let bg = SKShapeNode(rectOf: CGSize(width: lbl.frame.width + 16, height: 22), cornerRadius: 7)
        bg.position = CGPoint(x: 0, y: 26)
        bg.fillColor = uiColor(hex: "#0F172A").withAlphaComponent(0.90)
        bg.strokeColor = uiColor(hex: "#FBBF24")
        bg.lineWidth = 1.4
        bg.addChild(lbl)
        fxRoot.addChild(bg)
        bg.run(SKAction.sequence([
            SKAction.group([
                SKAction.moveBy(x: 0, y: 18, duration: 0.72),
                SKAction.sequence([SKAction.wait(forDuration: 0.30), SKAction.fadeOut(withDuration: 0.42)])
            ]),
            SKAction.removeFromParent()
        ]))

        fxRoot.run(SKAction.sequence([SKAction.wait(forDuration: 0.85), SKAction.removeFromParent()]))
    }

    private func makeTreasureMarker(for spot: TreasureSpot) -> SKNode {
        let holder = SKNode()
        let glow = SKSpriteNode(texture: Self.radialGlowTexture)
        glow.size = CGSize(width: 40, height: 40)
        glow.color = spot.isMajorRelic ? UIColor(red: 0.98, green: 0.80, blue: 0.08, alpha: 1) : UIColor(red: 0.08, green: 0.72, blue: 0.65, alpha: 1)
        glow.colorBlendFactor = 1.0
        glow.blendMode = .add
        glow.alpha = 0.7
        holder.addChild(glow)

        let diamond = SKShapeNode(rectOf: CGSize(width: 12, height: 12), cornerRadius: 2)
        diamond.zRotation = .pi / 4
        diamond.fillColor = spot.isMajorRelic ? UIColor(red: 0.98, green: 0.80, blue: 0.08, alpha: 1) : UIColor(red: 0.08, green: 0.72, blue: 0.65, alpha: 1)
        diamond.strokeColor = .white
        diamond.lineWidth = 1.4
        holder.addChild(diamond)

        let star = SKLabelNode(fontNamed: "AppleSDGothicNeo-Heavy")
        star.text = spot.isMajorRelic ? "★" : "◆"
        star.fontSize = 9
        star.fontColor = UIColor(red: 0.06, green: 0.08, blue: 0.14, alpha: 1)
        star.verticalAlignmentMode = .center
        holder.addChild(star)

        treasureLayer.addChild(holder)
        return holder
    }

    private func radarColor(_ tier: RadarTier) -> UIColor {
        switch tier {
        case .cold: return UIColor(red: 0.22, green: 0.74, blue: 0.97, alpha: 1)
        case .warm: return UIColor(red: 0.96, green: 0.62, blue: 0.04, alpha: 1)
        case .hot: return UIColor(red: 0.94, green: 0.27, blue: 0.27, alpha: 1)
        case .onSpot: return UIColor(red: 0.98, green: 0.80, blue: 0.08, alpha: 1)
        }
    }

    private func uiColor(hex: String) -> UIColor {
        let cleaned = hex.trimmingCharacters(in: CharacterSet.alphanumerics.inverted)
        var int: UInt64 = 0
        Scanner(string: cleaned).scanHexInt64(&int)
        return UIColor(
            red: CGFloat((int >> 16) & 0xFF) / 255.0,
            green: CGFloat((int >> 8) & 0xFF) / 255.0,
            blue: CGFloat(int & 0xFF) / 255.0,
            alpha: 1.0
        )
    }

    // MARK: - Dopamine VFX: Order Pop, Floating Pop-Ups & Radial Speed-Lines

    func triggerUnitOrderPop(unitId: Int, targetNodeId: Int, isPolice: Bool) {
        if let uNode = unitNodes[unitId] {
            uNode.removeAction(forKey: "orderPop")
            let squash = SKAction.group([SKAction.scaleX(to: 1.24, duration: 0.07), SKAction.scaleY(to: 0.82, duration: 0.07)])
            let stretch = SKAction.group([SKAction.scaleX(to: 0.94, duration: 0.08), SKAction.scaleY(to: 1.12, duration: 0.08)])
            let settle = SKAction.group([SKAction.scaleX(to: 1.0, duration: 0.09), SKAction.scaleY(to: 1.0, duration: 0.09)])
            uNode.run(SKAction.sequence([squash, stretch, settle]), withKey: "orderPop")

            let sparkColor = isPolice
                ? UIColor(red: 0.22, green: 0.74, blue: 0.97, alpha: 0.95)
                : UIColor(red: 0.98, green: 0.80, blue: 0.08, alpha: 0.95)
            for i in 0..<5 {
                let ang = CGFloat(i) * (.pi * 2.0 / 5.0) + CGFloat.random(in: -0.2...0.2)
                let dot = SKShapeNode(circleOfRadius: 2.6)
                dot.position = uNode.position
                dot.fillColor = sparkColor
                dot.strokeColor = .clear
                dot.blendMode = .add
                dot.zPosition = 33
                effectLayer.addChild(dot)
                let mv = SKAction.moveBy(x: cos(ang) * 20, y: sin(ang) * 20, duration: 0.28)
                mv.timingMode = .easeOut
                dot.run(SKAction.sequence([SKAction.group([mv, SKAction.fadeOut(withDuration: 0.28), SKAction.scale(to: 0.2, duration: 0.28)]), SKAction.removeFromParent()]))
            }
        }
        triggerDispatchRipple(nodeId: targetNodeId, isPolice: isPolice)
    }

    func spawnFloatingPop(text: String, subtext: String? = nil, colorHex: String, at normPoint: NormPoint, scale: CGFloat = 1.0) {
        let pt = scenePoint(normX: normPoint.x, normY: normPoint.y)
        let accent = uiColor(hex: colorHex)
        let holder = SKNode()
        holder.position = CGPoint(x: pt.x, y: pt.y + 18)
        holder.zPosition = 49
        effectLayer.addChild(holder)

        // Small additive star spark burst
        for i in 0..<6 {
            let ang = CGFloat(i) * (.pi / 3.0) + 0.25
            let s = SKShapeNode(circleOfRadius: 2.8)
            s.fillColor = accent
            s.strokeColor = .clear
            s.blendMode = .add
            holder.addChild(s)
            let mv = SKAction.moveBy(x: cos(ang) * 34 * scale, y: sin(ang) * 24 * scale, duration: 0.42)
            mv.timingMode = .easeOut
            s.run(SKAction.sequence([SKAction.group([mv, SKAction.fadeOut(withDuration: 0.42), SKAction.scale(to: 0.2, duration: 0.42)]), SKAction.removeFromParent()]))
        }

        let lbl = SKLabelNode(fontNamed: "AppleSDGothicNeo-Heavy")
        lbl.text = text
        lbl.fontSize = 14.5
        lbl.fontColor = .white
        lbl.verticalAlignmentMode = .center
        lbl.horizontalAlignmentMode = .center

        let pillW = max(100, lbl.frame.width + 26)
        let pillH: CGFloat = subtext == nil ? 28 : 40
        let bg = SKShapeNode(rectOf: CGSize(width: pillW, height: pillH), cornerRadius: pillH * 0.46)
        bg.fillColor = UIColor(red: 0.04, green: 0.07, blue: 0.13, alpha: 0.94)
        bg.strokeColor = accent
        bg.lineWidth = 2.2
        bg.glowWidth = 2.5
        lbl.position = CGPoint(x: 0, y: subtext == nil ? 0 : 6.5)
        bg.addChild(lbl)

        if let subtext, !subtext.isEmpty {
            let sub = SKLabelNode(fontNamed: "AppleSDGothicNeo-Bold")
            sub.text = subtext
            sub.fontSize = 9.5
            sub.fontColor = accent
            sub.verticalAlignmentMode = .center
            sub.horizontalAlignmentMode = .center
            sub.position = CGPoint(x: 0, y: -9.5)
            bg.addChild(sub)
        }
        holder.addChild(bg)

        holder.setScale(0.35)
        let popIn = SKAction.scale(to: 1.22 * scale, duration: 0.11)
        popIn.timingMode = .easeOut
        let settle = SKAction.scale(to: 1.0 * scale, duration: 0.09)
        let floatUp = SKAction.moveBy(x: 0, y: 38, duration: 1.15)
        floatUp.timingMode = .easeOut
        let fadeOut = SKAction.sequence([SKAction.wait(forDuration: 0.65), SKAction.fadeOut(withDuration: 0.50)])
        holder.run(SKAction.sequence([
            SKAction.group([SKAction.sequence([popIn, settle]), floatUp, fadeOut]),
            SKAction.removeFromParent()
        ]))
    }

    func triggerSpeedLines(colorHex: String, duration: Double = 0.75) {
        speedLinesLayer.removeAllChildren()
        guard size.width > 20, size.height > 20 else { return }
        let accent = uiColor(hex: colorHex)
        let cx = size.width * 0.5
        let cy = size.height * 0.5
        let outerR = hypot(cx, cy) * 1.08
        let innerR = min(cx, cy) * 0.82
        let count = 24
        for i in 0..<count {
            let ang = CGFloat(i) * (.pi * 2.0 / CGFloat(count)) + CGFloat.random(in: -0.05...0.05)
            let w: CGFloat = (i % 3 == 0) ? 4.8 : 2.2
            let nx = -sin(ang) * w * 0.5
            let ny = cos(ang) * w * 0.5
            let rIn = innerR + CGFloat.random(in: -14...26)
            let p = CGMutablePath()
            p.move(to: CGPoint(x: cx + cos(ang) * rIn, y: cy + sin(ang) * rIn))
            p.addLine(to: CGPoint(x: cx + cos(ang) * outerR + nx, y: cy + sin(ang) * outerR + ny))
            p.addLine(to: CGPoint(x: cx + cos(ang) * outerR - nx, y: cy + sin(ang) * outerR - ny))
            p.closeSubpath()
            let line = SKShapeNode(path: p)
            line.fillColor = (i % 4 == 0 ? UIColor.white : accent).withAlphaComponent(i % 3 == 0 ? 0.52 : 0.28)
            line.strokeColor = .clear
            line.blendMode = .add
            speedLinesLayer.addChild(line)
        }
        speedLinesLayer.alpha = 0
        speedLinesLayer.removeAllActions()
        speedLinesLayer.run(SKAction.sequence([
            SKAction.fadeAlpha(to: 1.0, duration: 0.06),
            SKAction.wait(forDuration: max(0.12, duration * 0.35)),
            SKAction.fadeAlpha(to: 0.0, duration: duration * 0.59),
            SKAction.run { [weak self] in self?.speedLinesLayer.removeAllChildren() }
        ]))
    }

    func triggerCityEventBannerFX(kind: DynamicCityEventKind) {
        triggerSpeedLines(colorHex: kind.colorHex, duration: 0.72)
        if kind == .cityBlackout {
            hitStopFlashNode?.size = size
            hitStopFlashNode?.position = CGPoint(x: size.width * 0.5, y: size.height * 0.5)
            hitStopFlashNode?.color = uiColor(hex: "#6366F1")
            hitStopFlashNode?.removeAllActions()
            hitStopFlashNode?.run(SKAction.sequence([
                SKAction.fadeAlpha(to: 0.22, duration: 0.05),
                SKAction.fadeAlpha(to: 0.04, duration: 0.08),
                SKAction.fadeAlpha(to: 0.16, duration: 0.05),
                SKAction.fadeAlpha(to: 0.0, duration: 0.30),
                SKAction.run { [weak self] in self?.hitStopFlashNode?.color = .white }
            ]))
        }
        triggerCameraShake(amplitude: 5.5, duration: 0.20)
    }

    // MARK: - Frame Update (Living City Traffic + State Sync)

    override func update(_ currentTime: TimeInterval) {
        pulseTime = currentTime
        let evKind = engine?.activeCityEvent?.kind
        activeCityEventKind = evKind

        // Breathe city-light bloom pools gently (dimmed cleanly during City Blackout!)
        let bloomMult: CGFloat = (evKind == .cityBlackout) ? 0.18 : (evKind == .doubleBounty ? 1.25 : 1.0)
        for item in cityBloomNodes {
            let breath = 0.82 + 0.18 * sin(currentTime * item.speed + item.phase)
            item.node.alpha = min(0.85, item.baseAlpha * CGFloat(breath) * bloomMult)
        }

        // Cycle living intersection micro traffic lights (green / amber / red)
        for sig in trafficLightNodes {
            let cycle = (currentTime * 0.38 + sig.phase).truncatingRemainder(dividingBy: 3.0)
            if cycle < 1.3 {
                sig.node.fillColor = uiColor(hex: "#22C55E")
            } else if cycle < 1.75 {
                sig.node.fillColor = uiColor(hex: "#F59E0B")
            } else {
                sig.node.fillColor = uiColor(hex: "#EF4444")
            }
        }

        // Dynamic weather / event atmospheric response
        if activeTimeOfDay == .nightRain {
            rainEmitter?.particleBirthRate = (evKind == .downpourSurge) ? 240 : 140
        }
        if evKind == .doubleBounty {
            tintOverlay.color = UIColor(red: 0.98, green: 0.78, blue: 0.12, alpha: 0.12 + 0.05 * CGFloat(sin(currentTime * 4.0)))
        } else if evKind == .cityBlackout {
            tintOverlay.color = UIColor(red: 0.01, green: 0.02, blue: 0.06, alpha: 0.44)
        } else {
            switch activeTimeOfDay {
            case .day: tintOverlay.color = UIColor(red: 1.0, green: 0.95, blue: 0.84, alpha: 0.09)
            case .dawn: tintOverlay.color = UIColor(red: 0.36, green: 0.25, blue: 0.42, alpha: 0.12)
            case .nightRain: tintOverlay.color = UIColor(red: 0.04, green: 0.07, blue: 0.16, alpha: 0.24)
            }
        }

        // Wet-asphalt puddle splash rings & moody Act 3 distant lightning flickers
        if activeTimeOfDay == .nightRain {
            let splashInterval = (evKind == .downpourSurge) ? 0.07 : 0.14
            if (currentTime - lastRainSplashTime) >= splashInterval && mapRect.width > 40 {
                lastRainSplashTime = currentTime
                let count = 2
                for _ in 0..<count {
                    let rx = CGFloat.random(in: mapRect.minX...mapRect.maxX)
                    let ry = CGFloat.random(in: mapRect.minY...mapRect.maxY)
                    let splash = SKShapeNode(circleOfRadius: 2.0)
                    splash.position = CGPoint(x: rx, y: ry)
                    splash.fillColor = .clear
                    splash.strokeColor = UIColor(red: 0.72, green: 0.90, blue: 1.0, alpha: 0.34)
                    splash.lineWidth = 1.0
                    rainSplashLayer.addChild(splash)
                    splash.run(SKAction.sequence([
                        SKAction.group([SKAction.scale(to: 5.5, duration: 0.38), SKAction.fadeOut(withDuration: 0.38)]),
                        SKAction.removeFromParent()
                    ]))
                }
            }
            if ((engine?.currentAct ?? 1) >= 3 || (engine?.isFeverTime ?? false)) && (currentTime - lastLightningTime) >= 7.5 {
                lastLightningTime = currentTime
                hitStopFlashNode?.size = size
                hitStopFlashNode?.position = CGPoint(x: size.width * 0.5, y: size.height * 0.5)
                hitStopFlashNode?.color = UIColor(red: 0.78, green: 0.88, blue: 1.0, alpha: 1.0)
                hitStopFlashNode?.removeAllActions()
                hitStopFlashNode?.run(SKAction.sequence([
                    SKAction.fadeAlpha(to: 0.11, duration: 0.04),
                    SKAction.fadeAlpha(to: 0.01, duration: 0.06),
                    SKAction.fadeAlpha(to: 0.08, duration: 0.04),
                    SKAction.fadeAlpha(to: 0.0, duration: 0.24),
                    SKAction.run { [weak self] in self?.hitStopFlashNode?.color = .white }
                ]))
            }
        }
        // Animate drifting dawn mist ribbons & daytime cloud shadows
        let viewW = max(size.width, 1)
        for item in dawnFogNodes {
            let wrapW = viewW * 1.6
            let rawX = (CGFloat(currentTime) * item.speed).truncatingRemainder(dividingBy: wrapW)
            item.node.position = CGPoint(x: rawX - viewW * 0.3, y: item.baseY + sin(CGFloat(currentTime) * 0.35) * 6.0)
        }
        for item in cloudShadowNodes {
            let wrapW = viewW * 1.7
            let rawX = (CGFloat(currentTime) * item.speed).truncatingRemainder(dividingBy: wrapW)
            item.node.position = CGPoint(x: rawX - viewW * 0.35, y: item.baseY + cos(CGFloat(currentTime) * 0.20) * 4.0)
        }

        // Animate living ambient traffic dots
        for i in trafficDots.indices {
            let item = trafficDots[i]
            let t = (CGFloat(currentTime) * item.speed + item.phase).truncatingRemainder(dividingBy: 1.0)
            let totalSeg = CGFloat(item.path.count - 1)
            let segF = t * totalSeg
            let segIdx = min(item.path.count - 2, max(0, Int(segF)))
            let localT = segF - CGFloat(segIdx)
            let a = item.path[segIdx]
            let b = item.path[segIdx + 1]
            let nx = a.x + (b.x - a.x) * Double(localT)
            let ny = a.y + (b.y - a.y) * Double(localT)
            item.node.position = fullScenePoint(normX: nx, normY: ny)
            if activeTimeOfDay == .day {
                let p1 = fullScenePoint(normX: a.x, normY: a.y)
                let p2 = fullScenePoint(normX: b.x, normY: b.y)
                item.node.zRotation = atan2(p2.y - p1.y, p2.x - p1.x)
            }
        }

        guard let engine, customReplaySnapshot == nil else { return }
        syncState(engine: engine, selectedUnitId: selectedUnitId, highlightedNodeId: highlightedNodeId, blockMode: isBlockTargetingMode, taxiMode: isTaxiBookingMode)
    }

    // MARK: - Touch Handling (Tap + Drag-to-Order with 0.15x Tactical Slow-Mo)

    override func touchesBegan(_ touches: Set<UITouch>, with event: UIEvent?) {
        guard let touch = touches.first, let engine, customReplaySnapshot == nil else { return }
        let loc = touch.location(in: self)

        for unit in engine.units where unit.role == engine.playerRole {
            let pt = scenePoint(normX: engine.unitPosition(unit).x, normY: engine.unitPosition(unit).y)
            if hypot(loc.x - pt.x, loc.y - pt.y) < 34 {
                draggingUnitId = unit.id
                selectedUnitId = unit.id
                onSlowMoChanged?(true)
                updateDragPreview(from: pt, to: loc)
                return
            }
        }
        if isBlockTargetingMode, let edgeId = nearestEdge(to: loc, threshold: 26) {
            onCommandBlockEdge?(selectedUnitId, edgeId)
            return
        }
        if let nodeId = nearestNode(to: loc, threshold: 34) {
            onSelectNode?(nodeId)
        }
    }

    override func touchesMoved(_ touches: Set<UITouch>, with event: UIEvent?) {
        guard let touch = touches.first, let unitId = draggingUnitId, let engine, let unit = engine.unit(id: unitId) else { return }
        let loc = touch.location(in: self)
        let origin = scenePoint(normX: engine.unitPosition(unit).x, normY: engine.unitPosition(unit).y)
        let nextHover = nearestNode(to: loc, threshold: 36)
        if nextHover != hoverTargetNodeId {
            hoverTargetNodeId = nextHover
            onHoverNodeChanged?(nextHover)
        }
        if let hId = hoverTargetNodeId, let hNode = engine.chapter.node(id: hId) {
            updateDragPreview(from: origin, to: scenePoint(normX: hNode.x, normY: hNode.y))
        } else {
            updateDragPreview(from: origin, to: loc)
        }
    }

    override func touchesEnded(_ touches: Set<UITouch>, with event: UIEvent?) {
        defer {
            clearDragPreview()
            if draggingUnitId != nil {
                draggingUnitId = nil
                hoverTargetNodeId = nil
                onSlowMoChanged?(false)
            }
        }
        guard let touch = touches.first, let unitId = draggingUnitId else { return }
        if let nodeId = nearestNode(to: touch.location(in: self), threshold: 38) {
            onCommandOrder?(unitId, nodeId)
        }
    }

    override func touchesCancelled(_ touches: Set<UITouch>, with event: UIEvent?) {
        clearDragPreview()
        if draggingUnitId != nil {
            draggingUnitId = nil
            hoverTargetNodeId = nil
            onSlowMoChanged?(false)
        }
    }

    private func updateDragPreview(from: CGPoint, to: CGPoint) {
        let isPolice = (engine?.playerRole ?? .police) == .police
        let accent = isPolice
            ? UIColor(red: 0.22, green: 0.74, blue: 0.97, alpha: 0.95)
            : UIColor(red: 0.98, green: 0.80, blue: 0.08, alpha: 0.95)

        let path = CGMutablePath()
        if let engine,
           let unitId = draggingUnitId,
           let unit = engine.unit(id: unitId),
           let hId = hoverTargetNodeId {
            let ids = engine.shortestPath(from: unit.currentNodeId, to: hId, for: unit.role, transport: unit.transport)
            path.move(to: from)
            if !ids.isEmpty {
                for nid in ids {
                    if let n = engine.chapter.node(id: nid) {
                        path.addLine(to: scenePoint(normX: n.x, normY: n.y))
                    }
                }
            } else {
                path.addLine(to: to)
            }
        } else {
            path.move(to: from)
            path.addLine(to: to)
        }

        // Outer soft additive conduit glow
        let glowLine = dragPathGlowNode ?? {
            let g = SKShapeNode()
            g.lineWidth = 9.0
            g.lineCap = .round
            g.lineJoin = .round
            g.blendMode = .add
            dragLayer.addChild(g)
            dragPathGlowNode = g
            return g
        }()
        glowLine.strokeColor = accent.withAlphaComponent(0.32)
        glowLine.path = path
        glowLine.isHidden = false

        // Crisp flowing inner dashes
        let line = dragPreviewLine ?? {
            let s = SKShapeNode()
            s.lineWidth = 3.2
            s.lineCap = .round
            s.lineJoin = .round
            dragLayer.addChild(s)
            dragPreviewLine = s
            return s
        }()
        line.strokeColor = accent
        line.path = path.copy(dashingWithPhase: CGFloat(-pulseTime * 42), lengths: [9, 6])
        line.isHidden = false

        // Rotating 4-corner magnetic lock-on reticle on hovered node
        if hoverTargetNodeId != nil {
            let ret = dragReticleNode ?? {
                let holder = SKNode()
                let r: CGFloat = 20
                let len: CGFloat = 6.5
                let cornerPath = CGMutablePath()
                for sx in [CGFloat(-1), CGFloat(1)] {
                    for sy in [CGFloat(-1), CGFloat(1)] {
                        cornerPath.move(to: CGPoint(x: sx * r, y: sy * (r - len)))
                        cornerPath.addLine(to: CGPoint(x: sx * r, y: sy * r))
                        cornerPath.addLine(to: CGPoint(x: sx * (r - len), y: sy * r))
                    }
                }
                let shape = SKShapeNode(path: cornerPath)
                shape.name = "reticleShape"
                shape.lineWidth = 2.6
                shape.lineCap = .round
                shape.blendMode = .add
                holder.addChild(shape)
                dragLayer.addChild(holder)
                dragReticleNode = holder
                return holder
            }()
            ret.position = to
            (ret.childNode(withName: "reticleShape") as? SKShapeNode)?.strokeColor = accent
            ret.zRotation = CGFloat(pulseTime * 1.6)
            ret.setScale(CGFloat(0.95 + 0.14 * sin(pulseTime * 9.0)))
            ret.isHidden = false
        } else {
            dragReticleNode?.isHidden = true
        }
    }

    private func clearDragPreview() {
        dragPreviewLine?.isHidden = true
        dragPathGlowNode?.isHidden = true
        dragReticleNode?.isHidden = true
    }

    private func nearestNode(to point: CGPoint, threshold: CGFloat) -> Int? {
        guard let engine else { return nil }
        var bestId: Int?
        var bestDist = threshold
        for node in engine.chapter.nodes {
            let d = hypot(point.x - scenePoint(normX: node.x, normY: node.y).x, point.y - scenePoint(normX: node.x, normY: node.y).y)
            if d < bestDist { bestDist = d; bestId = node.id }
        }
        return bestId
    }

    private func nearestEdge(to point: CGPoint, threshold: CGFloat) -> Int? {
        guard let engine else { return nil }
        var bestId: Int?
        var bestDist = threshold
        for edge in engine.chapter.edges {
            guard let a = engine.chapter.node(id: edge.from), let b = engine.chapter.node(id: edge.to) else { continue }
            let d = distancePointToSegment(point, scenePoint(normX: a.x, normY: a.y), scenePoint(normX: b.x, normY: b.y))
            if d < bestDist { bestDist = d; bestId = edge.id }
        }
        return bestId
    }

    private func distancePointToSegment(_ p: CGPoint, _ a: CGPoint, _ b: CGPoint) -> CGFloat {
        let abx = b.x - a.x, aby = b.y - a.y
        let lenSq = abx * abx + aby * aby
        if lenSq < 0.001 { return hypot(p.x - a.x, p.y - a.y) }
        let t = max(0, min(1, ((p.x - a.x) * abx + (p.y - a.y) * aby) / lenSq))
        return hypot(p.x - (a.x + t * abx), p.y - (a.y + t * aby))
    }
}
