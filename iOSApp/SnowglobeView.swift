import SwiftUI
import UIKit

private enum SnowPalette {
    static let ink = Color(red: 0.13, green: 0.27, blue: 0.25)
    static let cream = Color(red: 0.99, green: 0.98, blue: 0.93)
    static let gold = Color(red: 0.91, green: 0.75, blue: 0.47)
}

struct SnowglobeView: View {
    @Environment(\.scenePhase) private var scenePhase
    @StateObject private var world = SnowWorld()
    @StateObject private var watch = WatchBridge()
    @State private var hasStarted = false

    var body: some View {
        ZStack {
            SnowSceneView(world: world).ignoresSafeArea()
            LinearGradient(colors: [Color.white.opacity(0.64), .clear, .clear,
                                    SnowPalette.ink.opacity(0.12)],
                           startPoint: .top, endPoint: .bottom)
                .ignoresSafeArea().allowsHitTesting(false)

            VStack(spacing: 0) {
                header
                Spacer(minLength: 12)
                if hasStarted {
                    if !world.toast.isEmpty {
                        Text(world.toast)
                            .font(.system(size: 13, weight: .medium))
                            .multilineTextAlignment(.center)
                            .foregroundStyle(SnowPalette.ink)
                            .padding(.horizontal, 18).padding(.vertical, 12)
                            .background(.regularMaterial, in: Capsule())
                            .padding(.horizontal, 22).padding(.bottom, 16)
                            .transition(.opacity.combined(with: .move(edge: .bottom)))
                            .accessibilityAddTraits(.updatesFrequently)
                    }
                    if world.isComplete { completionCard.padding(.bottom, 14) }
                    controls
                } else {
                    welcomeCard
                }
            }
            .padding(.horizontal, 22)
            .padding(.top, 10)
            .padding(.bottom, 16)
            .frame(maxWidth: 640)

            if hasStarted && world.isPaused { pauseOverlay }
        }
        .animation(.easeInOut(duration: 0.25), value: world.toast)
        .animation(.easeInOut(duration: 0.25), value: hasStarted)
        .onAppear {
            watch.onMotion = { [weak world] packet in world?.receiveWatch(packet) }
            watch.onInputLost = { [weak world] in world?.loseWatchInput() }
            world.onFeedback = { [weak watch] feedback in
                watch?.sendFeedback(feedback)
                switch feedback.event {
                case .collision: UIImpactFeedbackGenerator(style: .soft).impactOccurred()
                case .gift, .secret: UINotificationFeedbackGenerator().notificationOccurred(.success)
                }
            }
            watch.start()
            watch.setForeground(true)
            world.setActive(true)
        }
        .onDisappear {
            watch.setForeground(false)
            world.setActive(false)
        }
        .onChange(of: scenePhase) { _, phase in
            let active = phase == .active
            watch.setForeground(active)
            world.setActive(active)
        }
    }

    private var header: some View {
        VStack(alignment: .leading, spacing: 18) {
            HStack(alignment: .top) {
                VStack(alignment: .leading, spacing: 5) {
                    Text("SNOWGLOBE")
                        .font(.system(size: 10, weight: .bold, design: .rounded))
                        .tracking(3.5)
                    Text(hasStarted ? "暮光雪林" : "雪球漫游")
                        .font(.system(size: 26, weight: .semibold, design: .rounded))
                }
                Spacer()
                if hasStarted {
                    Button { world.togglePause() } label: {
                        Image(systemName: "pause.fill")
                            .font(.system(size: 15, weight: .semibold))
                            .frame(width: 44, height: 44)
                            .background(.regularMaterial, in: Circle())
                    }
                    .accessibilityLabel("暂停游戏")
                } else {
                    Image(systemName: "snowflake")
                        .font(.system(size: 22, weight: .light))
                        .frame(width: 44, height: 44)
                        .background(.regularMaterial, in: Circle())
                }
            }
            if hasStarted {
                HStack(spacing: 9) {
                    statChip(icon: "gift.fill", value: "\(world.gifts)/3", label: "礼物")
                    statChip(icon: "sparkles", value: "\(world.discoveries)/3", label: "发现")
                    Spacer(minLength: 0)
                    Text(world.ballSize)
                        .font(.system(size: 11, weight: .medium))
                        .padding(.horizontal, 12).padding(.vertical, 9)
                        .background(.regularMaterial, in: Capsule())
                }
            }
            connectionPill
        }
        .foregroundStyle(SnowPalette.ink)
    }

