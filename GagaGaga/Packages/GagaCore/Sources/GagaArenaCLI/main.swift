import Foundation
import GagaCore

struct BucketStats {
    var total: Int = 0
    var playerWins: Int = 0
    var policeWins: Int = 0
    var thiefWins: Int = 0
    var totalSeconds: Double = 0
    var totalBluffs: Int = 0
    var totalTreasures: Int = 0
    var totalNearMisses: Int = 0
    var totalClutches: Int = 0
    var earlyLosses: Int = 0
    var ledgerFailures: Int = 0
    var surroundViolations: Int = 0
    var nonTerminated: Int = 0
}

func parseArgs() -> (matches: Int, reportPath: String?) {
    var matches = 6400
    var reportPath: String?
    let args = CommandLine.arguments
    var i = 1
    while i < args.count {
        if args[i] == "--matches", i + 1 < args.count, let v = Int(args[i + 1]) {
            matches = max(48, v)
            i += 2
        } else if args[i] == "--report", i + 1 < args.count {
            reportPath = args[i + 1]
            i += 2
        } else {
            i += 1
        }
    }
    return (matches, reportPath)
}

func verifyFogOfWarInvariant() -> Bool {
    for chapter in NationalScenarios.allChapters {
        let e1 = ChaseEngine(chapter: chapter, playerRole: .police, difficulty: .standard, mode: .campaign, seed: 4242)
        let e2 = ChaseEngine(chapter: chapter, playerRole: .police, difficulty: .standard, mode: .campaign, seed: 4242)

        let altNodes = chapter.nodes.map(\.id).filter { $0 != chapter.thiefStartNode }
        guard altNodes.count >= 2 else { continue }

        e1.orderUnit(unitId: e1.thiefUnit.id, to: altNodes[0], transport: .walk)
        e2.orderUnit(unitId: e2.thiefUnit.id, to: altNodes[1], transport: .walk)

        if e1.makeObservation(for: .police) != e2.makeObservation(for: .police) {
            return false
        }
    }
    return true
}

func verifySingleDirectionSurroundCap() -> Bool {
    let ch = DaeguScenarios.ch01Junggu
    let engine = ChaseEngine(chapter: ch, playerRole: .police, difficulty: .standard, mode: .campaign, seed: 99)
    let targetNode = 5
    engine.orderUnit(unitId: 2, to: targetNode, transport: .walk)
    engine.orderUnit(unitId: 1, to: 14, transport: .car)
    engine.orderUnit(unitId: 0, to: targetNode, transport: .car)

    var sawContact = false
    for _ in 0..<500 {
        engine.step(rawDelta: 0.1)
        if engine.thiefUnit.currentNodeId == targetNode && !engine.thiefUnit.isMoving &&
           engine.policeUnits[0].currentNodeId == targetNode && !engine.policeUnits[0].isMoving &&
           !engine.policeUnits[1].isMoving && engine.policeUnits[1].currentNodeId == 14 {
            sawContact = true
            if engine.surroundPercent > ChaseEngine.surroundSingleCap + 0.001 {
                return false
            }
        }
    }
    return sawContact
}

let (totalMatches, reportPath) = parseArgs()
let chapters = NationalScenarios.allChapters
let roles: [GameRole] = [.police, .thief]
let difficulties: [Difficulty] = [.story, .standard, .extreme]
let bucketCount = chapters.count * roles.count * difficulties.count
let perBucket = max(1, totalMatches / bucketCount)
let actualTotal = perBucket * bucketCount

print("=== GagaArenaCLI · 《가가 가가?》 Phase B+C+D Balance & Invariant Harness ===")
print("Chapters: \(chapters.count) | Buckets: \(bucketCount) | Per Bucket: \(perBucket) | Total Campaign Matches: \(actualTotal)")

let fogOk = verifyFogOfWarInvariant()
let surroundCapOk = verifySingleDirectionSurroundCap()
print("Fog-of-War Isolation Invariant: \(fogOk ? "PASS" : "FAIL")")
print("Single-Direction 80% Surround Cap: \(surroundCapOk ? "PASS" : "FAIL")")

let startTime = Date()
var results: [String: BucketStats] = [:]
var globalLedgerFailures = 0
var globalNonTerminated = 0
var seedBase: UInt64 = 100_000

