import SwiftData
import SwiftUI

/// Detalle de receta: foto, resumen, valores por ración, ingredientes, pasos y registro como comida.
struct RecipeDetailView: View {
    let recipe: Recipe

    @Environment(\.modelContext) private var context
    @Environment(\.dismiss) private var dismiss

    @State private var isEditing = false
    @State private var isLogging = false
    @State private var isConfirmingDelete = false
    @State private var errorMessage: String?

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: Theme.Spacing.l) {
                hero

                if !recipe.summary.isEmpty {
                    Text(recipe.summary)
                        .font(.body)
                        .foregroundStyle(.secondary)
                }

                HStack(spacing: Theme.Spacing.m) {
                    StatTile(title: "Tiempo", value: "\(recipe.prepMinutes)", unit: "min", symbol: "timer", tint: Theme.nutrition)
                    StatTile(title: "Raciones", value: "\(recipe.servings)", symbol: "person.2.fill", tint: Theme.nutrition)
                }

                macrosCard
                ingredientsCard
                stepsCard

                Button("Registrar como comida", systemImage: "plus.circle.fill") {
                    isLogging = true
                }
                .buttonStyle(PrimaryButton(tint: Theme.nutrition))
            }
            .padding(Theme.Spacing.m)
        }
        .navigationTitle(recipe.name)
        .navigationBarTitleDisplayMode(.inline)
        .toolbar {
            ToolbarItem(placement: .topBarTrailing) {
                Button {
                    recipe.isFavorite.toggle()
                } label: {
                    Label(
                        recipe.isFavorite ? "Quitar de favoritas" : "Marcar como favorita",
                        systemImage: recipe.isFavorite ? "star.fill" : "star"
                    )
                }
            }
            ToolbarItem(placement: .topBarTrailing) {
                Menu {
                    Button("Editar", systemImage: "pencil") {
                        isEditing = true
                    }
                    Button("Borrar receta", systemImage: "trash", role: .destructive) {
                        isConfirmingDelete = true
                    }
                } label: {
                    Label("Más opciones", systemImage: "ellipsis.circle")
                }
            }
        }
        .sheet(isPresented: $isEditing) {
            NavigationStack {
                RecipeEditorView(recipe: recipe)
            }
        }
        .sheet(isPresented: $isLogging) {
            NavigationStack {
                LogRecipeSheet(recipe: recipe, day: .now)
            }
        }
        .confirmationDialog("¿Borrar esta receta?", isPresented: $isConfirmingDelete, titleVisibility: .visible) {
            Button("Borrar receta", role: .destructive) {
                delete()
            }
        } message: {
            Text("Las comidas ya registradas con esta receta se conservan.")
        }
        .errorAlert($errorMessage)
    }

    // MARK: Secciones

    @ViewBuilder
    private var hero: some View {
        if let photo = recipe.photoData {
            PhotoPreview(data: photo, height: 220)
        }
    }

    private var macrosCard: some View {
        Card {
            VStack(alignment: .leading, spacing: Theme.Spacing.m) {
                Text("Por ración")
                    .font(.headline)
                HStack(alignment: .firstTextBaseline, spacing: Theme.Spacing.xs) {
                    Text(Int(recipe.kcalPerServing.rounded()).formatted())
                        .font(Theme.figure(.largeTitle))
                        .monospacedDigit()
                    Text("kcal")
                        .foregroundStyle(.secondary)
                }
                HStack(spacing: Theme.Spacing.l) {
                    macroChip("Proteína", value: recipe.proteinPerServing, tint: Theme.protein)
                    macroChip("Carbos", value: recipe.carbsPerServing, tint: Theme.carbs)
                    macroChip("Grasa", value: recipe.fatPerServing, tint: Theme.fat)
                }
            }
        }
    }

    private func macroChip(_ title: String, value: Double, tint: Color) -> some View {
        HStack(spacing: Theme.Spacing.s) {
            Capsule()
                .fill(tint)
                .frame(width: 4, height: 34)
            VStack(alignment: .leading, spacing: 2) {
                Text(title)
                    .font(.caption)
                    .foregroundStyle(.secondary)
                Text(Fmt.grams(value))
                    .font(.subheadline.weight(.semibold))
                    .monospacedDigit()
            }
        }
        .accessibilityElement(children: .combine)
    }

    private var ingredientsCard: some View {
        Card {
            VStack(alignment: .leading, spacing: Theme.Spacing.s) {
                Text("Ingredientes")
                    .font(.headline)
                if recipe.ingredients.isEmpty {
                    Text("Sin ingredientes")
                        .foregroundStyle(.secondary)
                } else {
                    ForEach(recipe.sortedIngredients) { ingredient in
                        HStack {
                            Text(ingredient.name)
                            Spacer()
                            Text(ingredient.quantity)
                                .foregroundStyle(.secondary)
                        }
                        .font(.body)
                        .padding(.vertical, 2)
                    }
                }
            }
        }
    }

    private var stepsCard: some View {
        Card {
            VStack(alignment: .leading, spacing: Theme.Spacing.m) {
                Text("Preparación")
                    .font(.headline)
                if recipe.steps.isEmpty {
                    Text("Sin pasos")
                        .foregroundStyle(.secondary)
                } else {
                    ForEach(Array(recipe.steps.enumerated()), id: \.offset) { index, step in
                        HStack(alignment: .top, spacing: Theme.Spacing.m) {
                            Text("\(index + 1)")
                                .font(.caption.weight(.bold))
                                .foregroundStyle(.white)
                                .frame(width: 26, height: 26)
                                .background(Theme.nutrition, in: Circle())
                            Text(step)
                                .frame(maxWidth: .infinity, alignment: .leading)
                        }
                    }
                }
            }
        }
    }

    // MARK: Acciones

    private func delete() {
        context.delete(recipe)
        do {
            try context.save()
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
            RecipeDetailView(recipe: recipe)
        }
    }
    .environment(AppServices())
    .modelContainer(PreviewData.container)
}
