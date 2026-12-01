import SwiftUI
import SceneKit
import UIKit
import simd

private struct GroundPoint {
    var x: Float = 0
    var z: Float = 0
    var length: Float { sqrt(x * x + z * z) }
    static func + (lhs: Self, rhs: Self) -> Self { .init(x: lhs.x + rhs.x, z: lhs.z + rhs.z) }
    static func * (lhs: Self, rhs: Float) -> Self { .init(x: lhs.x * rhs, z: lhs.z * rhs) }
}

private enum TreeKind { case snow, gift, secret }

private final class SnowTree {
    let node: SCNNode
    let point: GroundPoint
    let kind: TreeKind
    var lastHit: TimeInterval = -100
    var hits = 0
    var droppedGift = false
    init(node: SCNNode, point: GroundPoint, kind: TreeKind) {
        self.node = node
        self.point = point
        self.kind = kind
    }
}

private struct WorldGift {
    let node: SCNNode
    let point: GroundPoint
    let readyAt: TimeInterval
}

/// A small, entirely procedural world. Main-thread simulation keeps SceneKit and
/// SwiftUI state in one place; no game state is mutated from renderer callbacks.
@MainActor
final class SnowWorld: NSObject, ObservableObject {
    @Published private(set) var gifts = 0
    @Published private(set) var discoveries = 0
    @Published private(set) var secretHits = 0
    @Published private(set) var secretFound = false
    @Published private(set) var isComplete = false
    @Published private(set) var isPaused = true
    @Published private(set) var toast = ""
    @Published private(set) var ballSize = "小雪球"

    let scene = SCNScene()
    let cameraNode = SCNNode()
    var onFeedback: ((GameFeedback) -> Void)?

    private let worldRoot = SCNNode()
    private let ballRoot = SCNNode()
    private let ballVisual = SCNNode()
    private let cabin = SCNNode()
    private var trees: [SnowTree] = []
    private var presents: [WorldGift] = []
    private var tracks: [SCNNode] = []
    private var trackIndex = 0
    private var trackDistance: Float = 0
    private var point = GroundPoint(x: 0, z: 6)
    private var velocity = GroundPoint()
    private var joystick = GroundPoint()
    private var isTouching = false
    private var watchAxis = GroundPoint()
    private var watchLastArrival: TimeInterval = 0
    private var radius: Float = 0.55
    private var travelled: Float = 0
    private var time: TimeInterval = 0
    private var toastUntil: TimeInterval = 0
    private var lastFrame: TimeInterval = 0
    private var displayLink: CADisplayLink?
    private var active = false
    private var snowDiscovered = false

    override init() {
        super.init()
        buildScene()
        updateBall()
        updateCamera(dt: 1)
    }

