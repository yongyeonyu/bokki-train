import Foundation
import BOKKICityData

public enum RuleProfile: String, Codable, Sendable { case classicDaegu, daeguCustom }
public enum MapScope: Codable, Sendable, Equatable {
    case macro
    case micro(parentZoneId: Int, microGraphId: String, remainingMicroTurns: Int, returnAnchor: Int)
}

/// Simulation inputs, not release defaults. Each variant has its own commitment and record key.
public struct TerrainTrial: Codable, Sendable, Equatable {
    public let nightStart, mountainLimit, iceDelay: Int
    public let underground, cable: TransportType
    public let exposeExpress: Bool
    public init(nightStart: Int, mountainLimit: Int, iceDelay: Int, underground: TransportType, cable: TransportType, exposeExpress: Bool) {
        self.nightStart = nightStart
        self.mountainLimit = mountainLimit
        self.iceDelay = iceDelay
        self.underground = underground
        self.cable = cable
        self.exposeExpress = exposeExpress
    }
    public var key: String {
        "terrain-v4-\(nightStart)-\(mountainLimit)-\(iceDelay)-\(underground.rawValue)-\(cable.rawValue)-\(exposeExpress)"
    }
    var valid: Bool {
        (1...24).contains(nightStart) && (1...24).contains(mountainLimit) && (0...2).contains(iceDelay)
            && underground != .corridor && cable != .corridor
    }
    public static let summits: Set<Int> = [102,104,106,108]
    public static let mountains: Set<Int> = Set(101...108)
    static let alleys: Set<Int> = [109,110,111,112]
    static let zones = [[1,4,6,7], [93,94,107,108]]
    static func zone(_ id: Int) -> Int? { zones.firstIndex { $0.contains(id) } }
    func open(_ node: Int, slot: Int) -> Bool { node != 112 || slot >= nightStart }
    public func reveals(_ node: Int, express: Bool) -> Bool {
        Self.summits.contains(node) || ([6,39,80].contains(node) && (!express || exposeExpress))
    }
    func delay(_ cmd: PoliceMoveCommand, from: Int) -> Int {
        if Self.alleys.contains(cmd.toNode) { return 1 }
        guard Self.mountains.contains(cmd.toNode) else { return 0 }
        if (cmd.toNode == 108 && from == 94) || (cmd.toNode == 102 && from == 98) { return 0 }
        return Self.mountains.contains(from) ? iceDelay : 1
    }
    /// Non-geographic prototype. Keep elevated platforms distinct from the ground market.
    public func graph(from base: CityGraph) throws -> CityGraph {
        guard valid, base.pack.nodes.count == 100, base.nodesById[100] != nil else { throw RuleError.invalidPhase }
        let elevated = Set(base.pack.nodes.filter { $0.metroLines.contains("L3") && ![2,3].contains($0.id) }.map(\.id))
        var edges = base.pack.edges.filter { edge in
            edge.transport != .subway || edge.line == "L3" || (!elevated.contains(edge.from) && !elevated.contains(edge.to))
        }
        // The classic graph represents only fast subway hops. Restore intermediate platforms
        // while retaining surface exits and the Sincheon corridor.
        let l3 = [73,72,71,70,69,68,67,66,65,64,63,11,8,2,9,3,10,75,76,77,78,79,80,81,82,83]
        guard elevated.union([2,3]) == Set(l3) else { throw RuleError.invalidPhase }
        for (a,b) in zip(l3,l3.dropFirst()) where !edges.contains(where: {
            $0.line == "L3" && Set([$0.from,$0.to]) == [a,b]
        }) {
            edges.append(.init(from:a,to:b,transport:.subway,line:"L3"))
        }
        var nodes = base.pack.nodes
        func link(_ a: Int, _ b: Int, _ t: TransportType) { edges.append(.init(from:a,to:b,transport:t)) }
        // Shadow-only passages plus a paid shortcut across the underground concourse.
        link(1,6,.corridor)
        link(6,4,.corridor)
        link(4,7,underground)
        for (i,entry) in [98,46,100,94].enumerated() {
            let n = 101 + i * 2
            link(entry,n,.taxi)
            link([97,45,98,93][i],n,.taxi)
            link(n,n+1,.taxi)
            if i == 0 || i == 3 { link(entry,n+1,cable) }
        }
        for (i, endpoints) in [[4,5],[7,97],[1,6],[2,95]].enumerated() {
            for endpoint in endpoints { link(endpoint,109+i,.taxi) }
        }
        let names = ["앞산","앞산 정상","와룡산","와룡산 정상","대덕산","대덕산 정상","팔공산","팔공산 정상","근대골목","김광석길","약전골목","서문 야시장"]
        for (i,name) in names.enumerated() {
            let id = i+101
            nodes.append(.init(id:id,nameKo:name,nameEn:"Trial \(id)",x:i,y:0,zone:"trial",metroLines:[],
                               availableTransports:Array(Set(edges.filter { $0.from == id || $0.to == id }.map(\.transport))).sorted { $0.rawValue < $1.rawValue }))
        }
        for (index,node) in base.pack.nodes.enumerated() {
            let modes = Set(edges.filter { $0.from == node.id || $0.to == node.id }.map(\.transport))
            guard !modes.isEmpty else { throw RuleError.invalidPhase }
            nodes[index] = StationNode(id:node.id,nameKo:node.nameKo,nameEn:node.nameEn,x:node.x,y:node.y,
                zone:node.zone,metroLines:node.metroLines,availableTransports:modes.sorted { $0.rawValue < $1.rawValue },
                landmarkId:node.landmarkId)
        }
        let p = base.pack
        return CityGraph(pack:.init(cityId:p.cityId,version:key,nameKo:p.nameKo,nameEn:p.nameEn,
            canvasWidth:p.canvasWidth,canvasHeight:p.canvasHeight,revealSlots:p.revealSlots,maxSlots:p.maxSlots,
            corridorNameKo:p.corridorNameKo,corridorNameEn:p.corridorNameEn,startCardPool:p.startCardPool,nodes:nodes,edges:edges))
    }

