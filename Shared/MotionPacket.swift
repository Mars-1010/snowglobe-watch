import Foundation

/// Small property-list payload shared by the iOS and watchOS targets.
/// x points right; y points toward the bottom of the map (positive world z).
struct MotionPacket {
    let x: Double
    let y: Double
    let brake: Bool
    let sequence: Int
    let timestamp: TimeInterval

    init(x: Double, y: Double, brake: Bool = false, sequence: Int = 0,
         timestamp: TimeInterval = Date().timeIntervalSince1970) {
        self.x = x.isFinite ? min(1, max(-1, x)) : 0
        self.y = y.isFinite ? min(1, max(-1, y)) : 0
        self.brake = brake
        self.sequence = sequence
        self.timestamp = timestamp
    }

    init?(dictionary: [String: Any]) {
        guard dictionary["type"] as? String == "motion",
              let x = (dictionary["x"] as? NSNumber)?.doubleValue,
              let y = (dictionary["y"] as? NSNumber)?.doubleValue,
              x.isFinite, y.isFinite else { return nil }
        self.init(x: x, y: y,
                  brake: dictionary["brake"] as? Bool ?? false,
                  sequence: (dictionary["sequence"] as? NSNumber)?.intValue ?? 0,
                  timestamp: (dictionary["timestamp"] as? NSNumber)?.doubleValue ?? 0)
    }

    var dictionary: [String: Any] {
        ["type": "motion", "x": x, "y": y, "brake": brake,
         "sequence": sequence, "timestamp": timestamp]
    }
}

enum FeedbackEvent: String {
    case collision
    case gift
    case secret
}

struct GameFeedback {
    let event: FeedbackEvent
    let detail: String

    init(event: FeedbackEvent, detail: String = "") {
        self.event = event
        self.detail = detail
    }

    init?(dictionary: [String: Any]) {
        guard dictionary["type"] as? String == "feedback",
              let rawEvent = dictionary["event"] as? String,
              let event = FeedbackEvent(rawValue: rawEvent) else { return nil }
        self.init(event: event, detail: dictionary["detail"] as? String ?? "")
    }

    var dictionary: [String: Any] {
        ["type": "feedback", "event": event.rawValue, "detail": detail]
    }
}
