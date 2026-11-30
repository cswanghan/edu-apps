import SwiftUI

struct SwissTheme {
    let isDark: Bool

    var canvas: Color {
        isDark ? Color(red: 17/255, green: 17/255, blue: 16/255) : Color(red: 247/255, green: 247/255, blue: 245/255)
    }

    var paper: Color { isDark ? Color(white: 0.11) : .white }
    var ink: Color { isDark ? Color(white: 0.95) : Color(white: 0.067) }
    var secondary: Color { isDark ? Color(white: 0.61) : Color(white: 0.37) }
    var rule: Color { ink.opacity(0.14) }
    var accent: Color { isDark ? Color(red: 1, green: 0.37, blue: 0.37) : Color(red: 0.77, green: 0.12, blue: 0.12) }
}
