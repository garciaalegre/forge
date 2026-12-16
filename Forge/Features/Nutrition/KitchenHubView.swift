import SwiftData
import SwiftUI

/// Panel "Cocina": resumen de plan, compra, despensa y recetas, con acceso a cada sección.
struct KitchenHubView: View {
    @Query(sort: \MealPlanEntry.date) private var plannedEntries: [MealPlanEntry]
    @Query(filter: #Predicate<ShoppingItem> { !$0.isChecked }) private var pendingItems: [ShoppingItem]
    @Query private var pantryItems: [PantryItem]
    @Query private var recipes: [Recipe]

    @State private var isImporting = false

    private var todayEntries: [MealPlanEntry] {
        plannedEntries.filter { Calendar.current.isDateInToday($0.date) }
    }

    var body: some View {
        ScrollView {
            VStack(spacing: Theme.Spacing.m) {
                NavigationLink {
                    MealPlanView()
                } label: {
                    KitchenCard(title: "Plan de comidas", symbol: "calendar", tint: Theme.nutrition, lines: planLines)
                }
                .buttonStyle(.plain)

                NavigationLink {
                    ShoppingListView()
                } label: {
                    KitchenCard(title: "Lista de la compra", symbol: "cart.fill", tint: Theme.nutrition, lines: shoppingLines)
                }
                .buttonStyle(.plain)

                NavigationLink {
                    PantryView()
                } label: {
                    KitchenCard(title: "Despensa", symbol: "shippingbox.fill", tint: Theme.nutrition, lines: pantryLines)
                }
                .buttonStyle(.plain)

                NavigationLink {
                    RecipeListView(mode: .browse)
                } label: {
                    KitchenCard(title: "Recetas", symbol: "book.fill", tint: Theme.nutrition, lines: recipeLines)
                }
                .buttonStyle(.plain)

                Button {
                    isImporting = true
                } label: {
                    Label("Importar", systemImage: "square.and.arrow.down")
                        .font(.headline)
                        .frame(maxWidth: .infinity, minHeight: 44)
                }
                .buttonStyle(.bordered)
                .padding(.top, Theme.Spacing.s)
            }
            .padding(Theme.Spacing.m)
        }
        .navigationTitle("Cocina")
        .navigationBarTitleDisplayMode(.large)
        .sheet(isPresented: $isImporting) {
            DataImportView(suggestion: .mealPlan)
        }
    }

    // MARK: Resúmenes

    private var planLines: [KitchenLine] {
        guard !todayEntries.isEmpty else {
            return [KitchenLine(text: "Nada planificado para hoy")]
        }
        let logged = todayEntries.filter(\.isLogged).count
        return [
            KitchenLine(text: "Hoy: \(todayEntries.count) \(todayEntries.count == 1 ? "comida" : "comidas") planificadas"),
            KitchenLine(text: "\(logged) registradas", tint: logged == todayEntries.count ? Theme.nutrition : .orange),
        ]
    }

    private var shoppingLines: [KitchenLine] {
        guard !pendingItems.isEmpty else {
            return [KitchenLine(text: "Nada pendiente")]
        }
        return [KitchenLine(text: "\(pendingItems.count) \(pendingItems.count == 1 ? "pendiente" : "pendientes")")]
    }

    private var pantryLines: [KitchenLine] {
        var lines = [KitchenLine(text: "\(pantryItems.count) \(pantryItems.count == 1 ? "artículo" : "artículos")")]
        let low = pantryItems.filter(\.isLow).count
        let expiring = pantryItems.filter(\.isExpiringSoon).count
        let expired = pantryItems.filter(\.isExpired).count
        if low > 0 {
            lines.append(KitchenLine(text: "\(low) se acaba", tint: .orange))
        }
        if expiring > 0 {
            lines.append(KitchenLine(text: "\(expiring) caduca pronto", tint: .orange))
        }
        if expired > 0 {
            lines.append(KitchenLine(text: "\(expired) caducado\(expired == 1 ? "" : "s")", tint: .red))
        }
        return lines
    }

    private var recipeLines: [KitchenLine] {
        [KitchenLine(text: "\(recipes.count) \(recipes.count == 1 ? "receta guardada" : "recetas guardadas")")]
    }
}

/// Línea de resumen dentro de una tarjeta de Cocina.
private struct KitchenLine {
    let text: String
    var tint: Color = .secondary
}

/// Tarjeta de un área de Cocina: título, símbolo, resúmenes y chevron.
private struct KitchenCard: View {
    let title: String
    let symbol: String
    let tint: Color
    let lines: [KitchenLine]

    var body: some View {
        Card {
            HStack(alignment: .center, spacing: Theme.Spacing.m) {
                VStack(alignment: .leading, spacing: Theme.Spacing.s) {
                    Label(title, systemImage: symbol)
                        .font(.headline)
                        .foregroundStyle(tint)
                    ForEach(lines.indices, id: \.self) { index in
                        Text(lines[index].text)
                            .font(.subheadline)
                            .foregroundStyle(lines[index].tint)
                    }
                }
                Spacer(minLength: Theme.Spacing.s)
                Image(systemName: "chevron.right")
                    .font(.subheadline.weight(.semibold))
                    .foregroundStyle(.tertiary)
                    .accessibilityHidden(true)
            }
        }
        .accessibilityElement(children: .combine)
    }
}

#Preview {
    NavigationStack {
        KitchenHubView()
    }
    .modelContainer(PreviewData.container)
}
