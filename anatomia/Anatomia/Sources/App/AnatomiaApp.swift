import SwiftUI

@main
struct AnatomiaApp: App {
    var body: some Scene {
        WindowGroup {
            ThoraxAtlasView()
                .preferredColorScheme(.dark)
        }
    }
}
