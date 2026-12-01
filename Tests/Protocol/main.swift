import Foundation

let original = MotionPacket(x: 0.35, y: -0.72, brake: true, sequence: 42, timestamp: 1234)
guard let decoded = MotionPacket(dictionary: original.dictionary) else {
    fatalError("Motion packet must decode")
}
precondition(decoded.x == original.x && decoded.y == original.y)
precondition(decoded.brake && decoded.sequence == 42 && decoded.timestamp == 1234)
precondition(MotionPacket(x: 8, y: -9).x == 1)
precondition(MotionPacket(x: 8, y: -9).y == -1)
precondition(MotionPacket(x: .nan, y: .infinity).x == 0)
precondition(MotionPacket(x: .nan, y: .infinity).y == 0)
precondition(MotionPacket(dictionary: ["type": "motion", "x": Double.nan, "y": 0]) == nil)
precondition(MotionPacket(dictionary: ["type": "motion", "x": "wrong", "y": 0]) == nil)
precondition(MotionPacket(dictionary: ["type": "feedback", "x": 0, "y": 0]) == nil)
for event in [FeedbackEvent.collision, .gift, .secret] {
    let feedback = GameFeedback(event: event, detail: "雪林惊喜")
    let restored = GameFeedback(dictionary: feedback.dictionary)
    precondition(restored?.event == event && restored?.detail == "雪林惊喜")
    precondition(PropertyListSerialization.propertyList(feedback.dictionary, isValidFor: .binary))
}
precondition(GameFeedback(dictionary: ["type": "feedback", "event": "unknown"]) == nil)
precondition(PropertyListSerialization.propertyList(original.dictionary, isValidFor: .binary))
print("PASS: motion / feedback round trips, bounds, invalid payloads, property-list transport")