    public func microGraph(zone: Int) -> CityGraph {
        let nodes = (1...8).map { StationNode(id:$0,nameKo:"블록 \($0)",nameEn:"Block \($0)",x:$0,y:0,zone:"micro",metroLines:[],availableTransports:[.taxi]) }
        var edges = (1...8).map { TransitEdge(from:$0,to:$0%8+1,transport:.taxi) }
        edges.append(.init(from:1,to:5,transport:zone == 0 ? underground : cable))
        if zone == 0 {
            edges.append(.init(from:3,to:7,transport:.corridor))
        }
        return CityGraph(pack:.init(cityId:zone == 0 ? "dongseongro-8" : "palgong-8",version:"micro-" + key,
            nameKo:"구역",nameEn:"Block",canvasWidth:8,canvasHeight:1,revealSlots:zone == 0 ? [3] : [2,3],maxSlots:3,
            corridorNameKo:"지하",corridorNameEn:"Tunnel",startCardPool:Array(1...8),nodes:nodes,edges:edges))
    }
}

public struct PendingEntry: Codable, Equatable, Sendable {
    public let move: PoliceMoveCommand
    public var remaining: Int
}
public struct EncounterPath: Codable, Equatable, Sendable {
    public let slot: Int
    public let graphId: String
    public let steps: [MrXStepRecord]
}
public struct Encounter: Codable, Equatable, Sendable {
    enum Resume: Codable, Equatable, Sendable {
        case fixed(Int), flexible([Int], hadMove: Bool)
    }
    var resume: Resume?
    public let officer: Int
    public var board: PublicGameState
    var hidden: SecretMrXState
}
extension PublicGameState {
    public var ruleProfile: RuleProfile { terrain == nil ? .classicDaegu : .daeguCustom }
    public var standingsKey: String { "\(ruleProfile.rawValue)/\(rulesHash)/\(policeUnits.count)-\(policeUnits.filter { $0.role == .bobby }.count)/\(turnOrder.rawValue)" }
}
extension GameConfig {
    public static func daeguCustom(terrain: TerrainTrial, seed: UInt64, order: DetectiveTurnOrder = .fixed1983) -> GameConfig {
        var config = competitiveFourDetective(turnOrder:order, seed:seed)
        config.terrain = terrain
        return config
    }
    public var ruleProfile: RuleProfile { terrain == nil ? .classicDaegu : .daeguCustom }
}
extension FullGameState {
    public var activeScope: MapScope {
        guard let child = encounter, let zone = TerrainTrial.zone(secret.currentNode) else { return .macro }
        return .micro(parentZoneId:zone == 0 ? 6 : 94,microGraphId:child.board.cityId,
                      remainingMicroTurns:child.board.maxSlots-child.board.slot,returnAnchor:secret.currentNode)
    }
}

