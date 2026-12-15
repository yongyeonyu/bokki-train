import BOKKICityData

public struct BeliefSnapshot: Sendable, Equatable {
    public let slot: Int
    public let exactCandidates: Set<Int>
    public let posterior: [Int: Double] // Sums to 1.0 over exactCandidates
    public let entropyBits: Double      // Shannon entropy H(b_t) in bits
    public let topSuspects: [(nodeId: Int, probability: Double)]

    public init(slot: Int, exactCandidates: Set<Int>, posterior: [Int: Double], entropyBits: Double,
                topSuspects: [(nodeId: Int, probability: Double)]) {
        self.slot = slot
        self.exactCandidates = exactCandidates
        self.posterior = posterior
        self.entropyBits = entropyBits
        self.topSuspects = topSuspects
    }

    public static func == (lhs: BeliefSnapshot, rhs: BeliefSnapshot) -> Bool {
        lhs.slot == rhs.slot &&
        lhs.exactCandidates == rhs.exactCandidates &&
        abs(lhs.entropyBits - rhs.entropyBits) < 1e-9
    }
}

public struct DetectivePersona: Sendable {
    public let name: String
    public let role: String
    public let line: String

    public static func member(_ id: String, _ language: BOKKILanguage) -> Self {
        switch id {
        case "D1": return language == .ko
                ? Self(name: "김반장", role: "베테랑 지휘관", line: "환승역부터 포위하라.")
                : Self(name: "Chief Kim", role: "Veteran Commander", line: "Cover the interchanges first.")
        case "D2": return language == .ko
                ? Self(name: "박형사", role: "지하철 노선 전문가", line: "지하철 출구를 확인합니다.")
                : Self(name: "Det. Park", role: "Metro Route Specialist", line: "Checking metro exits.")
        case "D3": return language == .ko
                ? Self(name: "이형사", role: "야간 탐문 전문가", line: "야간 목격자를 찾습니다.")
                : Self(name: "Det. Lee", role: "Night Canvass Lead", line: "Looking for night witnesses.")
        case "D4": return language == .ko
                ? Self(name: "최형사", role: "기동 추적반", line: "다음 역으로 이동합니다.")
                : Self(name: "Det. Choi", role: "Rapid Pursuit", line: "Moving to the next stop.")
        case "D5": return language == .ko
                ? Self(name: "정형사", role: "과학수사 분석", line: "승차 기록을 대조합니다.")
                : Self(name: "Det. Jung", role: "Forensics Analyst", line: "Cross-checking tickets.")
        case "P1", "P2": return language == .ko
                ? Self(name: "광역순찰대", role: "지상 순찰", line: "버스 정류장 확보.")
                : Self(name: "Metro Patrol", role: "Surface Patrol", line: "Bus stops covered.")
        default: return Self(name: id, role: "", line: "")
        }
    }

    public static func label(_ id: String, _ language: BOKKILanguage) -> String {
        id + " " + member(id, language).name
    }
}

public struct HQMediationAdvice: Sendable, Equatable {
    public let headline: String
    public let body: String
    public let recommendedUnitIndex: Int?
    public let focusStationId: Int?
}

