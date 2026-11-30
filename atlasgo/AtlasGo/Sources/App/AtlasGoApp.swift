import SwiftUI

@main
struct AtlasGoApp: App {
    var body: some Scene {
        WindowGroup {
            CapitalMapView()
                .preferredColorScheme(.light)
        }
    }
}
