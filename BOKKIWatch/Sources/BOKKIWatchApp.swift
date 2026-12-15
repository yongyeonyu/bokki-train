import SwiftUI
import WatchKit
import WatchConnectivity
import BOKKICityData
import BOKKICore

@main
struct BOKKIWatchApp: App {
    @State private var bridge = WatchCompanionClient()

    var body: some Scene {
        WindowGroup {
            WatchRootView(client: bridge)
        }
    }
}

/// Role-Isolated Apple Watch Companion Receiver & Command Sender.
/// Automatically enforces wrist-down redaction via `WatchCompanionSnapshot.redactedForWristDown()`.
@Observable
@MainActor
final class WatchCompanionClient: NSObject {
    var liveSnapshot: WatchCompanionSnapshot? = nil
    var language: BOKKILanguage = .systemDefault
    var isConnected: Bool = false
    var isVisorUnlocked: Bool = false
    var selectedOptionIndex: Double = 0
    var statusNote: String? = nil
    private let daeguNames: [Int: (ko: String, en: String)] = {
        guard let g = try? CityGraph.loadBundledDaegu() else { return [:] }
        var map: [Int: (String, String)] = [:]
        for n in g.pack.nodes { map[n.id] = (n.nameKo, n.nameEn) }
        return map
    }()

    private let tutorialNames: [Int: (ko: String, en: String)] = {
        let pack = Case0TutorialScenario.makeCityPack()
        var map: [Int: (String, String)] = [:]
        for n in pack.nodes { map[n.id] = (n.nameKo, n.nameEn) }
        return map
    }()

    func stationName(for id: Int, matchId: String, maxSlots: Int) -> String {
        let lookup = (matchId.contains("tutorial") || maxSlots <= 6) ? tutorialNames : daeguNames
        if let pair = lookup[id] {
            return language == .ko ? "\(pair.ko)(#\(id))" : "\(pair.en) (#\(id))"
        }
        return "#\(id)"
    }

    override init() {
        super.init()
        activate()
    }

    func activate() {
        guard WCSession.isSupported() else { return }
        let s = WCSession.default
        s.delegate = self
        s.activate()
    }

    func sendSelectedMove(from snapshot: WatchCompanionSnapshot) {
        let idx = max(0, min(snapshot.legalOptions.count - 1, Int(selectedOptionIndex.rounded())))
        guard snapshot.legalOptions.indices.contains(idx) else { return }
        let option = snapshot.legalOptions[idx]

        let envelope: WatchCommandEnvelope
        if snapshot.role == .phantom {
            let cmd = MrXMoveCommand(
                toNode: option.toNode,
                actualTransport: option.transport,
                useBlackTicket: option.usesShadowPass,
                activateDoubleMove: option.activatesExpress2X
            )
            envelope = WatchCommandEnvelope(
                matchId: snapshot.matchId,
                sequence: snapshot.sequence,
                commandId: UUID().uuidString,
                role: .phantom,
                phantomMove: cmd
            )
        } else if snapshot.role == .detective {
            guard let unitIdx = snapshot.activeDetectiveUnitIndex else { return }
            let cmd = PoliceMoveCommand(unitIndex: unitIdx, toNode: option.toNode, transport: option.transport)
            envelope = WatchCommandEnvelope(
                matchId: snapshot.matchId,
                sequence: snapshot.sequence,
                commandId: UUID().uuidString,
                role: .detective,
                policeMove: cmd
            )
        } else {
            return
        }

        guard let data = try? JSONEncoder().encode(envelope) else { return }
        if WCSession.default.isReachable {
            statusNote = language == .ko ? "호스트 확인 중..." : "Confirming..."
            let lang = language
            WCSession.default.sendMessage(["bokki_watch_command_v1": data], replyHandler: { [weak self] reply in
                let accepted = (reply["accepted"] as? Bool) ?? false
                let reasonKo = (reply["reasonKo"] as? String) ?? (accepted ? "이동 확정 완료" : "명령이 거부되었습니다")
                let reasonEn = (reply["reasonEn"] as? String) ?? (accepted ? "Move confirmed" : "Command rejected")
                Task { @MainActor in
                    guard let self else { return }
                    if accepted {
                        WKInterfaceDevice.current().play(.success)
                        self.statusNote = (lang == .ko) ? reasonKo : reasonEn
                        self.isVisorUnlocked = false
                    } else {
                        WKInterfaceDevice.current().play(.failure)
                        self.statusNote = (lang == .ko) ? reasonKo : reasonEn
                    }
                }
            }, errorHandler: { [weak self] _ in
                Task { @MainActor in
                    WKInterfaceDevice.current().play(.failure)
                    self?.statusNote = (lang == .ko) ? "호스트 전송 실패" : "Host delivery failed"
                }
            })
        } else {
            WKInterfaceDevice.current().play(.failure)
            statusNote = language == .ko ? "iPhone/iPad 연결 대기" : "Waiting for host"
        }
    }

