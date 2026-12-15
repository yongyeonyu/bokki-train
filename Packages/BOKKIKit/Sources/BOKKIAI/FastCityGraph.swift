import Foundation
import BOKKICityData
import BOKKICore

/// Stack-allocated 256-bit set for zero-allocation node bitmask operations (supports up to 255 stations: Daegu 100 & Seoul 199).
public struct NodeBitSet256: Sendable, Equatable, Hashable {
    public var w0: UInt64 = 0
    public var w1: UInt64 = 0
    public var w2: UInt64 = 0
    public var w3: UInt64 = 0

    public static let empty = NodeBitSet256()

    public init() {}

    @inline(__always)
    public mutating func insert(_ id: Int) {
        guard id >= 0 && id < 256 else { return }
        let bit = UInt64(1) &<< (id & 63)
        switch id >> 6 {
        case 0: w0 |= bit
        case 1: w1 |= bit
        case 2: w2 |= bit
        default: w3 |= bit
        }
    }

    @inline(__always)
    public mutating func remove(_ id: Int) {
        guard id >= 0 && id < 256 else { return }
        let mask = ~(UInt64(1) &<< (id & 63))
        switch id >> 6 {
        case 0: w0 &= mask
        case 1: w1 &= mask
        case 2: w2 &= mask
        default: w3 &= mask
        }
    }

    @inline(__always)
    public func contains(_ id: Int) -> Bool {
        guard id >= 0 && id < 256 else { return false }
        let bit = UInt64(1) &<< (id & 63)
        switch id >> 6 {
        case 0: return (w0 & bit) != 0
        case 1: return (w1 & bit) != 0
        case 2: return (w2 & bit) != 0
        default: return (w3 & bit) != 0
        }
    }

    @inline(__always)
    public var count: Int {
        w0.nonzeroBitCount + w1.nonzeroBitCount + w2.nonzeroBitCount + w3.nonzeroBitCount
    }

    @inline(__always)
    public var isEmpty: Bool {
        (w0 | w1 | w2 | w3) == 0
    }

    @inline(__always)
    public func union(_ other: NodeBitSet256) -> NodeBitSet256 {
        var r = NodeBitSet256()
        r.w0 = w0 | other.w0
        r.w1 = w1 | other.w1
        r.w2 = w2 | other.w2
        r.w3 = w3 | other.w3
        return r
    }

    @inline(__always)
    public func subtracting(_ other: NodeBitSet256) -> NodeBitSet256 {
        var r = NodeBitSet256()
        r.w0 = w0 & ~other.w0
        r.w1 = w1 & ~other.w1
        r.w2 = w2 & ~other.w2
        r.w3 = w3 & ~other.w3
        return r
    }

    @inline(__always)
    public func intersection(_ other: NodeBitSet256) -> NodeBitSet256 {
        var r = NodeBitSet256()
        r.w0 = w0 & other.w0
        r.w1 = w1 & other.w1
        r.w2 = w2 & other.w2
        r.w3 = w3 & other.w3
        return r
    }

    @inline(__always)
    public func forEach(_ body: (Int) -> Void) {
        var x = w0
        while x != 0 {
            body(x.trailingZeroBitCount)
            x &= x &- 1
        }
        x = w1
        while x != 0 {
            body(64 + x.trailingZeroBitCount)
            x &= x &- 1
        }
        x = w2
        while x != 0 {
            body(128 + x.trailingZeroBitCount)
            x &= x &- 1
        }
        x = w3
        while x != 0 {
            body(192 + x.trailingZeroBitCount)
            x &= x &- 1
        }
    }
}

/// L1-cache-resident precomputed graph accelerator (~40 KB for 100 nodes).
/// Supports arbitrary external station IDs (up to 256 stations) via automatic dense remapping (`ISSUE-024`)
/// while preserving zero-overhead identity indexing for standard `0..<256` maps (Daegu 100, Seoul 199).
public struct FastCityGraph: Sendable {
    public let graph: CityGraph
    public let maxNodeId: Int
    public let strideSize: Int
    public let usesDenseRemapping: Bool
    private let idToDense: [Int: Int]
    private let denseToId: [Int]

