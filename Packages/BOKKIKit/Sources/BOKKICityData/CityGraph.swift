import Foundation

public enum TransportType: String, Codable, Sendable, CaseIterable, Hashable {
    case taxi
    case bus
    case subway
    case corridor // Black-ticket only secret corridor (e.g., Sincheon Expressway, Thames Ferry)
}

public enum TicketType: String, Codable, Sendable, CaseIterable, Hashable {
    case taxi
    case bus
    case subway
    case black
}

public struct StationNode: Codable, Sendable, Hashable, Identifiable {
    public let id: Int
    public let nameKo: String
    public let nameEn: String
    public let x: Int
    public let y: Int
    public let zone: String
    public let metroLines: [String]
    public let availableTransports: [TransportType]
    public let landmarkId: String?

    public init(
        id: Int,
        nameKo: String,
        nameEn: String,
        x: Int,
        y: Int,
        zone: String,
        metroLines: [String],
        availableTransports: [TransportType],
        landmarkId: String? = nil
    ) {
        self.id = id
        self.nameKo = nameKo
        self.nameEn = nameEn
        self.x = x
        self.y = y
        self.zone = zone
        self.metroLines = metroLines
        self.availableTransports = availableTransports
        self.landmarkId = landmarkId
    }
}

public struct TransitEdge: Codable, Sendable, Hashable {
    public let from: Int
    public let to: Int
    public let transport: TransportType
    public let line: String?

    public init(from: Int, to: Int, transport: TransportType, line: String? = nil) {
        self.from = from
        self.to = to
        self.transport = transport
        self.line = line
    }
}

public struct CityPack: Codable, Sendable, Hashable {
    public let cityId: String
    public let version: String
    public let nameKo: String
    public let nameEn: String
    public let canvasWidth: Int
    public let canvasHeight: Int
    public let revealSlots: [Int]
    public let maxSlots: Int
    public let corridorNameKo: String
    public let corridorNameEn: String
    public let startCardPool: [Int]
    public let nodes: [StationNode]
    public let edges: [TransitEdge]

    public init(
        cityId: String,
        version: String,
        nameKo: String,
        nameEn: String,
        canvasWidth: Int,
        canvasHeight: Int,
        revealSlots: [Int],
        maxSlots: Int,
        corridorNameKo: String,
        corridorNameEn: String,
        startCardPool: [Int],
        nodes: [StationNode],
        edges: [TransitEdge]
    ) {
        self.cityId = cityId
        self.version = version
        self.nameKo = nameKo
        self.nameEn = nameEn
        self.canvasWidth = canvasWidth
        self.canvasHeight = canvasHeight
        self.revealSlots = revealSlots
        self.maxSlots = maxSlots
        self.corridorNameKo = corridorNameKo
        self.corridorNameEn = corridorNameEn
        self.startCardPool = startCardPool
        self.nodes = nodes
        self.edges = edges
    }
}

/// Fast indexed graph derived automatically from `CityPack.edges` (zero manual badge drift).
public struct CityGraph: Sendable {
    public let pack: CityPack
    public let nodesById: [Int: StationNode]
    public let revealSlotSet: Set<Int>
    private let adjacency: [Int: [TransportType: Set<Int>]]
    private let derivedBadges: [Int: Set<TransportType>]

    public init(pack: CityPack) {
        self.pack = pack
        self.revealSlotSet = Set(pack.revealSlots)
        var nMap: [Int: StationNode] = [:]
        nMap.reserveCapacity(pack.nodes.count)
        for node in pack.nodes {
            nMap[node.id] = node
        }
        self.nodesById = nMap

        var adj: [Int: [TransportType: Set<Int>]] = [:]
        var badges: [Int: Set<TransportType>] = [:]
        for node in pack.nodes {
            adj[node.id] = [:]
            badges[node.id] = []
        }
        for edge in pack.edges {
            adj[edge.from, default: [:]][edge.transport, default: []].insert(edge.to)
            adj[edge.to, default: [:]][edge.transport, default: []].insert(edge.from)
            badges[edge.from, default: []].insert(edge.transport)
            badges[edge.to, default: []].insert(edge.transport)
        }
        self.adjacency = adj
        self.derivedBadges = badges
    }