    private var connectionPill: some View {
        HStack(spacing: 7) {
            Circle()
                .fill(watch.isStreaming ? Color(red: 0.22, green: 0.52, blue: 0.37) : SnowPalette.gold)
                .frame(width: 6, height: 6)
            Image(systemName: "applewatch")
            Text(watch.status).lineLimit(2)
        }
        .font(.system(size: 11, weight: .medium))
        .padding(.horizontal, 12).padding(.vertical, 9)
        .background(.regularMaterial, in: Capsule())
        .accessibilityElement(children: .combine)
    }

    private func statChip(icon: String, value: String, label: String) -> some View {
        HStack(spacing: 7) {
            Image(systemName: icon).foregroundStyle(SnowPalette.ink.opacity(0.65))
            Text(value).fontWeight(.semibold).monospacedDigit()
            Text(label).foregroundStyle(SnowPalette.ink.opacity(0.65))
        }
        .font(.system(size: 12))
        .padding(.horizontal, 12).padding(.vertical, 9)
        .background(.regularMaterial, in: Capsule())
        .accessibilityElement(children: .combine)
    }

    private var welcomeCard: some View {
        VStack(alignment: .leading, spacing: 18) {
            HStack(spacing: 7) {
                Image(systemName: "sparkle")
                Text("一小片森林，藏着一整个冬天")
            }
            .font(.system(size: 11, weight: .semibold))
            .foregroundStyle(SnowPalette.ink.opacity(0.65))
            Text("轻轻转动手腕，\n让惊喜滚起来。")
                .font(.system(size: 29, weight: .semibold, design: .rounded))
                .lineSpacing(5)
            Text("找到 3 份礼物，唤醒一间隐藏小屋。\n在手表上校准后倾斜，也可以拖动屏幕摇杆。")
                .font(.system(size: 13))
                .lineSpacing(6)
                .foregroundStyle(SnowPalette.ink.opacity(0.7))
            Button {
                hasStarted = true
                world.begin()
            } label: {
                HStack {
                    Text("去雪林看看")
                    Spacer()
                    Image(systemName: "arrow.right")
                }
                .font(.system(size: 15, weight: .semibold))
                .padding(.horizontal, 20).frame(height: 54)
                .foregroundStyle(SnowPalette.cream)
                .background(SnowPalette.ink, in: RoundedRectangle(cornerRadius: 18))
            }
            .buttonStyle(.plain)
        }
        .foregroundStyle(SnowPalette.ink)
        .padding(24)
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(.regularMaterial, in: RoundedRectangle(cornerRadius: 30))
        .overlay(RoundedRectangle(cornerRadius: 30).stroke(.white.opacity(0.65), lineWidth: 1))
    }

    private var controls: some View {
        VStack(spacing: 14) {
            HStack(spacing: 8) {
                Image(systemName: world.secretFound ? "house.fill" : "sparkles")
                    .foregroundStyle(SnowPalette.gold)
                Text(world.secretFound ? "冬日小屋已醒来 · 礼物 \(world.gifts)/3" :
                     "金色彩灯树藏礼物 · 紫色星星树撞三次")
                    .lineLimit(2)
            }
            .font(.system(size: 11, weight: .medium))
            .foregroundStyle(SnowPalette.ink)
            .padding(.horizontal, 14).padding(.vertical, 10)
            .background(.regularMaterial, in: Capsule())

            HStack(alignment: .center) {
                SnowJoystick { x, y, touching in
                    world.setJoystick(x: x, y: y, touching: touching)
                }
                .allowsHitTesting(!world.isPaused)
                Spacer()
                VStack(alignment: .trailing, spacing: 12) {
                    Button { world.brake() } label: {
                        VStack(spacing: 5) {
                            Image(systemName: "hand.raised.fill").font(.system(size: 18))
                            Text("刹车").font(.system(size: 11, weight: .semibold))
                        }
                        .frame(width: 70, height: 70)
                        .foregroundStyle(SnowPalette.ink)
                        .background(.regularMaterial, in: Circle())
                        .overlay(Circle().stroke(.white.opacity(0.75), lineWidth: 1))
                    }
                    .accessibilityLabel("雪球刹车")
                    Text("没有倒计时，慢慢逛")
                        .font(.system(size: 10, weight: .medium))
                        .foregroundStyle(SnowPalette.ink.opacity(0.65))
                }
            }
        }
    }