    /// Standalone 15-Second Offline Mini Deduction Glance preview when unpaired (Zero-Secret Demo).
    static func previewDetectiveGlance() -> WatchCompanionSnapshot? {
        let g = Case0TutorialScenario.makeGraph()
        let st = Case0TutorialScenario.makeInitialState(graph: g)
        return WatchCompanionSnapshot.project(graph: g, state: st, for: .detective, sequence: 0, activeDetectiveUnitIndex: 0)
    }
}

extension WatchCompanionClient: WCSessionDelegate {
    nonisolated func session(_ session: WCSession, activationDidCompleteWith activationState: WCSessionActivationState, error: Error?) {
        let ok = (activationState == .activated && session.isReachable)
        Task { @MainActor in self.isConnected = ok }
    }

    nonisolated func sessionReachabilityDidChange(_ session: WCSession) {
        let ok = session.isReachable
        Task { @MainActor in self.isConnected = ok }
    }

    nonisolated func session(_ session: WCSession, didReceiveMessage message: [String: Any]) {
        handleIncoming(message)
    }

    nonisolated func session(_ session: WCSession, didReceiveApplicationContext applicationContext: [String: Any]) {
        handleIncoming(applicationContext)
    }

    private nonisolated func handleIncoming(_ payload: [String: Any]) {
        guard let data = payload["bokki_watch_snapshot_v1"] as? Data,
              let snap = try? JSONDecoder().decode(WatchCompanionSnapshot.self, from: data) else {
            return
        }
        Task { @MainActor in
            self.liveSnapshot = snap
            self.selectedOptionIndex = 0
            self.isVisorUnlocked = false
            self.statusNote = nil
            if snap.isMyTurn {
                WKInterfaceDevice.current().play(.notification)
            }
        }
    }
}

// MARK: - Apple Watch Secret Wrist Visor & Mini Deduction View

struct WatchRootView: View {
    @Bindable var client: WatchCompanionClient
    @Environment(\.isLuminanceReduced) private var isLuminanceReduced
    @Environment(\.scenePhase) private var scenePhase

