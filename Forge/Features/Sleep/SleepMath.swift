import Foundation

/// Cálculos de sueño sin UI ni estado. Todo recibe el calendario para ser determinista en tests.
enum SleepMath {
    /// Una noche más larga que esto se considera un error de registro.
    static let maxDuration: TimeInterval = 16 * 3600
    /// Margen para dar por cumplido el objetivo: basta con dormir el objetivo menos 10 minutos.
    static let goalTolerance: TimeInterval = 10 * 60
    /// Ventana de la deuda de sueño, en días naturales (hoy incluido).
    static let debtWindowDays = 7

    static func duration(bedtime: Date, wakeTime: Date) -> TimeInterval {
        max(0, wakeTime.timeIntervalSince(bedtime))
    }

    /// Día de la noche: el inicio del día en que te despiertas.
    static func nightDay(wakeTime: Date, calendar: Calendar = .current) -> Date {
        calendar.startOfDay(for: wakeTime)
    }

    /// Minuto del día (0..<1440) de una hora local.
    static func minuteOfDay(_ date: Date, calendar: Calendar = .current) -> Int {
        let parts = calendar.dateComponents([.hour, .minute], from: date)
        return (parts.hour ?? 0) * 60 + (parts.minute ?? 0)
    }

    /// Media circular de minutos del día: 23:30 y 00:30 dan 00:00 (no 12:00). Nil si no hay datos
    /// o si la media no está definida (p. ej. 00:00 y 12:00 a partes iguales).
    static func circularMeanMinute(_ minutes: [Int]) -> Int? {
        guard !minutes.isEmpty else { return nil }
        var x = 0.0
        var y = 0.0
        for minute in minutes {
            let angle = Double(minute) / 1440 * 2 * .pi
            x += cos(angle)
            y += sin(angle)
        }
        guard hypot(x, y) > 1e-9 else { return nil }
        var angle = atan2(y, x)
        if angle < 0 { angle += 2 * .pi }
        return Int((angle / (2 * .pi) * 1440).rounded()) % 1440
    }

    /// Desviación típica en minutos respecto a la media circular: cuánto varía la hora. Nil sin datos.
    static func circularSpreadMinutes(_ minutes: [Int]) -> Double? {
        guard let center = circularMeanMinute(minutes) else { return nil }
        let squares = minutes.map { minute -> Double in
            var difference = Double(minute - center)
            if difference > 720 { difference -= 1440 }
            if difference <= -720 { difference += 1440 }
            return difference * difference
        }
        return (squares.reduce(0, +) / Double(squares.count)).squareRoot()
    }

    /// Si una duración cumple el objetivo de horas (con margen de `goalTolerance`).
    static func meetsGoal(duration: TimeInterval, goalHours: Double) -> Bool {
        duration + goalTolerance >= goalHours * 3600
    }

    /// Noches cuyo día (`nightOf`) cae en los últimos `days` días, hoy incluido.
    static func recentNights(
        _ sessions: [SleepSession],
        days: Int,
        endingOn today: Date = .now,
        calendar: Calendar = .current
    ) -> [SleepSession] {
        let end = calendar.startOfDay(for: today)
        guard let start = calendar.date(byAdding: .day, value: -(days - 1), to: end),
              let after = calendar.date(byAdding: .day, value: 1, to: end) else { return [] }
        return sessions.filter { session in
            let day = nightDay(wakeTime: session.wakeTime, calendar: calendar)
            return day >= start && day < after
        }
    }

    /// Si `date` cae dentro de `interval` con el final excluido. `DateInterval.contains` incluye el final, y eso
    /// colaría la noche del primer día del periodo siguiente.
    static func isIn(_ date: Date, _ interval: DateInterval) -> Bool {
        date >= interval.start && date < interval.end
    }

    /// Media de duración en segundos. Nil si no hay noches.
    static func averageDuration(_ nights: [SleepSession]) -> TimeInterval? {
        guard !nights.isEmpty else { return nil }
        return nights.reduce(0) { $0 + $1.durationSeconds } / Double(nights.count)
    }

    /// Hora media de acostarse (minuto del día), en media circular.
    static func averageBedtimeMinute(_ nights: [SleepSession], calendar: Calendar = .current) -> Int? {
        circularMeanMinute(nights.map { minuteOfDay($0.bedtime, calendar: calendar) })
    }

    /// Hora media de levantarse (minuto del día), en media circular.
    static func averageWakeMinute(_ nights: [SleepSession], calendar: Calendar = .current) -> Int? {
        circularMeanMinute(nights.map { minuteOfDay($0.wakeTime, calendar: calendar) })
    }

    /// Regularidad: desviación típica de la hora de acostarse, en minutos. Menos es más regular.
    static func bedtimeSpreadMinutes(_ nights: [SleepSession], calendar: Calendar = .current) -> Double? {
        circularSpreadMinutes(nights.map { minuteOfDay($0.bedtime, calendar: calendar) })
    }

    /// Deuda de los últimos 7 días frente al objetivo, en segundos. Positivo = debes sueño; negativo = llevas superávit.
    /// Solo cuenta las noches registradas en esa ventana.
    static func debtSeconds(
        _ sessions: [SleepSession],
        goalHours: Double,
        today: Date = .now,
        calendar: Calendar = .current
    ) -> TimeInterval {
        recentNights(sessions, days: debtWindowDays, endingOn: today, calendar: calendar)
            .reduce(0) { $0 + (goalHours * 3600 - $1.durationSeconds) }
    }

    /// Noches seguidas cumpliendo el objetivo, contando hacia atrás desde la última noche registrada.
    /// Si varias noches caen el mismo día, basta con que una cumpla.
    static func goalStreak(_ sessions: [SleepSession], goalHours: Double, calendar: Calendar = .current) -> Int {
        var metByDay: [Date: Bool] = [:]
        for session in sessions {
            let day = nightDay(wakeTime: session.wakeTime, calendar: calendar)
            metByDay[day] = (metByDay[day] ?? false) || meetsGoal(duration: session.durationSeconds, goalHours: goalHours)
        }
        guard var day = metByDay.keys.max() else { return 0 }
        var count = 0
        while metByDay[day] == true {
            count += 1
            guard let previous = calendar.date(byAdding: .day, value: -1, to: day) else { break }
            day = previous
        }
        return count
    }

    /// Si un intervalo de sueño se solapa con alguna noche guardada. `excluding` evita compararse con la propia noche al editar.
    static func conflicts(
        bedtime: Date,
        wakeTime: Date,
        in sessions: [SleepSession],
        excluding id: UUID? = nil
    ) -> Bool {
        sessions.contains { session in
            session.id != id && SleepHealthGrouping.overlaps(bedtime, wakeTime, session.bedtime, session.wakeTime)
        }
    }

    /// Media de duración de las noches de la semana natural que contiene `date`. Nil si no hay noches.
    static func weekAverageDuration(
        _ sessions: [SleepSession],
        around date: Date,
        calendar: Calendar = .current
    ) -> TimeInterval? {
        guard let week = calendar.dateInterval(of: .weekOfYear, for: date) else { return nil }
        return averageDuration(sessions.filter { isIn(nightDay(wakeTime: $0.wakeTime, calendar: calendar), week) })
    }
}
