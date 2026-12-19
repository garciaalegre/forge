import Foundation

/// Nivel de actividad para la calculadora. El multiplicador se aplica a la tasa basal.
nonisolated enum ActivityLevel: String, CaseIterable, Identifiable {
    case sedentary, light, moderate, active, veryActive

    var id: String { rawValue }

    /// Multiplicador de Harris-Benedict habitual sobre la tasa basal.
    var multiplier: Double {
        switch self {
        case .sedentary: 1.2
        case .light: 1.375
        case .moderate: 1.55
        case .active: 1.725
        case .veryActive: 1.9
        }
    }

    var title: String {
        switch self {
        case .sedentary: "Sedentario"
        case .light: "Ligera (1-3 días/semana)"
        case .moderate: "Moderada (3-5 días/semana)"
        case .active: "Alta (6-7 días/semana)"
        case .veryActive: "Muy alta (trabajo físico)"
        }
    }
}

nonisolated enum WeightGoalDirection: String, CaseIterable, Identifiable {
    case lose, maintain, gain

    var id: String { rawValue }

    var title: String {
        switch self {
        case .lose: "Perder"
        case .maintain: "Mantener"
        case .gain: "Ganar"
        }
    }

    /// Ajuste calórico sobre el mantenimiento, en kcal/día.
    var kcalAdjustment: Double {
        switch self {
        case .lose: -500
        case .maintain: 0
        case .gain: 300
        }
    }
}

nonisolated struct CalorieSuggestion: Equatable {
    let basalKcal: Double
    let maintenanceKcal: Double
    let targetKcal: Double
    let proteinG: Double
    let fatG: Double
    let carbsG: Double
}

/// Cálculo energético (metabolismo basal, mantenimiento y objetivos). Funciones puras, sin dependencias de features.
nonisolated enum EnergyMath {
    /// Tasa metabólica basal (Mifflin-St Jeor). Para "otro" se usa la media de hombre y mujer.
    static func basalMetabolicRate(weightKg: Double, heightCm: Double, ageYears: Int, sex: Sex) -> Double {
        let base = 10 * weightKg + 6.25 * heightCm - 5 * Double(ageYears)
        switch sex {
        case .male: return base + 5
        case .female: return base - 161
        case .other: return base - 78
        }
    }

    /// Calorías y macros sugeridos. Kcal redondeadas a 10 y gramos a unidades. Proteína 2 g/kg y grasa al 25 % de las kcal.
    static func suggestCalories(
        weightKg: Double,
        heightCm: Double,
        ageYears: Int,
        sex: Sex,
        activity: ActivityLevel,
        direction: WeightGoalDirection
    ) -> CalorieSuggestion {
        let basal = basalMetabolicRate(weightKg: weightKg, heightCm: heightCm, ageYears: ageYears, sex: sex)
        let maintenance = basal * activity.multiplier
        let target = ((maintenance + direction.kcalAdjustment) / 10).rounded() * 10
        let macros = macroTargets(targetKcal: target, weightKg: weightKg)
        return CalorieSuggestion(
            basalKcal: basal.rounded(),
            maintenanceKcal: maintenance.rounded(),
            targetKcal: target,
            proteinG: macros.proteinG,
            fatG: macros.fatG,
            carbsG: macros.carbsG
        )
    }

    /// Macros para un objetivo de kcal: proteína 2 g/kg, grasa al 25 % de las kcal y hidratos con el resto.
    static func macroTargets(targetKcal: Double, weightKg: Double) -> (proteinG: Double, fatG: Double, carbsG: Double) {
        let protein = (2 * weightKg).rounded()
        let fat = ((targetKcal * 0.25) / 9).rounded()
        let carbs = max(0, ((targetKcal - protein * 4 - fat * 9) / 4).rounded())
        return (protein, fat, carbs)
    }

    /// Edad en años completos a partir de la fecha de nacimiento.
    static func age(from birthDate: Date, now: Date = .now, calendar: Calendar = .current) -> Int? {
        calendar.dateComponents([.year], from: birthDate, to: now).year
    }
}
