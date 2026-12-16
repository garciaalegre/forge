import Foundation
import SwiftData

/// Operaciones del plan de comidas sobre SwiftData: consultas por rango, registro, copia de semana y
/// usos de receta para la compra. El cálculo puro está en `NutritionPlanningMath` y `ShoppingListMath`.
@MainActor
enum MealPlanActions {

    /// Comidas planificadas dentro de un intervalo [inicio, fin) de días.
    static func entries(in interval: Range<Date>, context: ModelContext) throws -> [MealPlanEntry] {
        let start = interval.lowerBound
        let end = interval.upperBound
        let descriptor = FetchDescriptor<MealPlanEntry>(
            predicate: #Predicate<MealPlanEntry> { $0.date >= start && $0.date < end },
            sortBy: [SortDescriptor(\MealPlanEntry.date)]
        )
        return try context.fetch(descriptor)
    }

    /// Usos de receta de las comidas planificadas. Las de texto libre no tienen ingredientes.
    static func recipeUses(_ entries: [MealPlanEntry]) -> [RecipeUse] {
        entries.compactMap { entry in
            guard let recipe = entry.recipe else { return nil }
            let factor = entry.servings / Double(max(recipe.servings, 1))
            return RecipeUse(ingredients: recipe.sortedIngredients.map { IngredientLine($0) }, factor: factor)
        }
    }

    /// Borrador de registro para una comida con receta: macros escalados por raciones, como en LogRecipeSheet.
    static func draft(for entry: MealPlanEntry, recipe: Recipe) -> FoodDraft {
        let macros = NutritionPlanningMath.plannedTotals(
            perServing: MacroTotals(
                kcal: recipe.kcalPerServing,
                proteinG: recipe.proteinPerServing,
                carbsG: recipe.carbsPerServing,
                fatG: recipe.fatPerServing
            ),
            servings: entry.servings
        )
        let servingsText = entry.servings.formatted(.number.precision(.fractionLength(0...1)))
        return FoodDraft(
            name: recipe.name,
            servingDescription: entry.servings == 1 ? "1 ración" : "\(servingsText) raciones",
            kcal: macros.kcal,
            proteinG: macros.proteinG,
            carbsG: macros.carbsG,
            fatG: macros.fatG,
            meal: entry.meal,
            date: NutritionMath.combine(day: entry.date, timeOf: .now),
            notes: "",
            source: .recipe,
            photoData: recipe.photoData
        )
    }

    /// Borrador para el formulario manual a partir de una comida de texto libre.
    static func manualDraft(for entry: MealPlanEntry) -> FoodDraft {
        FoodDraft(
            name: entry.customName,
            servingDescription: entry.servings == 1 ? "" : "\(entry.servings.formatted(.number.precision(.fractionLength(0...1)))) raciones",
            meal: entry.meal,
            date: NutritionMath.combine(day: entry.date, timeOf: .now),
            notes: entry.notes,
            source: .manual
        )
    }

    /// Registra una comida con receta como FoodEntry y la marca como registrada.
    static func logRecipe(_ entry: MealPlanEntry, in context: ModelContext, healthKit: HealthKitService) throws {
        guard let recipe = entry.recipe else { return }
        try FoodEntryWriter.save(draft(for: entry, recipe: recipe), recipe: recipe, in: context, healthKit: healthKit)
        entry.isLogged = true
        try context.save()
    }

    /// Duplica las comidas de la semana anterior en la semana que empieza en `weekStart`, sin marcarlas como registradas.
    /// Devuelve cuántas se copiaron.
    static func copyPreviousWeek(to weekStart: Date, in context: ModelContext) throws -> Int {
        let calendar = Calendar.current
        let start = calendar.startOfDay(for: weekStart)
        let previousStart = calendar.date(byAdding: .day, value: -7, to: start) ?? start
        let previous = try entries(in: previousStart..<start, context: context)

        for old in previous {
            let date = calendar.date(byAdding: .day, value: 7, to: old.date) ?? old.date
            context.insert(MealPlanEntry(
                date: date,
                meal: old.meal,
                customName: old.customName,
                recipe: old.recipe,
                servings: old.servings,
                notes: old.notes
            ))
        }
        try context.save()
        return previous.count
    }
}