    /// Indexed by `denseIdx * 4 + transportIndex` (0=taxi, 1=bus, 2=subway, 3=corridor)
    private let transportMasks: [NodeBitSet256]
    /// Indexed by `denseIdx * 4 + ticketIndex` (0=taxi, 1=bus, 2=subway, 3=black)
    private let ticketMasks: [NodeBitSet256]
    /// Flattened APSP table `[u * strideSize + v]` for police transports (taxi/bus/subway)
    private let apspPolice: [UInt8]
    /// Normalized hub centrality score [0, 1] indexed by dense index
    public let hubScore: [Float]
    /// Nodes with ONLY taxi edges (dense indices)
    public let taxiOnlyMask: NodeBitSet256
    /// Nodes touching the secret corridor (dense indices)
    public let corridorMask: NodeBitSet256
    /// Start card pool bitset (dense indices)
    public let startPoolMask: NodeBitSet256

    public init(graph: CityGraph) {
        self.graph = graph
        let sortedNodes = graph.pack.nodes.sorted { $0.id < $1.id }.prefix(256)
        let minId = sortedNodes.first?.id ?? 0
        let maxId = sortedNodes.last?.id ?? 0
        let identitySafe = (minId >= 0 && maxId < 256)
        self.usesDenseRemapping = !identitySafe

        var toDense: [Int: Int] = [:]
        toDense.reserveCapacity(sortedNodes.count)
        let stride: Int
        var toId: [Int]
        if identitySafe {
            stride = maxId + 1
            toId = Array(0..<stride)
            for node in sortedNodes {
                toDense[node.id] = node.id
            }
        } else {
            stride = sortedNodes.count
            toId = []
            toId.reserveCapacity(stride)
            for (idx, node) in sortedNodes.enumerated() {
                toDense[node.id] = idx
                toId.append(node.id)
            }
        }

        self.maxNodeId = maxId
        self.strideSize = max(1, stride)
        self.idToDense = toDense
        self.denseToId = toId

        var tMasks = Array(repeating: NodeBitSet256.empty, count: self.strideSize * 4)
        var kMasks = Array(repeating: NodeBitSet256.empty, count: self.strideSize * 4)
        var taxiOnly = NodeBitSet256.empty
        var corrMask = NodeBitSet256.empty
        var startMask = NodeBitSet256.empty

        for s in graph.pack.startCardPool {
            if let ds = toDense[s] { startMask.insert(ds) }
        }

        for node in sortedNodes {
            guard let id = toDense[node.id] else { continue }
            var tmTaxi = NodeBitSet256.empty
            var tmBus = NodeBitSet256.empty
            var tmSub = NodeBitSet256.empty
            var tmCorr = NodeBitSet256.empty

            for nb in graph.neighbors(of: node.id, via: .taxi) { if let d = toDense[nb] { tmTaxi.insert(d) } }
            for nb in graph.neighbors(of: node.id, via: .bus) { if let d = toDense[nb] { tmBus.insert(d) } }
            for nb in graph.neighbors(of: node.id, via: .subway) { if let d = toDense[nb] { tmSub.insert(d) } }
            for nb in graph.neighbors(of: node.id, via: .corridor) { if let d = toDense[nb] { tmCorr.insert(d) } }

            tMasks[id * 4 + 0] = tmTaxi
            tMasks[id * 4 + 1] = tmBus
            tMasks[id * 4 + 2] = tmSub
            tMasks[id * 4 + 3] = tmCorr

            kMasks[id * 4 + 0] = tmTaxi
            kMasks[id * 4 + 1] = tmBus
            kMasks[id * 4 + 2] = tmSub
            kMasks[id * 4 + 3] = tmTaxi.union(tmBus).union(tmSub).union(tmCorr)

            if tmBus.isEmpty && tmSub.isEmpty {
                taxiOnly.insert(id)
            }
            if !tmCorr.isEmpty {
                corrMask.insert(id)
            }
        }

        // Precompute exact All-Pairs Shortest Paths (police transports) via fast bitset BFS
        let sz = self.strideSize
        var apsp = Array(repeating: UInt8(255), count: sz * sz)
        var policeAdj = Array(repeating: NodeBitSet256.empty, count: sz)
        for node in sortedNodes {
            guard let id = toDense[node.id] else { continue }
            policeAdj[id] = tMasks[id * 4 + 0].union(tMasks[id * 4 + 1]).union(tMasks[id * 4 + 2])
        }

        var betweenness = Array(repeating: Double(0), count: sz)
        let denseNodeIds = sortedNodes.compactMap { toDense[$0.id] }

        for s in denseNodeIds {
            var dist = Array(repeating: Int(-1), count: sz)
            var sigma = Array(repeating: Double(0), count: sz)
            var preds: [[Int]] = Array(repeating: [], count: sz)
            var stack: [Int] = []
            stack.reserveCapacity(denseNodeIds.count)

            dist[s] = 0
            sigma[s] = 1.0
            var queue: [Int] = [s]
            var head = 0

            while head < queue.count {
                let v = queue[head]
                head += 1
                stack.append(v)
                apsp[s * sz + v] = UInt8(min(254, dist[v]))
                let nextDist = dist[v] + 1
                policeAdj[v].forEach { w in
                    if dist[w] < 0 {
                        dist[w] = nextDist
                        queue.append(w)
                    }
                    if dist[w] == nextDist {
                        sigma[w] += sigma[v]
                        preds[w].append(v)
                    }
                }
            }

            // Brandes accumulation
            var delta = Array(repeating: Double(0), count: sz)
            while let w = stack.popLast() {
                let coeff = (1.0 + delta[w]) / max(1.0, sigma[w])
                for v in preds[w] {
                    delta[v] += sigma[v] * coeff
                }
                if w != s {
                    betweenness[w] += delta[w]
                }
            }
        }

        let maxBet = betweenness.max() ?? 1.0
        var hubs = Array(repeating: Float(0), count: sz)
        for node in sortedNodes {
            guard let id = toDense[node.id] else { continue }
            let normBet = maxBet > 0 ? Float(betweenness[id] / maxBet) : 0
            let subBonus: Float = tMasks[id * 4 + 2].isEmpty ? 0 : 0.25
            let busBonus: Float = tMasks[id * 4 + 1].isEmpty ? 0 : 0.08
            hubs[id] = min(1.0, normBet * 0.75 + subBonus + busBonus)
        }

        self.transportMasks = tMasks
        self.ticketMasks = kMasks
        self.apspPolice = apsp
        self.hubScore = hubs
        self.taxiOnlyMask = taxiOnly
        self.corridorMask = corrMask
        self.startPoolMask = startMask
    }