    public func neighbors(of nodeId: Int, via transport: TransportType) -> Set<Int> {
        adjacency[nodeId]?[transport] ?? []
    }

    /// Returns neighbors filtered by active subway lines (`ISSUE-018`: supports `.removeSubwayLine` blackout mutations!).
    public func neighbors(
        of nodeId: Int,
        via transport: TransportType,
        excludingSubwayLines disabledLines: Set<String>
    ) -> Set<Int> {
        if transport != .subway || disabledLines.isEmpty {
            return neighbors(of: nodeId, via: transport)
        }
        var allowed = Set<Int>()
        for edge in pack.edges where edge.transport == .subway {
            if let line = edge.line, disabledLines.contains(line) { continue }
            if edge.from == nodeId { allowed.insert(edge.to) }
            else if edge.to == nodeId { allowed.insert(edge.from) }
        }
        return allowed
    }

    public var allSubwayLines: Set<String> {
        Set(pack.edges.compactMap { $0.transport == .subway ? $0.line : nil })
    }

    /// All reachable nodes from `nodeId` using any ticket type (Black ticket allows taxi/bus/subway/corridor).
    public func neighbors(of nodeId: Int, viaTicket ticket: TicketType) -> Set<Int> {
        switch ticket {
        case .taxi: return neighbors(of: nodeId, via: .taxi)
        case .bus: return neighbors(of: nodeId, via: .bus)
        case .subway: return neighbors(of: nodeId, via: .subway)
        case .black:
            var union = Set<Int>()
            for t in TransportType.allCases {
                union.formUnion(neighbors(of: nodeId, via: t))
            }
            return union
        }
    }

    /// Edge-derived transport badges for a station (immune to stale JSON metadata).
    public func derivedTransports(for nodeId: Int) -> Set<TransportType> {
        derivedBadges[nodeId] ?? []
    }

    public func allNodeIds() -> [Int] {
        pack.nodes.map(\.id).sorted()
    }

    /// Shortest hop distance using standard police-accessible transports (taxi/bus/subway).
    public func shortestHopDistance(from source: Int, to target: Int, includeCorridor: Bool = false) -> Int? {
        if source == target { return 0 }
        var visited: Set<Int> = [source]
        var queue: [(Int, Int)] = [(source, 0)]
        var head = 0
        let transports: [TransportType] = includeCorridor ? TransportType.allCases : [.taxi, .bus, .subway]

        while head < queue.count {
            let (curr, d) = queue[head]
            head += 1
            for t in transports {
                for next in neighbors(of: curr, via: t) where !visited.contains(next) {
                    if next == target { return d + 1 }
                    visited.insert(next)
                    queue.append((next, d + 1))
                }
            }
        }
        return nil
    }

    /// Computes shortest hop distances from multiple sources simultaneously (for Zone of Control / AI / HMM).
    public func multiSourceHopDistances(from sources: Set<Int>, includeCorridor: Bool = false) -> [Int: Int] {
        var dist: [Int: Int] = [:]
        var queue: [Int] = []
        queue.reserveCapacity(pack.nodes.count)
        for s in sources {
            dist[s] = 0
            queue.append(s)
        }
        var head = 0
        let transports: [TransportType] = includeCorridor ? TransportType.allCases : [.taxi, .bus, .subway]
        while head < queue.count {
            let u = queue[head]
            head += 1
            let du = dist[u]!
            for t in transports {
                for v in neighbors(of: u, via: t) where dist[v] == nil {
                    dist[v] = du + 1
                    queue.append(v)
                }
            }
        }
        return dist
    }

    /// Loads bundled Daegu v2 (100-node) CityPack.
    public static func loadBundledDaegu() throws -> CityGraph {
        guard let url = Bundle.module.url(forResource: "daegu-v2", withExtension: "json") else {
            throw CityPackError.missingBundledResource("daegu-v2.json")
        }
        let data = try Data(contentsOf: url)
        let pack = try JSONDecoder().decode(CityPack.self, from: data)
        return CityGraph(pack: pack)
    }
}

public enum CityPackError: Error, Sendable, Equatable {
    case missingBundledResource(String)
}
