import SwiftData
import SwiftUI

/// Despensa agrupada por categoría, con búsqueda, filtro rápido y acceso a "¿Qué puedo cocinar?".
struct PantryView: View {
    @Environment(\.modelContext) private var context
    @Query(sort: \PantryItem.name) private var items: [PantryItem]

    @State private var searchText = ""
    @State private var filter: NutritionPlanningMath.PantryFilter = .all
    @State private var editing: PantryItem?
    @State private var isCreating = false
    @State private var errorMessage: String?
    @State private var infoMessage: String?

    private var visible: [PantryItem] {
        items.filter { item in
            filter.matches(item)
                && (searchText.isEmpty || item.name.localizedStandardContains(searchText))
        }
    }

    var body: some View {
        List {
            Section {
                Picker("Filtro", selection: $filter) {
                    ForEach(NutritionPlanningMath.PantryFilter.allCases) { option in
                        Text(option.title).tag(option)
                    }
                }
                .pickerStyle(.segmented)
            }

            if items.isEmpty {
                Section {
                    EmptyStateView(
                        title: "Despensa vacía",
                        symbol: "shippingbox",
                        message: "Registra lo que tienes en casa para saber qué puedes cocinar y qué te falta.",
                        actionTitle: "Añadir artículo",
                        action: { isCreating = true }
                    )
                    .frame(minHeight: 240)
                }
                .listRowBackground(Color.clear)
            } else if visible.isEmpty {
                Section {
                    EmptyStateView(
                        title: "Sin resultados",
                        symbol: "magnifyingglass",
                        message: "Ningún artículo coincide con el filtro o la búsqueda."
                    )
                    .frame(minHeight: 200)
                }
                .listRowBackground(Color.clear)
            }

            ForEach(NutritionPlanningMath.groupedByCategory(visible, category: { $0.category }), id: \.category) { group in
                Section(group.category.title) {
                    ForEach(group.items) { item in
                        PantryRowView(
                            item: item,
                            onEdit: { editing = item },
                            onError: { message in errorMessage = message }
                        )
                        .swipeActions(edge: .leading) {
                            Button {
                                addToShopping(item)
                            } label: {
                                Label("Añadir a la compra", systemImage: "cart.badge.plus")
                            }
                            .tint(Theme.nutrition)
                        }
                        .swipeActions(edge: .trailing, allowsFullSwipe: true) {
                            Button(role: .destructive) {
                                delete(item)
                            } label: {
                                Label("Borrar", systemImage: "trash")
                            }
                        }
                    }
                }
            }
        }
        .listStyle(.insetGrouped)
        .navigationTitle("Despensa")
        .searchable(text: $searchText, prompt: "Buscar en la despensa")
        .toolbar {
            ToolbarItem(placement: .topBarTrailing) {
                Button("Añadir artículo", systemImage: "plus") {
                    isCreating = true
                }
            }
            ToolbarItem(placement: .topBarTrailing) {
                NavigationLink {
                    CookableRecipesView()
                } label: {
                    Label("¿Qué puedo cocinar?", systemImage: "fork.knife")
                }
            }
        }
        .sheet(isPresented: $isCreating) {
            NavigationStack {
                PantryItemForm(editing: nil)
            }
        }
        .sheet(item: $editing) { item in
            NavigationStack {
                PantryItemForm(editing: item)
            }
        }
        .errorAlert($errorMessage)
        .alert("Compra actualizada", isPresented: Binding(
            get: { infoMessage != nil },
            set: { if !$0 { infoMessage = nil } }
        )) {
            Button("Aceptar", role: .cancel) {}
        } message: {
            Text(infoMessage ?? "")
        }
    }

    private func addToShopping(_ item: PantryItem) {
        let candidate = ShoppingListMath.restockCandidate(for: PantryStock(item))
        do {
            try ShoppingActions.add([candidate], source: .pantryLow, in: context)
            infoMessage = "\(item.name) añadido a la compra."
        } catch {
            errorMessage = error.localizedDescription
        }
    }

    private func delete(_ item: PantryItem) {
        context.delete(item)
        do {
            try context.save()
        } catch {
            errorMessage = error.localizedDescription
        }
    }
}

#Preview {
    NavigationStack {
        PantryView()
    }
    .modelContainer(PreviewData.container)
}
