import SwiftUI

@main
struct SnowglobeWatchApp: App {
    @StateObject private var controller = WatchMotionController()
    @Environment(\.scenePhase) private var scenePhase

    var body: some Scene {
        WindowGroup {
            WatchControlView(controller: controller)
                .onAppear { controller.start() }
                .onDisappear { controller.stop() }
                .onChange(of: scenePhase) { _, phase in
                    if phase == .active {
                        controller.start()
                    } else {
                        controller.stop()
                    }
                }
        }
    }
}
