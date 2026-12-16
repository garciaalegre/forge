import Foundation

/// Textos de sueño para mostrar. Los datos se guardan en segundos y horas base; aquí solo se presenta.
enum SleepFormat {
    /// "7 h 35 min". Siempre con horas y minutos, para que las cifras sean comparables.
    static func duration(_ seconds: TimeInterval) -> String {
        let total = max(0, Int((seconds / 60).rounded()))
        return "\(total / 60) h \(total % 60) min"
    }

    /// "7 h 35", para cifras compactas dentro de un anillo.
    static func compactDuration(_ seconds: TimeInterval) -> String {
        let total = max(0, Int((seconds / 60).rounded()))
        return "\(total / 60) h \(String(format: "%02d", total % 60))"
    }

    /// Hora local en formato corto, p. ej. "23:40".
    static func time(_ date: Date) -> String {
        date.formatted(date: .omitted, time: .shortened)
    }

    /// Horario "23:40 → 07:15".
    static func range(bedtime: Date, wakeTime: Date) -> String {
        "\(time(bedtime)) → \(time(wakeTime))"
    }

    /// Hora media a partir de un minuto del día (0..<1440): "00:10", "23:30".
    static func clock(minuteOfDay minute: Int) -> String {
        String(format: "%02d:%02d", minute / 60, minute % 60)
    }

    /// Resumen de una noche: "7 h 35 min · 23:40 → 07:15 · ★★★★" (sin estrellas si no hay valoración).
    static func summary(_ session: SleepSession) -> String {
        var line = "\(duration(session.durationSeconds)) · \(range(bedtime: session.bedtime, wakeTime: session.wakeTime))"
        if session.quality > 0 {
            line += " · \(stars(session.quality))"
        }
        return line
    }

    /// Cifra de horas con una decimal como máximo, p. ej. "7,5 h".
    static func hours(_ value: Double) -> String {
        "\(value.formatted(.number.precision(.fractionLength(0...1)))) h"
    }

    /// Estrellas visuales: "★★★★☆". Vacío si no hay valoración (0).
    static func stars(_ quality: Int) -> String {
        let value = min(max(quality, 0), 5)
        return String(repeating: "★", count: value) + String(repeating: "☆", count: 5 - value)
    }

    /// Texto accesible de la calidad: "Calidad 4 de 5" o "Sin valorar".
    static func qualityLabel(_ quality: Int) -> String {
        quality > 0 ? "Calidad \(quality) de 5" : "Sin valorar"
    }
}
