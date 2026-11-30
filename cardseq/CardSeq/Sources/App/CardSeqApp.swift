import SwiftUI

@main
struct CardSeqApp: App {
    @State private var store = IndexStore()

    var body: some Scene {
        WindowGroup { DeckIndexView(store: store) }
    }
}
