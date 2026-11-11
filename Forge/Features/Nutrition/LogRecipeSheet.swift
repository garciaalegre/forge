import SwiftData
import SwiftUI

/// Registra una receta como comida: número de raciones (admite 0,5), tipo de comida y totales escalados.
struct LogRecipeSheet: View {
    let recipe: Recipe
    let day: Date

    @State private var portions: Double = 1
    @State private var meal: MealType
    @State private var errorMessage: String?

    @Environment(\.modelContext) private var context
    @Environment(\.dismiss) private var dismiss
    @Environment(AppServices.self) private var services

    init(recipe: Recipe, day: Date) {
        self.recipe = recipe
        self.day = day
        _meal = State(initialValue: NutritionMath.defaultMeal(forHour: Calendar.current.component(.hour, from: .now)))
    }

    private var perServing: MacroTotals {
        MacroTotals(
            kcal: recipe.kcalPerServing,
            proteinG: recipe.proteinPerServing,
            carbsG: recipe.carbsPerServing,
            fatG: recipe.fatPerServing
        )
    }

    private var scaled: MacroTotals {
        NutritionMath.scaledRecipe(perServing: perServing, portions: portions)
    }

    private var portionsLabel: String {
        portions.formatted(.number.precision(.fractionLength(0...1)))
    }

    var body: some View {
        Form {
            Section {
                Text(recipe.name)
                    .font(.headline)
                Text("La receta rinde \(recipe.servings) \(recipe.servings == 1 ? "ración" : "raciones").")
                    .font(.subheadline)
                    .foregroundStyle(.secondary)
            }

            Section {
                Stepper(value: $portions, in: 0.5...20, step: 0.5) {
                    LabeledContent("Raciones", value: portionsLabel)
                        .monospacedDigit()
                }
            } footer: {
                Text("Puedes usar medias raciones, por ejemplo 0,5.")
            }

            Section("Tipo de comida") {
                Picker("Comida", selection: $meal) {
                    ForEach(MealType.allCases) { type in
                        Label(type.title, systemImage: type.symbol).tag(type)
                    }
                }
            }

            Section("Totales de esta comida") {
                LabeledContent("Calorías", value: Fmt.kcal(scaled.kcal))
                LabeledContent("Proteína", value: Fmt.grams(scaled.proteinG))
                LabeledContent("Carbohidratos", value: Fmt.grams(scaled.carbsG))
                LabeledContent("Grasa", value: Fmt.grams(scaled.fatG))
            }
        }
        .navigationTitle("Registrar receta")
        .navigationBarTitleDisplayMode(.inline)
        .toolbar {
            ToolbarItem(placement: .cancellationAction) {
                Button("Cancelar") { dismiss() }
            }
            ToolbarItem(placement: .confirmationAction) {
                Button("Registrar") { save() }
            }
        }
        .errorAlert($errorMessage)
    }

    private func save() {
        let draft = FoodDraft(
            name: recipe.name,
            servingDescription: portions == 1 ? "1 ración" : "\(portionsLabel) raciones",
            kcal: scaled.kcal,
            proteinG: scaled.proteinG,
            carbsG: scaled.carbsG,
            fatG: scaled.fatG,
            meal: meal,
            date: NutritionMath.combine(day: day, timeOf: .now),
            notes: "",
            source: .recipe,
            photoData: recipe.photoData
        )
        do {
            try FoodEntryWriter.save(draft, recipe: recipe, in: context, healthKit: services.healthKit)
            dismiss()
        } catch {
            errorMessage = error.localizedDescription
        }
    }
}

#Preview {
    let recipe = (try? PreviewData.container.mainContext.fetch(FetchDescriptor<Recipe>()))?.first
    NavigationStack {
        if let recipe {
            LogRecipeSheet(recipe: recipe, day: .now)
        }
    }
    .environment(AppServices())
    .modelContainer(PreviewData.container)
}