for chapter in chapters {
    for role in roles {
        for diff in difficulties {
            let key = "\(chapter.id)|\(role.rawValue)|\(diff.rawValue)"
            var stats = BucketStats()
            for i in 0..<perBucket {
                seedBase &+= 1
                let engine = ChaseEngine(
                    chapter: chapter,
                    playerRole: role,
                    difficulty: diff,
                    mode: .campaign,
                    seed: seedBase + UInt64(i * 17)
                )
                let playerAI = TacticalAI(seed: seedBase ^ 0xA5A5)
                let opponentAI = TacticalAI(seed: seedBase ^ 0x5A5A)
                let simDt: Double = 0.1
                let maxTicks = 4500

                var tick = 0
                while !engine.isFinished && tick < maxTicks {
                    // Fixed HumanBaseline skill for player side; ONLY opponent Difficulty varies!
                    playerAI.stepHumanBaseline(engine: engine, role: role, dt: simDt)
                    opponentAI.step(engine: engine, role: role.opposite, difficulty: diff, dt: simDt)
                    engine.step(rawDelta: simDt)
                    if !engine.policeLedger.isValid || !engine.thiefLedger.isValid {
                        stats.ledgerFailures += 1
                    }
                    tick += 1
                }

                stats.total += 1
                if let out = engine.outcome {
                    if out.won { stats.playerWins += 1 }
                    if !out.won && out.elapsedSeconds < 45.0 { stats.earlyLosses += 1 }
                    if out.winner == .police { stats.policeWins += 1 }
                    if out.winner == .thief { stats.thiefWins += 1 }
                    stats.totalSeconds += out.elapsedSeconds
                    stats.totalBluffs += out.bluffsSucceeded
                    stats.totalTreasures += engine.policeTreasuresClaimed + engine.thiefTreasuresClaimed
                    stats.totalNearMisses += engine.nearMissCount
                    let hadClutch = engine.replayRecorder.highlights.contains { $0.kind == .clutchEscape || $0.kind == .clutchArrest }
                    if hadClutch { stats.totalClutches += 1 }
                } else {
                    stats.nonTerminated += 1
                }
            }
            globalLedgerFailures += stats.ledgerFailures
            globalNonTerminated += stats.nonTerminated
            results[key] = stats
        }
    }
}

// Run 160 Treasure Raid sanity matches across all 8 chapters (20 each)
var raidWins = 0
var raidTotal = 0
var raidAvgSec = 0.0
var raidLedgerFailures = 0
for chapter in chapters {
    for i in 0..<20 {
        let engine = ChaseEngine(
            chapter: chapter,
            playerRole: .thief,
            difficulty: .standard,
            mode: .treasureRaid,
            seed: 900_000 + UInt64(chapter.index * 100 + i)
        )
        let ai = TacticalAI(seed: 555_000 + UInt64(i))
        let opp = TacticalAI(seed: 777_000 + UInt64(i))
        let simDt: Double = 0.1
        var tick = 0
        while !engine.isFinished && tick < 2000 {
            opp.step(engine: engine, role: .police, difficulty: .story, dt: simDt)
            ai.stepHumanBaseline(engine: engine, role: .thief, dt: simDt)
            engine.step(rawDelta: simDt)
            if !engine.policeLedger.isValid || !engine.thiefLedger.isValid {
                raidLedgerFailures += 1
            }
            tick += 1
        }
        raidTotal += 1
        if let out = engine.outcome {
            if out.won { raidWins += 1 }
            raidAvgSec += out.elapsedSeconds
        }
    }
}
raidAvgSec /= Double(max(1, raidTotal))

let elapsedWall = Date().timeIntervalSince(startTime)

// Check monotonic difficulty & standard 40-60% band
var monotonicFailures = 0
var bandFailures = 0
for chapter in chapters {
    for role in roles {
        let sStory = results["\(chapter.id)|\(role.rawValue)|story"]!
        let sStd = results["\(chapter.id)|\(role.rawValue)|standard"]!
        let sExt = results["\(chapter.id)|\(role.rawValue)|extreme"]!
        let wStory = Double(sStory.playerWins) / Double(sStory.total)
        let wStd = Double(sStd.playerWins) / Double(sStd.total)
        let wExt = Double(sExt.playerWins) / Double(sExt.total)
        if !(wStory > wStd && wStd > wExt) {
            monotonicFailures += 1
        }
        if wStd < 0.40 || wStd > 0.60 {
            bandFailures += 1
        }
    }
}

print(String(format: "Completed %d campaign + %d raid matches in %.2fs", actualTotal, raidTotal, elapsedWall))
print("Ledger Violations: \(globalLedgerFailures + raidLedgerFailures) | Non-Terminated: \(globalNonTerminated)")
print("Monotonic Failures (story>std>ext): \(monotonicFailures) | Std Band [40-60%] Failures: \(bandFailures)")
print(String(format: "Treasure Raid: %d/%d thief escapes (%.1f%%), avg %.1fs", raidWins, raidTotal, Double(raidWins) * 100.0 / Double(max(1, raidTotal)), raidAvgSec))