public enum HQMediatorEngine {
    public static func advise(graph: CityGraph, publicState p: PublicGameState,
                              belief: BeliefSnapshot, language: BOKKILanguage) -> HQMediationAdvice {
        func tr(_ ko: String, _ en: String) -> String { language == .ko ? ko : en }
        func station(_ id: Int) -> String {
            guard let node = graph.nodesById[id] else { return "#\(id)" }
            return "\(node.displayName(in: language))(#\(id))"
        }
        let movable = Classic1983RuleSet.movablePoliceUnitIndices(graph: graph, state: p)
        let moves = movable.flatMap { Classic1983RuleSet.legalPoliceMoves(graph: graph, state: p, unitIndex: $0) }
        let sighting = p.lastRevealedSlot == p.slot ? p.lastRevealedNode : nil
        let gates = p.escapeGateNodes.filter { !p.occupiedPoliceNodes.contains($0) }
        let remaining = (p.escapeGateOpenSlot ?? p.maxSlots) - p.slot
        let urgent = remaining <= 3 && !gates.isEmpty
        // A public canvass only constrains this slot. Never carry its radius into a later move.
        var candidates = belief.slot == p.slot ? belief.exactCandidates : []
        for event in p.investigation?.radioLog ?? [] {
            guard case let .canvass(slot, origin, hit) = event, slot == p.slot else { continue }
            let hops = graph.multiSourceHopDistances(from: [origin], includeCorridor: true)
            candidates = candidates.filter { ((hops[$0] ?? .max) <= 2) == hit }
        }
        let suspect = candidates.sorted().max { (belief.posterior[$0] ?? 0) < (belief.posterior[$1] ?? 0) }
        let target = sighting ?? (urgent ? gates.first : nil) ?? suspect ?? p.lastRevealedNode
        let goals = urgent && sighting == nil ? gates : [target].compactMap { $0 }
        let distances = graph.multiSourceHopDistances(from: Set(goals))
        func rank(_ move: PoliceMoveCommand) -> (Int, Int, Int, Int) {
            let leavingGate = remaining <= 3 && p.escapeGateNodes.contains(p.policeUnits[move.unitIndex].node)
            return (move.toNode == sighting ? 0 : 1, leavingGate ? 1 : 0,
                    distances[move.toNode] ?? Int.max, move.toNode)
        }
        let move = moves.min { rank($0) < rank($1) }
        let focus = move?.toNode ?? target
        var headline = sighting == nil ? tr("예상 경로를 막자!", "Cover the likely route!") : tr("목격 지점으로!", "Close in on the sighting!")
        var warning = ""
        if !gates.isEmpty {
            let names = gates.map(station).joined(separator: " · ")
            headline = p.gatesOpen ? tr("🚨 탈출구를 막아라!", "🚨 Block the open gates!")
                : tr("개방까지 \(remaining)턴, 길목을 지켜라!", "Guard the gates! Opening in \(remaining) turns.")
            warning = tr("무방비 역 — \(names). ", "Unguarded stops — \(names). ")
        } else if p.escapeGateOpenSlot != nil && (1...3).contains(remaining) {
            headline = tr("개방까지 \(remaining)턴, 봉쇄 유지!", "Hold the gates! Opening in \(remaining) turns.")
        }
        guard let move else {
            let place = focus.map(station) ?? tr("운행표", "the travel log")
            return HQMediationAdvice(headline: headline,
                body: warning + tr("다음 이동 전에 \(place) 확인하세요.", "Check \(place) before the next move."),
                recommendedUnitIndex: nil, focusStationId: focus)
        }
        let unit = p.policeUnits[move.unitIndex]
        let name = DetectivePersona.member(unit.id, language).name
        let place = station(move.toNode)
        var action = ""
        if let rules = p.investigation, unit.role == .detective, sighting == nil {
            let nearby = graph.multiSourceHopDistances(from: [unit.node], includeCorridor: true)
            let count = candidates.filter { (nearby[$0] ?? .max) <= 2 }.count
            let scanned = rules.radioLog.contains { event in
                if case .canvass(p.slot, unit.node, _) = event { return true }
                return false
            }
            if !urgent && rules.canvasses > 0 && !scanned && count > 0 && count < candidates.count {
                action = tr("먼저 🔍 탐문한 뒤 ", "🔍 Canvass first, then ")
            } else if rules.checkpoints > 0 && rules.expiresAfter[unit.node] == nil {
                action = tr("출발 전 \(station(unit.node))에 🛡️ 검문소를 세우고 ", "🛡️ set a checkpoint at \(station(unit.node)), then ")
            }
        }
        return HQMediationAdvice(headline: headline,
            body: warning + tr("\(name), \(action)\(place) 방면으로 이동하세요.", "\(name), \(action)move to \(place)."),
            recommendedUnitIndex: move.unitIndex, focusStationId: move.toNode)
    }
}

/// One-time coaching is derived from the public log, including after save/resume.
public enum FieldCoach {
    public static func firstClues(in log: [TravelLogEntry], language: BOKKILanguage) -> [String] {
        guard let entry = log.last else { return [] }
        let earlier = log.dropLast()
        var lines: [String] = []
        let ko = language == .ko
        if !earlier.contains(where: { $0.publicTicket == entry.publicTicket }) {
            switch entry.publicTicket {
            case .subway: lines.append(ko ? "🚇 굵은 지하철 노선을 따라가 봐!" : "🚇 Follow the thick metro lines!")
            case .bus: lines.append(ko ? "🚌 버스로 연결된 역을 살펴봐!" : "🚌 Check stops linked by bus!")
            case .black: lines.append(ko ? "🎩 암행 패스! 이동 수단은 비밀이야." : "🎩 Shadow Pass hides the travel mode!")
            case .taxi: break
            }
        }
        if entry.isDoubleMoveStep == 1 && !earlier.contains(where: { $0.isDoubleMoveStep == 1 }) {
            lines.append(ko ? "⚡ 급행 2X! 연속 두 번 이동해!" : "⚡ Express 2X means two moves in a row!")
        }
        return lines
    }
}
