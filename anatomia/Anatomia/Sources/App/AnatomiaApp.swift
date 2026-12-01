import AnatomiaCore
import SwiftUI

@main
struct AnatomiaApp: App {
    @AppStorage("anatomia.educationalIntroSeen") private var disclaimerSeen = false

    var body: some Scene {
        WindowGroup {
            Group {
                if let atlas = BodyAtlas.bundled {
                    BodyAtlasView(atlas: atlas)
                        .alert("Educational use", isPresented: Binding(
                            get: { !disclaimerSeen }, set: { if !$0 { disclaimerSeen = true } }
                        )) {
                            Button("Continue", role: .cancel) { disclaimerSeen = true }
                        } message: {
                            Text("app.medicalDisclaimer")
                        }
                } else {
                    ThoraxAtlasView()
                }
            }
            .preferredColorScheme(.dark)
        }
    }
}
