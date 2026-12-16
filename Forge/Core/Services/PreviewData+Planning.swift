import Foundation
import SwiftData

/// Datos de ejemplo de despensa, lista de la compra, plan de comidas y sueño para previews.
@MainActor
extension PreviewData {
    static func populatePlanning(_ context: ModelContext) throws {
        let recipes = try context.fetch(FetchDescriptor<Recipe>())
        let bowl = recipes.first { $0.name == "Bowl de pollo y quinoa" }

        context.insert(PantryItem(name: "Huevos", quantity: 6, unit: "ud", category: .dairy, expiresAt: day(2), minimumQuantity: 3))
        context.insert(PantryItem(name: "Arroz integral", quantity: 500, unit: "g", category: .pantry))
        context.insert(PantryItem(name: "Aceite de oliva", quantity: 150, unit: "ml", category: .spices, minimumQuantity: 200, notes: "Virgen extra"))
        context.insert(PantryItem(name: "Yogur griego", quantity: 0, unit: "ud", category: .dairy, expiresAt: day(-1)))

        context.insert(ShoppingItem(name: "Pechuga de pollo", quantity: 500, unit: "g", category: .meatFish, source: .mealPlan))
        context.insert(ShoppingItem(name: "Pepino", quantity: 2, unit: "ud", category: .produce, isChecked: true))
        context.insert(ShoppingItem(name: "Leche semidesnatada", quantity: 1, unit: "l", category: .dairy, source: .pantryLow))

        let lunch = MealPlanEntry(date: day(0), meal: .lunch, recipe: bowl, servings: 2)
        let dinner = MealPlanEntry(date: day(0), meal: .dinner, customName: "Tortilla francesa", servings: 1)
        let tomorrow = MealPlanEntry(date: day(-1), meal: .breakfast, customName: "Overnight oats", servings: 1, isLogged: true)
        context.insert(lunch)
        context.insert(dinner)
        context.insert(tomorrow)

        for index in 0..<7 {
            let bedtime = day(index + 1, hour: 23, minute: 30 - index * 5)
            let wake = day(index, hour: 7, minute: 15)
            context.insert(SleepSession(
                bedtime: bedtime,
                wakeTime: wake,
                quality: index % 3 == 0 ? 4 : 3,
                awakenings: index % 2
            ))
        }
    }

    /// Día relativo a hoy con la hora indicada.
    private static func day(_ daysAgo: Int, hour: Int = 12, minute: Int = 0) -> Date {
        let calendar = Calendar.current
        let base = calendar.date(byAdding: .day, value: -daysAgo, to: .now) ?? .now
        return calendar.date(bySettingHour: hour, minute: minute, second: 0, of: base) ?? base
    }
}
