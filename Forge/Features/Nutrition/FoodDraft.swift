import Foundation

/// Borrador editable de una comida (manual, revisión de foto, edición o registro de receta).
/// Se convierte en `FoodEntry` con `FoodEntryWriter`.
struct FoodDraft: Equatable {
    var name: String = ""
    var servingDescription: String = ""
    var kcal: Double = 0
    var proteinG: Double = 0
    var carbsG: Double = 0
    var fatG: Double = 0
    var meal: MealType = .snack
    var date: Date = .now
    var notes: String = ""
    var source: FoodSource = .manual
    var photoData: Data?

    var trimmedName: String {
        name.trimmingCharacters(in: .whitespacesAndNewlines)
    }

    var totals: MacroTotals {
        MacroTotals(kcal: kcal, proteinG: proteinG, carbsG: carbsG, fatG: fatG)
    }

    /// Problemas que impiden guardar. Vacío significa válido.
    var issues: [String] {
        var result: [String] = []
        if trimmedName.isEmpty {
            result.append("Pon un nombre a la comida.")
        }
        if [kcal, proteinG, carbsG, fatG].contains(where: { !$0.isFinite || $0 < 0 }) {
            result.append("Las calorías y los macros no pueden ser negativos.")
        }
        return result
    }

    var isValid: Bool {
        issues.isEmpty
    }

    /// kcal calculadas desde macros, si no cuadran con la kcal introducida.
    var kcalSuggestion: Double? {
        NutritionMath.kcalSuggestion(for: totals)
    }
}

extension FoodDraft {
    init(entry: FoodEntry) {
        self.init(
            name: entry.name,
            servingDescription: entry.servingDescription,
            kcal: entry.kcal,
            proteinG: entry.proteinG,
            carbsG: entry.carbsG,
            fatG: entry.fatG,
            meal: entry.meal,
            date: entry.date,
            notes: entry.notes,
            source: entry.source,
            photoData: entry.photoData
        )
    }

    init(analysis: FoodAnalysisResult, meal: MealType, date: Date, photoData: Data?) {
        self.init(
            name: analysis.dishName,
            servingDescription: analysis.servingDescription,
            kcal: analysis.kcal,
            proteinG: analysis.proteinG,
            carbsG: analysis.carbsG,
            fatG: analysis.fatG,
            meal: meal,
            date: date,
            notes: "",
            source: .photo,
            photoData: photoData
        )
    }
}
