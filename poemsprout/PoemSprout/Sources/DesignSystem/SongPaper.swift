import SwiftUI

struct SongPaper {
    var isDark: Bool
    var canvas: Color { isDark ? Color(red: 24/255, green: 31/255, blue: 29/255) : Color(red: 242/255, green: 245/255, blue: 240/255) }
    var paper: Color { isDark ? Color(red: 32/255, green: 41/255, blue: 38/255) : Color(red: 250/255, green: 252/255, blue: 249/255) }
    var blue: Color { isDark ? Color(red: 0.62, green: 0.79, blue: 0.75) : Color(red: 44/255, green: 94/255, blue: 90/255) }
    var ink: Color { isDark ? Color(white: 0.94) : Color(red: 43/255, green: 48/255, blue: 46/255) }
    var secondary: Color { isDark ? Color(white: 0.72) : Color(red: 99/255, green: 107/255, blue: 103/255) }
    var line: Color { isDark ? .white.opacity(0.13) : Color(red: 220/255, green: 227/255, blue: 218/255) }
    var highlight: Color { blue.opacity(0.15) }
    var seal: Color { isDark ? Color(red: 1, green: 0.55, blue: 0.50) : Color(red: 185/255, green: 65/255, blue: 53/255) }
}
