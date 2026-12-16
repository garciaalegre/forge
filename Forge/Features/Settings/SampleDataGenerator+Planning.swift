#if DEBUG
import Foundation
import SwiftData

/// Datos de ejemplo de despensa, compra, plan de comidas y sueño (solo DEBUG).
extension SampleDataGenerator {
    static func insertPlanningData(_ context: ModelContext) throws {
        let recipes = try context.fetch(FetchDescriptor<Recipe>())
        let wrap = recipes.first { $0.name == "Wrap de pavo y verduras" }
        let smoothie = recipes.first { $0.name == "Batido de frutos rojos" }

        let pantry: [PantryItem] = [
            PantryItem(name: "Pechuga de pavo", quantity: 400, unit: "g", category: .meatFish, expiresAt: planDate(daysFromToday: 2), minimumQuantity: 200),
            PantryItem(name: "Tortillas integrales", quantity: 4, unit: "ud", category: .bakery, expiresAt: planDate(daysFromToday: 9)),
            PantryItem(name: "Avena", quantity: 800, unit: "g", category: .pantry),
            PantryItem(name: "Frutos rojos congelados", quantity: 300, unit: "g", category: .frozen, expiresAt: planDate(daysFromToday: 60), minimumQuantity: 150),
            PantryItem(name: "Leche", quantity: 0.5, unit: "l", category: .dairy, expiresAt: planDate(daysFromToday: -1), minimumQuantity: 1),
        ]
        pantry.forEach { context.insert($0) }

        let shopping: [ShoppingItem] = [
            ShoppingItem(name: "Lechuga", quantity: 1, unit: "ud", category: .produce, source: .recipe),
            ShoppingItem(name: "Tomate", quantity: 2, unit: "ud", category: .produce, isChecked: true, source: .recipe),
            ShoppingItem(name: "Pan de molde", quantity: 1, unit: "ud", category: .bakery),
            ShoppingItem(name: "Leche", quantity: 1, unit: "l", category: .dairy, source: .pantryLow),
        ]
        shopping.forEach { context.insert($0) }

        let plan: [(Int, MealType, Recipe?, String, Double)] = [
            (0, .breakfast, smoothie, "", 1),
            (0, .lunch, wrap, "", 2),
            (0, .dinner, nil, "Pollo al horno con verduras", 1),
            (1, .breakfast, nil, "Overnight oats", 1),
            (1, .lunch, wrap, "", 2),
            (2, .dinner, nil, "Salmón con verduras", 1),
        ]
        for item in plan {
            context.insert(MealPlanEntry(
                date: planDate(daysFromToday: item.0, hour: 12),
                meal: item.1,
                customName: item.3,
                recipe: item.2,
                servings: item.4
            ))
        }

        for index in 0..<7 {
            let wake = planDate(daysFromToday: -index, hour: 7, minute: 10 + index * 3)
            let bedtime = planDate(daysFromToday: -index - 1, hour: 23, minute: 20 + (index % 3) * 10)
            context.insert(SleepSession(
                bedtime: bedtime,
                wakeTime: wake,
                quality: [4, 3, 5, 3, 2, 4, 4][index],
                awakenings: index % 3 == 1 ? 2 : 0,
                notes: index == 4 ? "Cena tardía" : ""
            ))
        }
    }

    /// Día relativo a hoy a la hora indicada (los negativos son días pasados).
    private static func planDate(daysFromToday: Int, hour: Int = 12, minute: Int = 0) -> Date {
        let calendar = Calendar.current
        let day = calendar.date(byAdding: .day, value: daysFromToday, to: .now) ?? .now
        return calendar.date(bySettingHour: hour, minute: minute, second: 0, of: day) ?? day
    }
}
#endif
