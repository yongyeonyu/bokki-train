import Foundation

public struct GraphLintIssue: Sendable, Equatable, CustomStringConvertible {
    public enum Severity: String, Sendable {
        case error
        case warning
    }
    public let severity: Severity
    public let code: String
    public let message: String

    public var description: String {
        "[\(severity.rawValue.uppercased()):\(code)] \(message)"
    }
}

public struct GraphLintReport: Sendable, Equatable {
    public let cityId: String
    public let nodeCount: Int
    public let edgeCount: Int
    public let issues: [GraphLintIssue]

    public var isValid: Bool {
        !issues.contains { $0.severity == .error }
    }
}

/// Automated 6-Gate structural quality verifier for every `CityPack` before CDN release.
public enum CityGraphLinter {
    public static func lint(_ graph: CityGraph) -> GraphLintReport {
        var issues: [GraphLintIssue] = []
        let pack = graph.pack
        let nodeIds = Set(pack.nodes.map(\.id))

        // Gate 1: Unique valid nodes, bitset capacity (<= 256), valid coordinates & edge references
        if pack.nodes.isEmpty || pack.nodes.count > 256 {
            issues.append(.init(severity: .error, code: "NODE_CAPACITY", message: "City pack has \(pack.nodes.count) nodes; must be in 1...256."))
        }
        if nodeIds.count != pack.nodes.count {
            issues.append(.init(severity: .error, code: "DUPLICATE_NODE", message: "Duplicate station node IDs found."))
        }
        for node in pack.nodes {
            if node.id < 0 {
                issues.append(.init(severity: .error, code: "NEGATIVE_NODE_ID", message: "Node ID \(node.id) must be non-negative."))
            }
            if node.x < 0 || node.y < 0 || node.x > pack.canvasWidth || node.y > pack.canvasHeight {
                issues.append(.init(severity: .error, code: "INVALID_COORD", message: "Node \(node.id) coordinates (\(node.x), \(node.y)) out of canvas bounds."))
            }
        }
        for edge in pack.edges {
            if edge.from == edge.to {
                issues.append(.init(severity: .error, code: "SELF_LOOP", message: "Self-loop on node \(edge.from)."))
            }
            if !nodeIds.contains(edge.from) || !nodeIds.contains(edge.to) {
                issues.append(.init(severity: .error, code: "DANGLING_EDGE", message: "Edge \(edge.from)-\(edge.to) references missing node."))
            }
        }

        // Gate 2: Strong connectivity on Taxi layer alone
        if let start = pack.nodes.first?.id {
            var visited: Set<Int> = [start]
            var queue: [Int] = [start]
            var head = 0
            while head < queue.count {
                let u = queue[head]
                head += 1
                for v in graph.neighbors(of: u, via: .taxi) where !visited.contains(v) {
                    visited.insert(v)
                    queue.append(v)
                }
            }
            if visited.count != pack.nodes.count {
                issues.append(.init(severity: .error, code: "TAXI_DISCONNECTED", message: "Taxi layer reaches \(visited.count)/\(pack.nodes.count) nodes."))
            }
        }

        // Gate 3: Taxi degree bounds [2, 6] (zero dead ends)
        for node in pack.nodes {
            let deg = graph.neighbors(of: node.id, via: .taxi).count
            if deg < 2 || deg > 6 {
                issues.append(.init(severity: .error, code: "TAXI_DEGREE", message: "Node \(node.id) (\(node.nameKo)) has taxi degree \(deg) outside [2, 6]."))
            }
        }

        // Gate 4: Start card pool validity (exact 18 unique cards for Classic maps) & hop separation >= 2 (>= 3 for 199-node maps)
        let minRequiredHop = pack.nodes.count >= 180 ? 3 : 2
        let isClassicMap = pack.maxSlots == 24 && pack.nodes.count >= 50
        if isClassicMap && pack.startCardPool.count != 18 {
            issues.append(.init(severity: .error, code: "START_POOL_SIZE", message: "Classic map start pool has \(pack.startCardPool.count) cards; must be exactly 18."))
        } else if !isClassicMap && pack.startCardPool.count < 3 {
            issues.append(.init(severity: .error, code: "START_POOL_SIZE", message: "Start pool has \(pack.startCardPool.count) cards; minimum is 3."))
        }
        if Set(pack.startCardPool).count != pack.startCardPool.count {
            issues.append(.init(severity: .error, code: "START_POOL_DUPLICATE", message: "Start card pool contains duplicate station IDs."))
        }
        let pool = pack.startCardPool
        for i in 0..<pool.count {
            if !nodeIds.contains(pool[i]) {
                issues.append(.init(severity: .error, code: "START_POOL_NODE", message: "Start card \(pool[i]) missing from nodes."))
                continue
            }
            for j in (i + 1)..<pool.count {
                if let d = graph.shortestHopDistance(from: pool[i], to: pool[j]), d < minRequiredHop {
                    issues.append(.init(severity: .error, code: "START_POOL_PROXIMITY", message: "Start cards \(pool[i]) and \(pool[j]) are only \(d) hop(s) apart (min \(minRequiredHop))."))
                }
            }
        }

        // Gate 5: Node badge consistency with edges
        for node in pack.nodes {
            let declared = Set(node.availableTransports)
            let derived = graph.derivedTransports(for: node.id)
            if declared != derived {
                issues.append(.init(severity: .error, code: "BADGE_MISMATCH", message: "Node \(node.id) declared \(declared) != edge-derived \(derived)."))
            }
        }

        // Gate 6: Classic 1983 reveal slots & maxSlots
        if pack.maxSlots != 24 || pack.revealSlots != [3, 8, 13, 18, 24] {
            issues.append(.init(severity: .warning, code: "NON_CLASSIC_REVEAL", message: "Reveal slots \(pack.revealSlots) / max \(pack.maxSlots) differ from Classic 1983 [3,8,13,18,24] / 24."))
        }

        return GraphLintReport(
            cityId: pack.cityId,
            nodeCount: pack.nodes.count,
            edgeCount: pack.edges.count,
            issues: issues
        )
    }
}
