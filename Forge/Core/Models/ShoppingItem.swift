import Foundation
import SwiftData

enum ShoppingSource: String, Codable, CaseIterable, Identifiable {
    case manual, recipe, mealPlan, pantryLow

    var id: String { rawValue }

    var title: String {
        switch self {
        case .manual: "Manual"
        case .recipe: "Receta"
        case .mealPlan: "Plan de comidas"
        case .pantryLow: "Despensa baja"
        }
    }

    var symbol: String {
        switch self {
        case .manual: "pencil"
        case .recipe: "book.fill"
        case .mealPlan: "calendar"
        case .pantryLow: "exclamationmark.triangle.fill"
        }
    }
}

@Model
final class ShoppingItem {
    var id: UUID = UUID()
    var name: String = ""
    var quantity: Double = 1
    var unit: String = "ud"
    var categoryRaw: String = PantryCategory.other.rawValue
    var isChecked: Bool = false
    var createdAt: Date = Date.now
    var sourceRaw: String = ShoppingSource.manual.rawValue
    var notes: String = ""

    var category: PantryCategory {
        get { PantryCategory(rawValue: categoryRaw) ?? .other }
        set { categoryRaw = newValue.rawValue }
    }

    var source: ShoppingSource {
        get { ShoppingSource(rawValue: sourceRaw) ?? .manual }
        set { sourceRaw = newValue.rawValue }
    }

    init(
        name: String = "",
        quantity: Double = 1,
        unit: String = "ud",
        category: PantryCategory = .other,
        isChecked: Bool = false,
        source: ShoppingSource = .manual,
        notes: String = ""
    ) {
        self.name = name
        self.quantity = quantity
        self.unit = unit
        self.categoryRaw = category.rawValue
        self.isChecked = isChecked
        self.sourceRaw = source.rawValue
        self.notes = notes
    }
}
