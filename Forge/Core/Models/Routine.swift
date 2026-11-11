import Foundation
import SwiftData

@Model
final class Routine {
    var id: UUID = UUID()
    var name: String = ""
    var notes: String = ""
    var order: Int = 0
    /// Día de la semana planificado, 1...7 con lunes = 1. Nil si no está planificada.
    var weekday: Int?
    var createdAt: Date = Date.now

    @Relationship(deleteRule: .cascade, inverse: \RoutineExercise.routine)
    var exercises: [RoutineExercise] = []

    @Relationship(deleteRule: .nullify, inverse: \WorkoutSession.routine)
    var sessions: [WorkoutSession] = []

    var sortedExercises: [RoutineExercise] {
        exercises.sorted { $0.order < $1.order }
    }

    init(name: String = "", notes: String = "", order: Int = 0, weekday: Int? = nil, createdAt: Date = .now) {
        self.name = name
        self.notes = notes
        self.order = order
        self.weekday = weekday
        self.createdAt = createdAt
    }
}

@Model
final class RoutineExercise {
    var id: UUID = UUID()
    var order: Int = 0
    var targetSets: Int = 3
    var targetRepsMin: Int = 8
    var targetRepsMax: Int = 12
    /// Descanso objetivo entre series, en segundos.
    var restSeconds: Double = 90
    var notes: String = ""

    @Relationship(deleteRule: .nullify)
    var exercise: Exercise?

    @Relationship(deleteRule: .nullify)
    var routine: Routine?

    init(
        order: Int = 0,
        exercise: Exercise? = nil,
        targetSets: Int = 3,
        targetRepsMin: Int = 8,
        targetRepsMax: Int = 12,
        restSeconds: Double = 90
    ) {
        self.order = order
        self.exercise = exercise
        self.targetSets = targetSets
        self.targetRepsMin = targetRepsMin
        self.targetRepsMax = targetRepsMax
        self.restSeconds = restSeconds
    }
}
