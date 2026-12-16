import Foundation

/// Resumen de un día para los indicadores del calendario.
struct DayActivity: Equatable {
    var workoutCount = 0
    var cardioCount = 0
    var mealCount = 0
    var kcal: Double = 0
    /// True si el total de kcal del día está a ±10 % del objetivo.
    var calorieGoalMet = false
    var weighInCount = 0
    var achievementCount = 0
    /// Noches registradas cuyo día (el de despertar) es este.
    var sleepCount = 0

    var hasActivity: Bool {
        workoutCount + cardioCount + mealCount + weighInCount + achievementCount + sleepCount > 0
    }
}

/// Agregados de un mes para la tarjeta de resumen.
struct MonthSummary: Equatable {
    var sessionCount = 0
    var distanceMeters: Double = 0
    var volumeKg: Double = 0
    /// Media de kcal de los días con comidas registradas. Nil si no hay ninguno.
    var averageKcal: Double?
}

/// Funciones puras de la pestaña Progreso: sin UI ni estado, testeables.
enum ProgressMath {
    /// Calendario lunes primero con la zona horaria actual.
    static var calendar: Calendar {
        var calendar = Calendar.current
        calendar.firstWeekday = 2
        return calendar
    }

    /// Tolerancia alrededor del objetivo de kcal para considerarlo cumplido.
    static let calorieTolerance = 0.10

    static func isCalorieGoalMet(kcal: Double, goal: Double) -> Bool {
        goal > 0 && abs(kcal - goal) <= goal * calorieTolerance
    }

    /// Kcal totales por día (clave: inicio del día).
    static func dailyKcal(meals: [FoodEntry], calendar: Calendar = ProgressMath.calendar) -> [Date: Double] {
        var result: [Date: Double] = [:]
        for meal in meals {
            result[calendar.startOfDay(for: meal.date), default: 0] += meal.kcal
        }
        return result
    }

    /// Indicadores de todos los días del mes en una sola pasada (diccionario por día).
    static func dayActivities(
        inMonthOf month: Date,
        sessions: [WorkoutSession],
        cardio: [CardioActivity],
        meals: [FoodEntry],
        weighIns: [BodyMeasurement],
        achievements: [Achievement],
        calorieGoal: Double,
        sleep: [SleepSession] = [],
        calendar: Calendar = ProgressMath.calendar
    ) -> [Date: DayActivity] {
        guard let interval = calendar.dateInterval(of: .month, for: month) else { return [:] }
        var result: [Date: DayActivity] = [:]

        for session in sessions where session.isFinished && interval.containsHalfOpen(session.startedAt) {
            result[calendar.startOfDay(for: session.startedAt), default: DayActivity()].workoutCount += 1
        }
        for activity in cardio where interval.containsHalfOpen(activity.startedAt) {
            result[calendar.startOfDay(for: activity.startedAt), default: DayActivity()].cardioCount += 1
        }
        let mealsInMonth = meals.filter { interval.containsHalfOpen($0.date) }
        for meal in mealsInMonth {
            result[calendar.startOfDay(for: meal.date), default: DayActivity()].mealCount += 1
        }
        for (day, kcal) in dailyKcal(meals: mealsInMonth, calendar: calendar) {
            var activity = result[day, default: DayActivity()]
            activity.kcal = kcal
            activity.calorieGoalMet = isCalorieGoalMet(kcal: kcal, goal: calorieGoal)
            result[day] = activity
        }
        for weighIn in weighIns where interval.containsHalfOpen(weighIn.date) {
            result[calendar.startOfDay(for: weighIn.date), default: DayActivity()].weighInCount += 1
        }
        for achievement in achievements where interval.containsHalfOpen(achievement.date) {
            result[calendar.startOfDay(for: achievement.date), default: DayActivity()].achievementCount += 1
        }
        for session in sleep {
            let night = SleepMath.nightDay(wakeTime: session.wakeTime, calendar: calendar)
            guard SleepMath.isIn(night, interval) else { continue }
            result[night, default: DayActivity()].sleepCount += 1
        }
        return result
    }

