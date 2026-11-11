import Foundation
import SwiftData

enum SetKind: String, Codable, CaseIterable, Identifiable {
    case warmup, normal, drop, failure

    var id: String { rawValue }

    var title: String {
        switch self {
        case .warmup: "Calentamiento"
        case .normal: "Normal"
        case .drop: "Drop set"
        case .failure: "Al fallo"
        }
    }

    var symbol: String {
        switch self {
        case .warmup: "flame"
        case .normal: "circle.fill"
        case .drop: "arrow.down.circle.fill"
        case .failure: "bolt.fill"
        }
    }
}

@Model
final class WorkoutSession {
    var id: UUID = UUID()
    var name: String = ""
    var startedAt: Date = Date.now
    var endedAt: Date?
    var notes: String = ""

    @Relationship(deleteRule: .nullify)
    var routine: Routine?

    @Relationship(deleteRule: .cascade, inverse: \WorkoutExercise.session)
    var exercises: [WorkoutExercise] = []

    /// Duración en segundos. Si la sesión sigue abierta, cuenta hasta ahora.
    var duration: TimeInterval {
        max(0, (endedAt ?? .now).timeIntervalSince(startedAt))
    }

    var isFinished: Bool {
        endedAt != nil
    }

    /// Suma de peso × repeticiones de las series completadas, en kg.
    var totalVolumeKg: Double {
        exercises.reduce(0) { $0 + $1.volumeKg }
    }

    var sortedExercises: [WorkoutExercise] {
        exercises.sorted { $0.order < $1.order }
    }

    init(name: String = "", startedAt: Date = .now, endedAt: Date? = nil, routine: Routine? = nil) {
        self.name = name
        self.startedAt = startedAt
        self.endedAt = endedAt
        self.routine = routine
    }
}

@Model
final class WorkoutExercise {
    var id: UUID = UUID()
    var order: Int = 0
    var notes: String = ""

    @Relationship(deleteRule: .nullify)
    var exercise: Exercise?

    @Relationship(deleteRule: .nullify)
    var session: WorkoutSession?

    @Relationship(deleteRule: .cascade, inverse: \WorkoutSet.workoutExercise)
    var sets: [WorkoutSet] = []

    var sortedSets: [WorkoutSet] {
        sets.sorted { $0.order < $1.order }
    }

    var volumeKg: Double {
        sets.reduce(0) { $0 + $1.volumeKg }
    }

    init(order: Int = 0, exercise: Exercise? = nil, session: WorkoutSession? = nil) {
        self.order = order
        self.exercise = exercise
        self.session = session
    }
}

@Model
final class WorkoutSet {
    var id: UUID = UUID()
    var order: Int = 0
    var weightKg: Double = 0
    var reps: Int = 0
    var rpe: Double?
    var kindRaw: String = SetKind.normal.rawValue
    var isCompleted: Bool = false

    @Relationship(deleteRule: .nullify)
    var workoutExercise: WorkoutExercise?

    var kind: SetKind {
        get { SetKind(rawValue: kindRaw) ?? .normal }
        set { kindRaw = newValue.rawValue }
    }

    /// Volumen de la serie (kg × reps) solo si está completada.
    var volumeKg: Double {
        isCompleted ? weightKg * Double(reps) : 0
    }

    /// 1RM estimado con la fórmula de Epley: peso × (1 + reps / 30).
    var estimatedOneRepMax: Double {
        guard reps > 0 else { return 0 }
        return weightKg * (1 + Double(reps) / 30)
    }

    init(
        order: Int = 0,
        weightKg: Double = 0,
        reps: Int = 0,
        rpe: Double? = nil,
        kind: SetKind = .normal,
        isCompleted: Bool = false,
        workoutExercise: WorkoutExercise? = nil
    ) {
        self.order = order
        self.weightKg = weightKg
        self.reps = reps
        self.rpe = rpe
        self.kindRaw = kind.rawValue
        self.isCompleted = isCompleted
        self.workoutExercise = workoutExercise
    }
}
