import Foundation

struct StrengthPoint: Identifiable, Equatable {
    /// Identificador del WorkoutExercise de esa sesión.
    let id: UUID
    let date: Date
    let oneRepMaxKg: Double
}

/// Historial de un ejercicio: evolución del 1RM estimado y mejor serie.
struct ExerciseHistory: Identifiable {
    let id: UUID
    let name: String
    let muscle: MuscleGroup
    let points: [StrengthPoint]
    let bestWeightKg: Double
    let bestReps: Int
    let bestOneRepMaxKg: Double
    let bestDate: Date
}

struct WeeklyDistance: Identifiable, Equatable {
    let weekStart: Date
    let meters: Double

    var id: Date { weekStart }
}

struct PacePoint: Identifiable, Equatable {
    let id: UUID
    let date: Date
    let secondsPerKm: Double
}

extension ProgressMath {
    /// Historial por ejercicio a partir de sesiones terminadas. Usa la mejor serie válida (completada, sin calentamiento) de cada sesión.
    /// Ordenado por mejor 1RM estimado, de mayor a menor.
    static func strengthHistories(sessions: [WorkoutSession]) -> [ExerciseHistory] {
        var grouped: [UUID: [WorkoutExercise]] = [:]
        var exercises: [UUID: Exercise] = [:]
        for session in sessions where session.isFinished {
            for workoutExercise in session.exercises {
                guard let exercise = workoutExercise.exercise else { continue }
                grouped[exercise.id, default: []].append(workoutExercise)
                exercises[exercise.id] = exercise
            }
        }

        return grouped.compactMap { exerciseID, entries -> ExerciseHistory? in
            guard let exercise = exercises[exerciseID] else { return nil }
            var points: [StrengthPoint] = []
            var best: (set: WorkoutSet, date: Date)?

            for entry in entries {
                let working = entry.sets.filter { $0.isCompleted && $0.kind != .warmup && $0.reps > 0 && $0.weightKg > 0 }
                guard
                    let top = working.max(by: { $0.estimatedOneRepMax < $1.estimatedOneRepMax }),
                    let date = entry.session?.startedAt
                else { continue }
                points.append(StrengthPoint(id: entry.id, date: date, oneRepMaxKg: top.estimatedOneRepMax))
                if best.map({ top.estimatedOneRepMax > $0.set.estimatedOneRepMax }) ?? true {
                    best = (top, date)
                }
            }

            guard let best, !points.isEmpty else { return nil }
            return ExerciseHistory(
                id: exercise.id,
                name: exercise.name,
                muscle: exercise.muscle,
                points: points.sorted { $0.date < $1.date },
                bestWeightKg: best.set.weightKg,
                bestReps: best.set.reps,
                bestOneRepMaxKg: best.set.estimatedOneRepMax,
                bestDate: best.date
            )
        }
        .sorted { $0.bestOneRepMaxKg > $1.bestOneRepMaxKg }
    }

    /// Distancia total por semana (lunes a domingo) de las últimas `weeks` semanas, en orden cronológico.
    static func weeklyDistances(
        cardio: [CardioActivity],
        weeks: Int = 12,
        now: Date = .now,
        calendar: Calendar = ProgressMath.calendar
    ) -> [WeeklyDistance] {
        guard weeks > 0, let currentWeek = calendar.dateInterval(of: .weekOfYear, for: now) else { return [] }
        return (0..<weeks).reversed().compactMap { offset -> WeeklyDistance? in
            guard
                let start = calendar.date(byAdding: .weekOfYear, value: -offset, to: currentWeek.start),
                let end = calendar.date(byAdding: .weekOfYear, value: 1, to: start)
            else { return nil }
            let interval = DateInterval(start: start, end: end)
            let meters = cardio.filter { interval.containsHalfOpen($0.startedAt) }.reduce(0) { $0 + $1.distanceMeters }
            return WeeklyDistance(weekStart: start, meters: meters)
        }
    }

    /// Ritmo medio de las carreras de al menos 1 km, en orden cronológico.
    static func runPaceTrend(cardio: [CardioActivity]) -> [PacePoint] {
        cardio
            .filter { $0.kind == .run && $0.distanceMeters >= 1000 && $0.paceSecondsPerKm > 0 }
            .sorted { $0.startedAt < $1.startedAt }
            .map { PacePoint(id: $0.id, date: $0.startedAt, secondsPerKm: $0.paceSecondsPerKm) }
    }
}
