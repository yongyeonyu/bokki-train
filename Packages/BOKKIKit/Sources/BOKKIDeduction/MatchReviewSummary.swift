import BOKKICore
import BOKKICityData

public struct ReviewedMove: Sendable, Equatable {
    public let actionIndex: Int
    public let evaluation: MoveEvaluation

    public init(actionIndex: Int, evaluation: MoveEvaluation) {
        self.actionIndex = actionIndex
        self.evaluation = evaluation
    }
}

public struct SlotReview: Sendable, Equatable {
    public let slot: Int
    public let doubleStep: Int?
    public let moves: [ReviewedMove]
    public let accuracyPercent: Double?
    public let candidateCount: Int
    public let entropyBits: Double

    public init(slot: Int, doubleStep: Int?, moves: [ReviewedMove], accuracyPercent: Double?,
                candidateCount: Int, entropyBits: Double) {
        self.slot = slot
        self.doubleStep = doubleStep
        self.moves = moves
        self.accuracyPercent = accuracyPercent
        self.candidateCount = candidateCount
        self.entropyBits = entropyBits
    }
}

public struct MatchReviewSummary: Sendable, Equatable {
    public let nearMisses: [NearMissMoment]
    public let slots: [SlotReview]
    public let accuracyPercent: Double?

    public init(nearMisses: [NearMissMoment], slots: [SlotReview], accuracyPercent: Double?) {
        self.nearMisses = nearMisses
        self.slots = slots
        self.accuracyPercent = accuracyPercent
    }
}

extension DeductionEngine {
    static func accuracy(_ grades: [MoveGrade]) -> Double? {
        guard !grades.isEmpty else { return nil }
        return 100 * Double(grades.filter { $0 == .brilliant || $0 == .best }.count) / Double(grades.count)
    }

    public static func review(graph: CityGraph, finalState: FullGameState,
                              journal: MatchJournal) throws -> MatchReviewSummary {
        guard finalState.pub.isFinished, finalState.encounter == nil else {
            throw RuleError.postGameReplayUnavailableBeforeFinish
        }
        let scenario = try SoloCase.preset(journal.initial)
        guard scenario != .lab, graph.pack == (try SoloCase.daegu()).pack else {
            throw LocalMatchError.invalidMatch
        }
        var slots = [SlotReview]()
        var moves = [ReviewedMove]()
        func appendSlot(_ state: PublicGameState) {
            let belief = computeBelief(graph: graph, publicState: state)
            slots.append(SlotReview(slot: state.slot, doubleStep: state.travelLog.last?.isDoubleMoveStep,
                moves: moves, accuracyPercent: accuracy(moves.map(\.evaluation.grade)),
                candidateCount: belief.exactCandidates.count, entropyBits: belief.entropyBits))
            moves.removeAll()
        }
        try journal.replay(graph: graph, scenario: scenario, final: finalState) { index, action, state in
            switch action {
            case .phantom:
                appendSlot(state)
            case .police(let command):
                let options = evaluatePoliceMoves(graph: graph, publicState: state, unitIndex: command.unitIndex)
                guard let evaluation = options.first(where: { $0.command == command }) else {
                    throw LocalMatchError.invalidJournal
                }
                moves.append(ReviewedMove(actionIndex: index, evaluation: evaluation))
            }
        }
        appendSlot(finalState.pub)
        return MatchReviewSummary(nearMisses: detectNearMissMoments(graph: graph, fullState: finalState),
            slots: slots, accuracyPercent: accuracy(slots.flatMap { $0.moves.map(\.evaluation.grade) }))
    }
}