    @inline(__always)
    public func denseIndex(for nodeId: Int) -> Int? {
        if !usesDenseRemapping {
            return (nodeId >= 0 && nodeId < strideSize) ? nodeId : nil
        }
        return idToDense[nodeId]
    }

    @inline(__always)
    public func externalNodeId(forDense denseIdx: Int) -> Int {
        guard denseIdx >= 0 && denseIdx < denseToId.count else { return -1 }
        return denseToId[denseIdx]
    }

    public func externalNeighbors(of nodeId: Int, via transport: TransportType) -> Set<Int> {
        var out = Set<Int>()
        neighborsMask(of: nodeId, via: transport).forEach { out.insert(externalNodeId(forDense: $0)) }
        return out
    }

    @inline(__always)
    public func neighborsMask(of nodeId: Int, via transport: TransportType) -> NodeBitSet256 {
        guard let idx = denseIndex(for: nodeId) else { return .empty }
        let offset: Int
        switch transport {
        case .taxi: offset = 0
        case .bus: offset = 1
        case .subway: offset = 2
        case .corridor: offset = 3
        }
        return transportMasks[idx * 4 + offset]
    }

    @inline(__always)
    public func neighborsMask(of nodeId: Int, viaTicket ticket: TicketType) -> NodeBitSet256 {
        guard let idx = denseIndex(for: nodeId) else { return .empty }
        let offset: Int
        switch ticket {
        case .taxi: offset = 0
        case .bus: offset = 1
        case .subway: offset = 2
        case .black: offset = 3
        }
        return ticketMasks[idx * 4 + offset]
    }

    @inline(__always)
    public func policeDistance(_ u: Int, _ v: Int) -> Int {
        guard let du = denseIndex(for: u), let dv = denseIndex(for: v) else { return 255 }
        return Int(apspPolice[du * strideSize + dv])
    }

    /// True if taking `corridor` from `u` to `v` is an EXCLUSIVE Thames-style skip (police hop >= 2).
    @inline(__always)
    public func isExclusiveCorridorEdge(from u: Int, to v: Int) -> Bool {
        neighborsMask(of: u, via: .corridor).contains(v) && policeDistance(u, v) >= 2
    }

    /// True if taking `subway` from `u` to `v` duplicates a 1-hop taxi edge (zero distance gain!).
    @inline(__always)
    public func isRedundantSubwayOverlap(from u: Int, to v: Int) -> Bool {
        neighborsMask(of: u, via: .taxi).contains(v)
    }

    /// Minimum police distance from `node` to any node in `policeNodes`.
    @inline(__always)
    public func minPoliceDistance(from node: Int, to policeNodes: [Int]) -> Int {
        var best = 255
        let base = (denseIndex(for: node) ?? -1) * strideSize
        for p in policeNodes {
            guard base >= 0, let i = denseIndex(for: p) else { continue }
            let d = Int(apspPolice[base + i])
            if d < best { best = d }
        }
        return best
    }

