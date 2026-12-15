import Foundation
import BOKKICore
#if canImport(WatchConnectivity)
import WatchConnectivity
#endif

public struct WatchCommandAck: Sendable, Equatable {
    public let accepted: Bool
    public let reasonKo: String
    public let reasonEn: String

    public init(accepted: Bool, reasonKo: String, reasonEn: String) {
        self.accepted = accepted
        self.reasonKo = reasonKo
        self.reasonEn = reasonEn
    }
}

/// Role-Isolated iOS/iPadOS <-> Apple Watch Bridge (`WatchConnectivity`).
/// Strictly honors `WatchCompanionSnapshot` disclosure rules (never posts secrets to local notifications!).
@MainActor
public final class WatchSessionBridge: NSObject {
    public static let shared = WatchSessionBridge()

    public var onCommandEnvelopeReceived: ((WatchCommandEnvelope) -> WatchCommandAck)?
    public private(set) var isPairedAndReachable: Bool = false
    public private(set) var lastBroadcastSequence: UInt64 = 0
    private var pendingSnapshot: WatchCompanionSnapshot? = nil

    private override init() {
        super.init()
    }

    public func activate() {
        #if canImport(WatchConnectivity) && os(iOS)
        guard WCSession.isSupported() else { return }
        let session = WCSession.default
        session.delegate = self
        session.activate()
        #endif
    }

    /// Sends a strictly role-projected `WatchCompanionSnapshot` to a paired Apple Watch.
    /// Buffers the latest snapshot so if WCSession activates after match entry, it flushes automatically.
    public func broadcast(snapshot: WatchCompanionSnapshot) {
        // Double-check security invariant before touching the wire!
        assert(!snapshot.allowLockScreenOrNotificationSecret, "Secrets must NEVER enter lock-screen or notification payloads.")
        pendingSnapshot = snapshot
        lastBroadcastSequence = snapshot.sequence

        #if canImport(WatchConnectivity) && os(iOS)
        guard WCSession.isSupported() else { return }
        let session = WCSession.default
        guard session.activationState == .activated, session.isPaired, session.isWatchAppInstalled else { return }
        guard let data = try? JSONEncoder().encode(snapshot) else { return }
        let payload: [String: Any] = ["bokki_watch_snapshot_v1": data]

        if session.isReachable {
            session.sendMessage(payload, replyHandler: nil, errorHandler: nil)
        }
        try? session.updateApplicationContext(payload)
        #endif
    }

    private func flushPendingSnapshotIfReady() {
        guard let snap = pendingSnapshot else { return }
        broadcast(snapshot: snap)
    }
}

#if canImport(WatchConnectivity) && os(iOS)
extension WatchSessionBridge: WCSessionDelegate {
    nonisolated public func session(_ session: WCSession, activationDidCompleteWith activationState: WCSessionActivationState, error: Error?) {
        let activated = (activationState == .activated)
        let reachable = (activated && session.isPaired && session.isReachable)
        Task { @MainActor in
            self.isPairedAndReachable = reachable
            if activated {
                self.flushPendingSnapshotIfReady()
            }
        }
    }

    nonisolated public func sessionDidBecomeInactive(_ session: WCSession) {}

    nonisolated public func sessionDidDeactivate(_ session: WCSession) {
        session.activate()
    }

    nonisolated public func sessionReachabilityDidChange(_ session: WCSession) {
        let reachable = session.isPaired && session.isReachable
        Task { @MainActor in
            self.isPairedAndReachable = reachable
            if reachable {
                self.flushPendingSnapshotIfReady()
            }
        }
    }

    nonisolated public func session(_ session: WCSession, didReceiveMessage message: [String: Any]) {
        guard let data = message["bokki_watch_command_v1"] as? Data,
              let envelope = try? JSONDecoder().decode(WatchCommandEnvelope.self, from: data) else {
            return
        }
        Task { @MainActor in
            _ = self.onCommandEnvelopeReceived?(envelope)
        }
    }

    private struct UncheckedReplyBox: @unchecked Sendable {
        let invoke: ([String: Any]) -> Void
    }

    nonisolated public func session(_ session: WCSession, didReceiveMessage message: [String: Any], replyHandler: @escaping ([String: Any]) -> Void) {
        guard let data = message["bokki_watch_command_v1"] as? Data,
              let envelope = try? JSONDecoder().decode(WatchCommandEnvelope.self, from: data) else {
            replyHandler(["accepted": false, "reasonKo": "잘못된 명령 형식", "reasonEn": "Invalid command payload"])
            return
        }
        let box = UncheckedReplyBox(invoke: replyHandler)
        Task { @MainActor in
            let ack = self.onCommandEnvelopeReceived?(envelope) ?? WatchCommandAck(
                accepted: false,
                reasonKo: "활성 대국이 없습니다",
                reasonEn: "No active match on host"
            )
            box.invoke([
                "accepted": ack.accepted,
                "reasonKo": ack.reasonKo,
                "reasonEn": ack.reasonEn
            ])
        }
    }
}
#endif
