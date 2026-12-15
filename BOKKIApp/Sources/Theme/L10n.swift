import Foundation
import BOKKICityData
import BOKKICore
import BOKKIPixelRenderer

/// Structured banner event so switching KO <-> EN immediately re-translates the active banner (P2 fix!).
public enum StatusBannerEvent: Equatable, Sendable {
    case case0Start
    case phantomStart
    case detectivesStart
    case phantomMoved(slot: Int, ticket: TicketType)
    case phantomSighted(slot: Int, nodeId: Int, nameKo: String, nameEn: String)
    case policeMoved(unitId: String, nodeId: Int, nameKo: String, nameEn: String, transport: TransportType)
    case policeEntryDelayed(unitId: String, nodeId: Int, nameKo: String, nameEn: String)
    case patrolSubwayBlocked(nodeId: Int, nameKo: String, nameEn: String)
    case unitTemporarilyBlocked(unitId: String)
    case expressStep2Required
    case encounterStarted
    case encounterEscaped
    case illegalMove
    case startFailed
    case aiStalled
    case winner(GameWinner)
}

/// Strict 2-Language (Korean `ko` / English `en`) 100% IP-Clean UI Copy Catalog.
public enum L10n {
    public static func text(_ ko: String, _ en: String, in lang: BOKKILanguage) -> String {
        lang == .ko ? ko : en
    }

    public static func appTitle(_ lang: BOKKILanguage) -> String {
        "BOKKI Train"
    }

    public static func appSubtitle(_ lang: BOKKILanguage) -> String {
        text("대구 막차 추격전 · 16-Bit 픽셀 느와르", "Daegu Midnight Chase · 16-Bit Pixel Noir", in: lang)
    }

    public static func phantomName(_ lang: BOKKILanguage) -> String {
        text("괴도 K", "Phantom K", in: lang)
    }

    public static func patrolName(_ lang: BOKKILanguage) -> String {
        text("순찰대", "Patrol", in: lang)
    }

    public static func detectiveSquadName(_ lang: BOKKILanguage) -> String {
        text("수사대", "Detectives", in: lang)
    }

    public static func shadowPassName(_ lang: BOKKILanguage) -> String {
        text("암행 패스", "Shadow Pass", in: lang)
    }

    public static func express2xName(_ lang: BOKKILanguage) -> String {
        text("급행 2연속 (2X)", "Express 2X", in: lang)
    }

    public static func transitLogName(_ lang: BOKKILanguage) -> String {
        text("운행 기록표", "Transit Log", in: lang)
    }

    public static func lutTitle(_ mode: PixelNoirPalette.LUTMode, in lang: BOKKILanguage) -> String {
        switch mode {
        case .midnightRain: return text("미드나잇 레인 (기본)", "Midnight Rain (Default)", in: lang)
        case .crimsonReveal: return text("크림슨 목격 경보", "Crimson Reveal", in: lang)
        case .finalFiveTurns: return text("심야 막차 결전", "Final Five Turns", in: lang)
        case .colorblindSafe: return text("색각 안전 고대비", "Colorblind-Safe High Contrast", in: lang)
        }
    }