// Build Markdown report
var md = """
# 《가가 가가?》 밸런스 & 무결성 리포트 (GagaArenaCLI · Phase B+C+D)

- **실행 일시**: \(ISO8601DateFormatter().string(from: Date()))
- **캠페인 시뮬레이션 수**: \(actualTotal)판 (챕터 \(chapters.count) × 역할 2 × 난이도 3 × \(perBucket)판)
- **보물 레이드 점검**: \(raidTotal)판 (챕터별 20판)
- **평가 기준**: 플레이어 측 고정 `HumanBaseline` 프로필 vs 상대 난이도(`story` / `standard` / `extreme`) — 숨은 승률 보정 **0%**
- **소요 시간**: \(String(format: "%.2f", elapsedWall))초

## 핵심 불변식 및 밸런스 게이트

| 항목 | 결과 | 비고 |
|---|---|---|
| Fog-of-War 정보 은닉 | **\(fogOk ? "PASS" : "FAIL")** | 8개 챕터 전부 배차 전 도둑 목적지 변경 시 경찰 관측 동일 |
| 단일 방향 포위 80% 상한 | **\(surroundCapOk ? "PASS" : "FAIL")** | 비(非)막다른길·자금 보유 도둑 상대 1인 추격 시 80% 초과 불가 |
| 복식 장부(Ledger) 무결성 | **\((globalLedgerFailures + raidLedgerFailures) == 0 ? "PASS" : "FAIL")** | 위반 \(globalLedgerFailures + raidLedgerFailures)건 |
| 모든 경기 정상 종료율 | **\(globalNonTerminated == 0 ? "PASS (100%)" : "FAIL")** | 미종료 \(globalNonTerminated)건 |
| 단조 난이도 (`story > standard > extreme`) | **\(monotonicFailures == 0 ? "PASS" : "WARN (\(monotonicFailures)건)")** | 챕터×역할 16개 조합 기준 |
| 표준 난이도 승률 구간 (40%–60%) | **\(bandFailures == 0 ? "PASS" : "WARN (\(bandFailures)건)")** | 표준 난이도 16개 조합 기준 |

## 챕터·역할·난이도별 결과 & Fun KPI

| 챕터 | 역할 | 난이도 | 승률 | 경찰 승 | 도둑 승 | 평균 시간 | <45s 조기패 | 보물/판 | 블러프/판 | 니어미스/판 | 클러치% |
|---|---|---|---:|---:|---:|---:|---:|---:|---:|---:|---:|

"""

for chapter in chapters {
    for role in roles {
        for diff in difficulties {
            let key = "\(chapter.id)|\(role.rawValue)|\(diff.rawValue)"
            guard let s = results[key], s.total > 0 else { continue }
            let n = Double(s.total)
            let winRate = Double(s.playerWins) * 100.0 / n
            let avgSec = s.totalSeconds / n
            let earlyPct = Double(s.earlyLosses) * 100.0 / n
            let avgTreas = Double(s.totalTreasures) / n
            let avgBluff = Double(s.totalBluffs) / n
            let avgNear = Double(s.totalNearMisses) / n
            let clutchPct = Double(s.totalClutches) * 100.0 / n
            let line = String(
                format: "| %@ (%@) | %@ | %@ | %.1f%% | %d | %d | %.1fs | %.1f%% | %.2f | %.2f | %.2f | %.1f%% |\n",
                chapter.code, chapter.districtName,
                role.displayName, diff.displayName,
                winRate, s.policeWins, s.thiefWins,
                avgSec, earlyPct, avgTreas, avgBluff, avgNear, clutchPct
            )
            md += line
            print(line.trimmingCharacters(in: .newlines))
        }
    }
}

md += """

## 3분 보물 레이드 점검

- 총 경기 수: \(raidTotal)판 (8개 챕터 × 20판)
- 도둑 탈출 성공률: \(String(format: "%.1f%%", Double(raidWins) * 100.0 / Double(max(1, raidTotal)))) (\(raidWins)/\(raidTotal))
- 평균 소요 시간: \(String(format: "%.1f", raidAvgSec))초
- 장부 위반: \(raidLedgerFailures)건

## 그래프 연결성 요약 (8/8)

| 챕터 | 바이옴 | 노드 수 | 간선 수 | 경찰 출발 연결 | 도둑 출발 연결 |
|---|---|---:|---:|---|---|

"""

for chapter in chapters {
    let e = ChaseEngine(chapter: chapter, playerRole: .police, seed: 1)
    let pConn = e.isGraphFullyConnected(from: chapter.policeStartNode)
    let tConn = e.isGraphFullyConnected(from: chapter.thiefStartNode)
    md += "| \(chapter.code) \(chapter.districtName) | `\(chapter.biome.rawValue)` | \(chapter.nodes.count) | \(chapter.edges.count) | \(pConn ? "PASS" : "FAIL") | \(tConn ? "PASS" : "FAIL") |\n"
}

if let reportPath {
    let url = URL(fileURLWithPath: reportPath)
    let dir = url.deletingLastPathComponent()
    try? FileManager.default.createDirectory(at: dir, withIntermediateDirectories: true)
    do {
        try md.write(to: url, atomically: true, encoding: .utf8)
        print("Wrote balance report to \(url.path)")
    } catch {
        print("ERROR writing report: \(error)")
        exit(1)
    }
}

if !fogOk || !surroundCapOk || globalLedgerFailures > 0 || raidLedgerFailures > 0 || globalNonTerminated > 0 {
    print("FAIL: One or more hard invariants failed!")
    exit(1)
}
