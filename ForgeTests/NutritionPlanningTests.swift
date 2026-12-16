import Foundation
import Testing
@testable import Forge

struct NutritionPlanningTests {

    // MARK: Nombres

    @Test func normalizesNamesRemovingAccentsCaseAndExtraSpaces() {
        #expect(NutritionPlanningMath.normalizedName("  Pechuga   de  POLLÓ ") == "pechuga de pollo")
        #expect(NutritionPlanningMath.namesMatch("Plátano", "platano"))
        #expect(!NutritionPlanningMath.namesMatch("", "   "))
    }

    @Test func overlapWorksInBothDirections() {
        #expect(NutritionPlanningMath.namesOverlap("Pollo", "Pechuga de pollo"))
        #expect(NutritionPlanningMath.namesOverlap("Pechuga de pollo", "pollo"))
        #expect(!NutritionPlanningMath.namesOverlap("Arroz", "Pollo"))
        #expect(!NutritionPlanningMath.namesOverlap("", "Pollo"))
    }

    // MARK: Unidades

    @Test func canonicalUnitsAcceptCommonAliases() {
        #expect(NutritionPlanningMath.canonicalUnit("") == "ud")
        #expect(NutritionPlanningMath.canonicalUnit("Unidades") == "ud")
        #expect(NutritionPlanningMath.canonicalUnit("Gramos") == "g")
        #expect(NutritionPlanningMath.canonicalUnit("KILO") == "kg")
        #expect(NutritionPlanningMath.canonicalUnit("litros") == "l")
        #expect(NutritionPlanningMath.canonicalUnit("cucharada") == "cucharada")
    }

    @Test func convertsBetweenCompatibleUnitsOnly() {
        #expect(NutritionPlanningMath.convert(1.5, from: "kg", to: "g") == 1500)
        #expect(NutritionPlanningMath.convert(750, from: "g", to: "kg") == 0.75)
        #expect(NutritionPlanningMath.convert(2, from: "l", to: "ml") == 2000)
        #expect(NutritionPlanningMath.convert(100, from: "g", to: "ml") == nil)
        #expect(NutritionPlanningMath.convert(3, from: "ud", to: "ud") == 3)
    }

    @Test func toBaseUsesGramsAndMilliliters() {
        let kilos = NutritionPlanningMath.toBase(0.3, unit: "kg")
        #expect(kilos.amount == 300)
        #expect(kilos.unit == "g")
        let liters = NutritionPlanningMath.toBase(1, unit: "l")
        #expect(liters.amount == 1000)
        #expect(liters.unit == "ml")
    }

    @Test func quantityTextShowsKilosFromThousandGrams() {
        #expect(QuantityText.format(1500, unit: "g").hasSuffix("kg"))
        #expect(QuantityText.format(250, unit: "g").hasSuffix("g"))
        #expect(QuantityText.format(3, unit: "").hasSuffix("ud"))
    }

    @Test func adjustedNeverDropsBelowZero() {
        #expect(NutritionPlanningMath.adjusted(2, by: -1) == 1)
        #expect(NutritionPlanningMath.adjusted(0.5, by: -0.1) == 0.4)
        #expect(NutritionPlanningMath.adjusted(0, by: -1) == 0)
    }

    // MARK: Categorías

    @Test func infersCategoryFromKeywords() {
        #expect(NutritionPlanningMath.inferCategory(for: "Pechuga de pollo") == .meatFish)
        #expect(NutritionPlanningMath.inferCategory(for: "Leche semidesnatada") == .dairy)
        #expect(NutritionPlanningMath.inferCategory(for: "Tomates") == .produce)
        #expect(NutritionPlanningMath.inferCategory(for: "Arroz integral") == .pantry)
        #expect(NutritionPlanningMath.inferCategory(for: "Aceite de oliva") == .spices)
        #expect(NutritionPlanningMath.inferCategory(for: "Huevos") == .dairy)
        #expect(NutritionPlanningMath.inferCategory(for: "Cosa rara") == .other)
    }

    // MARK: Agregación

