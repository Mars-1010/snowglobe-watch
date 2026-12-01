import SwiftUI

private enum WatchPalette {
    static let pine = Color(red: 0.025, green: 0.12, blue: 0.13)
    static let ice = Color(red: 0.74, green: 0.91, blue: 0.92)
    static let gold = Color(red: 0.97, green: 0.77, blue: 0.43)
}

struct WatchControlView: View {
    @ObservedObject var controller: WatchMotionController

    var body: some View {
        ScrollView {
            VStack(spacing: 10) {
                HStack(spacing: 5) {
                    Image(systemName: "snowflake")
                        .foregroundStyle(WatchPalette.gold)
                    Text("雪球漫游")
                        .font(.system(size: 15, weight: .semibold, design: .rounded))
                    Spacer(minLength: 0)
                }
                .padding(.top, 2)

                HStack(spacing: 5) {
                    Circle()
                        .fill(controller.isConnected ? WatchPalette.gold : Color.gray)
                        .frame(width: 5, height: 5)
                    Text(controller.connectionText)
                        .font(.system(size: 10))
                        .foregroundStyle(WatchPalette.ice.opacity(0.8))
                        .lineLimit(2)
                    Spacer(minLength: 0)
                }

                controllerPad
                    .frame(height: 84)
                    .accessibilityElement(children: .ignore)
                    .accessibilityLabel("手腕方向，左右 \(Int(controller.x * 100))，前后 \(Int(controller.y * 100))")

                Text(controller.motionText)
                    .font(.system(size: 10, weight: .medium))
                    .foregroundStyle(WatchPalette.ice.opacity(0.75))

                HStack(spacing: 8) {
                    Button(action: controller.calibrate) {
                        Label("校准", systemImage: "scope")
                            .font(.system(size: 12, weight: .semibold))
                            .frame(maxWidth: .infinity, minHeight: 44)
                    }
                    .buttonStyle(.plain)
                    .background(WatchPalette.ice.opacity(0.12), in: RoundedRectangle(cornerRadius: 13))
                    .accessibilityHint("将舒适持腕姿势设为中立方向")

                    Button(action: controller.brake) {
                        Label("刹车", systemImage: "pause.fill")
                            .font(.system(size: 12, weight: .semibold))
                            .frame(maxWidth: .infinity, minHeight: 44)
                    }
                    .buttonStyle(.plain)
                    .foregroundStyle(WatchPalette.pine)
                    .background(WatchPalette.gold, in: RoundedRectangle(cornerRadius: 13))
                }

                Text(controller.lastDiscovery)
                    .font(.system(size: 10))
                    .foregroundStyle(WatchPalette.ice.opacity(0.62))
                    .multilineTextAlignment(.center)
                    .padding(.top, 2)
            }
            .padding(.horizontal, 9)
            .padding(.bottom, 12)
        }
        .background(WatchPalette.pine.ignoresSafeArea())
        .foregroundStyle(WatchPalette.ice)
    }

    private var controllerPad: some View {
        ZStack {
            Circle()
                .fill(WatchPalette.ice.opacity(0.035))
                .overlay(Circle().stroke(WatchPalette.ice.opacity(0.16), lineWidth: 1))
            Circle()
                .stroke(WatchPalette.ice.opacity(0.08), style: StrokeStyle(lineWidth: 1, dash: [2, 4]))
                .padding(15)
            Rectangle()
                .fill(WatchPalette.ice.opacity(0.08))
                .frame(width: 1, height: 72)
            Rectangle()
                .fill(WatchPalette.ice.opacity(0.08))
                .frame(width: 72, height: 1)

            Circle()
                .fill(RadialGradient(colors: [.white, WatchPalette.ice], center: .topLeading,
                                     startRadius: 0, endRadius: 24))
                .frame(width: 23, height: 23)
                .shadow(color: WatchPalette.ice.opacity(0.25), radius: 8)
                .offset(x: controller.x * 26, y: controller.y * 26)
                .animation(.linear(duration: 0.06), value: controller.x)
                .animation(.linear(duration: 0.06), value: controller.y)
        }
        .frame(width: 84, height: 84)
        .frame(maxWidth: .infinity)
    }
}
