import SwiftData
import SwiftUI

/// Lista de recetas con búsqueda y filtro de favoritas.
/// `.browse` navega al detalle; `.pick` devuelve la receta elegida (p. ej. para registrarla).
struct RecipeListView: View {
    enum Mode {
        case browse
        case pick((Recipe) -> Void)
    }

    let mode: Mode

    @Environment(\.modelContext) private var context
    @Query(sort: \Recipe.name) private var recipes: [Recipe]

    @State private var searchText = ""
    @State private var onlyFavorites = false
    @State private var isCreating = false
    @State private var errorMessage: String?

    private var showsCreate: Bool {
        if case .browse = mode { return true }
        return false
    }

    private var filtered: [Recipe] {
        recipes.filter { recipe in
            (!onlyFavorites || recipe.isFavorite)
                && (searchText.isEmpty || recipe.name.localizedStandardContains(searchText))
        }
    }

    var body: some View {
        Group {
            if recipes.isEmpty {
                EmptyStateView(
                    title: "Sin recetas",
                    symbol: "book.closed",
                    message: "Guarda tus platos habituales con sus valores por ración y regístralos en un toque.",
                    actionTitle: showsCreate ? "Nueva receta" : nil,
                    action: showsCreate ? { isCreating = true } : nil
                )
            } else if filtered.isEmpty {
                EmptyStateView(
                    title: "Sin resultados",
                    symbol: "magnifyingglass",
                    message: onlyFavorites ? "Ninguna receta favorita coincide con la búsqueda." : "Prueba con otro nombre."
                )
            } else {
                List {
                    ForEach(filtered) { recipe in
                        row(recipe)
                    }
                }
                .listStyle(.insetGrouped)
            }
        }
        .navigationTitle("Recetas")
        .searchable(text: $searchText, prompt: "Buscar recetas")
        .toolbar {
            ToolbarItem(placement: .topBarTrailing) {
                Button {
                    onlyFavorites.toggle()
                } label: {
                    Label(
                        onlyFavorites ? "Mostrar todas" : "Solo favoritas",
                        systemImage: onlyFavorites ? "star.fill" : "star"
                    )
                }
            }
            if showsCreate {
                ToolbarItem(placement: .topBarTrailing) {
                    Button("Nueva receta", systemImage: "plus") {
                        isCreating = true
                    }
                }
            }
        }
        .sheet(isPresented: $isCreating) {
            NavigationStack {
                RecipeEditorView(recipe: nil)
            }
        }
        .errorAlert($errorMessage)
    }

    @ViewBuilder
    private func row(_ recipe: Recipe) -> some View {
        switch mode {
        case .browse:
            NavigationLink {
                RecipeDetailView(recipe: recipe)
            } label: {
                RecipeRow(recipe: recipe)
            }
            .swipeActions(edge: .trailing, allowsFullSwipe: true) {
                Button(role: .destructive) {
                    delete(recipe)
                } label: {
                    Label("Borrar", systemImage: "trash")
                }
            }
        case .pick(let onPick):
            Button {
                onPick(recipe)
            } label: {
                RecipeRow(recipe: recipe)
            }
            .buttonStyle(.plain)
        }
    }

    private func delete(_ recipe: Recipe) {
        context.delete(recipe)
        do {
            try context.save()
        } catch {
            errorMessage = error.localizedDescription
        }
    }
}

private struct RecipeRow: View {
    let recipe: Recipe

    var body: some View {
        HStack(spacing: Theme.Spacing.m) {
            NutritionThumbnail(photoData: recipe.photoData, symbol: "book.closed.fill", size: 56)

            VStack(alignment: .leading, spacing: 2) {
                HStack(spacing: Theme.Spacing.xs) {
                    Text(recipe.name.isEmpty ? "Receta sin nombre" : recipe.name)
                        .font(.headline)
                        .lineLimit(1)
                    if recipe.isFavorite {
                        Image(systemName: "star.fill")
                            .font(.caption)
                            .foregroundStyle(.yellow)
                            .accessibilityLabel("Favorita")
                    }
                }
                Text(subtitle)
                    .font(.subheadline)
                    .foregroundStyle(.secondary)
                    .lineLimit(1)
            }
        }
        .contentShape(Rectangle())
    }

    private var subtitle: String {
        var parts = ["\(Fmt.kcal(recipe.kcalPerServing)) por ración"]
        if recipe.prepMinutes > 0 {
            parts.append("\(recipe.prepMinutes) min")
        }
        return parts.joined(separator: " · ")
    }
}

#Preview {
    NavigationStack {
        RecipeListView(mode: .browse)
    }
    .modelContainer(PreviewData.container)
}