    var body: some View {
        let rawSnap = client.liveSnapshot ?? WatchCompanionClient.previewDetectiveGlance()
        let isDemo = (client.liveSnapshot == nil)
        let shouldRedact = isLuminanceReduced || scenePhase != .active || ((rawSnap?.isWristRedactedDefault ?? true) && !client.isVisorUnlocked)
        let displayed = shouldRedact ? rawSnap?.redactedForWristDown() : rawSnap

        NavigationStack {
            if let snap = displayed {
                ScrollView {
                    VStack(alignment: .leading, spacing: 8) {
                        HStack {
                            Text("BOKKI TRAIN")
                                .font(.system(size: 10, weight: .black, design: .monospaced))
                                .foregroundStyle(.yellow)
                            Spacer()
                            Text(roleBadge(snap.role, isDemo: isDemo))
                                .font(.system(size: 9.5, weight: .black, design: .monospaced))
                                .padding(.horizontal, 5)
                                .padding(.vertical, 2)
                                .background((snap.role == .phantom ? Color.purple : Color.cyan).opacity(0.24))
                                .foregroundStyle(snap.role == .phantom ? .purple : .cyan)
                                .clipShape(Capsule())
                        }

                        HStack(alignment: .firstTextBaseline, spacing: 6) {
                            Text("SLOT \(snap.slot)/\(snap.maxSlots)")
                                .font(.system(size: 16, weight: .black, design: .monospaced))
                                .foregroundStyle(.white)
                            Spacer()
                            if let nextRev = snap.nextRevealSlot {
                                Text(client.language == .ko ? "목격 T\(nextRev)" : "SIGHT T\(nextRev)")
                                    .font(.system(size: 10, weight: .bold, design: .monospaced))
                                    .foregroundStyle(.orange)
                            }
                        }

                        if isDemo {
                            VStack(alignment: .leading, spacing: 5) {
                                HStack(spacing: 5) {
                                    Image(systemName: "applewatch.radiowaves.left.and.right")
                                        .font(.system(size: 12, weight: .bold))
                                        .foregroundStyle(.cyan)
                                    Text(client.language == .ko ? "손목 바이저 대기" : "WRIST VISOR READY")
                                        .font(.system(size: 10.5, weight: .black, design: .monospaced))
                                        .foregroundStyle(.cyan)
                                }
                                Text(client.language == .ko
                                     ? "iPhone · iPad에서 대국 또는 카페 원탁을 시작하면 비밀 위치·목격 햅틱이 자동 동기화됩니다."
                                     : "Start a Solo or Cafe Table match on iPhone/iPad for live role-isolated sync & Taptic alerts.")
                                    .font(.system(size: 10))
                                    .foregroundStyle(.secondary)
                                    .fixedSize(horizontal: false, vertical: true)
                            }
                            .padding(8)
                            .frame(maxWidth: .infinity, alignment: .leading)
                            .background(Color.white.opacity(0.08))
                            .clipShape(RoundedRectangle(cornerRadius: 9))

                            HStack(spacing: 6) {
                                Label(client.language == .ko ? "손목 내림 자동 차폐" : "Auto-Redact", systemImage: "eye.slash.fill")
                                    .font(.system(size: 9.5, weight: .bold))
                                    .foregroundStyle(.purple)
                            }
                            .padding(.horizontal, 8)
                            .padding(.vertical, 5)
                            .frame(maxWidth: .infinity, alignment: .leading)
                            .background(Color.purple.opacity(0.18))
                            .clipShape(RoundedRectangle(cornerRadius: 7))
                        }

                        if let sNode = snap.lastSightingNode, let sSlot = snap.lastSightingSlot, sSlot > 0 {
                            let stLabel = client.stationName(for: sNode, matchId: snap.matchId, maxSlots: snap.maxSlots)
                            Text(client.language == .ko ? "📍 목격 T\(sSlot) · \(stLabel)" : "📍 T\(sSlot) · \(stLabel)")
                                .font(.system(size: 11.5, weight: .bold))
                                .foregroundStyle(.red)
                        }

                        // Phantom K Private Wrist Visor (Strictly Redacted on Wrist Down & Background!)
                        if snap.role == .phantom {
                            if shouldRedact {
                                Button {
                                    WKInterfaceDevice.current().play(.click)
                                    client.isVisorUnlocked = true
                                } label: {
                                    VStack(spacing: 4) {
                                        Image(systemName: "eye.slash.fill")
                                            .foregroundStyle(.purple)
                                        Text(client.language == .ko ? "비밀 바이저 잠김\n탭하여 내 위치 확인" : "VISOR LOCKED\nTap to Peek")
                                            .font(.system(size: 11, weight: .bold))
                                            .multilineTextAlignment(.center)
                                    }
                                    .frame(maxWidth: .infinity)
                                    .padding(.vertical, 10)
                                }
                                .buttonStyle(.borderedProminent)
                                .tint(.purple.opacity(0.35))
                                .accessibilityLabel(client.language == .ko ? "비밀 바이저 잠금 해제" : "Unlock private wrist visor")
                            } else if let secNode = snap.secretCurrentNode {
                                let name = (client.language == .ko ? snap.secretStationNameKo : snap.secretStationNameEn) ?? "#\(secNode)"
                                VStack(alignment: .leading, spacing: 4) {
                                    Text(client.language == .ko ? "🔒 현재 은신역" : "🔒 CURRENT NODE")
                                        .font(.system(size: 9.5, weight: .black, design: .monospaced))
                                        .foregroundStyle(.purple)
                                    Text("\(name) (#\(secNode))")
                                        .font(.system(size: 15, weight: .black))
                                        .foregroundStyle(.white)
                                }
                                .padding(8)
                                .frame(maxWidth: .infinity, alignment: .leading)
                                .background(Color.purple.opacity(0.24))
                                .clipShape(RoundedRectangle(cornerRadius: 8))
                            }
                        }

                        // Recent Public Tickets Strip
                        if !snap.recentPublicTickets.isEmpty {
                            HStack(spacing: 4) {
                                ForEach(Array(snap.recentPublicTickets.enumerated()), id: \.offset) { _, t in
                                    Text(ticketEmoji(t)).font(.system(size: 14))
                                }
                            }
                        }

                        // Digital Crown Move Selector when active & unlocked!
                        if !shouldRedact && !snap.legalOptions.isEmpty && !isDemo {
                            let idx = max(0, min(snap.legalOptions.count - 1, Int(client.selectedOptionIndex.rounded())))
                            let opt = snap.legalOptions[idx]
                            let stName = client.language == .ko ? opt.stationNameKo : opt.stationNameEn

                            VStack(spacing: 6) {
                                Text(client.language == .ko ? "크라운으로 역 선택 (\(idx + 1)/\(snap.legalOptions.count))" : "Crown: Move \(idx + 1)/\(snap.legalOptions.count)")
                                    .font(.system(size: 9.5, weight: .bold, design: .monospaced))
                                    .foregroundStyle(.yellow)

                                Text("\(stName) (#\(opt.toNode))")
                                    .font(.system(size: 14, weight: .black))
                                    .foregroundStyle(.white)
                                    .focusable(true)
                                    .digitalCrownRotation(
                                        $client.selectedOptionIndex,
                                        from: 0,
                                        through: Double(max(0, snap.legalOptions.count - 1)),
                                        by: 1,
                                        sensitivity: .medium,
                                        isContinuous: false,
                                        isHapticFeedbackEnabled: true
                                    )

                                Button(client.language == .ko ? "이동 확정" : "Confirm Move") {
                                    client.sendSelectedMove(from: snap)
                                }
                                .buttonStyle(.borderedProminent)
                                .tint(.yellow)
                                .foregroundStyle(.black)
                            }
                            .padding(.top, 4)
                        }

                        if let note = client.statusNote {
                            Text(note)
                                .font(.system(size: 10, weight: .bold))
                                .foregroundStyle(.green)
                        }
                    }
                    .padding(.horizontal, 4)
                }
                .onChange(of: scenePhase) { _, phase in
                    if phase != .active { client.isVisorUnlocked = false }
                }
                .onChange(of: isLuminanceReduced) { _, reduced in
                    if reduced { client.isVisorUnlocked = false }
                }
            }
        }
    }

    private func roleBadge(_ role: WatchRole, isDemo: Bool) -> String {
        if isDemo { return client.language == .ko ? "연결 대기" : "STANDBY" }
        switch role {
        case .phantom: return client.language == .ko ? "괴도 K" : "PHANTOM"
        case .detective: return client.language == .ko ? "수사대" : "SQUAD"
        case .spectator: return client.language == .ko ? "관전" : "VIEW"
        }
    }

    private func ticketEmoji(_ t: TicketType) -> String {
        switch t {
        case .taxi: return "🚕"
        case .bus: return "🚌"
        case .subway: return "🚇"
        case .black: return "🖤"
        }
    }
}
