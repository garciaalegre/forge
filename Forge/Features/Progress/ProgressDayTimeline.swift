import Foundation

/// Elemento de la línea temporal de un día (solo lectura).
struct DayTimelineItem: Identifiable, Equatable {
    enum Kind: Equatable {
        case meal, workout, cardio, weighIn, achievement, sleep
    }

    let id: String
    let date: Date
    let kind: Kind
    let title: String
    let detail: String
    let symbol: String
}

/// Construye la línea temporal unificada de un día a partir de todos los dominios.
enum DayTimeline {
    static func items(
        on day: Date,
        sessions: [WorkoutSession],
        cardio: [CardioActivity],
        meals: [FoodEntry],
        weighIns: [BodyMeasurement],
        achievements: [Achievement],
        sleep: [SleepSession] = [],
        calendar: Calendar = ProgressMath.calendar
    ) -> [DayTimelineItem] {
        func sameDay(_ date: Date) -> Bool {
            calendar.isDate(date, inSameDayAs: day)
        }
        var items: [DayTimelineItem] = []

        for meal in meals where sameDay(meal.date) {
            let name = meal.name.isEmpty ? meal.meal.title : meal.name
            items.append(DayTimelineItem(
                id: "meal-\(meal.id)",
                date: meal.date,
                kind: .meal,
                title: "\(meal.meal.title): \(name)",
                detail: "\(Fmt.kcal(meal.kcal)) · P \(Fmt.grams(meal.proteinG)) · H \(Fmt.grams(meal.carbsG)) · G \(Fmt.grams(meal.fatG))",
                symbol: meal.meal.symbol
            ))
        }

        for session in sessions where session.isFinished && sameDay(session.startedAt) {
            items.append(DayTimelineItem(
                id: "workout-\(session.id)",
                date: session.startedAt,
                kind: .workout,
                title: session.name.isEmpty ? "Entreno" : session.name,
                detail: "\(Fmt.duration(session.duration)) · \(Fmt.weight(session.totalVolumeKg)) de volumen",
                symbol: "dumbbell.fill"
            ))
        }

        for activity in cardio where sameDay(activity.startedAt) {
            let distance = activity.distanceMeters > 0 ? Fmt.distance(activity.distanceMeters) : "Sin distancia"
            let pace = activity.paceSecondsPerKm > 0 ? " · \(Fmt.pace(activity.paceSecondsPerKm))" : ""
            items.append(DayTimelineItem(
                id: "cardio-\(activity.id)",
                date: activity.startedAt,
                kind: .cardio,
                title: activity.name.isEmpty ? activity.kind.title : activity.name,
                detail: "\(distance) · \(Fmt.duration(activity.durationSeconds))\(pace)",
                symbol: activity.kind.symbol
            ))
        }

        for weighIn in weighIns where sameDay(weighIn.date) {
            var detail = "Pesaje"
            if let fat = weighIn.bodyFatPercent {
                detail = "Grasa \(ProgressFormat.percent(fat))"
            }
            if !weighIn.notes.isEmpty {
                detail += " · \(weighIn.notes)"
            }
            items.append(DayTimelineItem(
                id: "weight-\(weighIn.id)",
                date: weighIn.date,
                kind: .weighIn,
                title: Fmt.weight(weighIn.weightKg),
                detail: detail,
                symbol: "scalemass.fill"
            ))
        }

        // La noche aparece el día en que te despiertas, igual que en el calendario.
        for night in sleep where sameDay(night.wakeTime) {
            items.append(DayTimelineItem(
                id: "sleep-\(night.id)",
                date: night.wakeTime,
                kind: .sleep,
                title: "Sueño",
                detail: SleepFormat.summary(night),
                symbol: "moon.zzz.fill"
            ))
        }

        for achievement in achievements where sameDay(achievement.date) {
            items.append(DayTimelineItem(
                id: "achievement-\(achievement.id)",
                date: achievement.date,
                kind: .achievement,
                title: achievement.title,
                detail: achievement.detail,
                symbol: achievement.kind.symbol
            ))
        }

        return items.sorted { $0.date < $1.date }
    }
}
