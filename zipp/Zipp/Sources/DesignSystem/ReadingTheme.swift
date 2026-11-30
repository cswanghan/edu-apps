import SwiftUI

enum ReadingTheme: CaseIterable, Identifiable {
    case paper, dark, sepia

    var id: Self { self }
    var label: LocalizedStringKey {
        switch self {
        case .paper: "zipp.paper"
        case .dark: "zipp.dark"
        case .sepia: "zipp.sepia"
        }
    }
    var canvas: Color {
        switch self {
        case .paper: .white
        case .dark: .black
        case .sepia: Color(red: 244/255, green: 241/255, blue: 234/255)
        }
    }
    var ink: Color { self == .dark ? Color(white: 0.96) : Color(white: 0.07) }
    var secondary: Color { self == .dark ? Color(white: 0.65) : Color(white: 0.36) }
    var rule: Color { ink.opacity(self == .dark ? 0.22 : 0.13) }
    static let crimson = Color(red: 225/255, green: 29/255, blue: 72/255)
}