    /// Second-closest police distance (measures encirclement pinch!).
    @inline(__always)
    public func twoClosestPoliceDistances(from node: Int, to policeNodes: [Int]) -> (Int, Int) {
        var d1 = 255
        var d2 = 255
        let base = (denseIndex(for: node) ?? -1) * strideSize
        for p in policeNodes {
            guard base >= 0, let i = denseIndex(for: p) else { continue }
            let d = Int(apspPolice[base + i])
            if d < d1 {
                d2 = d1
                d1 = d
            } else if d < d2 {
                d2 = d
            }
        }
        return (d1, d2 == 255 ? d1 : d2)
    }

    /// Fast 1-hop & 2-hop frontier expansion of `candidates` using tickets currently in `mrXWallet`.
    public func mrXReachableMask(from sources: NodeBitSet256, wallet: TicketWallet, blocked: NodeBitSet256) -> NodeBitSet256 {
        var result = NodeBitSet256.empty
        let canTaxi = wallet.taxi > 0 || wallet.black > 0
        let canBus = wallet.bus > 0 || wallet.black > 0
        let canSub = wallet.subway > 0 || wallet.black > 0
        let canCorr = wallet.black > 0

        sources.forEach { index in
            let u = externalNodeId(forDense: index)
            if canTaxi { result = result.union(neighborsMask(of: u, via: .taxi)) }
            if canBus { result = result.union(neighborsMask(of: u, via: .bus)) }
            if canSub { result = result.union(neighborsMask(of: u, via: .subway)) }
            if canCorr { result = result.union(neighborsMask(of: u, via: .corridor)) }
        }
        return result.subtracting(blocked)
    }
}

/// Fast Float32 HMM belief state strictly built from `PublicGameState` with exact Double-Move alignment.
public struct FastBeliefState: Sendable {
    public var candidates: NodeBitSet256
    public var posterior: [Float] // same dense index as candidates, convert IDs with fast.denseIndex(for:)
    public var entropyBits: Float

    public static func build(
        fast: FastCityGraph,
        publicState: PublicGameState,
        evasionBeta: Float
    ) -> FastBeliefState {
        let stride = fast.strideSize
        var initPoliceMask = NodeBitSet256.empty
        for p in (publicState.policeVisitHistory.first ?? publicState.policeUnits.map(\.node)) {
            if let index = fast.denseIndex(for: p) { initPoliceMask.insert(index) }
        }

        var cands = fast.startPoolMask.subtracting(initPoliceMask)
        if cands.isEmpty {
            for id in fast.graph.allNodeIds() {
                if let i = fast.denseIndex(for: id), !initPoliceMask.contains(i) { cands.insert(i) }
            }
        }

        var dist = Array(repeating: Float(0), count: stride)
        let initP: Float = 1.0 / Float(max(1, cands.count))
        cands.forEach { dist[$0] = initP }

        var policeRoundIdx = 0
        let safeHistory: [[Int]] = publicState.policeVisitHistory.isEmpty
            ? [publicState.policeUnits.map(\.node)]
            : publicState.policeVisitHistory
        for (idx, entry) in publicState.travelLog.enumerated() {
            let pBeforeList = safeHistory[min(policeRoundIdx, safeHistory.count - 1)]
            var pBeforeMask = NodeBitSet256.empty
            for p in pBeforeList { if let index = fast.denseIndex(for: p) { pBeforeMask.insert(index) } }

            let didPoliceMove = (entry.isDoubleMoveStep != 1)
            if didPoliceMove { policeRoundIdx += 1 }
            let pAfterList: [Int]
            if didPoliceMove {
                if policeRoundIdx < safeHistory.count {
                    pAfterList = safeHistory[policeRoundIdx]
                } else {
                    pAfterList = publicState.policeUnits.map(\.node)
                }
            } else {
                pAfterList = pBeforeList
            }
            var pAfterMask = NodeBitSet256.empty
            for p in pAfterList { if let index = fast.denseIndex(for: p) { pAfterMask.insert(index) } }

            let isCapturedFinal = (idx == publicState.travelLog.count - 1)
                && (publicState.phase == .finished(winner: .detectivesCaptured))

            advanceInPlace(
                fast: fast,
                candidates: &cands,
                dist: &dist,
                ticket: entry.publicTicket,
                revealedNode: entry.isRevealSlot ? entry.revealedNode : nil,
                policeBeforeList: pBeforeList,
                policeBeforeMask: pBeforeMask,
                prunePoliceAfterMask: isCapturedFinal ? .empty : pAfterMask,
                evasionBeta: evasionBeta
            )
        }

        return FastBeliefState(
            candidates: cands,
            posterior: dist,
            entropyBits: computeEntropy(candidates: cands, dist: dist)
        )
    }

