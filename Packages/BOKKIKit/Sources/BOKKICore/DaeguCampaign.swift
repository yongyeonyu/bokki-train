import BOKKICityData

public enum DaeguCampaignStage: Int, CaseIterable, Sendable {
    case tutorial = 1, downtown, night, citywide, lastTrain

    public var stations: Int { [12, 28, 52, 100, 100][rawValue - 1] }
    public var slots: Int { [6, 12, 18, 24, 20][rawValue - 1] }
    public var detectives: Int { [2, 3, 4, 4, 4][rawValue - 1] }

    public func makeGraph() throws -> CityGraph {
        if self == .tutorial { return Case0TutorialScenario.makeGraph() }
        let full = try CityGraph.loadBundledDaegu()
        if self == .citywide { return full }
        let p = full.pack
        let reveals: [Int]
        switch self {
        case .downtown: reveals = [3, 7, 11]
        case .night: reveals = [3, 8, 13, 18]
        case .lastTrain: reveals = [3, 7, 11, 15, 19]
        default: throw RuleError.invalidPhase
        }

        // Grow only across regular routes so every station is reachable by police.
        guard let center = p.nodes.first(where: { $0.nameKo == "반월당" }) else { throw RuleError.invalidPhase }
        var ids: Set<Int> = [center.id]
        if self == .lastTrain { ids = Set(full.allNodeIds()) }
        let corridor = Set(p.edges.filter { $0.transport == .corridor }.flatMap { [$0.from, $0.to] })
        func rank(_ n: StationNode) -> (Int, Int, Int) {
            let dx = n.x - center.x, dy = n.y - center.y
            let priority = n.zone == "중구" || (self == .night && (n.zone == "수성구" || corridor.contains(n.id) || n.nameKo == "신천"))
            return (priority ? 0 : 1, dx * dx + dy * dy, n.id)
        }
        while ids.count < stations {
            var frontier = Set<Int>()
            for edge in p.edges where edge.transport != .corridor {
                if ids.contains(edge.from) { frontier.insert(edge.to) }
                if ids.contains(edge.to) { frontier.insert(edge.from) }
            }
            guard let next = frontier.subtracting(ids).compactMap({ full.nodesById[$0] })
                .min(by: { rank($0) < rank($1) }) else { throw RuleError.invalidPhase }
            ids.insert(next.id)
        }
        let edges = p.edges.filter { ids.contains($0.from) && ids.contains($0.to) }
        let nodes = p.nodes.filter { ids.contains($0.id) }.map { n in
            let modes = Set(edges.filter { $0.from == n.id || $0.to == n.id }.map(\.transport))
            return StationNode(id: n.id, nameKo: n.nameKo, nameEn: n.nameEn, x: n.x, y: n.y,
                zone: n.zone, metroLines: n.metroLines, availableTransports: n.availableTransports.filter(modes.contains),
                landmarkId: n.landmarkId)
        }
        let pool = p.startCardPool.filter(ids.contains)
        return CityGraph(pack: CityPack(cityId: "kr-daegu-stage-\(rawValue)", version: p.version,
            nameKo: p.nameKo, nameEn: p.nameEn, canvasWidth: p.canvasWidth, canvasHeight: p.canvasHeight,
            revealSlots: reveals, maxSlots: slots, corridorNameKo: p.corridorNameKo, corridorNameEn: p.corridorNameEn,
            startCardPool: pool.count > detectives ? pool : nodes.map(\.id), nodes: nodes, edges: edges))
    }

    public func start(seed: UInt64 = GameConfig.randomOperationalSeed()) throws -> (CityGraph, FullGameState) {
        let graph = try makeGraph()
        if self == .tutorial { return (graph, Case0TutorialScenario.makeInitialState(graph: graph)) }
        var state = try Classic1983RuleSet.newGame(graph: graph, config: GameConfig(detectiveCount: detectives, seed: seed))
        if self != .citywide { state.pub.investigation = InvestigationRules() }
        if self == .lastTrain {
            let gates = graph.pack.nodes.filter { ["동대구역", "서대구역"].contains($0.nameKo) }.map(\.id)
            guard gates.count == 2 else { throw RuleError.invalidPhase }
            state.pub.gateNodes = gates
            state.pub.escapeGateOpenSlot = 12
        }
        return (graph, state)
    }
}

public enum InvestigationAction: Sendable { case canvass, checkpoint }

public struct InvestigationRules: Codable, Equatable, Sendable {
    public enum Event: Codable, Equatable, Sendable {
        case canvass(slot: Int, origin: Int, detectedWithin2Hops: Bool)
        case checkpoint(slot: Int, origin: Int)
        case alarm(slot: Int, node: Int)
    }
    public private(set) var canvasses = 2
    public private(set) var checkpoints = 2
    public private(set) var expiresAfter: [Int: Int] = [:]
    public private(set) var radioLog: [Event] = []

    public static func perform(_ action: InvestigationAction, unit: Int, graph: CityGraph, state: inout FullGameState) throws {
        guard var rules = state.pub.investigation,
              Classic1983RuleSet.movablePoliceUnitIndices(graph: graph, state: state.pub).contains(unit),
              state.pub.policeUnits[unit].role == .detective else { throw RuleError.invalidPhase }
        let origin = state.pub.policeUnits[unit].node, slot = state.pub.slot
        switch action {
        case .canvass:
            guard rules.canvasses > 0 else { throw RuleError.invalidPhase }
            let distance = graph.shortestHopDistance(from: origin, to: state.secret.currentNode, includeCorridor: true)
            rules.canvasses -= 1
            rules.radioLog.append(.canvass(slot: slot, origin: origin, detectedWithin2Hops: (distance ?? .max) <= 2))
        case .checkpoint:
            guard rules.checkpoints > 0, rules.expiresAfter[origin] == nil else { throw RuleError.invalidPhase }
            rules.checkpoints -= 1
            rules.expiresAfter[origin] = slot + 2
            rules.radioLog.append(.checkpoint(slot: slot, origin: origin))
        }
        state.pub.investigation = rules
    }

    mutating func enter(_ node: Int, slot: Int) -> Bool {
        let alarm = (expiresAfter[node] ?? -1) >= slot
        expiresAfter = expiresAfter.filter { $0.value > slot }
        if alarm { radioLog.append(.alarm(slot: slot, node: node)) }
        return alarm
    }
}
