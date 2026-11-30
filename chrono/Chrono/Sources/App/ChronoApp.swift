import ChronoCore
import SwiftUI

@main
struct ChronoApp: App {
    var body: some Scene {
        WindowGroup {
            if let event = HistoricalExhibit.events.first(where: { $0.id == "Q160077" })
                ?? HistoricalExhibit.events.first {
                ChronoStageView(initial: event)
                    .preferredColorScheme(.dark)
            } else {
                ContentUnavailableView("Archive unavailable", systemImage: "books.vertical")
            }
        }
    }
}