    /// Simulates a single hypothetical Mr. X public move on a belief copy (used by Mr. X AI & 2-ply Detective search).
    public func simulatedAfterMrX(
        fast: FastCityGraph,
        publicTicket: TicketType,
        revealedNode: Int?,
        policeNodes: [Int],
        evasionBeta: Float
    ) -> FastBeliefState {
        var nextCands = candidates
        var nextDist = posterior
        var pMask = NodeBitSet256.empty
        for p in policeNodes { if let index = fast.denseIndex(for: p) { pMask.insert(index) } }

        Self.advanceInPlace(
            fast: fast,
            candidates: &nextCands,
            dist: &nextDist,
            ticket: publicTicket,
            revealedNode: revealedNode,
            policeBeforeList: policeNodes,
            policeBeforeMask: pMask,
            prunePoliceAfterMask: .empty,
            evasionBeta: evasionBeta
        )
        return FastBeliefState(
            candidates: nextCands,
            posterior: nextDist,
            entropyBits: Self.computeEntropy(candidates: nextCands, dist: nextDist)
        )
    }

    private static func advanceInPlace(
        fast: FastCityGraph,
        candidates: inout NodeBitSet256,
        dist: inout [Float],
        ticket: TicketType,
        revealedNode: Int?,
        policeBeforeList: [Int],
        policeBeforeMask: NodeBitSet256,
        prunePoliceAfterMask: NodeBitSet256,
        evasionBeta: Float
    ) {
        let stride = fast.strideSize
        if let revealedNode {
            guard let revealed = fast.denseIndex(for: revealedNode) else {
                candidates = .empty
                dist = Array(repeating: 0, count: stride)
                return
            }
            candidates = .empty
            candidates.insert(revealed)
            for i in 0..<stride { dist[i] = 0 }
            dist[revealed] = 1.0
        } else {
            var nextCands = NodeBitSet256.empty
            var nextDist = Array(repeating: Float(0), count: stride)

            candidates.forEach { u in
                let pu = dist[u]
                guard pu > 1e-9 else { return }
                let reach = fast.neighborsMask(of: fast.externalNodeId(forDense: u), viaTicket: ticket).subtracting(policeBeforeMask)
                guard !reach.isEmpty else { return }

                if evasionBeta <= 0.001 {
                    let share = pu / Float(reach.count)
                    reach.forEach { v in
                        nextCands.insert(v)
                        nextDist[v] += share
                    }
                } else {
                    var wSum: Float = 0
                    var tmpWeights: [(Int, Float)] = []
                    tmpWeights.reserveCapacity(reach.count)
                    reach.forEach { v in
                        let external = fast.externalNodeId(forDense: v)
                        let dPol = Float(min(fast.minPoliceDistance(from: external, to: policeBeforeList), 5))
                        let deg = Float(fast.neighborsMask(of: external, viaTicket: .black).count)
                        let score = dPol * 1.1 + log2(1.0 + deg) * 0.45
                        let w = exp(evasionBeta * score)
                        tmpWeights.append((v, w))
                        wSum += w
                    }
                    if wSum > 0 {
                        for (v, w) in tmpWeights {
                            nextCands.insert(v)
                            nextDist[v] += pu * (w / wSum)
                        }
                    }
                }
            }

            candidates = nextCands
            dist = nextDist
        }

        if !prunePoliceAfterMask.isEmpty {
            candidates = candidates.subtracting(prunePoliceAfterMask)
            prunePoliceAfterMask.forEach { dist[$0] = 0 }
        }

        var sum: Float = 0
        candidates.forEach { sum += dist[$0] }
        if sum > 1e-9 {
            let inv = 1.0 / sum
            candidates.forEach { dist[$0] *= inv }
        } else if !candidates.isEmpty {
            let eq = 1.0 / Float(candidates.count)
            candidates.forEach { dist[$0] = eq }
        }
    }

    @inline(__always)
    public static func computeEntropy(candidates: NodeBitSet256, dist: [Float]) -> Float {
        var h: Float = 0
        candidates.forEach { v in
            let p = dist[v]
            if p > 1e-9 {
                h -= p * log2(p)
            }
        }
        return max(0, h)
    }
}