    private var completionCard: some View {
        HStack(spacing: 13) {
            Image(systemName: "sparkles").font(.system(size: 22)).foregroundStyle(SnowPalette.gold)
            VStack(alignment: .leading, spacing: 4) {
                Text("把冬天的惊喜都找到了")
                    .font(.system(size: 14, weight: .semibold))
                Text("继续漫游，或再来一场新的雪。")
                    .font(.system(size: 11)).opacity(0.7)
            }
            Spacer(minLength: 0)
            Button { world.reset() } label: {
                Image(systemName: "arrow.counterclockwise").frame(width: 44, height: 44)
            }
            .accessibilityLabel("重新探索雪林")
        }
        .foregroundStyle(SnowPalette.ink)
        .padding(16)
        .background(.regularMaterial, in: RoundedRectangle(cornerRadius: 22))
    }

    private var pauseOverlay: some View {
        ZStack {
            SnowPalette.ink.opacity(0.25).ignoresSafeArea()
            VStack(spacing: 20) {
                Image(systemName: "snowflake").font(.system(size: 28, weight: .light))
                Text("让雪落一会儿")
                    .font(.system(size: 24, weight: .semibold, design: .rounded))
                Text("游戏已暂停")
                    .font(.system(size: 13)).opacity(0.65)
                Button { world.togglePause() } label: {
                    Label("继续漫游", systemImage: "play.fill")
                        .font(.system(size: 15, weight: .semibold))
                        .frame(maxWidth: .infinity).frame(height: 50)
                        .foregroundStyle(SnowPalette.cream)
                        .background(SnowPalette.ink, in: RoundedRectangle(cornerRadius: 16))
                }
                Button { world.reset() } label: {
                    Label("重新探索", systemImage: "arrow.counterclockwise")
                        .font(.system(size: 13, weight: .medium)).frame(minHeight: 44)
                }
            }
            .foregroundStyle(SnowPalette.ink)
            .padding(28)
            .frame(maxWidth: 310)
            .background(.regularMaterial, in: RoundedRectangle(cornerRadius: 30))
        }
    }
}

private struct SnowJoystick: View {
    var onChange: (Double, Double, Bool) -> Void
    @State private var offset: CGSize = .zero
    private let reach: CGFloat = 35

    var body: some View {
        VStack(spacing: 9) {
            ZStack {
                Circle().fill(.regularMaterial)
                Circle().stroke(.white.opacity(0.7), lineWidth: 1)
                Circle().stroke(SnowPalette.ink.opacity(0.12), style: StrokeStyle(lineWidth: 1, dash: [2, 5]))
                    .padding(13)
                Image(systemName: "plus").font(.system(size: 30, weight: .ultraLight))
                    .foregroundStyle(SnowPalette.ink.opacity(0.15))
                Circle()
                    .fill(SnowPalette.cream)
                    .frame(width: 34, height: 34)
                    .shadow(color: SnowPalette.ink.opacity(0.18), radius: 6, y: 3)
                    .overlay(Circle().stroke(.white, lineWidth: 1))
                    .offset(offset)
            }
            .frame(width: 112, height: 112)
            .contentShape(Circle())
            .gesture(DragGesture(minimumDistance: 0)
                .onChanged { value in
                    let dx = value.location.x - 56
                    let dy = value.location.y - 56
                    let length = max(1, sqrt(dx * dx + dy * dy))
                    let amount = min(reach, length)
                    offset = CGSize(width: dx / length * amount, height: dy / length * amount)
                    onChange(Double(offset.width / reach), Double(offset.height / reach), true)
                }
                .onEnded { _ in
                    withAnimation(.spring(response: 0.25)) { offset = .zero }
                    onChange(0, 0, false)
                })
            .accessibilityLabel("移动雪球")
            .accessibilityHint("在圆圈内拖动，控制雪球移动方向")
            Text("拖动也能玩")
                .font(.system(size: 10, weight: .medium))
                .foregroundStyle(SnowPalette.ink.opacity(0.65))
        }
    }
}
