import SwiftUI

@main
struct SnowglobeApp: App {
    var body: some Scene {
        WindowGroup {
            SnowglobeView()
                .preferredColorScheme(.light)
        }
    }
}