    @Test func aggregatesIngredientsScalingByPortionsAndConvertingUnits() {
        let first = RecipeUse(
            ingredients: [
                IngredientLine(name: "Arroz", amount: 200, unit: "g"),
                IngredientLine(name: "Aceite", amount: 2, unit: "cucharada"),
            ],
            factor: 2
        )
        let second = RecipeUse(
            ingredients: [IngredientLine(name: "arroz", amount: 0.3, unit: "kg")],
            factor: 1
        )

        let result = ShoppingListMath.aggregate([first, second])

        #expect(result.count == 2)
        let rice = result.first { NutritionPlanningMath.namesMatch($0.name, "Arroz") }
        #expect(rice?.quantity == 700)
        #expect(rice?.unit == "g")
        #expect(rice?.category == .pantry)
        let oil = result.first { NutritionPlanningMath.namesMatch($0.name, "Aceite") }
        #expect(oil?.quantity == 4)
        #expect(oil?.unit == "cucharada")
    }

    @Test func ingredientWithoutAmountCountsOneUnitAndKeepsTheOriginalText() {
        let use = RecipeUse(
            ingredients: [IngredientLine(name: "Sal", amount: nil, unit: nil, rawQuantity: "un pellizco")],
            factor: 3
        )

        let result = ShoppingListMath.aggregate([use, use])

        #expect(result.count == 1)
        #expect(result.first?.quantity == 2)
        #expect(result.first?.unit == "ud")
        #expect(result.first?.notes == "un pellizco")
    }

    // MARK: Resta de despensa

    @Test func subtractsPantryWithSameNameAndCompatibleUnitOnly() {
        let needed = [
            ShoppingCandidate(name: "Arroz", quantity: 700, unit: "g", category: .pantry),
            ShoppingCandidate(name: "Huevo", quantity: 4, unit: "ud", category: .dairy),
            ShoppingCandidate(name: "Aceite", quantity: 100, unit: "ml", category: .spices),
        ]
        let pantry = [
            PantryStock(id: UUID(), name: "arroz", quantity: 0.5, unit: "kg", category: .pantry, minimumQuantity: nil),
            PantryStock(id: UUID(), name: "Huevo", quantity: 6, unit: "ud", category: .dairy, minimumQuantity: nil),
            PantryStock(id: UUID(), name: "Aceite", quantity: 500, unit: "g", category: .spices, minimumQuantity: nil),
        ]

        let result = ShoppingListMath.subtractingPantry(needed, pantry: pantry)

        #expect(result.map(\.name) == ["Arroz", "Aceite"])
        #expect(result.first { $0.name == "Arroz" }?.quantity == 200)
        #expect(result.first { $0.name == "Aceite" }?.quantity == 100)
    }

    // MARK: Fusión sin duplicados

    @Test func mergeAddsToPendingItemsAndInsertsTheRest() {
        let pendingID = UUID()
        let existing = [
            ShoppingStock(id: pendingID, name: "Arroz", quantity: 1, unit: "kg", category: .pantry, isChecked: false),
            ShoppingStock(id: UUID(), name: "Arroz", quantity: 300, unit: "g", category: .pantry, isChecked: true),
        ]
        let candidates = [
            ShoppingCandidate(name: "arroz", quantity: 500, unit: "g", category: .pantry),
            ShoppingCandidate(name: "Leche", quantity: 1000, unit: "ml", category: .dairy),
        ]

        let plan = ShoppingListMath.mergePlan(candidates, existing: existing)

        #expect(plan.updates == [ShoppingQuantityUpdate(id: pendingID, quantity: 1.5)])
        #expect(plan.inserts.map(\.name) == ["Leche"])
    }

    @Test func mergeNeverDuplicatesAPendingItemWhenCandidatesRepeat() {
        let pendingID = UUID()
        let existing = [
            ShoppingStock(id: pendingID, name: "Pan", quantity: 1, unit: "ud", category: .bakery, isChecked: false),
        ]
        let candidates = [
            ShoppingCandidate(name: "Pan", quantity: 2, unit: "ud", category: .bakery),
            ShoppingCandidate(name: "PAN", quantity: 1, unit: "ud", category: .bakery),
        ]

        let plan = ShoppingListMath.mergePlan(candidates, existing: existing)

        #expect(plan.inserts.isEmpty)
        #expect(plan.updates == [ShoppingQuantityUpdate(id: pendingID, quantity: 4)])
    }

    // MARK: Reposición y traspaso

