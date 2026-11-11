import Foundation

/// Formato de cifras de cardio para mostrar. Los datos siguen en unidades base.
nonisolated enum CardioFormat {
    /// Número con un decimal, p. ej. "24,3".
    static func decimal(_ value: Double, digits: Int = 1, locale: Locale = .current) -> String {
        value.formatted(.number.precision(.fractionLength(digits)).locale(locale))
    }

    /// Ritmo sin unidad, p. ej. "5:12". Guion si no es válido.
    static func paceValue(_ secondsPerKm: Double) -> String {
        guard secondsPerKm.isFinite, secondsPerKm > 0 else { return "—" }
        let total = Int(secondsPerKm.rounded())
        return String(format: "%d:%02d", total / 60, total % 60)
    }

    /// Velocidad, p. ej. "24,3 km/h". Guion si es cero.
    static func speed(_ kmh: Double) -> String {
        kmh > 0 ? "\(decimal(kmh)) km/h" : "—"
    }

    /// Desnivel positivo, p. ej. "+123 m".
    static func elevation(_ meters: Double) -> String {
        "+\(meters.formatted(.number.precision(.fractionLength(0)))) m"
    }

    /// Lectura principal de ritmo o velocidad según el tipo: ritmo en min/km salvo en bici (km/h).
    static func paceOrSpeed(kind: CardioKind, distanceMeters: Double, durationSeconds: Double) -> (title: String, value: String, unit: String) {
        if kind == .cycle {
            let kmh = CardioMath.speedKmh(distanceMeters: distanceMeters, durationSeconds: durationSeconds)
            return ("Velocidad", kmh > 0 ? decimal(kmh) : "—", "km/h")
        }
        let pace = CardioMath.paceSecondsPerKm(distanceMeters: distanceMeters, durationSeconds: durationSeconds)
        return ("Ritmo", paceValue(pace), "/km")
    }

    /// Título de la media: "Ritmo medio" o "Velocidad media" (bici).
    static func averageTitle(for kind: CardioKind) -> String {
        kind == .cycle ? "Velocidad media" : "Ritmo medio"
    }

    /// Lee un número escrito por el usuario, aceptando coma o punto decimal. Nil si no es válido.
    static func parse(_ text: String) -> Double? {
        let normalized = text.trimmingCharacters(in: .whitespaces).replacing(",", with: ".")
        guard !normalized.isEmpty else { return nil }
        return Double(normalized)
    }
}