    /// Días con entreno terminado o cardio. Base de la racha.
    static func activeDays(
        sessions: [WorkoutSession],
        cardio: [CardioActivity],
        calendar: Calendar = ProgressMath.calendar
    ) -> Set<Date> {
        var days = Set<Date>()
        for session in sessions where session.isFinished {
            days.insert(calendar.startOfDay(for: session.startedAt))
        }
        for activity in cardio {
            days.insert(calendar.startOfDay(for: activity.startedAt))
        }
        return days
    }

    /// Días consecutivos activos que terminan hoy. Si hoy aún no hay actividad, la racha cuenta desde ayer.
    static func currentStreak(
        activeDays: Set<Date>,
        today: Date = .now,
        calendar: Calendar = ProgressMath.calendar
    ) -> Int {
        var day = calendar.startOfDay(for: today)
        if !activeDays.contains(day) {
            guard let yesterday = calendar.date(byAdding: .day, value: -1, to: day) else { return 0 }
            day = yesterday
        }
        var count = 0
        while activeDays.contains(day) {
            count += 1
            guard let previous = calendar.date(byAdding: .day, value: -1, to: day) else { break }
            day = previous
        }
        return count
    }

    /// Entrenos terminados en la misma semana (lunes a domingo) que `date`.
    static func finishedSessionCount(
        inWeekOf date: Date,
        sessions: [WorkoutSession],
        calendar: Calendar = ProgressMath.calendar
    ) -> Int {
        guard let week = calendar.dateInterval(of: .weekOfYear, for: date) else { return 0 }
        return sessions.filter { $0.isFinished && week.containsHalfOpen($0.startedAt) }.count
    }

    static func monthSummary(
        inMonthOf month: Date,
        sessions: [WorkoutSession],
        cardio: [CardioActivity],
        meals: [FoodEntry],
        calendar: Calendar = ProgressMath.calendar
    ) -> MonthSummary {
        guard let interval = calendar.dateInterval(of: .month, for: month) else { return MonthSummary() }
        let finished = sessions.filter { $0.isFinished && interval.containsHalfOpen($0.startedAt) }
        let activities = cardio.filter { interval.containsHalfOpen($0.startedAt) }
        let daily = dailyKcal(meals: meals.filter { interval.containsHalfOpen($0.date) }, calendar: calendar)
        let average: Double? = daily.isEmpty ? nil : daily.values.reduce(0, +) / Double(daily.count)
        return MonthSummary(
            sessionCount: finished.count,
            distanceMeters: activities.reduce(0) { $0 + $1.distanceMeters },
            volumeKg: finished.reduce(0) { $0 + $1.totalVolumeKg },
            averageKcal: average
        )
    }

    /// Celdas de un mes en cuadrícula de 7 columnas. Nil = hueco antes del día 1 o tras el último.
    static func monthCells(for month: Date, calendar: Calendar = ProgressMath.calendar) -> [Date?] {
        guard let interval = calendar.dateInterval(of: .month, for: month) else { return [] }
        let firstWeekday = calendar.component(.weekday, from: interval.start)
        let leading = (firstWeekday - calendar.firstWeekday + 7) % 7
        let dayCount = calendar.range(of: .day, in: .month, for: month)?.count ?? 30
        var cells: [Date?] = Array(repeating: nil, count: leading)
        for offset in 0..<dayCount {
            cells.append(calendar.date(byAdding: .day, value: offset, to: interval.start))
        }
        while cells.count % 7 != 0 {
            cells.append(nil)
        }
        return cells
    }

    static func shiftMonth(_ month: Date, by months: Int, calendar: Calendar = ProgressMath.calendar) -> Date {
        calendar.date(byAdding: .month, value: months, to: month) ?? month
    }

    /// Convierte texto numérico admitiendo coma o punto decimal. Nil si no es un número.
    static func parseDecimal(_ text: String) -> Double? {
        let normalized = text.trimmingCharacters(in: .whitespaces).replacingOccurrences(of: ",", with: ".")
        return Double(normalized)
    }

    /// Kcal que aportan los macronutrientes (4 kcal/g de proteína e hidratos, 9 kcal/g de grasa).
    static func macroKcal(proteinG: Double, carbsG: Double, fatG: Double) -> Double {
        proteinG * 4 + carbsG * 4 + fatG * 9
    }
}

extension DateInterval {
    /// `contains` includes the end date, so 00:00 of the next month would count twice. Period buckets need [start, end).
    func containsHalfOpen(_ date: Date) -> Bool {
        date >= start && date < end
    }
}
