import Foundation
import SwiftData

@Model
final class Recipe {
    var id: UUID = UUID()
    var name: String = ""
    var summary: String = ""
    var servings: Int = 1
    var prepMinutes: Int = 0
    var kcalPerServing: Double = 0
    var proteinPerServing: Double = 0
    var carbsPerServing: Double = 0
    var fatPerServing: Double = 0
    var steps: [String] = []
    @Attribute(.externalStorage) var photoData: Data?
    var isFavorite: Bool = false
    var createdAt: Date = Date.now

    @Relationship(deleteRule: .cascade, inverse: \RecipeIngredient.recipe)
    var ingredients: [RecipeIngredient] = []

    @Relationship(deleteRule: .nullify, inverse: \FoodEntry.recipe)
    var foodEntries: [FoodEntry] = []

    @Relationship(deleteRule: .nullify, inverse: \MealPlanEntry.recipe)
    var mealPlanEntries: [MealPlanEntry] = []

    var sortedIngredients: [RecipeIngredient] {
        ingredients.sorted { $0.order < $1.order }
    }

    init(
        name: String = "",
        summary: String = "",
        servings: Int = 1,
        prepMinutes: Int = 0,
        steps: [String] = [],
        isFavorite: Bool = false,
        createdAt: Date = .now
    ) {
        self.name = name
        self.summary = summary
        self.servings = servings
        self.prepMinutes = prepMinutes
        self.steps = steps
        self.isFavorite = isFavorite
        self.createdAt = createdAt
    }
}

@Model
final class RecipeIngredient {
    var id: UUID = UUID()
    var name: String = ""
    var quantity: String = ""
    var order: Int = 0
    /// Cantidad estructurada (en `unit`) para poder sumar ingredientes en la lista de la compra. Opcional.
    var amount: Double?
    var unit: String?

    @Relationship(deleteRule: .nullify)
    var recipe: Recipe?

    init(name: String = "", quantity: String = "", order: Int = 0, recipe: Recipe? = nil, amount: Double? = nil, unit: String? = nil) {
        self.name = name
        self.quantity = quantity
        self.order = order
        self.recipe = recipe
        self.amount = amount
        self.unit = unit
    }
}
