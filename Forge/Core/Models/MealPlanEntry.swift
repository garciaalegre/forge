import Foundation
import SwiftData

/// Comida planificada para un día. Puede apuntar a una receta o ser un texto libre (`customName`).
@Model
final class MealPlanEntry {
    var id: UUID = UUID()
    /// Siempre normalizada al inicio del día.
    var date: Date = Date.now
    var mealRaw: String = MealType.lunch.rawValue
    var customName: String = ""
    var servings: Double = 1
    var notes: String = ""
    /// True cuando la comida ya se ha registrado como `FoodEntry`.
    var isLogged: Bool = false

    @Relationship(deleteRule: .nullify)
    var recipe: Recipe?

    var meal: MealType {
        get { MealType(rawValue: mealRaw) ?? .lunch }
        set { mealRaw = newValue.rawValue }
    }

    /// Nombre a mostrar: el de la receta si existe, si no el texto libre.
    var displayName: String {
        if let recipe { return recipe.name }
        return customName.isEmpty ? "Sin nombre" : customName
    }

    init(
        date: Date = .now,
        meal: MealType = .lunch,
        customName: String = "",
        recipe: Recipe? = nil,
        servings: Double = 1,
        notes: String = "",
        isLogged: Bool = false
    ) {
        self.date = Calendar.current.startOfDay(for: date)
        self.mealRaw = meal.rawValue
        self.customName = customName
        self.recipe = recipe
        self.servings = servings
        self.notes = notes
        self.isLogged = isLogged
    }
}
