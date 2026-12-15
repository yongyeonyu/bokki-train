import SwiftUI
import SpriteKit
import UIKit
import BOKKICityData
import BOKKICore
import BOKKIDeduction
import BOKKIPixelRenderer

// MARK: - SwiftUI Bridge for SpriteKit Noir Map

public struct DaeguNoirMapView: UIViewRepresentable {
    public let viewModel: GameSessionViewModel

    public init(viewModel: GameSessionViewModel) {
        self.viewModel = viewModel
    }

    public func makeCoordinator() -> Coordinator {
        Coordinator(viewModel: viewModel)
    }

    public func makeUIView(context: Context) -> SKView {
        let skView = SKView()
        skView.ignoresSiblingOrder = true
        skView.preferredFramesPerSecond = 60
        skView.backgroundColor = UIColor(hex: viewModel.resolvedPalette.bgTintHex)

        let scene = DaeguNoirMapScene(size: CGSize(width: 1024, height: 1024))
        scene.scaleMode = .resizeFill
        scene.onStationTap = { [weak vm = viewModel] nodeId, viewPt in
            Task { @MainActor in vm?.handleStationTap(nodeId: nodeId, screenPoint: viewPt) }
        }
        scene.onDenseTap = { [weak vm = viewModel] candidates in
            Task { @MainActor in vm?.handleDenseStationTap(candidates: candidates) }
        }
        skView.presentScene(scene)
        context.coordinator.scene = scene

        let pan = UIPanGestureRecognizer(target: context.coordinator, action: #selector(Coordinator.handlePan(_:)))
        let pinch = UIPinchGestureRecognizer(target: context.coordinator, action: #selector(Coordinator.handlePinch(_:)))
        let tap = UITapGestureRecognizer(target: context.coordinator, action: #selector(Coordinator.handleTap(_:)))
        tap.require(toFail: pan)
        skView.addGestureRecognizer(pan)
        skView.addGestureRecognizer(pinch)
        skView.addGestureRecognizer(tap)

        scene.sync(from: viewModel)
        return skView
    }

    public func updateUIView(_ uiView: SKView, context: Context) {
        context.coordinator.viewModel = viewModel
        uiView.backgroundColor = UIColor(hex: viewModel.resolvedPalette.bgTintHex)
        context.coordinator.scene?.sync(from: viewModel)
    }

    @MainActor
    public final class Coordinator: NSObject {
        var viewModel: GameSessionViewModel
        weak var scene: DaeguNoirMapScene?
        private var lastPanPoint: CGPoint = .zero
        private var pinchStartScale: CGFloat = 1.0

        init(viewModel: GameSessionViewModel) {
            self.viewModel = viewModel
        }

        @objc func handlePan(_ gr: UIPanGestureRecognizer) {
            guard let view = gr.view, let scene else { return }
            let pt = gr.location(in: view)
            if gr.state == .began {
                lastPanPoint = pt
            } else if gr.state == .changed {
                let dx = pt.x - lastPanPoint.x
                let dy = pt.y - lastPanPoint.y
                lastPanPoint = pt
                scene.panCamera(screenDelta: CGPoint(x: dx, y: dy))
            }
        }

        @objc func handlePinch(_ gr: UIPinchGestureRecognizer) {
            guard let scene else { return }
            if gr.state == .began {
                pinchStartScale = scene.currentCameraScale
            } else if gr.state == .changed {
                scene.setCameraScale(pinchStartScale / max(0.25, gr.scale), snapInteger: false)
            } else if gr.state == .ended || gr.state == .cancelled {
                let backing = Double(gr.view?.window?.screen.scale ?? 2.0)
                scene.snapCameraToPixelScale(screenBackingScale: backing)
            }
        }

        @objc func handleTap(_ gr: UITapGestureRecognizer) {
            guard let view = gr.view, let scene else { return }
            let viewPt = gr.location(in: view)
            scene.handleScreenTap(at: viewPt, in: view)
        }
    }
}

// MARK: - 16-Bit Pixel Noir SpriteKit Map Scene

@MainActor
public final class DaeguNoirMapScene: SKScene {
    public var onStationTap: ((Int, CGPoint) -> Void)?
    public var onDenseTap: (([StationNode]) -> Void)?

    private let cam = SKCameraNode()
    private let staticBoardRoot = SKNode()
    private let dynamicOverlayRoot = SKNode()
    private let stationRoot = SKNode()
    private let sketchRoot = SKNode()
    private let pawnRoot = SKNode()
    private let vfxRoot = SKNode()
    private let rainLayer = SKNode()

    private var renderedGraphKey: String = ""
    private var renderedPaletteMode: PixelNoirPalette.LUTMode = .midnightRain
    private var currentGraph: CityGraph?
    private var boardWidth: CGFloat = 1024
    private var boardHeight: CGFloat = 1024
    private var contentBounds: CGRect = CGRect(x: 0, y: 0, width: 1024, height: 1024)

    private enum PawnTokenKind: Equatable {
        case detective
        case patrol
        case phantom
        case phantomGhost
    }

    private var stationNodes: [Int: StationVisualNode] = [:]
    private var pawnNodes: [String: SKNode] = [:]
    private var pawnKinds: [String: PawnTokenKind] = [:]
    private var pawnStationIds: [String: Int] = [:]
    private var lastPawnCameraScale: CGFloat = -1
    private var lastFocusNonce: Int = -1
    private var lastFitNonce: Int = -1
    private var lastImmediateResetNonce: Int = -1
    private var lastPingNonce: Int = -1
    private var rainTimer: TimeInterval = 0
    private var labelPriorities: [Int: Int] = [:]
    private var userHasCustomCamera: Bool = false
    private var lastFitScale: CGFloat = 1.0
    private weak var boundViewModel: GameSessionViewModel?

    public var currentCameraScale: CGFloat { cam.xScale }
    public var currentCameraCenter: CGPoint { cam.position }

    public override func didMove(to view: SKView) {
        backgroundColor = UIColor(hex: 0x0B0F1A)
        anchorPoint = CGPoint(x: 0.5, y: 0.5)

        camera = cam
        addChild(cam)

        staticBoardRoot.zPosition = CGFloat(BoardRenderLayer.terrainBase.rawValue)
        dynamicOverlayRoot.zPosition = CGFloat(BoardRenderLayer.tacticalOverlay.rawValue)
        stationRoot.zPosition = CGFloat(BoardRenderLayer.stationBadges.rawValue)
        sketchRoot.zPosition = CGFloat(BoardRenderLayer.sketchpadLayer.rawValue)
        pawnRoot.zPosition = CGFloat(BoardRenderLayer.pawns.rawValue)
        vfxRoot.zPosition = CGFloat(BoardRenderLayer.vfxEffects.rawValue)
        rainLayer.zPosition = CGFloat(BoardRenderLayer.postProcess.rawValue)

        addChild(staticBoardRoot)
        addChild(dynamicOverlayRoot)
        addChild(stationRoot)
        addChild(sketchRoot)
        addChild(pawnRoot)
        addChild(vfxRoot)
        cam.addChild(rainLayer)

        setupRainStreaks()
        if !restoreBookmarkedCameraIfAvailable(for: size) {
            fitBoardToView(animated: false)
        }
    }

    public override func didChangeSize(_ oldSize: CGSize) {
        super.didChangeSize(oldSize)
        guard oldSize != size, size.width > 10, size.height > 10 else { return }
        let newFit = computeFitScale(for: size)
        if !userHasCustomCamera && restoreBookmarkedCameraIfAvailable(for: size) {
            return
        }
        if !userHasCustomCamera || oldSize.width <= 10 || oldSize.height <= 10 {
            fitBoardToView(animated: false)
        } else {
            // Preserve user's zoomed-in camera center & relative magnification across rotations / Split View resizes!
            let ratio = newFit / max(0.01, lastFitScale)
            let nextScale = max(0.35, min(2.4, cam.xScale * ratio))
            cam.setScale(nextScale)
            lastFitScale = newFit
            publishCameraBookmarkIfEligible()
            updateLabelLOD()
            updatePawnScales(force: true)
        }
    }

    private func publishCameraBookmarkIfEligible() {
        guard let vm = boundViewModel, vm.route == .match, !renderedGraphKey.isEmpty, userHasCustomCamera else { return }
        let relZoom = Double(cam.xScale / max(0.01, lastFitScale))
        vm.recordMapCameraBookmark(
            graphKey: renderedGraphKey,
            centerX: Double(cam.position.x),
            centerY: Double(cam.position.y),
            relativeZoom: relZoom
        )
    }

    @discardableResult
    private func restoreBookmarkedCameraIfAvailable(for viewSize: CGSize) -> Bool {
        guard viewSize.width > 10, viewSize.height > 10,
              let vm = boundViewModel, vm.route == .match,
              let bm = vm.savedMapCamera,
              !renderedGraphKey.isEmpty, bm.graphKey == renderedGraphKey else {
            return false
        }
        let newFit = computeFitScale(for: viewSize)
        lastFitScale = newFit
        cam.removeAllActions()
        cam.position = CGPoint(x: bm.centerX, y: bm.centerY)
        cam.setScale(max(0.35, min(2.4, CGFloat(bm.relativeZoom) * newFit)))
        userHasCustomCamera = true
        updateLabelLOD()
        updatePawnScales(force: true)
        return true
    }

    private func computeFitScale(for viewSize: CGSize) -> CGFloat {
        let targetRect = contentBounds
        let pad: CGFloat = (currentGraph?.pack.nodes.count ?? 100) <= 20 ? 1.18 : 1.03
        let scaleX = (targetRect.width * pad) / max(1, viewSize.width)
        let scaleY = (targetRect.height * pad) / max(1, viewSize.height)
        return max(0.35, min(2.4, max(scaleX, scaleY)))
    }

    // MARK: - Coordinate Conversion (CityGraph Top-Left Y -> SpriteKit Bottom-Left Y)

    private func skPoint(for node: StationNode) -> CGPoint {
        if currentGraph?.pack.cityId.hasPrefix("dongseongro") == true || currentGraph?.pack.cityId.hasPrefix("palgong") == true {
            let count = max(1, currentGraph?.pack.nodes.count ?? 8)
            let angle = (Double(node.id - 1) / Double(count)) * Double.pi * 2.0 - Double.pi / 2.0
            let radius: Double = 175.0
            return CGPoint(x: 256.0 + cos(angle) * radius, y: 256.0 - sin(angle) * radius)
        }
        return CGPoint(x: CGFloat(node.x), y: boardHeight - CGFloat(node.y))
    }

    // MARK: - Camera Controls (Tight U5 Framing, Pan, Integer-Snapped Pinch, Focus)

    public func fitBoardToView(animated: Bool) {
        guard size.width > 10, size.height > 10 else { return }
        let targetRect = contentBounds
        let targetScale = computeFitScale(for: size)
        let center = CGPoint(x: targetRect.midX, y: targetRect.midY)
        lastFitScale = targetScale
        userHasCustomCamera = false

        cam.removeAllActions()
        if animated && !UIAccessibility.isReduceMotionEnabled {
            let move = SKAction.move(to: center, duration: 0.28)
            move.timingMode = .easeOut
            let scale = SKAction.scale(to: targetScale, duration: 0.28)
            scale.timingMode = .easeOut
            cam.run(.group([move, scale])) { [weak self] in
                self?.updateLabelLOD()
                self?.updatePawnScales(force: true)
            }
        } else {
            cam.position = center
            cam.setScale(targetScale)
            updateLabelLOD()
            updatePawnScales(force: true)
        }
    }

    public func panCamera(screenDelta: CGPoint) {
        let scale = cam.xScale
        var next = CGPoint(
            x: cam.position.x - screenDelta.x * scale,
            y: cam.position.y + screenDelta.y * scale
        )
        let margin: CGFloat = 120
        next.x = max(-margin, min(boardWidth + margin, next.x))
        next.y = max(-margin, min(boardHeight + margin, next.y))
        cam.position = next
        userHasCustomCamera = true
        publishCameraBookmarkIfEligible()
        updateLabelLOD()
        updatePawnScales()
    }

    public func setCameraScale(_ rawScale: CGFloat, snapInteger: Bool) {
        let clamped = max(0.35, min(2.2, rawScale))
        cam.setScale(clamped)
        userHasCustomCamera = true
        publishCameraBookmarkIfEligible()
        updateLabelLOD()
        updatePawnScales()
    }

    public func snapCameraToPixelScale(screenBackingScale: Double) {
        let current = Double(cam.xScale)
        if current < 1.05 {
            let snapped = IntegerPixelZoomSnapper.snappedCameraScale(rawCameraScale: current, screenBackingScale: screenBackingScale)
            let blended = max(0.35, min(2.2, (current * 0.4) + (snapped * 0.6)))
            if UIAccessibility.isReduceMotionEnabled {
                cam.setScale(CGFloat(blended))
                publishCameraBookmarkIfEligible()
                updateLabelLOD()
                updatePawnScales(force: true)
            } else {
                cam.run(.scale(to: CGFloat(blended), duration: 0.14)) { [weak self] in
                    self?.publishCameraBookmarkIfEligible()
                    self?.updateLabelLOD()
                    self?.updatePawnScales(force: true)
                }
            }
        } else {
            publishCameraBookmarkIfEligible()
            updateLabelLOD()
        }
    }

    public func focusCamera(on nodeId: Int, ping: Bool) {
        guard let node = currentGraph?.nodesById[nodeId] else { return }
        let target = skPoint(for: node)
        let targetScale = min(cam.xScale, boardWidth > 600 ? 0.82 : 0.92)
        userHasCustomCamera = true
        cam.removeAllActions()
        if UIAccessibility.isReduceMotionEnabled {
            cam.position = target
            cam.setScale(targetScale)
            publishCameraBookmarkIfEligible()
            updateLabelLOD()
            updatePawnScales(force: true)
        } else {
            let move = SKAction.move(to: target, duration: 0.30)
            move.timingMode = .easeInEaseOut
            let scale = SKAction.scale(to: targetScale, duration: 0.30)
            scale.timingMode = .easeInEaseOut
            cam.run(.group([move, scale])) { [weak self] in
                self?.publishCameraBookmarkIfEligible()
                self?.updateLabelLOD()
                self?.updatePawnScales(force: true)
            }
        }
        if ping {
            spawnCrimsonRadarPing(at: target)
        }
    }

    // MARK: - Dense 44pt Tap Handling (Passes View Coordinate for Inline Ring Picker!)

    public func handleScreenTap(at viewPoint: CGPoint, in view: UIView) {
        guard let graph = currentGraph else { return }
        let scenePt = convertPoint(fromView: viewPoint)

        var nearby: [(StationNode, CGFloat)] = []
        for node in graph.pack.nodes {
            let nodeScenePt = skPoint(for: node)
            let nodeViewPt = convertPoint(toView: nodeScenePt)
            let distPt = hypot(nodeViewPt.x - viewPoint.x, nodeViewPt.y - viewPoint.y)
            if distPt <= 34 {
                nearby.append((node, distPt))
            }
        }
        nearby.sort { $0.1 < $1.1 }

        if nearby.isEmpty {
            // Check if the player tapped directly on the upper medallion of a visible character pawn!
            let hitPawn = pawnNodes
                .sorted { $0.value.zPosition > $1.value.zPosition }
                .first { key, node in
                    guard let stId = pawnStationIds[key], graph.nodesById[stId] != nil else { return false }
                    let medallionWorld = CGPoint(x: node.position.x, y: node.position.y + 31 * node.yScale)
                    let medallionView = convertPoint(toView: medallionWorld)
                    return hypot(medallionView.x - viewPoint.x, medallionView.y - viewPoint.y) <= 28
                }
            if let hit = hitPawn, let stId = pawnStationIds[hit.key], let st = graph.nodesById[stId] {
                let pt = convertPoint(toView: skPoint(for: st))
                onStationTap?(stId, pt)
                return
            }
            // P2-1: Do NOT trigger unintended station moves from empty-space taps beyond 34pt!
            return
        }

        if nearby.count >= 2 && nearby[1].1 <= 28 && (nearby[1].1 - nearby[0].1) < 12 {
            onDenseTap?(nearby.prefix(5).map(\.0))
        } else {
            let pt = convertPoint(toView: skPoint(for: nearby[0].0))
            onStationTap?(nearby[0].0.id, pt)
        }
    }

    // MARK: - Sync State From ViewModel

    public func sync(from vm: GameSessionViewModel) {
        boundViewModel = vm
        let boardGraph = vm.activeBoardGraph
        let palette = vm.resolvedPalette
        let graphKey = "\(boardGraph.pack.cityId)-\(boardGraph.pack.version)-\(boardGraph.pack.nodes.count)"
        let needFullRebuild = (renderedGraphKey != graphKey)
        let needPaletteRebuild = (renderedPaletteMode != palette.mode)

        backgroundColor = UIColor(hex: palette.bgTintHex)
        rainLayer.isHidden = UIAccessibility.isReduceMotionEnabled

        if needFullRebuild {
            renderedGraphKey = graphKey
            renderedPaletteMode = palette.mode
            rebuildStaticBoard(graph: boardGraph, palette: palette, refitCamera: true)
            if lastImmediateResetNonce == -1 {
                lastImmediateResetNonce = vm.immediateBoardResetNonce
            }
            if vm.route == .match, vm.savedMapCamera?.graphKey == graphKey {
                // P1-04: Freshly recreated SKView restored user's camera bookmark — consume historical nonces so old focus/fit events NEVER clobber it!
                lastImmediateResetNonce = vm.immediateBoardResetNonce
                lastFitNonce = vm.fitCameraNonce
                lastFocusNonce = vm.focusRequestNonce
                lastPingNonce = vm.pingNonce
            }
        } else if needPaletteRebuild {
            renderedPaletteMode = palette.mode
            rebuildStaticBoard(graph: boardGraph, palette: palette, refitCamera: false)
        }

        renderDynamicOverlays(vm: vm, graph: boardGraph, palette: palette)
        renderInvestigation(vm: vm, graph: boardGraph)
        updateStationVisuals(vm: vm, graph: boardGraph, palette: palette)
        renderSketchMarks(vm: vm, graph: boardGraph, palette: palette)
        updatePawns(vm: vm, graph: boardGraph, palette: palette)

        // P0-01: Immediate zero-leak camera reset on Cafe Table remask/handoff (cancels all in-flight actions!)
        let isTableMasked: Bool = {
            guard vm.route == .cafeTable, let session = vm.tableSession else { return false }
            if case .finished = session.visibleProjection().phase { return false }
            guard let seat = session.activeSeat() else { return true }
            return session.curtain != .revealed(seatId: seat.id)
        }()

        syncReports(isTableMasked || vm.isReplayMode || vm.isInMicroEncounter ? [] : vm.fieldReports)

        if vm.immediateBoardResetNonce != lastImmediateResetNonce || isTableMasked {
            lastImmediateResetNonce = vm.immediateBoardResetNonce
            lastFocusNonce = vm.focusRequestNonce
            lastPingNonce = vm.pingNonce
            if userHasCustomCamera || cam.hasActions() || isTableMasked {
                fitBoardToView(animated: false)
            }
            return
        }

        if vm.fitCameraNonce != lastFitNonce {
            lastFitNonce = vm.fitCameraNonce
            if vm.fitCameraNonce > 0 {
                fitBoardToView(animated: true)
            }
        }

        if vm.focusRequestNonce != lastFocusNonce {
            lastFocusNonce = vm.focusRequestNonce
            if let nid = vm.focusRequestNodeId {
                let shouldPing = (vm.pingNonce != lastPingNonce && vm.pingNodeId == nid)
                focusCamera(on: nid, ping: shouldPing)
                if vm.pingNonce != lastPingNonce { lastPingNonce = vm.pingNonce }
            }
        } else if vm.pingNonce != lastPingNonce {
            lastPingNonce = vm.pingNonce
            if let nid = vm.pingNodeId, let node = boardGraph.nodesById[nid] {
                spawnCrimsonRadarPing(at: skPoint(for: node))
            }
        }
    }

    // MARK: - Static Board Construction (Terrain + LUT Routes + Station Badges)

    private func rebuildStaticBoard(graph: CityGraph, palette: NoirResolvedPalette, refitCamera: Bool) {
        staticBoardRoot.removeAllChildren()
        stationRoot.removeAllChildren()
        stationNodes.removeAll()
        if refitCamera {
            pawnRoot.removeAllChildren()
            pawnNodes.removeAll()
            pawnKinds.removeAll()
            pawnStationIds.removeAll()
            lastPawnCameraScale = -1
        }
        currentGraph = graph

        let isMicro = graph.pack.cityId.hasPrefix("dongseongro") || graph.pack.cityId.hasPrefix("palgong")
        if isMicro {
            boardWidth = 512
            boardHeight = 512
        } else {
            boardWidth = CGFloat(max(512, graph.pack.canvasWidth))
            boardHeight = CGFloat(max(512, graph.pack.canvasHeight))
        }

        // Compute tight framing bounds for small boards (U5 Case 0 Tutorial!) vs full 100-node board
        if graph.pack.nodes.count <= 52 && !graph.pack.nodes.isEmpty {
            let pts = graph.pack.nodes.map { skPoint(for: $0) }
            let minX = pts.map(\.x).min() ?? 0
            let maxX = pts.map(\.x).max() ?? boardWidth
            let minY = pts.map(\.y).min() ?? 0
            let maxY = pts.map(\.y).max() ?? boardHeight
            let padX: CGFloat = 78
            let padY: CGFloat = 95
            contentBounds = CGRect(
                x: max(0, minX - padX),
                y: max(0, minY - padY),
                width: max(280, (maxX - minX) + padX * 2),
                height: max(280, (maxY - minY) + padY * 2)
            )
        } else {
            contentBounds = CGRect(x: 0, y: 0, width: boardWidth, height: boardHeight)
        }

        // 1. Noir Backdrop Frame + Subtle Pixel Grid + Daegu Map Preview Underlay
        let bgRect = SKShapeNode(rect: CGRect(x: 0, y: 0, width: boardWidth, height: boardHeight), cornerRadius: 12)
        bgRect.fillColor = UIColor(hex: palette.bgTintHex)
        bgRect.strokeColor = UIColor(hex: 0x2F3D59)
        bgRect.lineWidth = 3
        bgRect.zPosition = 0
        staticBoardRoot.addChild(bgRect)

        if graph.pack.cityId == "kr-daegu" || graph.pack.cityId.hasPrefix("kr-daegu-stage-"),
           let mapTex = PixelSpriteStore.shared.fullTexture(.daeguRealGIS) {
            let sprite = SKSpriteNode(texture: mapTex, size: CGSize(width: boardWidth, height: boardHeight))
            sprite.position = CGPoint(x: boardWidth * 0.5, y: boardHeight * 0.5)
            sprite.alpha = 0.46
            sprite.zPosition = 1
            staticBoardRoot.addChild(sprite)

            // Sheet order follows the six original landmark illustrations.
            let columns = ["lm_83tower": 0, "lm_banwoldang": 1, "lm_suseong_lake": 2,
                           "lm_dongdaegu_ktx": 3, "lm_sincheon_bridge": 4, "lm_monorail": 5]
            for station in graph.pack.nodes {
                guard let id = station.landmarkId, let col = columns[id],
                      let texture = PixelSpriteStore.shared.cellTexture(.daeguLandmarks, col: col, row: 0) else { continue }
                let art = SKSpriteNode(texture: texture, size: CGSize(width: 48, height: 48))
                art.position = skPoint(for: station)
                art.position.y += 30
                art.zPosition = CGFloat(BoardRenderLayer.landmarks.rawValue)
                staticBoardRoot.addChild(art)
            }
        } else {
            let gridPath = CGMutablePath()
            let step: CGFloat = 64
            var x: CGFloat = step
            while x < boardWidth {
                gridPath.move(to: CGPoint(x: x, y: 0))
                gridPath.addLine(to: CGPoint(x: x, y: boardHeight))
                x += step
            }
            var y: CGFloat = step
            while y < boardHeight {
                gridPath.move(to: CGPoint(x: 0, y: y))
                gridPath.addLine(to: CGPoint(x: boardWidth, y: y))
                y += step
            }
            let grid = SKShapeNode(path: gridPath)
            grid.strokeColor = UIColor(hex: 0x1A2234, alpha: 0.78)
            grid.lineWidth = 1
            grid.zPosition = 1
            staticBoardRoot.addChild(grid)
        }

        // 2. Transit Edges grouped cleanly by layer with LUT colors!
        drawEdges(graph: graph, palette: palette)

        // 3. Station Badges (Nearest-Filtered Pixel Atlas Sprites)
        let startSet = Set(graph.pack.startCardPool)
        let isSmallMap = isMicro || graph.pack.nodes.count <= 20
        for node in graph.pack.nodes {
            let derived = graph.derivedTransports(for: node.id)
            let transports = derived.isEmpty ? Set(node.availableTransports) : derived
            let variant = StationBadgeVariant.classify(
                transports: transports,
                metroLineCount: node.metroLines.count,
                isStartCard: startSet.contains(node.id)
            )
            let vis = StationVisualNode(node: node, variant: variant, isSmallMap: isSmallMap)
            vis.position = skPoint(for: node)
            stationRoot.addChild(vis)
            stationNodes[node.id] = vis
        }

        if refitCamera {
            if !restoreBookmarkedCameraIfAvailable(for: size) {
                fitBoardToView(animated: false)
            }
        }
    }

    private func drawEdges(graph: CityGraph, palette: NoirResolvedPalette) {
        let taxiPath = CGMutablePath()
        let busPath = CGMutablePath()
        let corridorPath = CGMutablePath()
        var subwayPaths: [String: CGMutablePath] = [:]

        for edge in graph.pack.edges {
            guard let a = graph.nodesById[edge.from], let b = graph.nodesById[edge.to] else { continue }
            let p1 = skPoint(for: a)
            let p2 = skPoint(for: b)

            switch edge.transport {
            case .taxi:
                taxiPath.move(to: p1); taxiPath.addLine(to: p2)
            case .bus:
                busPath.move(to: p1); busPath.addLine(to: p2)
            case .corridor:
                corridorPath.move(to: p1); corridorPath.addLine(to: p2)
            case .subway:
                let key = edge.line ?? "L1"
                let mp = subwayPaths[key] ?? CGMutablePath()
                mp.move(to: p1); mp.addLine(to: p2)
                subwayPaths[key] = mp
            }
        }

        // Taxi layer (solid warm amber)
        let taxiNode = SKShapeNode(path: taxiPath)
        taxiNode.strokeColor = UIColor(hex: palette.taxiHex, alpha: 0.38)
        taxiNode.lineWidth = 2.0
        taxiNode.zPosition = CGFloat(BoardRenderLayer.routesTaxi.rawValue)
        staticBoardRoot.addChild(taxiNode)

        // Bus layer (dashed cyan/teal with dark casing)
        let busCasing = SKShapeNode(path: busPath)
        busCasing.strokeColor = UIColor(hex: palette.bgTintHex, alpha: 0.85)
        busCasing.lineWidth = 5.0
        busCasing.zPosition = CGFloat(BoardRenderLayer.routesBus.rawValue) - 0.5
        staticBoardRoot.addChild(busCasing)

        let dashedBus = busPath.copy(dashingWithPhase: 0, lengths: [10, 6])
        let busNode = SKShapeNode(path: dashedBus)
        busNode.strokeColor = UIColor(hex: palette.busHex, alpha: 0.78)
        busNode.lineWidth = 3.0
        busNode.zPosition = CGFloat(BoardRenderLayer.routesBus.rawValue)
        staticBoardRoot.addChild(busNode)

        // Subway lines with crisp dark casings + LUT line colors
        for (lineKey, path) in subwayPaths {
            let lineColor: UIColor = switch lineKey {
            case "L1": UIColor(hex: palette.line1Hex)
            case "L2": UIColor(hex: palette.line2Hex)
            case "L3": UIColor(hex: palette.line3Hex)
            default:   UIColor(hex: palette.corridorHex)
            }
            let casing = SKShapeNode(path: path)
            casing.strokeColor = UIColor(hex: palette.bgTintHex)
            casing.lineWidth = 8.5
            casing.lineCap = .round
            casing.lineJoin = .round
            casing.zPosition = CGFloat(BoardRenderLayer.routesSubway.rawValue) - 0.5
            staticBoardRoot.addChild(casing)

            let stroke = SKShapeNode(path: path)
            stroke.strokeColor = lineColor
            stroke.lineWidth = 4.8
            stroke.lineCap = .round
            stroke.lineJoin = .round
            stroke.zPosition = CGFloat(BoardRenderLayer.routesSubway.rawValue)
            staticBoardRoot.addChild(stroke)
        }

        // Sincheon Corridor neon express lane
        if !corridorPath.isEmpty {
            let glow = SKShapeNode(path: corridorPath)
            glow.strokeColor = UIColor(hex: palette.corridorHex, alpha: 0.26)
            glow.lineWidth = 12.0
            glow.lineCap = .round
            glow.zPosition = CGFloat(BoardRenderLayer.routesCorridor.rawValue) - 0.5
            staticBoardRoot.addChild(glow)

            let core = SKShapeNode(path: corridorPath.copy(dashingWithPhase: 0, lengths: [14, 7]))
            core.strokeColor = UIColor(hex: palette.corridorHex, alpha: 0.95)
            core.lineWidth = 4.2
            core.lineCap = .round
            core.zPosition = CGFloat(BoardRenderLayer.routesCorridor.rawValue)
            staticBoardRoot.addChild(core)
        }
    }

    // MARK: - Dynamic Tactical Overlays (Strict U2 Radar, Legal Links, P1-7 T0..T_end Replay!)

    private var lastWave: String?

    private func renderInvestigation(vm: GameSessionViewModel, graph: CityGraph) {
        let pub = vm.state.pub
        guard let rules = pub.investigation, !vm.isReplayMode else { return }
        let reduced = UIAccessibility.isReduceMotionEnabled
        func marker(_ id: Int, _ text: String, gate: Bool) {
            guard let station = graph.nodesById[id] else { return }
            let label = SKLabelNode(fontNamed: "HelveticaNeue-Bold")
            label.text = text
            label.fontSize = 18
            label.fontColor = pub.gatesOpen ? .systemYellow : .white
            label.verticalAlignmentMode = .center
            let plate = SKShapeNode(rectOf: CGSize(width: label.frame.width + 9, height: 26), cornerRadius: 6)
            plate.fillColor = .black
            plate.strokeColor = gate && pub.gatesOpen ? .systemOrange : .cyan
            plate.position = skPoint(for: station)
            plate.position.y += gate ? 49 : -32
            plate.zPosition = CGFloat(BoardRenderLayer.worldTooltips.rawValue - BoardRenderLayer.tacticalOverlay.rawValue)
            label.zPosition = 1
            plate.addChild(label)
            dynamicOverlayRoot.addChild(plate)
            if gate && !reduced {
                let t = pub.gatesOpen ? 0.45 : 1.1
                plate.run(.repeatForever(.sequence([.fadeAlpha(to: 0.62, duration: t), .fadeIn(withDuration: t)])))
            }
        }
        for id in pub.escapeGateNodes {
            marker(id, vm.language == .ko ? "🚪 탈출구" : "🚪 Gate", gate: true)
        }
        for id in rules.expiresAfter.keys { marker(id, "🛡️", gate: false) }

        guard case let .canvass(slot, origin, _) = rules.radioLog.last, slot == pub.slot else { return }
        let key = "\(pub.matchId)-\(rules.radioLog.count)"
        guard lastWave != key else { return }
        lastWave = key
        let distances = graph.multiSourceHopDistances(from: [origin], includeCorridor: true)
        for (id, distance) in distances where distance <= 2 {
            guard let station = graph.nodesById[id] else { continue }
            let ring = SKShapeNode(circleOfRadius: 17)
            ring.position = skPoint(for: station)
            ring.strokeColor = .cyan
            ring.lineWidth = 3
            ring.alpha = 0
            vfxRoot.addChild(ring)
            ring.run(.sequence([
                .wait(forDuration: reduced ? 0 : Double(distance) * 0.32),
                .fadeIn(withDuration: 0.08),
                .group([.scale(to: reduced ? 1 : 1.6, duration: 0.8), .fadeOut(withDuration: 0.8)]),
                .removeFromParent()
            ]))
        }
    }

    private func renderDynamicOverlays(vm: GameSessionViewModel, graph: CityGraph, palette: NoirResolvedPalette) {
        dynamicOverlayRoot.removeAllChildren()
        let reduceMotion = UIAccessibility.isReduceMotionEnabled

        // 1. Post-Game Full Phantom K Replay Trail (P1-7: replayStep 0 = T0 initial, 1...N = frames[i-1])
        if vm.isReplayMode && !vm.replayFrames.isEmpty && !vm.isInMicroEncounter {
            if vm.replayStep > 0 {
                let maxIdx = min(vm.replayStep - 1, vm.replayFrames.count - 1)
                let trail = CGMutablePath()
                for i in 0...maxIdx {
                    let frame = vm.replayFrames[i]
                    if let a = graph.nodesById[frame.mrXFromNode], let b = graph.nodesById[frame.mrXToNode] {
                        trail.move(to: skPoint(for: a))
                        trail.addLine(to: skPoint(for: b))
                    }
                }
                let trailNode = SKShapeNode(path: trail)
                trailNode.strokeColor = UIColor(hex: palette.shadowHex, alpha: 0.92)
                trailNode.lineWidth = 5.5
                trailNode.lineCap = .round
                dynamicOverlayRoot.addChild(trailNode)
            }

            // Start node ring (T0)
            if let startNode = graph.nodesById[vm.state.secret.startNode] {
                let startRing = SKShapeNode(circleOfRadius: 20)
                startRing.position = skPoint(for: startNode)
                startRing.fillColor = UIColor(hex: palette.shadowHex, alpha: 0.16)
                startRing.strokeColor = UIColor(hex: palette.shadowHex, alpha: 0.9)
                startRing.lineWidth = 2.5
                dynamicOverlayRoot.addChild(startRing)
            }

            // Replay-synchronized sighting alert ring!
            if let sighted = vm.displayedSighting, let node = graph.nodesById[sighted.nodeId] {
                let alertRing = SKShapeNode(circleOfRadius: 24)
                alertRing.position = skPoint(for: node)
                alertRing.fillColor = UIColor(hex: palette.alertHex, alpha: 0.2)
                alertRing.strokeColor = UIColor(hex: palette.alertHex)
                alertRing.lineWidth = 3.0
                dynamicOverlayRoot.addChild(alertRing)
            }
            return
        }

        // 1b. Cafe Table Post-Game Trajectory Reveal (ONLY when projection.phase == .finished!)
        if vm.route == .cafeTable,
           let proj = vm.tableSession?.visibleProjection(),
           case .finished = proj.phase,
           let steps = proj.phantomTrajectory, !steps.isEmpty {
            let trail = CGMutablePath()
            for step in steps {
                if let a = graph.nodesById[step.fromNode], let b = graph.nodesById[step.toNode] {
                    trail.move(to: skPoint(for: a))
                    trail.addLine(to: skPoint(for: b))
                }
            }
            let trailNode = SKShapeNode(path: trail)
            trailNode.strokeColor = UIColor(hex: palette.shadowHex, alpha: 0.92)
            trailNode.lineWidth = 5.5
            trailNode.lineCap = .round
            dynamicOverlayRoot.addChild(trailNode)
            return
        }

        // 2. Strict U2 Belief Radar Policy (NEVER rendered in Cafe Table Pass-and-Play!)
        //    - Lv.1 (.fullWithHeatmap): probability-scaled heatmap + dashed cyan ring
        //    - Lv.2 (.exactRingsOnly):  UNIFORM radius & UNIFORM opacity dashed cyan rings (ZERO probability leak!)
        //    - Lv.3~6 (.off):           NONE!
        if vm.route != .cafeTable {
            switch vm.effectiveRadarMode {
            case .fullWithHeatmap:
                for nodeId in vm.belief.exactCandidates {
                    guard let node = graph.nodesById[nodeId] else { continue }
                    let prob = vm.belief.posterior[nodeId] ?? 0
                    let radius: CGFloat = 17 + CGFloat(min(11.0, prob * 34.0))
                    let circle = CGPath(ellipseIn: CGRect(x: -radius, y: -radius, width: radius * 2, height: radius * 2), transform: nil)
                    let halo = SKShapeNode(path: circle.copy(dashingWithPhase: 0, lengths: [5, 4]))
                    halo.position = skPoint(for: node)
                    halo.fillColor = UIColor(hex: palette.candidateHex, alpha: CGFloat(0.06 + min(0.16, prob * 0.45)))
                    halo.strokeColor = UIColor(hex: palette.candidateHex, alpha: 0.46)
                    halo.lineWidth = 1.5
                    dynamicOverlayRoot.addChild(halo)
                }
            case .exactRingsOnly:
                for nodeId in vm.belief.exactCandidates {
                    guard let node = graph.nodesById[nodeId] else { continue }
                    let radius: CGFloat = 18.5
                    let circle = CGPath(ellipseIn: CGRect(x: -radius, y: -radius, width: radius * 2, height: radius * 2), transform: nil)
                    let ring = SKShapeNode(path: circle.copy(dashingWithPhase: 0, lengths: [5, 4]))
                    ring.position = skPoint(for: node)
                    ring.fillColor = UIColor(hex: palette.candidateHex, alpha: 0.06)
                    ring.strokeColor = UIColor(hex: palette.candidateHex, alpha: 0.40)
                    ring.lineWidth = 1.5
                    dynamicOverlayRoot.addChild(ring)
                }
            case .off:
                break
            }
        }

        // 3. Legal Destination Glow Links from Active Human Unit (Tabletop-Safe!)
        let legalTargets: Set<Int>
        let originNodeId: Int?
        if vm.route == .cafeTable {
            let proj = vm.tableSession?.visibleProjection()
            let choices = vm.tableLegalMoveChoices()
            legalTargets = Set(choices.map(\.targetNodeId))
            if let kNode = proj?.phantomCurrentNode, vm.tableSession?.activeSeat()?.role == .phantom {
                originNodeId = kNode
            } else if let uIdx = vm.tableActiveDetectiveUnitIndex(), let proj, proj.policeUnits.indices.contains(uIdx) {
                originNodeId = proj.policeUnits[uIdx].node
            } else {
                originNodeId = nil
            }
        } else {
            legalTargets = vm.currentHumanLegalDestinationSet
            if vm.humanSide == .phantom {
                originNodeId = vm.activeBoardState.secret.currentNode
            } else if let uIdx = vm.activeDetectiveUnitIndex, vm.activeBoardState.pub.policeUnits.indices.contains(uIdx) {
                originNodeId = vm.activeBoardState.pub.policeUnits[uIdx].node
            } else {
                originNodeId = nil
            }
        }

        if !legalTargets.isEmpty {
            if let originId = originNodeId, let origin = graph.nodesById[originId] {
                let p0 = skPoint(for: origin)
                for targetId in legalTargets {
                    guard let dest = graph.nodesById[targetId] else { continue }
                    let p1 = skPoint(for: dest)
                    let isRec = (vm.tutorialCoach?.recommendedTargetNode == targetId)

                    let line = CGMutablePath()
                    line.move(to: p0); line.addLine(to: p1)
                    let linkNode = SKShapeNode(path: line.copy(dashingWithPhase: 0, lengths: [6, 5]))
                    linkNode.strokeColor = isRec ? UIColor(hex: palette.legalHex, alpha: 0.96) : UIColor(hex: palette.legalHex, alpha: 0.56)
                    linkNode.lineWidth = isRec ? 4.0 : 2.5
                    dynamicOverlayRoot.addChild(linkNode)

                    let ring = SKShapeNode(circleOfRadius: isRec ? 24 : 19)
                    ring.position = p1
                    ring.fillColor = isRec ? UIColor(hex: palette.legalHex, alpha: 0.22) : UIColor(hex: palette.legalHex, alpha: 0.12)
                    ring.strokeColor = isRec ? UIColor(hex: palette.legalHex) : UIColor(hex: palette.legalHex, alpha: 0.9)
                    ring.lineWidth = isRec ? 3.2 : 2.2
                    if !reduceMotion {
                        ring.run(.repeatForever(.sequence([
                            .scale(to: 1.12, duration: 0.55),
                            .scale(to: 0.94, duration: 0.55)
                        ])))
                    }
                    dynamicOverlayRoot.addChild(ring)

                    // Crystal-clear floating "👆 탭!" / "👆 TAP!" callout on Tutorial recommended station!
                    if isRec {
                        let tagContainer = SKNode()
                        tagContainer.position = CGPoint(x: p1.x, y: p1.y + 40)
                        tagContainer.zPosition = 25
                        let tagBg = SKShapeNode(rectOf: CGSize(width: 68, height: 22), cornerRadius: 7)
                        tagBg.fillColor = UIColor(hex: palette.legalHex)
                        tagBg.strokeColor = UIColor(hex: 0x070B14)
                        tagBg.lineWidth = 2.0
                        tagContainer.addChild(tagBg)

                        let tagText = SKLabelNode(fontNamed: "AppleSDGothicNeo-Bold")
                        tagText.text = vm.language == .ko ? "👆 여기 탭!" : "👆 TAP!"
                        tagText.fontSize = 11.5
                        tagText.fontColor = UIColor(hex: 0x070B14)
                        tagText.verticalAlignmentMode = .center
                        tagContainer.addChild(tagText)

                        if !reduceMotion {
                            tagContainer.run(.repeatForever(.sequence([
                                .moveBy(x: 0, y: 6, duration: 0.45),
                                .moveBy(x: 0, y: -6, duration: 0.45)
                            ])))
                        }
                        dynamicOverlayRoot.addChild(tagContainer)
                    }
                }

                // Lv.1 / Tutorial optional 2-hop reachability preview (subtle dotted amber)
                if vm.activeAssists.showTwoHopReachPreview && vm.humanSide == .detectives && !vm.isInMicroEncounter {
                    var twoHop = Set<Int>()
                    for hop1 in legalTargets {
                        for n in graph.neighbors(of: hop1, via: .taxi) {
                            if n != originId && !legalTargets.contains(n) { twoHop.insert(n) }
                        }
                    }
                    for hop2Id in twoHop {
                        guard let st = graph.nodesById[hop2Id] else { continue }
                        let c = CGPath(ellipseIn: CGRect(x: -14, y: -14, width: 28, height: 28), transform: nil)
                        let r = SKShapeNode(path: c.copy(dashingWithPhase: 0, lengths: [3, 4]))
                        r.position = skPoint(for: st)
                        r.fillColor = .clear
                        r.strokeColor = UIColor(hex: palette.legalHex, alpha: 0.35)
                        r.lineWidth = 1.4
                        dynamicOverlayRoot.addChild(r)
                    }
                }
            }
        }

        // 4. Last Sighting Alert Ring (Zero-Leak Tabletop Projection Aware!)
        let sightingNodeId: Int? = {
            if vm.route == .cafeTable {
                return vm.tableSession?.visibleProjection().travelLog.last(where: { $0.revealedNode != nil })?.revealedNode
            }
            return vm.displayedSighting?.nodeId
        }()
        if let sNodeId = sightingNodeId, let node = graph.nodesById[sNodeId] {
            let alertRing = SKShapeNode(circleOfRadius: 23)
            alertRing.position = skPoint(for: node)
            alertRing.fillColor = UIColor(hex: palette.alertHex, alpha: 0.18)
            alertRing.strokeColor = UIColor(hex: palette.alertHex)
            alertRing.lineWidth = 3.0
            dynamicOverlayRoot.addChild(alertRing)
        }
    }

    // MARK: - Station Badge Visual States & U3 Collision-Tested Label LOD

    private func updateStationVisuals(vm: GameSessionViewModel, graph: CityGraph, palette: NoirResolvedPalette) {
        let isTable = (vm.route == .cafeTable)
        let tableProj = isTable ? vm.tableSession?.visibleProjection() : nil

        let legalTargets: Set<Int> = isTable
            ? Set(vm.tableLegalMoveChoices().map(\.targetNodeId))
            : vm.currentHumanLegalDestinationSet
        let beliefSet: Set<Int> = (!isTable && vm.effectiveRadarMode != .off) ? vm.belief.exactCandidates : []
        let revealedId: Int? = {
            if isTable {
                return tableProj?.travelLog.last(where: { $0.revealedNode != nil })?.revealedNode
            }
            return vm.displayedSighting?.nodeId
        }()
        let recommendedId = isTable ? nil : vm.tutorialCoach?.recommendedTargetNode

        // Occupied stations get elevated label visibility (Zero-Leak in Cafe Table!)
        var occupied = Set<Int>()
        if isTable {
            if let p = tableProj {
                for u in p.policeUnits { occupied.insert(u.node) }
                if let kNode = p.phantomCurrentNode { occupied.insert(kNode) }
            }
        } else {
            for u in vm.activeBoardState.pub.policeUnits { occupied.insert(u.node) }
            if vm.humanSide == .phantom || vm.isMatchFinished { occupied.insert(vm.activeBoardState.secret.currentNode) }
        }

        // Top suspects ONLY when full heatmap is allowed (Lv.1 / Tutorial — ZERO Lv.2 or Cafe Table leak!)
        let topSuspects: Set<Int>
        if !isTable && vm.effectiveRadarMode == .fullWithHeatmap {
            topSuspects = Set(vm.belief.topSuspects.prefix(5).map(\.nodeId))
        } else {
            topSuspects = []
        }

        let activeUnitNode: Int? = {
            if isTable {
                if let p = tableProj {
                    if let kNode = p.phantomCurrentNode, vm.tableSession?.activeSeat()?.role == .phantom {
                        return kNode
                    }
                    if let idx = vm.tableActiveDetectiveUnitIndex(), p.policeUnits.indices.contains(idx) {
                        return p.policeUnits[idx].node
                    }
                }
                return nil
            }
            if vm.humanSide == .phantom { return vm.activeBoardState.secret.currentNode }
            if let idx = vm.activeDetectiveUnitIndex, vm.activeBoardState.pub.policeUnits.indices.contains(idx) {
                return vm.activeBoardState.pub.policeUnits[idx].node
            }
            return nil
        }()

        var priorities: [Int: Int] = [:]
        for (id, vis) in stationNodes {
            let state: StationVisualState
            if id == revealedId {
                state = .revealedAlert
            } else if id == recommendedId {
                state = .stagedTarget
            } else if legalTargets.contains(id) {
                state = .reachable
            } else if beliefSet.contains(id) {
                state = .beliefCandidate
            } else {
                state = .idle
            }

            let priority: Int
            if id == activeUnitNode || id == revealedId || id == recommendedId {
                priority = 0
            } else if legalTargets.contains(id) {
                priority = 1
            } else if occupied.contains(id) {
                priority = 2
            } else if vis.isHub {
                priority = 3
            } else if topSuspects.contains(id) {
                priority = 4
            } else {
                priority = 5
            }
            priorities[id] = priority

            let name = graph.nodesById[id]?.displayName(in: vm.language) ?? "#\(id)"
            vis.update(state: state, displayName: name, palette: palette)
        }
        labelPriorities = priorities
        updateLabelLOD()
    }

    /// U3: Screen-space collision-tested label LOD — crisp readability at all zoom levels without overlap or Lv.2 probability leak!
    private func updateLabelLOD() {
        let isSmallMap = (currentGraph?.pack.nodes.count ?? 100) <= 20 || boardWidth <= 512
        let zoomedIn = cam.xScale < 0.72 || isSmallMap
        let maxEligiblePriority = zoomedIn ? 5 : 4

        let sorted = stationNodes.values.sorted { a, b in
            let pa = labelPriorities[a.stationId] ?? 5
            let pb = labelPriorities[b.stationId] ?? 5
            if pa != pb { return pa < pb }
            return a.stationId < b.stationId
        }

        var placedRects: [CGRect] = []
        let viewBounds = CGRect(origin: .zero, size: view?.bounds.size ?? size)

        for vis in sorted {
            let p = labelPriorities[vis.stationId] ?? 5
            if p > maxEligiblePriority {
                vis.setLabelVisible(false)
                continue
            }

            if isSmallMap {
                vis.setLabelVisible(true)
                continue
            }

            let screenPt = convertPoint(toView: CGPoint(x: vis.position.x, y: vis.position.y - 18))
            let rect = CGRect(
                x: screenPt.x - vis.estimatedLabelWidth * 0.5 - 3,
                y: screenPt.y - 9,
                width: vis.estimatedLabelWidth + 6,
                height: 18
            )

            // Skip off-screen labels cleanly
            if !viewBounds.insetBy(dx: -40, dy: -40).intersects(rect) {
                vis.setLabelVisible(false)
                continue
            }

            // Priority 0 (active / sighting / tutorial recommended) always renders; lower priorities yield on overlap
            let collides = (p > 0) && placedRects.contains { $0.intersects(rect) }
            if collides {
                vis.setLabelVisible(false)
            } else {
                vis.setLabelVisible(true)
                placedRects.append(rect)
            }
        }
    }

    // MARK: - Detective 3-Color Chalk Sketchpad Pins

    private func renderSketchMarks(vm: GameSessionViewModel, graph: CityGraph, palette: NoirResolvedPalette) {
        sketchRoot.removeAllChildren()
        guard !vm.isInMicroEncounter else { return }
        for (nodeId, mark) in vm.sketchMarks {
            guard let node = graph.nodesById[nodeId] else { continue }
            let pt = skPoint(for: node)
            let badge = SKLabelNode(fontNamed: "Menlo-Bold")
            badge.fontSize = 15
            badge.verticalAlignmentMode = .center
            badge.horizontalAlignmentMode = .center
            badge.position = CGPoint(x: pt.x + 14, y: pt.y + 14)
            switch mark {
            case .suspect:
                badge.text = "?"
                badge.fontColor = UIColor(hex: palette.legalHex)
            case .eliminated:
                badge.text = "✕"
                badge.fontColor = UIColor(hex: 0x94A3B8)
            case .watchRoute:
                badge.text = "◎"
                badge.fontColor = UIColor(hex: palette.corridorHex)
            }
            sketchRoot.addChild(badge)
        }
    }

    // MARK: - High-Visibility Zoom-Adaptive Character Medallions (Supports T0 Replay + Last-Sighted K Ghost!)

    private func desiredPawnScale() -> CGFloat {
        let isSmallMap = (currentGraph?.pack.nodes.count ?? 100) <= 20 || boardWidth <= 512
        let s = max(0.35, cam.xScale)
        if isSmallMap {
            return max(0.82, min(1.24, pow(max(0.75, s) / 0.85, 0.48)))
        }
        // Crisp, balanced tactical pins (~29–35pt medallions) on 100-node iPhone overview without crowding downtown hubs!
        return max(0.84, min(1.68, pow(max(0.75, s) / 0.84, 0.64)))
    }

    private func updatePawnScales(force: Bool = false) {
        guard force || abs(cam.xScale - lastPawnCameraScale) > 0.005 else { return }
        lastPawnCameraScale = cam.xScale
        let targetScale = desiredPawnScale()
        for node in pawnNodes.values {
            node.setScale(targetScale)
        }
    }

    private func updatePawns(vm: GameSessionViewModel, graph: CityGraph, palette: NoirResolvedPalette) {
        var activeKeys = Set<String>()
        var occupiedNodeIds = Set<Int>()
        let reduceMotion = UIAccessibility.isReduceMotionEnabled
        let phantomAccent = UIColor(hex: 0xD946EF)

        if vm.isReplayMode && !vm.replayFrames.isEmpty && !vm.isInMicroEncounter {
            if vm.replayStep == 0 {
                // T0 Start Positions!
                let initialPoliceNodes = vm.state.pub.policeVisitHistory.first
                for unit in vm.state.pub.policeUnits {
                    let startNodeId: Int
                    if let firstRow = initialPoliceNodes, firstRow.indices.contains(unit.index) {
                        startNodeId = firstRow[unit.index]
                    } else {
                        startNodeId = unit.node
                    }
                    guard let st = graph.nodesById[startNodeId] else { continue }
                    activeKeys.insert(unit.id)
                    occupiedNodeIds.insert(startNodeId)
                    upsertPawn(
                        key: unit.id,
                        kind: unit.role == .bobby ? .patrol : .detective,
                        stationId: startNodeId,
                        col: PixelSpriteStore.shared.pawnCol(for: unit),
                        row: 0,
                        label: unit.id,
                        color: NoirColor.unitUIColor(index: unit.index, role: unit.role),
                        at: skPoint(for: st),
                        isActive: false,
                        hasMoved: false,
                        reduceMotion: reduceMotion
                    )
                }
                if let kStart = graph.nodesById[vm.state.secret.startNode] {
                    activeKeys.insert("K")
                    let pt = skPoint(for: kStart)
                    let nudged = occupiedNodeIds.contains(vm.state.secret.startNode) ? CGPoint(x: pt.x + 18, y: pt.y + 8) : pt
                    upsertPawn(
                        key: "K",
                        kind: .phantom,
                        stationId: vm.state.secret.startNode,
                        col: 7,
                        row: 1,
                        label: "K",
                        color: phantomAccent,
                        at: nudged,
                        isActive: true,
                        hasMoved: false,
                        reduceMotion: reduceMotion
                    )
                }
            } else {
                let frame = vm.replayFrames[min(vm.replayStep - 1, vm.replayFrames.count - 1)]
                for (idx, pNodeId) in frame.policeNodesAfterSlot.enumerated() {
                    guard let st = graph.nodesById[pNodeId], vm.state.pub.policeUnits.indices.contains(idx) else { continue }
                    let unit = vm.state.pub.policeUnits[idx]
                    activeKeys.insert(unit.id)
                    occupiedNodeIds.insert(pNodeId)
                    upsertPawn(
                        key: unit.id,
                        kind: unit.role == .bobby ? .patrol : .detective,
                        stationId: pNodeId,
                        col: PixelSpriteStore.shared.pawnCol(for: unit),
                        row: 0,
                        label: unit.id,
                        color: NoirColor.unitUIColor(index: unit.index, role: unit.role),
                        at: skPoint(for: st),
                        isActive: false,
                        hasMoved: false,
                        reduceMotion: reduceMotion
                    )
                }
                if let kNode = graph.nodesById[frame.mrXToNode] {
                    activeKeys.insert("K")
                    let pt = skPoint(for: kNode)
                    let nudged = occupiedNodeIds.contains(frame.mrXToNode) ? CGPoint(x: pt.x + 18, y: pt.y + 8) : pt
                    upsertPawn(
                        key: "K",
                        kind: .phantom,
                        stationId: frame.mrXToNode,
                        col: 7,
                        row: 1,
                        label: "K",
                        color: phantomAccent,
                        at: nudged,
                        isActive: true,
                        hasMoved: false,
                        reduceMotion: reduceMotion
                    )
                }
            }
        } else if vm.route == .cafeTable, let proj = vm.tableSession?.visibleProjection() {
            // ZERO-LEAK CAFE TABLE RENDERING: Uses ONLY TableVisibleProjection!
            let activeDetIdx = vm.tableActiveDetectiveUnitIndex()
            for unit in proj.policeUnits {
                guard let st = graph.nodesById[unit.node] else { continue }
                activeKeys.insert(unit.id)
                occupiedNodeIds.insert(unit.node)
                let isActive = (activeDetIdx == unit.index)
                upsertPawn(
                    key: unit.id,
                    kind: unit.role == .bobby ? .patrol : .detective,
                    stationId: unit.node,
                    col: PixelSpriteStore.shared.pawnCol(for: unit),
                    row: isActive ? 1 : 0,
                    label: unit.id,
                    color: NoirColor.unitUIColor(index: unit.index, role: unit.role),
                    at: skPoint(for: st),
                    isActive: isActive,
                    hasMoved: false,
                    reduceMotion: reduceMotion
                )
            }
            if let kNodeId = proj.phantomCurrentNode, let st = graph.nodesById[kNodeId] {
                activeKeys.insert("K")
                let pt = skPoint(for: st)
                let nudged = occupiedNodeIds.contains(kNodeId) ? CGPoint(x: pt.x + 18, y: pt.y + 8) : pt
                upsertPawn(
                    key: "K",
                    kind: .phantom,
                    stationId: kNodeId,
                    col: 7,
                    row: 1,
                    label: "K",
                    color: phantomAccent,
                    at: nudged,
                    isActive: true,
                    hasMoved: false,
                    reduceMotion: reduceMotion
                )
            } else if let lastSight = proj.travelLog.last(where: { $0.revealedNode != nil }),
                      let sNodeId = lastSight.revealedNode,
                      let st = graph.nodesById[sNodeId] {
                // Public-only Last Sighting Ghost Pin in Cafe Table when Phantom K is currently hidden!
                activeKeys.insert("K_SIGHT")
                let pt = skPoint(for: st)
                let nudged = occupiedNodeIds.contains(sNodeId) ? CGPoint(x: pt.x + 18, y: pt.y + 8) : pt
                upsertPawn(
                    key: "K_SIGHT",
                    kind: .phantomGhost,
                    stationId: sNodeId,
                    col: 7,
                    row: 0,
                    label: "K·T\(lastSight.slot)",
                    color: UIColor(hex: palette.alertHex),
                    at: nudged,
                    isActive: false,
                    hasMoved: false,
                    reduceMotion: reduceMotion
                )
            }
        } else {
            let activeBoard = vm.activeBoardState
            let currentDetIdx = vm.activeDetectiveUnitIndex
            for unit in activeBoard.pub.policeUnits {
                guard let st = graph.nodesById[unit.node] else { continue }
                activeKeys.insert(unit.id)
                occupiedNodeIds.insert(unit.node)
                let turnStatus = vm.unitTurnStatus(for: unit.index)
                let isActive = vm.humanSide == .detectives && vm.isHumanTurn && currentDetIdx == unit.index
                let hasMoved = (vm.humanSide == .detectives && turnStatus == .completed)
                upsertPawn(
                    key: unit.id,
                    kind: unit.role == .bobby ? .patrol : .detective,
                    stationId: unit.node,
                    col: PixelSpriteStore.shared.pawnCol(for: unit),
                    row: isActive ? 1 : 0,
                    label: hasMoved ? "\(unit.id)✓" : unit.id,
                    color: NoirColor.unitUIColor(index: unit.index, role: unit.role),
                    at: skPoint(for: st),
                    isActive: isActive,
                    hasMoved: hasMoved,
                    reduceMotion: reduceMotion
                )
            }

            let isRevealedNow = activeBoard.pub.lastRevealedSlot == activeBoard.pub.slot && activeBoard.pub.slot > 0
            let showPhantom = (vm.humanSide == .phantom) || vm.isMatchFinished || isRevealedNow
            if showPhantom {
                let kNodeId: Int
                if vm.humanSide == .phantom || vm.isMatchFinished {
                    kNodeId = activeBoard.secret.currentNode
                } else {
                    kNodeId = activeBoard.pub.lastRevealedNode ?? activeBoard.secret.currentNode
                }
                if let st = graph.nodesById[kNodeId] {
                    activeKeys.insert("K")
                    let isActive = (vm.humanSide == .phantom && vm.isHumanTurn) || isRevealedNow
                    let pt = skPoint(for: st)
                    let nudged = occupiedNodeIds.contains(kNodeId) ? CGPoint(x: pt.x + 18, y: pt.y + 8) : pt
                    upsertPawn(
                        key: "K",
                        kind: .phantom,
                        stationId: kNodeId,
                        col: 7,
                        row: isActive ? 1 : 0,
                        label: isRevealedNow && vm.humanSide == .detectives ? "K!" : "K",
                        color: phantomAccent,
                        at: nudged,
                        isActive: isActive,
                        hasMoved: false,
                        reduceMotion: reduceMotion
                    )
                }
            } else if let sighted = vm.displayedSighting, let st = graph.nodesById[sighted.nodeId] {
                // Public-only Last Sighting Ghost Marker (`K·T3`, `K·T8`, ...) so Detective players NEVER lose track of Phantom K!
                activeKeys.insert("K_SIGHT")
                let pt = skPoint(for: st)
                let nudged = occupiedNodeIds.contains(sighted.nodeId) ? CGPoint(x: pt.x + 18, y: pt.y + 8) : pt
                upsertPawn(
                    key: "K_SIGHT",
                    kind: .phantomGhost,
                    stationId: sighted.nodeId,
                    col: 7,
                    row: 0,
                    label: "K·T\(sighted.slot)",
                    color: UIColor(hex: palette.alertHex),
                    at: nudged,
                    isActive: false,
                    hasMoved: false,
                    reduceMotion: reduceMotion
                )
            } else if vm.isTutorial,
                      let originNode = activeBoard.pub.lastRevealedNode,
                      activeBoard.pub.lastRevealedSlot == 0,
                      let st = graph.nodesById[originNode] {
                // Tutorial T0 Crime Scene Marker ("출발 K" at Banwoldang) so beginners clearly see where K fled from!
                activeKeys.insert("K_SIGHT")
                let pt = skPoint(for: st)
                let nudged = occupiedNodeIds.contains(originNode) ? CGPoint(x: pt.x + 22, y: pt.y + 8) : pt
                upsertPawn(
                    key: "K_SIGHT",
                    kind: .phantomGhost,
                    stationId: originNode,
                    col: 7,
                    row: 0,
                    label: vm.language == .ko ? "K출발" : "K-T0",
                    color: UIColor(hex: palette.alertHex),
                    at: nudged,
                    isActive: false,
                    hasMoved: false,
                    reduceMotion: reduceMotion
                )
            }
        }

        for (key, node) in pawnNodes where !activeKeys.contains(key) {
            node.removeFromParent()
            pawnNodes.removeValue(forKey: key)
            pawnKinds.removeValue(forKey: key)
            pawnStationIds.removeValue(forKey: key)
        }
        updatePawnScales(force: true)
    }

    private func makeDiamondPath(radius: CGFloat) -> CGPath {
        let path = CGMutablePath()
        path.move(to: CGPoint(x: 0, y: radius))
        path.addLine(to: CGPoint(x: radius, y: 0))
        path.addLine(to: CGPoint(x: 0, y: -radius))
        path.addLine(to: CGPoint(x: -radius, y: 0))
        path.closeSubpath()
        return path
    }

    private func upsertPawn(
        key: String,
        kind: PawnTokenKind,
        stationId: Int,
        col: Int,
        row: Int,
        label: String,
        color: UIColor,
        at target: CGPoint,
        isActive: Bool,
        hasMoved: Bool,
        reduceMotion: Bool
    ) {
        pawnStationIds[key] = stationId
        let targetZ: CGFloat = switch kind {
        case .phantom: 32
        case .phantomGhost: 18
        case .detective, .patrol: isActive ? 26 : (hasMoved ? 6 : 12)
        }
        let targetAlpha: CGFloat = (kind == .phantomGhost) ? 0.90 : (hasMoved ? 0.76 : 1.0)
        let rimColor: UIColor = switch kind {
        case .phantom: isActive ? UIColor(hex: 0xFACC15) : UIColor(hex: 0xF0ABFC)
        case .phantomGhost: UIColor(hex: 0xF43F5E)
        case .detective, .patrol: isActive ? UIColor(hex: 0xFACC15) : UIColor(hex: 0xF8FAFC)
        }

        if let existing = pawnNodes[key], pawnKinds[key] == kind {
            if hypot(existing.position.x - target.x, existing.position.y - target.y) > 2 {
                if reduceMotion {
                    existing.position = target
                } else {
                    let hop = SKAction.move(to: target, duration: 0.24)
                    hop.timingMode = .easeInEaseOut
                    existing.run(hop)
                }
            }
            existing.zPosition = targetZ
            existing.alpha = targetAlpha

            if let sprite = existing.childNode(withName: "sprite") as? SKSpriteNode,
               let tex = PixelSpriteStore.shared.cellTexture(.pawns, col: col, row: row) {
                sprite.texture = tex
            }
            if let medallion = existing.childNode(withName: "medallion") as? SKShapeNode {
                medallion.strokeColor = rimColor
                medallion.lineWidth = (isActive || kind == .phantom) ? 3.5 : 2.7
            }
            if let groundRing = existing.childNode(withName: "groundRing") as? SKShapeNode {
                groundRing.strokeColor = isActive ? UIColor(hex: 0xFACC15) : color
                groundRing.lineWidth = isActive ? 3.2 : 2.5
            }
            if let tail = existing.childNode(withName: "tail") as? SKShapeNode {
                tail.strokeColor = rimColor
            }
            if let sonar = existing.childNode(withName: "sonar") as? SKShapeNode {
                let showSonar = isActive || kind == .phantom || kind == .phantomGhost
                sonar.isHidden = !showSonar
                sonar.strokeColor = (kind == .phantom) ? UIColor(hex: 0xF0ABFC) : ((kind == .phantomGhost) ? UIColor(hex: 0xF43F5E) : UIColor(hex: 0xFACC15))
                if showSonar && !reduceMotion && !sonar.hasActions() {
                    let pulse = SKAction.group([
                        .scale(to: 2.35, duration: 1.05),
                        .fadeOut(withDuration: 1.05)
                    ])
                    let reset = SKAction.group([.scale(to: 0.9, duration: 0), .fadeAlpha(to: 0.88, duration: 0)])
                    sonar.run(.repeatForever(.sequence([reset, pulse])))
                } else if !showSonar || reduceMotion {
                    sonar.removeAllActions()
                    sonar.setScale(1.15)
                    sonar.alpha = showSonar ? 0.55 : 0
                }
            }
            if let pill = existing.childNode(withName: "pill") as? SKShapeNode,
               let text = existing.childNode(withName: "pillText") as? SKLabelNode {
                let w = max(30, CGFloat(label.count) * 7.8 + 12)
                pill.path = CGPath(roundedRect: CGRect(x: -w / 2, y: -8.5, width: w, height: 17), cornerWidth: 5, cornerHeight: 5, transform: nil)
                pill.fillColor = color
                pill.strokeColor = isActive ? UIColor(hex: 0xFACC15) : UIColor(hex: 0x050811)
                pill.lineWidth = isActive ? 2.0 : 1.6
                text.text = label
                text.fontColor = NoirColor.badgeTextUIColor(for: color)
            }
            if let arrow = existing.childNode(withName: "turnArrow") as? SKLabelNode {
                arrow.isHidden = !isActive
                arrow.fontColor = (kind == .phantom) ? UIColor(hex: 0xF0ABFC) : UIColor(hex: 0xFACC15)
                if isActive && !reduceMotion && !arrow.hasActions() {
                    arrow.position = CGPoint(x: 0, y: 58)
                    let bob = SKAction.sequence([
                        .moveBy(x: 0, y: 6, duration: 0.42),
                        .moveBy(x: 0, y: -6, duration: 0.42)
                    ])
                    arrow.run(.repeatForever(bob))
                } else if !isActive || reduceMotion {
                    arrow.removeAllActions()
                    arrow.position = CGPoint(x: 0, y: 58)
                }
            }
            return
        }

        // Rebuild cleanly if kind changed or brand new pawn
        if let old = pawnNodes[key] { old.removeFromParent() }

        let container = SKNode()
        container.position = target
        container.zPosition = targetZ
        container.alpha = targetAlpha

        // 1. Station Ground Anchor Ring (pins exact station under the standing medallion!)
        let groundShadow = SKShapeNode(circleOfRadius: 14.5)
        groundShadow.fillColor = UIColor(hex: 0x03060C, alpha: 0.55)
        groundShadow.strokeColor = UIColor(hex: 0x03060C, alpha: 0.92)
        groundShadow.lineWidth = 4.2
        groundShadow.zPosition = 0
        container.addChild(groundShadow)

        let groundRing = SKShapeNode(circleOfRadius: 13.0)
        groundRing.name = "groundRing"
        groundRing.fillColor = color.withAlphaComponent(0.18)
        groundRing.strokeColor = isActive ? UIColor(hex: 0xFACC15) : color
        groundRing.lineWidth = isActive ? 3.2 : 2.5
        groundRing.zPosition = 1
        container.addChild(groundRing)

        // 2. Pulsing Sonar Beacon Ripple (Active Detective / Live Phantom K / Last Sighting Ghost)
        let sonar = SKShapeNode(circleOfRadius: 14.0)
        sonar.name = "sonar"
        sonar.fillColor = .clear
        sonar.strokeColor = (kind == .phantom) ? UIColor(hex: 0xF0ABFC) : ((kind == .phantomGhost) ? UIColor(hex: 0xF43F5E) : UIColor(hex: 0xFACC15))
        sonar.lineWidth = 2.6
        sonar.zPosition = 0.5
        let showSonar = isActive || kind == .phantom || kind == .phantomGhost
        sonar.isHidden = !showSonar
        if showSonar && !reduceMotion {
            let pulse = SKAction.group([
                .scale(to: 2.35, duration: 1.05),
                .fadeOut(withDuration: 1.05)
            ])
            let reset = SKAction.group([.scale(to: 0.9, duration: 0), .fadeAlpha(to: 0.88, duration: 0)])
            sonar.run(.repeatForever(.sequence([reset, pulse])))
        }
        container.addChild(sonar)

        // 3. Downward Map-Pin Pointer Stem linking medallion cleanly to station center (0, 0)
        let tailPath = CGMutablePath()
        tailPath.move(to: CGPoint(x: 0, y: 6))
        tailPath.addLine(to: CGPoint(x: -7.5, y: 19))
        tailPath.addLine(to: CGPoint(x: 7.5, y: 19))
        tailPath.closeSubpath()
        let tail = SKShapeNode(path: tailPath)
        tail.name = "tail"
        tail.fillColor = color
        tail.strokeColor = rimColor
        tail.lineWidth = 1.8
        tail.zPosition = 2
        container.addChild(tail)

        // 4. High-Contrast Cutout Shadow + Role-Shaped Backlit Medallion (Circle=Detective, Shield=Patrol, Diamond=Phantom K!)
        let medCenter = CGPoint(x: 0, y: 31)
        let shadowNode: SKShapeNode
        let medallion: SKShapeNode
        switch kind {
        case .phantom:
            shadowNode = SKShapeNode(path: makeDiamondPath(radius: 28.0))
            medallion = SKShapeNode(path: makeDiamondPath(radius: 23.5))
            medallion.fillColor = UIColor(hex: 0x2E1065, alpha: 0.96)
        case .phantomGhost:
            shadowNode = SKShapeNode(path: makeDiamondPath(radius: 25.5))
            medallion = SKShapeNode(path: makeDiamondPath(radius: 21.5).copy(dashingWithPhase: 0, lengths: [6, 4]))
            medallion.fillColor = UIColor(hex: 0x3B0764, alpha: 0.74)
        case .patrol:
            shadowNode = SKShapeNode(rectOf: CGSize(width: 45, height: 45), cornerRadius: 11)
            medallion = SKShapeNode(rectOf: CGSize(width: 38, height: 38), cornerRadius: 9)
            medallion.fillColor = UIColor(hex: 0x10213A, alpha: 0.95)
        case .detective:
            shadowNode = SKShapeNode(circleOfRadius: 23.5)
            medallion = SKShapeNode(circleOfRadius: 19.5)
            medallion.fillColor = color.withAlphaComponent(0.32).blended(over: UIColor(hex: 0x0B1120))
        }
        shadowNode.position = medCenter
        shadowNode.fillColor = UIColor(hex: 0x02050B, alpha: 0.92)
        shadowNode.strokeColor = .clear
        shadowNode.zPosition = 2.5
        container.addChild(shadowNode)

        medallion.name = "medallion"
        medallion.position = medCenter
        medallion.strokeColor = rimColor
        medallion.lineWidth = (isActive || kind == .phantom) ? 3.5 : 2.7
        medallion.zPosition = 3
        container.addChild(medallion)

        if kind == .phantom {
            let innerDiamond = SKShapeNode(path: makeDiamondPath(radius: 19.5))
            innerDiamond.position = medCenter
            innerDiamond.fillColor = .clear
            innerDiamond.strokeColor = UIColor(hex: 0xF43F5E, alpha: 0.9)
            innerDiamond.lineWidth = 1.5
            innerDiamond.zPosition = 3.2
            container.addChild(innerDiamond)
        }

        // 5. Crisp Nearest-Neighbor 16-Bit Character Sprite rising proudly inside medallion!
        if let tex = PixelSpriteStore.shared.cellTexture(.pawns, col: col, row: row) {
            let sprite = SKSpriteNode(texture: tex, size: CGSize(width: 32, height: 42))
            sprite.name = "sprite"
            sprite.position = CGPoint(x: 0, y: 33)
            sprite.alpha = (kind == .phantomGhost) ? 0.78 : 1.0
            sprite.zPosition = 4
            container.addChild(sprite)
        } else {
            let fallback = SKShapeNode(circleOfRadius: 13)
            fallback.fillColor = color
            fallback.strokeColor = .white
            fallback.lineWidth = 2
            fallback.position = medCenter
            fallback.zPosition = 4
            container.addChild(fallback)
        }

        // 6. Solid Vivid Callout Badge (`D1`, `D2`, `K`, `K·T3`, `D1✓`) at Medallion Chin!
        let pillWidth = max(30, CGFloat(label.count) * 7.8 + 12)
        let pill = SKShapeNode(rectOf: CGSize(width: pillWidth, height: 17), cornerRadius: 5)
        pill.name = "pill"
        pill.fillColor = color
        pill.strokeColor = isActive ? UIColor(hex: 0xFACC15) : UIColor(hex: 0x050811)
        pill.lineWidth = isActive ? 2.0 : 1.6
        pill.position = CGPoint(x: 0, y: 15)
        pill.zPosition = 5
        container.addChild(pill)

        let text = SKLabelNode(fontNamed: "Menlo-Bold")
        text.name = "pillText"
        text.text = label
        text.fontSize = 11.0
        text.fontColor = NoirColor.badgeTextUIColor(for: color)
        text.verticalAlignmentMode = .center
        text.position = CGPoint(x: 0, y: 15)
        text.zPosition = 6
        container.addChild(text)

        // 7. Floating Active Turn Beacon Chevron (`▼`) bobbing above active character!
        let arrow = SKLabelNode(fontNamed: "Menlo-Bold")
        arrow.name = "turnArrow"
        arrow.text = "▼"
        arrow.fontSize = 14.5
        arrow.fontColor = (kind == .phantom) ? UIColor(hex: 0xF0ABFC) : UIColor(hex: 0xFACC15)
        arrow.verticalAlignmentMode = .center
        arrow.position = CGPoint(x: 0, y: 58)
        arrow.zPosition = 7
        arrow.isHidden = !isActive
        if isActive && !reduceMotion {
            let bob = SKAction.sequence([
                .moveBy(x: 0, y: 6, duration: 0.42),
                .moveBy(x: 0, y: -6, duration: 0.42)
            ])
            arrow.run(.repeatForever(bob))
        }
        container.addChild(arrow)

        container.setScale(desiredPawnScale())
        pawnRoot.addChild(container)
        pawnNodes[key] = container
        pawnKinds[key] = kind
    }

    // MARK: - VFX: Witness Radar Ping & Subtle Noir Rain

    private func spawnCrimsonRadarPing(at point: CGPoint) {
        guard !UIAccessibility.isReduceMotionEnabled else { return }
        let color = UIColor(hex: NoirResolvedPalette.palette(for: renderedPaletteMode).alertHex)
        for i in 0..<3 {
            let ring = SKShapeNode(circleOfRadius: 12)
            ring.position = point
            ring.fillColor = .clear
            ring.strokeColor = color
            ring.lineWidth = 3.5
            vfxRoot.addChild(ring)

            let delay = SKAction.wait(forDuration: Double(i) * 0.16)
            let expand = SKAction.scale(to: 5.5, duration: 0.72)
            expand.timingMode = .easeOut
            let fade = SKAction.fadeOut(withDuration: 0.72)
            ring.run(.sequence([delay, .group([expand, fade]), .removeFromParent()]))
        }
    }

    private func setupRainStreaks() {
        rainLayer.removeAllChildren()
        for i in 0..<24 {
            let streak = SKShapeNode(rectOf: CGSize(width: 1.2, height: 22))
            streak.fillColor = UIColor(hex: 0x94A3B8, alpha: 0.14)
            streak.strokeColor = .clear
            streak.zRotation = -0.18
            let startX = CGFloat((i * 89) % 1200) - 600
            let startY = CGFloat((i * 137) % 1000) - 500
            streak.position = CGPoint(x: startX, y: startY)
            rainLayer.addChild(streak)
        }
    }

    // Camera children use screen points. Only the anchor follows the world and pawn animation.
    private struct Bubble {
        let report: GameSessionViewModel.FieldReport
        let plate: SKShapeNode
        let tail: SKShapeNode
        let width: CGFloat
    }
    private var bubbles: [Bubble] = []

    private func syncReports(_ reports: [GameSessionViewModel.FieldReport]) {
        let now = ProcessInfo.processInfo.systemUptime
        bubbles.removeAll { bubble in
            guard !reports.contains(where: { $0.id == bubble.report.id }) else { return false }
            bubble.plate.removeFromParent()
            return true
        }
        for report in reports where now - report.created < 3.4 && !bubbles.contains(where: { $0.report.id == report.id }) {
            let label = SKLabelNode(fontNamed: "HelveticaNeue-Bold")
            label.fontSize = 13
            label.text = report.text
            label.fontColor = report.dramatic ? .white : UIColor(hex: 0x102034)
            label.verticalAlignmentMode = .center
            label.zPosition = 2
            let width = label.frame.width + 22
            let plate = SKShapeNode(rectOf: CGSize(width: width, height: 30), cornerRadius: 10)
            plate.fillColor = UIColor(hex: report.dramatic ? 0x541755 : 0xFFF9E4)
            plate.strokeColor = UIColor(hex: report.dramatic ? 0xFF426B : 0x32D7CD)
            plate.lineWidth = 2
            plate.zPosition = 120
            plate.isUserInteractionEnabled = false
            let tail = SKShapeNode()
            let path = CGMutablePath()
            path.move(to: CGPoint(x: -7, y: 0))
            path.addLine(to: CGPoint(x: 0, y: -9))
            path.addLine(to: CGPoint(x: 7, y: 0))
            tail.path = path
            tail.fillColor = plate.fillColor
            tail.strokeColor = plate.strokeColor
            tail.lineWidth = 2
            tail.zPosition = 1
            plate.addChild(tail)
            plate.addChild(label)
            cam.addChild(plate)
            bubbles.append(Bubble(report: report, plate: plate, tail: tail, width: width))
        }
        layoutReports()
    }

    private func layoutReports() {
        guard !bubbles.isEmpty else { return }
        let now = ProcessInfo.processInfo.systemUptime
        bubbles.removeAll { bubble in
            guard now - bubble.report.created >= 3.4 else { return false }
            bubble.plate.removeFromParent()
            return true
        }
        var occupied: [CGRect] = []
        for bubble in bubbles.reversed() {
            let report = bubble.report
            guard let station = currentGraph?.nodesById[report.station] else { continue }
            var point = skPoint(for: station)
            if let id = report.pawn, pawnStationIds[id] == report.station, let pawn = pawnNodes[id] {
                point = pawn.position
            }
            let anchor = cam.convert(point, from: self)
            let plate = bubble.plate
            let scale = min(max(0.1, (size.width - 16) / bubble.width), min(1.12, max(0.92, desiredPawnScale() / cam.xScale)))
            plate.setScale(scale)
            let limit = max(0, (size.width - bubble.width * scale) / 2 - 8)
            let x = min(limit, max(-limit, anchor.x))
            let top = max(0, size.height / 2 - 23)
            let above = anchor.y + 58 * desiredPawnScale() / cam.xScale + 23
            let below = anchor.y - 38
            let stride = 38 * scale
            let choices = [above, above + stride, below, below - stride, above + 2 * stride, below - 2 * stride]
            plate.isHidden = true
            for y in choices {
                let pos = CGPoint(x: x, y: min(top, max(-top, y)))
                let frame = CGRect(x: x - bubble.width * scale / 2, y: pos.y - 17 * scale,
                                   width: bubble.width * scale, height: 34 * scale)
                if occupied.contains(where: { $0.intersects(frame) }) { continue }
                occupied.append(frame)
                plate.position = pos
                plate.isHidden = false
                let edge = bubble.width / 2 - 15
                let sign: CGFloat = pos.y >= anchor.y ? 1 : -1
                bubble.tail.position = CGPoint(x: min(edge, max(-edge, (anchor.x - x) / scale)), y: -14 * sign)
                bubble.tail.yScale = sign
                break
            }
            let age = now - report.created
            plate.alpha = UIAccessibility.isReduceMotionEnabled ? 1 : max(0, min(1, (3.4 - age) / 0.32))
        }
    }

    public override func didFinishUpdate() {
        layoutReports()
    }

    public override func update(_ currentTime: TimeInterval) {
        updatePawnScales()
        guard !UIAccessibility.isReduceMotionEnabled else { return }
        let dt = rainTimer == 0 ? 0.016 : min(0.05, currentTime - rainTimer)
        rainTimer = currentTime
        for drop in rainLayer.children {
            drop.position.x -= CGFloat(dt) * 75
            drop.position.y -= CGFloat(dt) * 420
            if drop.position.y < -600 {
                drop.position.y = 600
                drop.position.x = CGFloat.random(in: -620...620)
            }
        }
    }
}

// MARK: - Station Visual Node

@MainActor
private final class StationVisualNode: SKNode {
    let stationId: Int
    let variant: StationBadgeVariant
    let isHub: Bool
    private let sprite: SKSpriteNode
    private let idLabel: SKLabelNode
    private let nameBg: SKShapeNode
    private let nameLabel: SKLabelNode
    private(set) var estimatedLabelWidth: CGFloat = 56

    init(node: StationNode, variant: StationBadgeVariant, isSmallMap: Bool) {
        self.stationId = node.id
        self.variant = variant
        self.isHub = (variant == .megaTransfer || variant == .corridorDock || node.metroLines.count >= 2 || isSmallMap)

        let badgeSize: CGFloat = isHub ? 26 : 21
        let tex = PixelSpriteStore.shared.cellTexture(.stationBadges, col: variant.rawValue, row: 0)
        self.sprite = SKSpriteNode(texture: tex, color: UIColor(hex: 0x1A2234), size: CGSize(width: badgeSize, height: badgeSize))

        self.idLabel = SKLabelNode(fontNamed: "Menlo-Bold")
        self.idLabel.text = "\(node.id)"
        self.idLabel.fontSize = isSmallMap ? 11.0 : (isHub ? 9.5 : 8.5)
        self.idLabel.fontColor = UIColor(hex: 0xF8FAFC)
        self.idLabel.verticalAlignmentMode = .center
        self.idLabel.zPosition = 2

        let labelY = -(badgeSize * 0.62)
        self.nameBg = SKShapeNode(rectOf: CGSize(width: 56, height: isSmallMap ? 16 : 14), cornerRadius: 3)
        self.nameBg.fillColor = UIColor(hex: 0x0B0F1A, alpha: 0.88)
        self.nameBg.strokeColor = .clear
        self.nameBg.position = CGPoint(x: 0, y: labelY - 7)
        self.nameBg.zPosition = 2.5

        self.nameLabel = SKLabelNode(fontNamed: "AppleSDGothicNeo-Bold")
        self.nameLabel.text = node.nameKo
        self.nameLabel.fontSize = isSmallMap ? 12.0 : 10.5
        self.nameLabel.fontColor = UIColor(hex: 0xE2E8F0)
        self.nameLabel.verticalAlignmentMode = .center
        self.nameLabel.position = CGPoint(x: 0, y: labelY - 7)
        self.nameLabel.zPosition = 3

        super.init()
        addChild(sprite)
        addChild(idLabel)
        addChild(nameBg)
        addChild(nameLabel)
    }

    required init?(coder aDecoder: NSCoder) { fatalError("init(coder:) not supported") }

    func update(state: StationVisualState, displayName: String, palette: NoirResolvedPalette) {
        if let tex = PixelSpriteStore.shared.cellTexture(.stationBadges, col: variant.rawValue, row: state.rawValue) {
            sprite.texture = tex
        }
        // U8: Apply colorblind-safe LUT sprite tint harmonization!
        if palette.mode == .colorblindSafe {
            let tintHex: UInt32 = switch state {
            case .revealedAlert: palette.alertHex
            case .stagedTarget, .reachable: palette.legalHex
            case .beliefCandidate: palette.candidateHex
            case .idle: palette.corridorHex
            }
            sprite.color = UIColor(hex: tintHex)
            sprite.colorBlendFactor = (state == .idle) ? 0.14 : 0.36
        } else {
            sprite.colorBlendFactor = 0.0
        }
        nameLabel.text = displayName
        let approxW = max(38, min(104, CGFloat(displayName.count) * (nameLabel.fontSize * 0.92) + 12))
        estimatedLabelWidth = approxW
        let h: CGFloat = nameLabel.fontSize > 11 ? 16 : 14
        nameBg.path = CGPath(roundedRect: CGRect(x: -approxW / 2, y: -h / 2, width: approxW, height: h), cornerWidth: 3, cornerHeight: 3, transform: nil)
        nameLabel.fontColor = (state == .revealedAlert) ? UIColor(hex: palette.alertHex)
            : (state == .stagedTarget || state == .reachable) ? UIColor(hex: palette.legalHex)
            : UIColor(hex: 0xE2E8F0)
    }

    func setLabelVisible(_ visible: Bool) {
        nameLabel.isHidden = !visible
        nameBg.isHidden = !visible
    }
}
