import SwiftUI
import AnatomiaCore

@main
struct AnatomiaApp: App {
    var body: some Scene {
        WindowGroup {
            VStack(spacing: 16) {
                Text("app.name")
                    .font(.largeTitle)
                Text("app.medicalDisclaimer")
                    .font(.footnote)
                    .multilineTextAlignment(.center)
            }
            .padding()
        }
    }
}