    @Test func restockBringsLowItemsBackToTwiceTheMinimum() {
        #expect(NutritionPlanningMath.restockAmount(quantity: 2, minimum: 3) == 4)
        #expect(NutritionPlanningMath.restockAmount(quantity: 6, minimum: 3) == 1)

        let low = PantryStock(id: UUID(), name: "Huevos", quantity: 2, unit: "ud", category: .dairy, minimumQuantity: 3)
        let full = PantryStock(id: UUID(), name: "Arroz", quantity: 10, unit: "g", category: .pantry, minimumQuantity: 3)
        let candidates = ShoppingListMath.restockCandidates(pantry: [low, full])

        #expect(candidates.map(\.name) == ["Huevos"])
        #expect(candidates.first?.quantity == 4)
    }

    @Test func purchasesIncreaseMatchingPantryItemsOrCreateNewOnes() {
        let pantryID = UUID()
        let pantry = [
            PantryStock(id: pantryID, name: "Arroz", quantity: 500, unit: "g", category: .pantry, minimumQuantity: nil),
        ]
        let checked = [
            ShoppingStock(id: UUID(), name: "arroz", quantity: 1, unit: "kg", category: .pantry, isChecked: true),
            ShoppingStock(id: UUID(), name: "Queso", quantity: 2, unit: "ud", category: .dairy, isChecked: true),
        ]

        let transfers = ShoppingListMath.pantryTransfers(checked: checked, pantry: pantry)

        #expect(transfers == [
            .increase(id: pantryID, quantity: 1000),
            .create(name: "Queso", quantity: 2, unit: "ud", category: .dairy),
        ])
    }

    // MARK: Recetas cocinables

    @Test func cookabilityCountsPantryMatchesAndListsTheMissing() {
        let ingredients = [
            IngredientLine(name: "Pollo"),
            IngredientLine(name: "Arroz"),
            IngredientLine(name: "Brócoli"),
            IngredientLine(name: "  "),
        ]
        let pantry = [
            PantryStock(id: UUID(), name: "Pechuga de pollo", quantity: 500, unit: "g", category: .meatFish, minimumQuantity: nil),
            PantryStock(id: UUID(), name: "Arroz integral", quantity: 0, unit: "g", category: .pantry, minimumQuantity: nil),
        ]

        let result = ShoppingListMath.cookability(of: ingredients, pantry: pantry)

        #expect(result.available == 1)
        #expect(result.total == 3)
        #expect(result.missing.map(\.name) == ["Arroz", "Brócoli"])
        #expect(result.percent == 33)
    }

    // MARK: Plan de comidas

    @Test func plannedTotalsScaleByServingsAndFreeTextAddsNothing() {
        let perServing = MacroTotals(kcal: 400, proteinG: 30, carbsG: 40, fatG: 10)

        #expect(NutritionPlanningMath.plannedTotals(perServing: perServing, servings: 1.5).kcal == 600)
        #expect(NutritionPlanningMath.plannedTotals(perServing: nil, servings: 2) == .zero)

        let day = NutritionPlanningMath.dayTotals([
            perServing,
            NutritionPlanningMath.plannedTotals(perServing: perServing, servings: 0.5),
        ])
        #expect(day.kcal == 600)
        #expect(day.proteinG == 45)
    }

    @Test func sortsPlannedMealsByMealTypeThenName() {
        let items = [
            (name: "Cena", meal: MealType.dinner),
            (name: "Snack", meal: .snack),
            (name: "Desayuno", meal: .breakfast),
        ]

        let sorted = NutritionPlanningMath.sortedByMeal(items, meal: { $0.meal }, name: { $0.name })

        #expect(sorted.map(\.name) == ["Desayuno", "Cena", "Snack"])
    }

    // MARK: Despensa

    @Test func pantryFilterMatchesLowAndExpiringItems() {
        let low = PantryItem(name: "Huevos", quantity: 1, minimumQuantity: 2)
        let soon = PantryItem(
            name: "Yogur",
            quantity: 4,
            expiresAt: Calendar.current.date(byAdding: .day, value: 1, to: .now)
        )
        let fresh = PantryItem(name: "Arroz", quantity: 4, minimumQuantity: 1)

        #expect(NutritionPlanningMath.PantryFilter.all.matches(fresh))
        #expect(NutritionPlanningMath.PantryFilter.running.matches(low))
        #expect(!NutritionPlanningMath.PantryFilter.running.matches(soon))
        #expect(NutritionPlanningMath.PantryFilter.expiring.matches(soon))
        #expect(!NutritionPlanningMath.PantryFilter.expiring.matches(fresh))
    }
}
