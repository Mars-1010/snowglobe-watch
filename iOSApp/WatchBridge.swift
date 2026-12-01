import Foundation
import WatchConnectivity
import Combine

/// Live controls are deliberately never queued: a stale tilt must not move the ball.
@MainActor
final class WatchBridge: NSObject, ObservableObject, WCSessionDelegate {
    @Published private(set) var isReachable = false
    @Published private(set) var isStreaming = false
    @Published private(set) var status = "可用屏幕摇杆游玩"

    var onMotion: ((MotionPacket) -> Void)?
    var onInputLost: (() -> Void)?
    private var session: WCSession?
    private var freshnessTimer: Timer?
    private var lastArrival: TimeInterval = 0
    private var lastSequence: Int?
    private var foreground = true

    func start() {
        guard WCSession.isSupported() else {
            status = "此设备支持屏幕摇杆"
            return
        }
        if session == nil {
            session = WCSession.default
            session?.delegate = self
            session?.activate()
        }
        if freshnessTimer == nil {
            freshnessTimer = Timer.scheduledTimer(withTimeInterval: 0.2, repeats: true) { [weak self] _ in
                Task { @MainActor in self?.checkFreshness() }
            }
        }
        refreshConnection()
    }

    func setForeground(_ active: Bool) {
        foreground = active
        if !active { clearInput() }
        refreshConnection()
    }

    func sendFeedback(_ feedback: GameFeedback) {
        guard foreground, let session, session.activationState == .activated,
              session.isReachable else { return }
        session.sendMessage(feedback.dictionary, replyHandler: nil, errorHandler: nil)
    }

    private func clearInput() {
        lastArrival = 0
        lastSequence = nil
        isStreaming = false
        onInputLost?()
    }

    private func refreshConnection() {
        guard let session else { return }
        isReachable = session.activationState == .activated && session.isReachable
        if !foreground {
            status = "游戏已暂停"
        } else if session.activationState != .activated {
            status = "正在连接 Apple Watch"
        } else if !session.isPaired {
            status = "连接手表，或使用屏幕摇杆"
        } else if !session.isWatchAppInstalled {
            status = "请在手表安装雪球漫游"
        } else if !isReachable {
            status = "打开手表上的雪球漫游"
        } else if isStreaming {
            status = "手表体感已连接"
        } else {
            status = "手表已连接 · 开始倾斜"
        }
        if !isReachable, isStreaming { clearInput() }
    }

    private func checkFreshness() {
        if isStreaming && Date().timeIntervalSince1970 - lastArrival > 0.5 {
            clearInput()
        }
        refreshConnection()
    }

    private func receive(_ packet: MotionPacket) {
        guard foreground, packet.x.isFinite, packet.y.isFinite else { return }
        let now = Date().timeIntervalSince1970
        // Permit sequence zero after a watch relaunch / interrupted stream.
        if now - lastArrival < 0.75, let previous = lastSequence,
           packet.sequence <= previous { return }
        lastSequence = packet.sequence
        lastArrival = now
        isStreaming = true
        onMotion?(packet)
        refreshConnection()
    }

    nonisolated func session(_ session: WCSession,
                             activationDidCompleteWith activationState: WCSessionActivationState,
                             error: Error?) {
        Task { @MainActor [weak self] in self?.refreshConnection() }
    }

    nonisolated func sessionReachabilityDidChange(_ session: WCSession) {
        Task { @MainActor [weak self] in self?.refreshConnection() }
    }

    nonisolated func sessionWatchStateDidChange(_ session: WCSession) {
        Task { @MainActor [weak self] in self?.refreshConnection() }
    }

    nonisolated func sessionDidBecomeInactive(_ session: WCSession) {
        Task { @MainActor [weak self] in
            self?.clearInput()
            self?.refreshConnection()
        }
    }

    nonisolated func sessionDidDeactivate(_ session: WCSession) {
        session.activate()
        Task { @MainActor [weak self] in
            self?.clearInput()
            self?.refreshConnection()
        }
    }

    nonisolated func session(_ session: WCSession, didReceiveMessage message: [String: Any]) {
        guard let packet = MotionPacket(dictionary: message) else { return }
        Task { @MainActor [weak self] in self?.receive(packet) }
    }

    nonisolated func session(_ session: WCSession, didReceiveMessage message: [String: Any],
                             replyHandler: @escaping ([String: Any]) -> Void) {
        replyHandler(["received": true])
        self.session(session, didReceiveMessage: message)
    }
}
