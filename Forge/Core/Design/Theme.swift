import SwiftUI
import UIKit

/// Tokens del design system. Usa siempre estos valores en vez de colores o paddings sueltos.
enum Theme {
    enum Spacing {
        static let xs: CGFloat = 4
        static let s: CGFloat = 8
        static let m: CGFloat = 16
        static let l: CGFloat = 24
        static let xl: CGFloat = 32
    }

    enum Radius {
        static let small: CGFloat = 8
        static let button: CGFloat = 14
        static let card: CGFloat = 20
    }

    // MARK: Acento y dominios

    static let accent = Color.accentColor
    static let nutrition = Color.green
    static let gym = Color.orange
    static let cardio = Color.blue
    static let progress = Color.purple
    static let sleep = Color.indigo

    // MARK: Macros

    static let protein = Color.red
    static let carbs = Color.yellow
    static let fat = Color.teal

    // MARK: Fondos (colores de sistema: claro y oscuro automáticos)

    static let background = Color(uiColor: .systemBackground)
    static let surface = Color(uiColor: .secondarySystemBackground)

    // MARK: Tipografía

    /// Cifras destacadas con diseño redondeado. Escala con Dynamic Type.
    static func figure(_ style: Font.TextStyle = .title2) -> Font {
        .system(style, design: .rounded).weight(.semibold)
    }
}
