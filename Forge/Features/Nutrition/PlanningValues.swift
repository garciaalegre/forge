import Foundation

/// Elementos de una misma categoría de despensa.
struct CategoryGroup<Item> {
    let category: PantryCategory
    let items: [Item]
}

// MARK: - Valores sin SwiftData

/// Ingrediente de receta en forma de valores.
struct IngredientLine: Equatable {
    var name: String
    var amount: Double?
    var unit: String?
    /// Texto libre original ("2 cucharadas", "un chorrito"). Se conserva como nota cuando no hay cantidad.
    var rawQuantity: String = ""
}

extension IngredientLine {
    init(_ ingredient: RecipeIngredient) {
        self.init(
            name: ingredient.name,
            amount: ingredient.amount,
            unit: ingredient.unit,
            rawQuantity: ingredient.quantity
        )
    }
}

/// Artículo de despensa en forma de valores. `id` apunta al `PantryItem` original.
struct PantryStock: Equatable, Identifiable {
    var id: UUID
    var name: String
    var quantity: Double
    var unit: String
    var category: PantryCategory
    var minimumQuantity: Double?
}

extension PantryStock {
    init(_ item: PantryItem) {
        self.init(
            id: item.id,
            name: item.name,
            quantity: item.quantity,
            unit: item.unit,
            category: item.category,
            minimumQuantity: item.minimumQuantity
        )
    }
}

/// Artículo de la lista de la compra en forma de valores.
struct ShoppingStock: Equatable, Identifiable {
    var id: UUID
    var name: String
    var quantity: Double
    var unit: String
    var category: PantryCategory
    var isChecked: Bool
}

extension ShoppingStock {
    init(_ item: ShoppingItem) {
        self.init(
            id: item.id,
            name: item.name,
            quantity: item.quantity,
            unit: item.unit,
            category: item.category,
            isChecked: item.isChecked
        )
    }
}
