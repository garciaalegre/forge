import Foundation
import SwiftData

/// Crea o actualiza un `FoodEntry` a partir de un borrador y lo exporta a Salud.
@MainActor
enum FoodEntryWriter {
    /// Guarda en SwiftData. Si `entry` es nil, crea una comida nueva y la envía a Salud.
    static func save(
        _ draft: FoodDraft,
        editing entry: FoodEntry? = nil,
        recipe: Recipe? = nil,
        in context: ModelContext,
        healthKit: HealthKitService
    ) throws {
        if let entry {
            entry.name = draft.trimmedName
            entry.servingDescription = draft.servingDescription.trimmingCharacters(in: .whitespacesAndNewlines)
            entry.kcal = draft.kcal
            entry.proteinG = draft.proteinG
            entry.carbsG = draft.carbsG
            entry.fatG = draft.fatG
            entry.meal = draft.meal
            entry.date = draft.date
            entry.notes = draft.notes
            entry.photoData = draft.photoData
        } else {
            let created = FoodEntry(
                date: draft.date,
                meal: draft.meal,
                name: draft.trimmedName,
                servingDescription: draft.servingDescription.trimmingCharacters(in: .whitespacesAndNewlines),
                kcal: draft.kcal,
                proteinG: draft.proteinG,
                carbsG: draft.carbsG,
                fatG: draft.fatG,
                source: draft.source
            )
            created.notes = draft.notes
            created.photoData = draft.photoData
            created.recipe = recipe
            context.insert(created)
            exportToHealth(created, healthKit: healthKit)
        }
        try context.save()
    }

    /// Escribe kcal y macros en Salud. Salud es un destino secundario: si no hay permiso o no está
    /// disponible, el registro local se conserva igualmente.
    private static func exportToHealth(_ entry: FoodEntry, healthKit: HealthKitService) {
        let kcal = entry.kcal
        let protein = entry.proteinG
        let carbs = entry.carbsG
        let fat = entry.fatG
        let date = entry.date
        Task {
            // Error ignorado a propósito: no debe bloquear el guardado local.
            try? await healthKit.saveNutrition(kcal: kcal, protein: protein, carbs: carbs, fat: fat, date: date)
        }
    }
}
