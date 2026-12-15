import BOKKICore

/// The caller supplies verified purchases and subscription status, never raw receipts.
public enum SeatAccess {
    public static func permits(_ roster: MatchSeatRoster, rights: ResolvedEntitlements, ranked: Bool) -> Bool {
        if ranked { return roster.isAllowedInHumanRanked }
        return roster.allSeats.allSatisfy {
            switch $0 {
            case .human, .mockDemo: true
            case .localAlgorithm(let tier): (1...6).contains(tier)
            case .externalAgent, .llmAPI: rights.hasMultiAIBYOKConnector
            }
        }
    }
}
