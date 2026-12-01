import Foundation
import Combine
import CoreMotion
import WatchConnectivity
import WatchKit

/// All published state and motion samples are handled on the main queue.
/// WCSession delegates arrive on a background queue and explicitly hop to main.
final class WatchMotionController: NSObject, ObservableObject, WCSessionDelegate {
    @Published private(set) var x: Double = 0
    @Published private(set) var y: Double = 0
    @Published private(set) var isConnected = false
    @Published private(set) var isCalibrated = false
    @Published private(set) var isSampling = false
    @Published private(set) var connectionText = "正在连接 iPhone"
    @Published private(set) var motionText = "平放手腕，准备出发"
    @Published private(set) var lastDiscovery = "轻倾手腕，让雪球滚起来"

    private let motion = CMMotionManager()
    private var session: WCSession?
    private var neutralX: Double = 0
    private var neutralY: Double = 0
    private var latestGravity: CMAcceleration?
    private var lastSendAt: TimeInterval = 0
    private var lastHapticAt: TimeInterval = 0
    private var brakeUntil: TimeInterval = 0
    private var sequence = 0

    override init() {
        super.init()
        if WCSession.isSupported() {
            let connectivity = WCSession.default
            session = connectivity
            connectivity.delegate = self
            connectivity.activate()
        } else {
            connectionText = "此设备不支持连接"
        }
    }

    func start() {
        refreshConnection()
        guard !isSampling else { return }
        guard motion.isDeviceMotionAvailable else {
            motionText = "需要真机体验体感"
            return
        }
        isSampling = true
        isCalibrated = false
        latestGravity = nil
        x = 0
        y = 0
        motionText = "平放手腕，点按校准"
        motion.deviceMotionUpdateInterval = 1.0 / 30.0
        motion.startDeviceMotionUpdates(to: .main) { [weak self] sample, error in
            guard let self, self.isSampling else { return }
            if let error {
                self.motionText = "体感暂不可用"
                self.stop()
                // Keep the failure visible; avoid exposing a raw system error.
                _ = error
                return
            }
            guard let sample else { return }
            self.latestGravity = sample.gravity
            self.sample(sample.gravity)
        }
    }

    func stop() {
        guard isSampling else { return }
        motion.stopDeviceMotionUpdates()
        isSampling = false
        x = 0
        y = 0
        isCalibrated = false
        send(x: 0, y: 0, brake: true)
    }

    func calibrate() {
        guard isSampling, let gravity = latestGravity else {
            motionText = "等待体感数据"
            return
        }
        neutralX = gravity.x
        neutralY = gravity.y
        x = 0
        y = 0
        isCalibrated = true
        motionText = "已校准 · 轻轻倾斜"
        brakeUntil = Date().timeIntervalSince1970 + 0.25
        send(x: 0, y: 0, brake: true)
        WKInterfaceDevice.current().play(.click)
    }

    func brake() {
        x = 0
        y = 0
        brakeUntil = Date().timeIntervalSince1970 + 0.45
        send(x: 0, y: 0, brake: true)
        WKInterfaceDevice.current().play(.click)
    }

    private func sample(_ gravity: CMAcceleration) {
        let now = Date().timeIntervalSince1970
        // A gravity difference of 0.36 is roughly a gentle 21 degree tilt.
        // A 6% dead zone avoids slow drifting when a wrist is held still.
        let targetX = isCalibrated ? deadZone((gravity.x - neutralX) / 0.36) : 0
        let targetY = isCalibrated ? deadZone(-(gravity.y - neutralY) / 0.36) : 0
        if now < brakeUntil {
            x = 0
            y = 0
        } else {
            x += (targetX - x) * 0.22
            y += (targetY - y) * 0.22
        }
        guard now - lastSendAt >= 1.0 / 15.0 else { return }
        lastSendAt = now
        refreshConnection()
        send(x: x, y: y, brake: now < brakeUntil || !isCalibrated)
    }

    private func deadZone(_ value: Double) -> Double {
        let clamped = min(1.0, max(-1.0, value))
        let magnitude = abs(clamped)
        guard magnitude > 0.06 else { return 0 }
        return (clamped < 0 ? -1 : 1) * (magnitude - 0.06) / 0.94
    }

    private func send(x: Double, y: Double, brake: Bool) {
        guard let session, session.activationState == .activated,
              session.isReachable else { return }
        sequence += 1
        let packet = MotionPacket(x: x, y: y, brake: brake, sequence: sequence)
        session.sendMessage(packet.dictionary, replyHandler: nil) { [weak self] _ in
            DispatchQueue.main.async {
                self?.isConnected = false
                self?.connectionText = "连接中断 · 请打开 iPhone"
            }
        }
    }

    private func refreshConnection() {
        guard let session else { return }
        guard session.activationState == .activated else {
            isConnected = false
            connectionText = "正在连接 iPhone"
            return
        }
        isConnected = session.isReachable
        if !session.isCompanionAppInstalled {
            connectionText = "请先安装 iPhone 游戏"
        } else {
            connectionText = isConnected ? "iPhone 已连接" : "请打开 iPhone 游戏"
        }
    }

    private func receiveFeedback(_ feedback: GameFeedback) {
        if !feedback.detail.isEmpty { lastDiscovery = feedback.detail }
        let now = Date().timeIntervalSince1970
        guard isSampling, now - lastHapticAt > 0.35 else { return }
        lastHapticAt = now
        switch feedback.event {
        case .collision: WKInterfaceDevice.current().play(.click)
        case .gift: WKInterfaceDevice.current().play(.success)
        case .secret: WKInterfaceDevice.current().play(.notification)
        }
    }

    func session(_ session: WCSession, activationDidCompleteWith activationState: WCSessionActivationState,
                 error: Error?) {
        DispatchQueue.main.async { [weak self] in
            self?.refreshConnection()
            if error != nil { self?.connectionText = "连接失败 · 请重新打开游戏" }
        }
    }

    func sessionReachabilityDidChange(_ session: WCSession) {
        DispatchQueue.main.async { [weak self] in self?.refreshConnection() }
    }

    func session(_ session: WCSession, didReceiveMessage message: [String: Any]) {
        guard let feedback = GameFeedback(dictionary: message) else { return }
        DispatchQueue.main.async { [weak self] in self?.receiveFeedback(feedback) }
    }

    func session(_ session: WCSession, didReceiveMessage message: [String: Any],
                 replyHandler: @escaping ([String: Any]) -> Void) {
        self.session(session, didReceiveMessage: message)
        replyHandler(["received": true])
    }
}
