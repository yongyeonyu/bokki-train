import Testing
import BOKKICore
import BOKKICityData
import BOKKIAI

struct ExperimentTwoTests {
    @Test func doubleBlackDoesNotSendD1BackToSangin() throws {
        let graph = try CityGraph.loadBundledDaegu()
        let fast = FastCityGraph(graph: graph)
        let config = GameConfig.competitiveFourDetective(turnOrder: .fixed1983, seed: 10037)
        var state = try Classic1983RuleSet.newGame(graph: graph, config: config)
        var rng = SeededGenerator(seed: config.seed &* 6364136223846793005 &+ 1442695040888963407)
        var route: [Int] = []
        for _ in 0..<120 {
            switch state.pub.phase {
            case .mrXTurn, .mrXDoubleMoveSecondStep:
                let move = try #require(MrXAISolver.selectMove(
                    fast: fast, state: state, profile: .default(for: .grandmaster), rng: &rng))
                state = try Classic1983RuleSet.applyMrXMove(graph: graph, state: state, command: move)
            case .policeTurn(let index):
                let move = try #require(DetectiveAISolver.selectMove(
                    fast: fast, publicState: state.pub, unitIndex: index, profile: .default(for: .grandmaster), rng: &rng))
                state = try Classic1983RuleSet.applyPoliceMove(graph: graph, state: state, command: move)
                if state.pub.slot == 16 && index == 1 {
                    #expect(state.pub.policeUnits[index].wallet.bus >= 1)
                }
                if index == 0 && (19...21).contains(state.pub.slot) { route.append(move.toNode) }
            default: Issue.record("Expected a fixed chase through slot 21"); return
            }
            if route.count == 3 { break }
        }
        let passes = state.pub.travelLog.filter { (16...17).contains($0.slot) }.map(\.publicTicket)
        #expect(passes == [.black, .black])
        #expect(route.count == 3)
        #expect(route.first != route.last)
    }
}
