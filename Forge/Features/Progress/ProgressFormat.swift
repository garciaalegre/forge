import Foundation

/// Textos de presentación propios de Progreso. Los datos se guardan en unidades base; aquí solo se formatea.
enum ProgressFormat {
    /// "Noviembre 2026" (primera letra en mayúscula).
    static func monthTitle(_ date: Date) -> String {
        let text = date.formatted(.dateTime.month(.wide).year())
        return text.prefix(1).uppercased() + text.dropFirst()
    }

    /// "+1,4 kg" o "−0,8 kg"; "—" si no hay variación.
    static func signedKg(_ value: Double?) -> String {
        guard let value else { return "—" }
        return "\(value.formatted(.number.precision(.fractionLength(1)).sign(strategy: .always()))) kg"
    }

    /// Volumen en kg, o en toneladas por encima de 1.000 kg. Devuelve (cifra, unidad).
    static func volume(_ kg: Double) -> (value: String, unit: String) {
        if kg >= 1000 {
            return ((kg / 1000).formatted(.number.precision(.fractionLength(1))), "t")
        }
        return (kg.formatted(.number.precision(.fractionLength(0))), "kg")
    }

    /// Cifra sin decimales con separador de miles, p. ej. "2.150".
    static func integer(_ value: Double) -> String {
        value.formatted(.number.precision(.fractionLength(0)))
    }

    /// Porcentaje con una cifra decimal como máximo, p. ej. "18,5 %".
    static func percent(_ value: Double) -> String {
        "\(value.formatted(.number.precision(.fractionLength(0...1)))) %"
    }
}
