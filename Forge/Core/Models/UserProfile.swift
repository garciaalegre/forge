import Foundation
import SwiftData

enum Sex: String, Codable, CaseIterable, Identifiable {
    case male, female, other

    var id: String { rawValue }

    var title: String {
        switch self {
        case .male: "Hombre"
        case .female: "Mujer"
        case .other: "Otro"
        }
    }

    var symbol: String {
        switch self {
        case .male: "figure.stand"
        case .female: "figure.stand.dress"
        case .other: "person.fill"
        }
    }
}

@Model
final class UserProfile {
    var id: UUID = UUID()
    var name: String = ""
    var birthDate: Date?
    var heightCm: Double = 175
    var sexRaw: String = Sex.other.rawValue
    var calorieGoal: Double = 2200
    var proteinGoal: Double = 150
    var carbsGoal: Double = 230
    var fatGoal: Double = 70
    var waterGoalMl: Double = 2500
    var weeklyWorkoutGoal: Int = 4
    var targetWeightKg: Double?
    var sleepGoalHours: Double = 8
    /// False hasta que el usuario termina el onboarding de primer arranque.
    var hasCompletedOnboarding: Bool = false
    var activityLevelRaw: String = ActivityLevel.moderate.rawValue
    var goalDirectionRaw: String = WeightGoalDirection.maintain.rawValue

    var sex: Sex {
        get { Sex(rawValue: sexRaw) ?? .other }
        set { sexRaw = newValue.rawValue }
    }

    var activityLevel: ActivityLevel {
        get { ActivityLevel(rawValue: activityLevelRaw) ?? .moderate }
        set { activityLevelRaw = newValue.rawValue }
    }

    var goalDirection: WeightGoalDirection {
        get { WeightGoalDirection(rawValue: goalDirectionRaw) ?? .maintain }
        set { goalDirectionRaw = newValue.rawValue }
    }

    init(
        name: String = "",
        birthDate: Date? = nil,
        heightCm: Double = 175,
        sex: Sex = .other,
        calorieGoal: Double = 2200,
        proteinGoal: Double = 150,
        carbsGoal: Double = 230,
        fatGoal: Double = 70,
        waterGoalMl: Double = 2500,
        weeklyWorkoutGoal: Int = 4,
        targetWeightKg: Double? = nil,
        sleepGoalHours: Double = 8
    ) {
        self.name = name
        self.birthDate = birthDate
        self.heightCm = heightCm
        self.sexRaw = sex.rawValue
        self.calorieGoal = calorieGoal
        self.proteinGoal = proteinGoal
        self.carbsGoal = carbsGoal
        self.fatGoal = fatGoal
        self.waterGoalMl = waterGoalMl
        self.weeklyWorkoutGoal = weeklyWorkoutGoal
        self.targetWeightKg = targetWeightKg
        self.sleepGoalHours = sleepGoalHours
    }
}