extension TerrainTrial {
    static func downhill(from: Int, to: Int) -> Bool {
        !mountains.contains(to) || (summits.contains(from) && !summits.contains(to))
    }
}

extension Classic1983RuleSet {
    static func makeEncounter(_ terrain: TerrainTrial, zone: Int, officer: Int, state: FullGameState, restoring identity: Encounter? = nil) throws -> Encounter? {
        let graph = terrain.microGraph(zone: zone)
        let seed = state.secret.seed &+ UInt64(state.pub.slot) &* 101 &+ UInt64(officer)
        let config = GameConfig(matchId: identity?.board.matchId ?? UUID().uuidString,
                                detectiveCount: 1, bobbyCount: 0, turnOrder: .fixed1983, seed: seed,
                                commitmentNonceHex: identity?.hidden.commitmentNonceHex)
        var child = try newGame(graph:graph,config:config)
        let parent = state.pub.policeUnits[officer]
        child.pub.policeUnits[0] = PoliceUnit(id:parent.id,index:0,role:parent.role,node:child.pub.policeUnits[0].node,wallet:child.pub.policeUnits[0].wallet)
        // The micro board owns its freshly dealt tickets, transfers and burn counters.
        if legalMrXMoves(graph:graph,state:child).isEmpty { return nil }
        return Encounter(officer:officer,board:child.pub,hidden:child.secret)
    }

    /// Child turns use the same legal-move and commit functions. Only the judge owns both boards.
    public static func scopedBoard(_ state: FullGameState) -> FullGameState {
        guard let c = state.encounter else { return state }
        return FullGameState(pub:c.board,secret:c.hidden)
    }

    public enum ScopeMove: Sendable { case police(PoliceMoveCommand), phantom(MrXMoveCommand) }

    public static func applyEncounter(_ move: ScopeMove, state: FullGameState, macro: CityGraph) throws -> FullGameState {
        guard var c = state.encounter, let terrain = state.pub.terrain,
              let zone = TerrainTrial.zone(state.secret.currentNode) else { throw RuleError.invalidPhase }
        let graph = terrain.microGraph(zone:zone)
        let child = scopedBoard(state)
        let result: FullGameState
        switch move {
        case .police(let cmd): result = try applyPoliceMove(graph:graph,state:child,command:cmd)
        case .phantom(let cmd): result = try applyMrXMove(graph:graph,state:child,command:cmd)
        }
        var next = state
        if case .finished(let winner) = result.pub.phase {
            next.encounter = nil
            var paths = next.encounterPaths ?? []
            paths.append(.init(slot:state.pub.slot, graphId:c.board.cityId, steps:result.secret.trajectory))
            next.encounterPaths = paths
            if winner == .detectivesCaptured || winner == .detectivesSurroundedMrX {
                next.pub.phase = result.pub.phase
            } else if let resume = c.resume {
                switch resume {
                case .fixed(let index):
                    return advanceToNextPoliceOrEndRound(graph:macro,state:next,startingIndex:index)
                case .flexible(let remaining,let moved):
                    return advanceFlexiblePoliceRound(graph:macro,state:next,unmovedUnitIndices:remaining,hadAnyMoveThisRound:moved)
                }
            } else if case .policeTurn(let i) = next.pub.phase {
                return advanceToNextPoliceOrEndRound(graph:macro,state:next,startingIndex:i)
            } else if case .policeFlexibleTurn(let remaining) = next.pub.phase {
                return advanceFlexiblePoliceRound(graph:macro,state:next,unmovedUnitIndices:remaining,hadAnyMoveThisRound:true)
            } else if (next.pub.phase == .mrXTurn || next.pub.phase == .mrXDoubleMoveSecondStep) && legalMrXMoves(graph:macro,state:next).isEmpty {
                next.pub.phase = .finished(winner:.detectivesSurroundedMrX)
            }
        } else {
            c.board = result.pub
            c.hidden = result.secret
            next.encounter = c
        }
        return next
    }
}
