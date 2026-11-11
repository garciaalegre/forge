import Foundation

/// Formateo para mostrar. Los modelos guardan unidades base; aquí solo se convierte al presentar.
/// Funciones puras: el locale se puede inyectar (por defecto, el actual).
nonisolated enum Fmt {
    /// "82,5 kg"
    static func weight(_ kg: Double, locale: Locale = .current) -> String {
        "\(number(kg, fractionDigits: 0...1, locale: locale)) kg"
    }

    /// "5,23 km" por encima de 1 km; "850 m" por debajo.
    static func distance(_ meters: Double, locale: Locale = .current) -> String {
        if meters >= 1000 {
            return "\(number(meters / 1000, fractionDigits: 2...2, locale: locale)) km"
        }
        return "\(number(meters, fractionDigits: 0...0, locale: locale)) m"
    }

    /// "32:10" o "1:02:45" a partir de 1 hora.
    static func duration(_ seconds: Double) -> String {
        let total = max(0, Int(seconds.rounded()))
        let hours = total / 3600
        let minutes = (total % 3600) / 60
        let secs = total % 60
        if hours > 0 {
            return String(format: "%d:%02d:%02d", hours, minutes, secs)
        }
        return String(format: "%d:%02d", minutes, secs)
    }

    /// "5:12 /km". Devuelve "—" si el ritmo no es válido (0 o negativo).
    static func pace(_ secondsPerKm: Double) -> String {
        guard secondsPerKm.isFinite, secondsPerKm > 0 else { return "—" }
        let total = Int(secondsPerKm.rounded())
        return String(format: "%d:%02d /km", total / 60, total % 60)
    }

    /// "2.200 kcal"
    static func kcal(_ value: Double, locale: Locale = .current) -> String {
        "\(number(value, fractionDigits: 0...0, locale: locale)) kcal"
    }

    /// "112 g" o "82,5 g"
    static func grams(_ value: Double, locale: Locale = .current) -> String {
        "\(number(value, fractionDigits: 0...1, locale: locale)) g"
    }

    /// Fecha corta, p. ej. "11 nov 2026".
    static func shortDate(_ date: Date, locale: Locale = .current) -> String {
        date.formatted(Date.FormatStyle(date: .abbreviated, time: .omitted).locale(locale))
    }

    /// Fecha relativa con nombres, p. ej. "ayer", "hace 3 días".
    static func relative(_ date: Date, relativeTo now: Date = .now, locale: Locale = .current) -> String {
        let formatter = RelativeDateTimeFormatter()
        formatter.locale = locale
        formatter.unitsStyle = .full
        formatter.dateTimeStyle = .named
        return formatter.localizedString(for: date, relativeTo: now)
    }

    private static func number(_ value: Double, fractionDigits: ClosedRange<Int>, locale: Locale) -> String {
        value.formatted(.number.precision(.fractionLength(fractionDigits)).locale(locale))
    }
}
