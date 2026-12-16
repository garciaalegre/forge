import Foundation
import SwiftData

/// Categoría compartida por la despensa y la lista de la compra.
enum PantryCategory: String, Codable, CaseIterable, Identifiable {
    case produce, meatFish, dairy, bakery, pantry, canned, frozen, spices, drinks, snacks, other

    var id: String { rawValue }

    var title: String {
        switch self {
        case .produce: "Frutas y verduras"
        case .meatFish: "Carne y pescado"
        case .dairy: "Lácteos y huevos"
        case .bakery: "Pan y cereales"
        case .pantry: "Despensa seca"
        case .canned: "Conservas"
        case .frozen: "Congelados"
        case .spices: "Especias y salsas"
        case .drinks: "Bebidas"
        case .snacks: "Snacks"
        case .other: "Otros"
        }
    }

    var symbol: String {
        switch self {
        case .produce: "leaf.fill"
        case .meatFish: "fish.fill"
        case .dairy: "drop.fill"
        case .bakery: "birthday.cake.fill"
        case .pantry: "shippingbox.fill"
        case .canned: "cylinder.fill"
        case .frozen: "snowflake"
        case .spices: "sparkles"
        case .drinks: "wineglass.fill"
        case .snacks: "bag.fill"
        case .other: "square.grid.2x2"
        }
    }
}

@Model
final class PantryItem {
    var id: UUID = UUID()
    var name: String = ""
    var quantity: Double = 0
    /// Unidad de la cantidad: "ud", "g", "kg", "ml", "l"...
    var unit: String = "ud"
    var categoryRaw: String = PantryCategory.other.rawValue
    var expiresAt: Date?
    /// Umbral para considerar que "se está acabando". Nil si no se controla.
    var minimumQuantity: Double?
    var notes: String = ""
    var updatedAt: Date = Date.now

    var category: PantryCategory {
        get { PantryCategory(rawValue: categoryRaw) ?? .other }
        set { categoryRaw = newValue.rawValue }
    }

    /// Está por debajo del umbral mínimo.
    var isLow: Bool {
        guard let minimumQuantity else { return false }
        return quantity <= minimumQuantity
    }

    /// Caduca hoy o en los próximos 3 días (sin contar los ya caducados).
    var isExpiringSoon: Bool {
        guard let expiresAt, !isExpired else { return false }
        let calendar = Calendar.current
        let days = calendar.dateComponents([.day], from: calendar.startOfDay(for: .now), to: calendar.startOfDay(for: expiresAt)).day ?? .max
        return days <= 3
    }

    /// La fecha de caducidad ya ha pasado (el día de caducidad todavía cuenta como válido).
    var isExpired: Bool {
        guard let expiresAt else { return false }
        let calendar = Calendar.current
        return calendar.startOfDay(for: expiresAt) < calendar.startOfDay(for: .now)
    }

    init(
        name: String = "",
        quantity: Double = 0,
        unit: String = "ud",
        category: PantryCategory = .other,
        expiresAt: Date? = nil,
        minimumQuantity: Double? = nil,
        notes: String = ""
    ) {
        self.name = name
        self.quantity = quantity
        self.unit = unit
        self.categoryRaw = category.rawValue
        self.expiresAt = expiresAt
        self.minimumQuantity = minimumQuantity
        self.notes = notes
    }
}
