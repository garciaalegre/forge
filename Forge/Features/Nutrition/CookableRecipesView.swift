import SwiftData
import SwiftUI

/// Recetas ordenadas por cuántos ingredientes hay en la despensa, con lo que falta y un atajo para la compra.
struct CookableRecipesView: View {
    @Environment(\.modelContext) private var context
    @Query(sort: \Recipe.name) private var recipes: [Recipe]
    @Query private var pantryItems: [PantryItem]

    @State private var errorMessage: String?
    @State private var infoMessage: String?

    private var ranked: [RankedRecipe] {
        recipes
            .map { recipe in
                RankedRecipe(
                    recipe: recipe,
                    cookability: ShoppingListMath.cookability(
                        of: recipe.sortedIngredients.map { IngredientLine($0) },
                        pantry: pantryItems.map { PantryStock($0) }
                    )
                )
            }
            .sorted { lhs, rhs in
                if lhs.cookability.fraction != rhs.cookability.fraction {
                    return lhs.cookability.fraction > rhs.cookability.fraction
                }
                return lhs.recipe.name.localizedStandardCompare(rhs.recipe.name) == .orderedAscending
            }
    }

    var body: some View {
        Group {
            if recipes.isEmpty {
                EmptyStateView(
                    title: "Sin recetas",
                    symbol: "book.closed",
                    message: "Guarda recetas con sus ingredientes para ver cuáles puedes cocinar con tu despensa."
                )
            } else {
                List {
                    Section {
                        ForEach(ranked) { item in
                            row(item)
                        }
                    } footer: {
                        Text("Se cuenta un ingrediente como disponible si tu despensa tiene un artículo con nombre parecido y cantidad mayor que cero.")
                    }
                }
                .listStyle(.insetGrouped)
            }
        }
        .navigationTitle("¿Qué puedo cocinar?")
        .navigationBarTitleDisplayMode(.inline)
        .errorAlert($errorMessage)
        .alert("Lista actualizada", isPresented: Binding(
            get: { infoMessage != nil },
            set: { if !$0 { infoMessage = nil } }
        )) {
            Button("Aceptar", role: .cancel) {}
        } message: {
            Text(infoMessage ?? "")
        }
    }

    private func row(_ item: RankedRecipe) -> some View {
        let cookability = item.cookability
        let missingNames = cookability.missing.map(\.name).joined(separator: ", ")

        return VStack(alignment: .leading, spacing: Theme.Spacing.s) {
            HStack {
                Text(item.recipe.name.isEmpty ? "Receta sin nombre" : item.recipe.name)
                    .font(.headline)
                    .lineLimit(1)
                Spacer()
                Text("\(cookability.percent) %")
                    .font(Theme.figure(.headline))
                    .foregroundStyle(cookability.missing.isEmpty ? Theme.nutrition : .orange)
                    .monospacedDigit()
            }

            ProgressView(value: cookability.fraction, total: 1)
                .tint(cookability.missing.isEmpty ? Theme.nutrition : .orange)

            Text("\(cookability.available) de \(cookability.total) ingredientes en la despensa")
                .font(.subheadline)
                .foregroundStyle(.secondary)

            if cookability.missing.isEmpty {
                Label("Tienes todo para cocinarla", systemImage: "checkmark.circle.fill")
                    .font(.subheadline)
                    .foregroundStyle(Theme.nutrition)
            } else {
                Text("Te falta: \(missingNames)")
                    .font(.subheadline)
                    .foregroundStyle(.secondary)

                Button("Añadir lo que falta a la compra") {
                    addMissing(cookability.missing)
                }
                .buttonStyle(.bordered)
                .controlSize(.small)
            }
        }
        .padding(.vertical, Theme.Spacing.xs)
        .accessibilityElement(children: .contain)
    }

    private func addMissing(_ missing: [IngredientLine]) {
        let candidates = ShoppingListMath.aggregate([RecipeUse(ingredients: missing, factor: 1)])
        do {
            try ShoppingActions.add(candidates, source: .recipe, in: context)
            infoMessage = "Añadido lo que falta a la compra."
        } catch {
            errorMessage = error.localizedDescription
        }
    }
}

/// Receta con su grado de disponibilidad en la despensa.
private struct RankedRecipe: Identifiable {
    let recipe: Recipe
    let cookability: Cookability

    var id: UUID { recipe.id }
}

#Preview {
    NavigationStack {
        CookableRecipesView()
    }
    .modelContainer(PreviewData.container)
}