    public static func renderBanner(_ event: StatusBannerEvent, in lang: BOKKILanguage) -> String {
        switch event {
        case .case0Start:
            return text("사건 0호 개시 — 약 60초 안에 반월당 괴도 K를 검거해 보세요!", "Case 0 live — catch Phantom K around Banwoldang (~60s)!", in: lang)
        case .phantomStart:
            return text("당신은 괴도 K입니다. 첫 출발 이동을 선택해 24턴 탈출을 시작하세요!", "You are Phantom K. Choose your opening move to start the 24-turn escape!", in: lang)
        case .detectivesStart:
            return text("수사 개시! 운행 기록표를 추적해 괴도 K를 포위하세요.", "Chase begun! Track the Transit Log and close the net on Phantom K.", in: lang)
        case .phantomMoved(let slot, let ticket):
            return text("\(slot)턴: 괴도 K가 \(ticket.label(in: lang)) 이용", "Turn \(slot): Phantom K used \(ticket.label(in: lang))", in: lang)
        case .phantomSighted(let slot, let nodeId, let ko, let en):
            let name = lang == .ko ? ko : en
            return text("🚨 \(slot)턴 목격! \(name)(#\(nodeId))에 괴도 K 출현!", "🚨 TURN \(slot) SIGHTING! Phantom K spotted at \(name) (#\(nodeId))!", in: lang)
        case .policeMoved(let unitId, let nodeId, let ko, let en, let transport):
            let name = lang == .ko ? ko : en
            return "\(unitId) → \(name)(#\(nodeId)) (\(transport.label(in: lang)))"
        case .policeEntryDelayed(let unitId, let nodeId, let ko, let en):
            let name = lang == .ko ? ko : en
            return text("\(unitId) → \(name)(#\(nodeId)) 진입 대기 중 (다음 턴 도착)", "\(unitId) entering \(name) (#\(nodeId)) (arrives next turn)", in: lang)
        case .patrolSubwayBlocked(let nodeId, let ko, let en):
            let name = lang == .ko ? ko : en
            return text("🔒 순찰대는 지하철 불가(지상 택시·버스 전용) — \(name)(#\(nodeId)) 이동 불가", "🔒 Patrol is surface-only (Taxi/Bus only) — cannot take Subway to \(name) (#\(nodeId))", in: lang)
        case .unitTemporarilyBlocked(let unitId):
            return text("⛔ \(unitId)은(는) 현재 막혀 있습니다. 다른 형사가 인접 역을 비우면 이동할 수 있습니다.", "⛔ \(unitId) is temporarily blocked. Move another detective to free an adjacent station.", in: lang)
        case .expressStep2Required:
            return text("⚡ 급행 2/2 진행 중 — 두 번째 이동을 선택하세요 (취소 불가)", "⚡ Express 2/2 active — select your mandatory second move", in: lang)
        case .encounterStarted:
            return text("⚡ 동일 구역 조우! 하위 블록 미니 추격전이 시작됩니다!", "⚡ Zone encounter! Micro-block chase initiated!", in: lang)
        case .encounterEscaped:
            return text("하위 구역 추격 종료 — 광역 대구 지도로 복귀합니다.", "Micro chase ended — returning to full Daegu map.", in: lang)
        case .illegalMove:
            return text("이동 불가: 티켓 잔량 또는 경찰 점유를 확인하세요.", "Illegal move: check remaining tickets or occupancy.", in: lang)
        case .startFailed:
            return text("시나리오 초기화에 실패했습니다. 기존 판은 안전하게 보존되었습니다.", "Failed to initialize scenario. Previous match was preserved.", in: lang)
        case .aiStalled:
            return text("AI 진행 중 예외가 발생했습니다. 재시도하거나 타이틀로 돌아가세요.", "AI encountered an error. Tap Retry or return to Title.", in: lang)
        case .winner(let w):
            return winnerHeadline(w, in: lang)
        }
    }

    public static func winnerHeadline(_ winner: GameWinner, in lang: BOKKILanguage) -> String {
        switch winner {
        case .detectivesCaptured:
            return text("현장 검거 완료!", "PHANTOM K ARRESTED!", in: lang)
        case .detectivesSurroundedMrX:
            return text("완전 포위 검거!", "SURROUNDED & CAPTURED!", in: lang)
        case .waypointMissed:
            return text("필수 경유지 미달성 검거!", "WAYPOINT MISSED — ARRESTED!", in: lang)
        case .mrXSurvived24Slots:
            return text("괴도 K 막차 탈출 성공!", "PHANTOM K ESCAPED!", in: lang)
        case .mrXAllPoliceStuck:
            return text("수사대 전원 고립 — 괴도 K 승리!", "SQUAD IMMOBILIZED — PHANTOM K WINS!", in: lang)
        }
    }

    public static func winnerDetail(_ winner: GameWinner, slot: Int, in lang: BOKKILanguage) -> String {
        switch winner {
        case .detectivesCaptured:
            return text("\(slot)턴에 괴도 K의 도주로를 정확히 차단했습니다.", "Intercepted Phantom K directly on Turn \(slot).", in: lang)
        case .detectivesSurroundedMrX:
            return text("\(slot)턴에 모든 탈출 경로가 봉쇄되었습니다.", "All legal escape routes were sealed on Turn \(slot).", in: lang)
        case .waypointMissed:
            return text("제한 시간 내 필수 경유지 통과에 실패했습니다.", "Failed to clear the required secret waypoint in time.", in: lang)
        case .mrXSurvived24Slots:
            return text("\(slot)턴 심야 추격망을 끝까지 따돌렸습니다.", "Evaded the squad through all \(slot) midnight turns.", in: lang)
        case .mrXAllPoliceStuck:
            return text("수사대가 더 이상 이동할 티켓과 경로가 없습니다.", "Detectives ran out of legal moves and tickets.", in: lang)
        }
    }
}
