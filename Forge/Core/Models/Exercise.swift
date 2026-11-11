import Foundation
import SwiftData

enum MuscleGroup: String, Codable, CaseIterable, Identifiable {
    case chest, back, shoulders, biceps, triceps, legs, glutes, core, cardio, fullBody

    var id: String { rawValue }

    var title: String {
        switch self {
        case .chest: "Pecho"
        case .back: "Espalda"
        case .shoulders: "Hombros"
        case .biceps: "Bíceps"
        case .triceps: "Tríceps"
        case .legs: "Piernas"
        case .glutes: "Glúteos"
        case .core: "Core"
        case .cardio: "Cardio"
        case .fullBody: "Cuerpo completo"
        }
    }

    var symbol: String {
        switch self {
        case .chest: "figure.strengthtraining.traditional"
        case .back: "figure.strengthtraining.functional"
        case .shoulders: "figure.arms.open"
        case .biceps: "dumbbell.fill"
        case .triceps: "dumbbell"
        case .legs: "figure.walk"
        case .glutes: "figure.stairs"
        case .core: "figure.core.training"
        case .cardio: "heart.fill"
        case .fullBody: "figure.highintensity.intervaltraining"
        }
    }
}

enum Equipment: String, Codable, CaseIterable, Identifiable {
    case barbell, dumbbell, machine, cable, bodyweight, kettlebell, band, other

    var id: String { rawValue }

    var title: String {
        switch self {
        case .barbell: "Barra"
        case .dumbbell: "Mancuerna"
        case .machine: "Máquina"
        case .cable: "Polea"
        case .bodyweight: "Peso corporal"
        case .kettlebell: "Kettlebell"
        case .band: "Banda"
        case .other: "Otro"
        }
    }

    var symbol: String {
        switch self {
        case .barbell: "dumbbell.fill"
        case .dumbbell: "dumbbell"
        case .machine: "gearshape.fill"
        case .cable: "cable.connector"
        case .bodyweight: "figure.stand"
        case .kettlebell: "figure.strengthtraining.functional"
        case .band: "lasso"
        case .other: "square.grid.2x2"
        }
    }
}

@Model
final class Exercise {
    var id: UUID = UUID()
    var name: String = ""
    var muscleRaw: String = MuscleGroup.fullBody.rawValue
    var equipmentRaw: String = Equipment.other.rawValue
    var isCustom: Bool = false
    var notes: String = ""

    @Relationship(deleteRule: .nullify, inverse: \RoutineExercise.exercise)
    var routineExercises: [RoutineExercise] = []

    @Relationship(deleteRule: .nullify, inverse: \WorkoutExercise.exercise)
    var workoutExercises: [WorkoutExercise] = []

    var muscle: MuscleGroup {
        get { MuscleGroup(rawValue: muscleRaw) ?? .fullBody }
        set { muscleRaw = newValue.rawValue }
    }

    var equipment: Equipment {
        get { Equipment(rawValue: equipmentRaw) ?? .other }
        set { equipmentRaw = newValue.rawValue }
    }

    init(
        name: String = "",
        muscle: MuscleGroup = .fullBody,
        equipment: Equipment = .other,
        isCustom: Bool = false,
        notes: String = ""
    ) {
        self.name = name
        self.muscleRaw = muscle.rawValue
        self.equipmentRaw = equipment.rawValue
        self.isCustom = isCustom
        self.notes = notes
    }
}