    func setActive(_ value: Bool) {
        active = value
        if value {
            if displayLink == nil {
                let link = CADisplayLink(target: self, selector: #selector(frame(_:)))
                link.preferredFrameRateRange = CAFrameRateRange(minimum: 30, maximum: 60, preferred: 60)
                link.add(to: .main, forMode: .common)
                displayLink = link
            }
        } else {
            displayLink?.invalidate()
            displayLink = nil
            lastFrame = 0
            stopControls()
            isPaused = true
        }
        scene.isPaused = isPaused || !active
    }

    func begin() {
        isPaused = false
        scene.isPaused = false
        lastFrame = 0
        showToast("撞一撞挂着金色彩灯的树")
    }

    func togglePause() {
        isPaused.toggle()
        stopControls()
        lastFrame = 0
        scene.isPaused = isPaused
    }

    func setJoystick(x: Double, y: Double, touching: Bool) {
        isTouching = touching
        joystick = GroundPoint(x: Float(x), z: Float(y))
    }

    func receiveWatch(_ packet: MotionPacket) {
        guard active && !isPaused else { return }
        watchAxis = GroundPoint(x: Float(max(-1, min(1, packet.x))),
                                z: Float(max(-1, min(1, packet.y))))
        watchLastArrival = Date().timeIntervalSince1970
        // Touch controls take precedence, including while the watch awaits calibration.
        if packet.brake && !isTouching { brake() }
    }

    func loseWatchInput() {
        watchAxis = GroundPoint()
        watchLastArrival = 0
        // Stop immediately on stream loss rather than preserving momentum.
        if !isTouching { velocity = GroundPoint() }
    }

    func brake() { velocity = velocity * 0.12 }

    func reset() {
        stopControls()
        point = GroundPoint(x: 0, z: 6)
        radius = 0.55
        travelled = 0
        trackDistance = 0
        time = 0
        gifts = 0
        discoveries = 0
        secretHits = 0
        secretFound = false
        isComplete = false
        snowDiscovered = false
        ballSize = "小雪球"
        ballVisual.orientation = SCNQuaternion(0, 0, 0, 1)
        for tree in trees {
            tree.lastHit = -100
            tree.hits = 0
            tree.droppedGift = false
            tree.node.removeAllActions()
            tree.node.eulerAngles = SCNVector3Zero
        }
        for gift in presents { gift.node.removeFromParentNode() }
        presents.removeAll()
        for track in tracks { track.isHidden = true }
        worldRoot.childNode(withName: "secretGlow", recursively: true)?.isHidden = true
        cabin.removeAllActions()
        cabin.isHidden = true
        cabin.position.y = -3
        updateBall()
        updateCamera(dt: 1)
        isPaused = false
        scene.isPaused = !active
        lastFrame = 0
        showToast("新的雪地，新的惊喜")
    }

    private func stopControls() {
        joystick = GroundPoint()
        isTouching = false
        watchAxis = GroundPoint()
        watchLastArrival = 0
        velocity = GroundPoint()
    }

    @objc private func frame(_ link: CADisplayLink) {
        guard active else { return }
        defer { lastFrame = link.timestamp }
        guard !isPaused, lastFrame > 0 else { return }
        let dt = Float(min(0.04, max(0, link.timestamp - lastFrame)))
        time += Double(dt)
        if !toast.isEmpty && time > toastUntil { toast = "" }

        let freshWatch = Date().timeIntervalSince1970 - watchLastArrival <= 0.5
        if !freshWatch && watchLastArrival > 0 { loseWatchInput() }
        var axis = isTouching ? joystick : (freshWatch ? watchAxis : GroundPoint())
        if axis.length > 1 { axis = axis * (1 / axis.length) }
        velocity = (velocity + axis * (9.0 * dt)) * exp(-1.9 * dt)
        if velocity.length > 4.2 { velocity = velocity * (4.2 / velocity.length) }
        let oldPoint = point
        point = point + velocity * dt
        if point.length > 17.7 {
            let normal = point * (1 / point.length)
            point = normal * 17.7
            velocity = velocity * -0.35
        }
        resolveTreeCollisions()
        let moved = GroundPoint(x: point.x - oldPoint.x, z: point.z - oldPoint.z)
        let distance = moved.length
        if distance > 0.001 {
            travelled += distance
            radius = min(0.94, 0.55 + travelled * 0.0022)
            let axis3D = simd_normalize(SIMD3<Float>(moved.z, 0, -moved.x))
            let turn = simd_quatf(angle: distance / radius, axis: axis3D)
            ballVisual.simdOrientation = simd_normalize(turn * ballVisual.simdOrientation)
            trackDistance += distance
            if trackDistance > 0.28 { leaveTrack(); trackDistance = 0 }
        }
        let sizeName = radius > 0.82 ? "大雪球" : (radius > 0.66 ? "长大啦" : "小雪球")
        if ballSize != sizeName { ballSize = sizeName }
        collectGifts()
        updateBall()
        updateCamera(dt: dt)
        if !isComplete && gifts == 3 && secretFound {
            isComplete = true
            showToast("你找齐了雪林的秘密！", duration: 6)
            onFeedback?(GameFeedback(event: .secret, detail: "雪林探索完成"))
        }
    }

    private func resolveTreeCollisions() {
        for tree in trees {
            var normal = GroundPoint(x: point.x - tree.point.x, z: point.z - tree.point.z)
            let minimumDistance = radius + 0.4
            let distance = normal.length
            guard distance < minimumDistance else { continue }
            normal = distance < 0.001 ? GroundPoint(x: 0, z: 1) : normal * (1 / distance)
            point = tree.point + normal * minimumDistance
            let impactSpeed = velocity.length
            let dot = velocity.x * normal.x + velocity.z * normal.z
            if dot < 0 { velocity = velocity + normal * (-1.55 * dot) }
            guard impactSpeed > 0.55, time - tree.lastHit > 1.1 else { continue }
            tree.lastHit = time
            tree.hits += 1
            wobble(tree.node)
            puff(at: SCNVector3(tree.point.x, 1.8, tree.point.z), color: .white, count: 13)
            onFeedback?(GameFeedback(event: .collision, detail: "树上的雪落下来啦"))
            if !snowDiscovered {
                snowDiscovered = true
                discoveries += 1
                showToast("发现：树上的雪会下小雪雨")
            }
            switch tree.kind {
            case .snow: break
            case .gift:
                if !tree.droppedGift {
                    tree.droppedGift = true
                    dropGift(from: tree)
                    showToast("一份礼物掉下来了，滚过去捡起来！")
                }
            case .secret:
                secretHits = min(tree.hits, 3)
                if !secretFound && tree.hits >= 3 { revealCabin() }
                else if !secretFound { showToast("这棵星星树有秘密 · \(secretHits)/3") }
            }
        }
    }

    private func dropGift(from tree: SnowTree) {
        let direction = GroundPoint(x: point.x - tree.point.x, z: point.z - tree.point.z)
        let normal = direction * (1 / max(direction.length, 0.01))
        let location = tree.point + normal * 1.65
        let gift = makePresent(color: UIColor(hex: 0xC96658))
        gift.position = SCNVector3(tree.point.x, 2.1, tree.point.z)
        worldRoot.addChildNode(gift)
        let landing = SCNVector3(location.x, 0.32, location.z)
        let fall = SCNAction.move(to: landing, duration: 0.5)
        fall.timingMode = .easeOut
        gift.runAction(.sequence([fall, .repeatForever(.sequence([
            .moveBy(x: 0, y: 0.13, z: 0, duration: 0.8),
            .moveBy(x: 0, y: -0.13, z: 0, duration: 0.8)
        ]))]))
        presents.append(WorldGift(node: gift, point: location, readyAt: time + 0.55))
    }

    private func collectGifts() {
        for index in presents.indices.reversed() {
            let gift = presents[index]
            guard time >= gift.readyAt else { continue }
            let delta = GroundPoint(x: point.x - gift.point.x, z: point.z - gift.point.z)
            if delta.length < radius + 0.45 {
                puff(at: gift.node.presentation.position, color: UIColor(hex: 0xF5D992), count: 11)
                gift.node.removeFromParentNode()
                presents.remove(at: index)
                gifts += 1
                if gifts == 1 { discoveries += 1 }
                showToast("收下一份冬日礼物 · \(gifts)/3")
                onFeedback?(GameFeedback(event: .gift, detail: "收集礼物 \(gifts)/3"))
            }
        }
    }

    private func revealCabin() {
        secretFound = true
        discoveries += 1
        cabin.isHidden = false
        cabin.runAction(.move(to: SCNVector3(-0.4, 0, -11.5), duration: 1.4))
        worldRoot.childNode(withName: "secretGlow", recursively: true)?.isHidden = false
        puff(at: SCNVector3(-0.4, 0.8, -11.5), color: UIColor(hex: 0xF5D992), count: 30)
        showToast("隐藏彩蛋：星星树唤醒了冬日小屋", duration: 5)
        onFeedback?(GameFeedback(event: .secret, detail: "发现冬日小屋"))
    }

    private func showToast(_ message: String, duration: TimeInterval = 3.5) {
        toast = message
        toastUntil = time + duration
    }

    private func updateBall() {
        ballRoot.position = SCNVector3(point.x, radius + 0.025, point.z)
        ballRoot.scale = SCNVector3(radius, radius, radius)
    }

    private func updateCamera(dt: Float) {
        let target = SCNVector3(point.x * 0.84, 10.5, point.z + 12.5)
        let factor = min(1, dt * 4.2)
        cameraNode.position = SCNVector3(
            cameraNode.position.x + (target.x - cameraNode.position.x) * factor,
            cameraNode.position.y + (target.y - cameraNode.position.y) * factor,
            cameraNode.position.z + (target.z - cameraNode.position.z) * factor)
        cameraNode.look(at: SCNVector3(point.x * 0.96, 0, point.z - 2.8))
    }

    private func leaveTrack() {
        let track: SCNNode
        if tracks.count < 180 {
            track = SCNNode(geometry: SCNCylinder(radius: 0.52, height: 0.013))
            track.geometry?.firstMaterial = material(UIColor(hex: 0xB9CED4).withAlphaComponent(0.5))
            track.castsShadow = false
            worldRoot.addChildNode(track)
            tracks.append(track)
        } else {
            track = tracks[trackIndex]
            trackIndex = (trackIndex + 1) % tracks.count
        }
        track.position = SCNVector3(point.x, 0.018, point.z)
        track.scale = SCNVector3(radius / 0.55, 1, radius / 0.55 * 0.7)
        track.isHidden = false
    }

    private func buildScene() {
        scene.background.contents = UIColor(hex: 0xD8E7EC)
        scene.fogColor = UIColor(hex: 0xD8E7EC)
        scene.fogStartDistance = 32
        scene.fogEndDistance = 70
        scene.rootNode.addChildNode(worldRoot)
        cameraNode.camera = SCNCamera()
        cameraNode.camera?.fieldOfView = 49
        cameraNode.camera?.zFar = 100
        cameraNode.camera?.wantsHDR = true
        cameraNode.camera?.exposureOffset = 0.2
        scene.rootNode.addChildNode(cameraNode)

        let ambient = SCNNode()
        ambient.light = SCNLight()
        ambient.light?.type = .ambient
        ambient.light?.color = UIColor(hex: 0xCBDFEC)
        ambient.light?.intensity = 750
        scene.rootNode.addChildNode(ambient)
        let sun = SCNNode()
        sun.light = SCNLight()
        sun.light?.type = .directional
        sun.light?.color = UIColor(hex: 0xFFF0D8)
        sun.light?.intensity = 1100
        sun.light?.castsShadow = true
        sun.light?.shadowMode = .deferred
        sun.light?.shadowSampleCount = 8
        sun.light?.shadowRadius = 5
        sun.light?.shadowMapSize = CGSize(width: 1024, height: 1024)
        sun.light?.shadowColor = UIColor(hex: 0x7193A8).withAlphaComponent(0.26)
        sun.eulerAngles = SCNVector3(-Float.pi / 3, -Float.pi / 5, 0)
        scene.rootNode.addChildNode(sun)

        let ground = SCNNode(geometry: SCNCylinder(radius: 20.5, height: 0.55))
        ground.position.y = -0.275
        ground.geometry?.firstMaterial = material(UIColor(hex: 0xF1F6F4))
        worldRoot.addChildNode(ground)
        let base = SCNNode(geometry: SCNCylinder(radius: 20.3, height: 0.9))
        base.position.y = -1
        base.geometry?.firstMaterial = material(UIColor(hex: 0xAFCBD3))
        worldRoot.addChildNode(base)

        let layout: [(Float, Float, TreeKind, Float)] = [
            (-3, 2, .gift, 1.0), (3.5, -3, .gift, 1.12), (-5.5, -7, .gift, 0.95),
            (0.2, -6.8, .secret, 1.25),
            (-5, 5, .snow, 0.9), (4.5, 4, .snow, 1.05), (-7, 0, .snow, 1.16),
            (6.5, 0, .snow, 0.92), (-2, -2.5, .snow, 0.8), (7.5, -6, .snow, 1.1),
            (-9.5, -4, .snow, 1.15), (-9, -9, .snow, 0.9), (5.5, -10, .snow, 1.1),
            (-4, -12, .snow, 1.1), (3, -13, .snow, 0.88), (10, 3, .snow, 1.1),
            (-9, 8, .snow, 1.15), (6.5, 9, .snow, 0.9), (-1, 11, .snow, 0.85),
            (-12, 2, .snow, 0.85), (11, -4, .snow, 1.1), (-12, -7, .snow, 1.15)
        ]
        for (x, z, kind, scale) in layout {
            let node = makeTree(kind: kind, scale: scale)
            node.position = SCNVector3(x, 0, z)
            worldRoot.addChildNode(node)
            trees.append(SnowTree(node: node, point: GroundPoint(x: x, z: z), kind: kind))
        }
        for index in 0..<34 {
            let angle = Float(index) / 34 * .pi * 2
            let distance: Float = 19 + Float(index % 3) * 0.8
            let tree = makeTree(kind: .snow, scale: 0.75 + Float(index % 4) * 0.1)
            tree.position = SCNVector3(cos(angle) * distance, -0.05, sin(angle) * distance)
            worldRoot.addChildNode(tree)
        }
        buildCabin()
        makeLantern(at: SCNVector3(-2.5, 0, 7.5))
        makeLantern(at: SCNVector3(2.5, 0, 7.5))
        makeLantern(at: SCNVector3(3.2, 0, -8.2))
        buildBall()
        addSnowfall()
        scene.isPaused = true
    }

    private func buildBall() {
        ballRoot.addChildNode(ballVisual)
        let snowball = SCNNode(geometry: SCNSphere(radius: 1))
        (snowball.geometry as? SCNSphere)?.segmentCount = 32
        snowball.geometry?.firstMaterial = material(UIColor(hex: 0xFFFCF0))
        ballVisual.addChildNode(snowball)
        // Subtle raised patches make rotation visible without a texture asset.
        for index in 0..<9 {
            let theta = Float(index) * 2.39996
            let y = 1 - Float(index + 1) / 5
            let r = sqrt(max(0, 1 - y * y))
            let patch = SCNNode(geometry: SCNSphere(radius: 0.14))
            patch.scale = SCNVector3(1, 0.6, 1)
            patch.position = SCNVector3(cos(theta) * r * 0.91, y * 0.91, sin(theta) * r * 0.91)
            patch.geometry?.firstMaterial = material(UIColor(hex: 0xE4EEEC))
            ballVisual.addChildNode(patch)
        }
        let cap = SCNNode(geometry: SCNSphere(radius: 0.15))
        cap.position = SCNVector3(0.25, 0.94, 0.15)
        cap.geometry?.firstMaterial = material(UIColor(hex: 0xE9C47C))
        ballVisual.addChildNode(cap)
        worldRoot.addChildNode(ballRoot)
    }

    private func makeTree(kind: TreeKind, scale: Float) -> SCNNode {
        let root = SCNNode()
        let trunk = SCNNode(geometry: SCNCylinder(radius: 0.23, height: 0.85))
        trunk.position.y = 0.4
        trunk.geometry?.firstMaterial = material(UIColor(hex: 0x826F5E))
        root.addChildNode(trunk)
        let foliage = kind == .secret ? UIColor(hex: 0x6D8495) : UIColor(hex: 0x477668)
        for layer in 0..<3 {
            let layerRadius = CGFloat(1.1 - Double(layer) * 0.28)
            let height = CGFloat(1.3 - Double(layer) * 0.14)
            let cone = SCNCone(topRadius: 0.07, bottomRadius: layerRadius, height: height)
            cone.radialSegmentCount = 16
            let branch = SCNNode(geometry: cone)
            branch.position.y = 1 + Float(layer) * 0.62
            cone.firstMaterial = material(foliage)
            root.addChildNode(branch)
            let snow = SCNNode(geometry: SCNCone(topRadius: 0.04, bottomRadius: layerRadius * 0.85,
                                               height: height * 0.78))
            snow.position.y = branch.position.y + Float(height * 0.17)
            snow.geometry?.firstMaterial = material(UIColor(hex: 0xF1F5F0))
            root.addChildNode(snow)
        }
        if kind == .gift {
            for index in 0..<7 {
                let angle = Float(index) * .pi * 2 / 7
                let lamp = SCNNode(geometry: SCNSphere(radius: 0.105))
                lamp.position = SCNVector3(cos(angle) * 0.77, 1.24 + sin(angle * 2) * 0.1,
                                          sin(angle) * 0.77)
                lamp.geometry?.firstMaterial = glowing(UIColor(hex: 0xF3CE80))
                root.addChildNode(lamp)
            }
            let marker = makePresent(color: UIColor(hex: 0xBF665D))
            marker.scale = SCNVector3(0.55, 0.55, 0.55)
            marker.position = SCNVector3(0, 3.1, 0)
            root.addChildNode(marker)
        } else if kind == .secret {
            let star = SCNNode(geometry: SCNSphere(radius: 0.22))
            star.geometry?.firstMaterial = glowing(UIColor(hex: 0xD5B4E8))
            star.position.y = 3.12
            root.addChildNode(star)
            let orbit = SCNNode(geometry: SCNTorus(ringRadius: 0.34, pipeRadius: 0.025))
            orbit.geometry?.firstMaterial = glowing(UIColor(hex: 0xF1D894))
            orbit.position.y = 3.12
            orbit.eulerAngles.x = .pi / 3
            orbit.runAction(.repeatForever(.rotateBy(x: 0, y: .pi * 2, z: 0, duration: 5)))
            root.addChildNode(orbit)
        }
        root.scale = SCNVector3(scale, scale, scale)
        return root
    }

    private func makePresent(color: UIColor) -> SCNNode {
        let root = SCNNode()
        let box = SCNNode(geometry: SCNBox(width: 0.52, height: 0.48, length: 0.52, chamferRadius: 0.055))
        box.geometry?.firstMaterial = material(color)
        root.addChildNode(box)
        for size in [SCNVector3(0.1, 0.5, 0.54), SCNVector3(0.54, 0.5, 0.1)] {
            let ribbon = SCNNode(geometry: SCNBox(width: CGFloat(size.x), height: CGFloat(size.y),
                                                length: CGFloat(size.z), chamferRadius: 0.01))
            ribbon.geometry?.firstMaterial = material(UIColor(hex: 0xF2DDA9))
            root.addChildNode(ribbon)
        }
        let bow = SCNNode(geometry: SCNTorus(ringRadius: 0.13, pipeRadius: 0.035))
        bow.position.y = 0.29
        bow.scale = SCNVector3(1, 1, 0.55)
        bow.geometry?.firstMaterial = material(UIColor(hex: 0xF2DDA9))
        root.addChildNode(bow)
        return root
    }

    private func buildCabin() {
        let house = SCNNode(geometry: SCNBox(width: 2.6, height: 1.9, length: 2.1, chamferRadius: 0.12))
        house.position.y = 1
        house.geometry?.firstMaterial = material(UIColor(hex: 0x987B65))
        cabin.addChildNode(house)
        let roof = SCNNode(geometry: SCNPyramid(width: 3.4, height: 1.2, length: 2.8))
        roof.position.y = 2.45
        roof.geometry?.firstMaterial = material(UIColor(hex: 0xFAF6EA))
        cabin.addChildNode(roof)
        for x: Float in [-0.75, 0.75] {
            let window = SCNNode(geometry: SCNBox(width: 0.52, height: 0.6, length: 0.06, chamferRadius: 0.07))
            window.position = SCNVector3(x, 1.25, 1.08)
            window.geometry?.firstMaterial = glowing(UIColor(hex: 0xF3CB7D))
            cabin.addChildNode(window)
        }
        let door = SCNNode(geometry: SCNBox(width: 0.55, height: 1.15, length: 0.08, chamferRadius: 0.04))
        door.position = SCNVector3(0, 0.62, 1.1)
        door.geometry?.firstMaterial = material(UIColor(hex: 0x4D6E64))
        cabin.addChildNode(door)
        cabin.position = SCNVector3(-0.4, -3, -11.5)
        cabin.isHidden = true
        worldRoot.addChildNode(cabin)
        let glow = SCNNode(geometry: SCNCylinder(radius: 2.3, height: 0.018))
        glow.name = "secretGlow"
        glow.position = SCNVector3(-0.4, 0.022, -10)
        glow.geometry?.firstMaterial = material(UIColor(hex: 0xF9E6B4).withAlphaComponent(0.6))
        glow.isHidden = true
        worldRoot.addChildNode(glow)
    }

    private func makeLantern(at point: SCNVector3) {
        let root = SCNNode()
        root.position = point
        let pole = SCNNode(geometry: SCNCylinder(radius: 0.045, height: 1.55))
        pole.position.y = 0.77
        pole.geometry?.firstMaterial = material(UIColor(hex: 0x5B716C))
        root.addChildNode(pole)
        let lamp = SCNNode(geometry: SCNBox(width: 0.28, height: 0.4, length: 0.28, chamferRadius: 0.035))
        lamp.position.y = 1.6
        lamp.geometry?.firstMaterial = glowing(UIColor(hex: 0xF7D391))
        root.addChildNode(lamp)
        worldRoot.addChildNode(root)
    }

    private func addSnowfall() {
        let snowfall = SCNParticleSystem()
        snowfall.birthRate = 22
        snowfall.particleLifeSpan = 22
        snowfall.particleLifeSpanVariation = 4
        snowfall.particleSize = 0.045
        snowfall.particleColor = UIColor.white.withAlphaComponent(0.75)
        snowfall.particleVelocity = 0.6
        snowfall.particleVelocityVariation = 0.2
        snowfall.emittingDirection = SCNVector3(0, -1, 0)
        snowfall.spreadingAngle = 12
        snowfall.emitterShape = SCNBox(width: 38, height: 0.1, length: 38, chamferRadius: 0)
        snowfall.isLightingEnabled = false
        let snow = SCNNode()
        snow.position.y = 12
        snow.addParticleSystem(snowfall)
        worldRoot.addChildNode(snow)
    }

    private func wobble(_ node: SCNNode) {
        node.removeAction(forKey: "wobble")
        node.runAction(.sequence([
            .rotateTo(x: 0.07, y: 0, z: -0.1, duration: 0.08),
            .rotateTo(x: -0.04, y: 0, z: 0.07, duration: 0.1),
            .rotateTo(x: 0, y: 0, z: 0, duration: 0.18)
        ]), forKey: "wobble")
    }

    private func puff(at origin: SCNVector3, color: UIColor, count: Int) {
        // Bounded transient geometry; each flake removes itself after its action.
        for index in 0..<count {
            let node = SCNNode(geometry: SCNSphere(radius: 0.055 + CGFloat(index % 3) * 0.025))
            node.geometry?.firstMaterial = material(color)
            node.castsShadow = false
            node.position = origin
            worldRoot.addChildNode(node)
            let angle = Float(index) * 2.39996
            let offset = SCNVector3(cos(angle) * 1.1, Float(index % 4) * 0.22 - 0.6, sin(angle) * 1.1)
            let move = SCNAction.moveBy(x: CGFloat(offset.x), y: CGFloat(offset.y), z: CGFloat(offset.z), duration: 0.7)
            node.runAction(.sequence([.group([move, .fadeOut(duration: 0.7)]), .removeFromParentNode()]))
        }
    }

    private func material(_ color: UIColor) -> SCNMaterial {
        let value = SCNMaterial()
        value.diffuse.contents = color
        value.roughness.contents = 0.9
        value.lightingModel = .physicallyBased
        return value
    }

    private func glowing(_ color: UIColor) -> SCNMaterial {
        let value = material(color)
        value.emission.contents = color
        value.emission.intensity = 0.6
        return value
    }
}

extension UIColor {
    convenience init(hex: UInt32) {
        self.init(red: CGFloat((hex >> 16) & 255) / 255,
                  green: CGFloat((hex >> 8) & 255) / 255,
                  blue: CGFloat(hex & 255) / 255, alpha: 1)
    }
}

struct SnowSceneView: UIViewRepresentable {
    let world: SnowWorld

    func makeUIView(context: Context) -> SCNView {
        let view = SCNView()
        view.scene = world.scene
        view.pointOfView = world.cameraNode
        view.backgroundColor = UIColor(hex: 0xD8E7EC)
        view.antialiasingMode = .multisampling4X
        view.preferredFramesPerSecond = 60
        view.isPlaying = true
        view.allowsCameraControl = false
        view.isUserInteractionEnabled = false
        return view
    }

    func updateUIView(_ view: SCNView, context: Context) {
        view.isPlaying = !world.isPaused
    }
}
