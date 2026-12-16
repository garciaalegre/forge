import SwiftData
import SwiftUI

/// Lista de la compra agrupada por categoría (pendientes primero), con alta rápida y acciones de plan y despensa.
struct ShoppingListView: View {
    @Environment(\.modelContext) private var context
    @Query(sort: \ShoppingItem.createdAt) private var items: [ShoppingItem]

    @State private var newName = ""
    @State private var editing: ShoppingItem?
    @State private var isGenerating = false
    @State private var confirmingDelete = false
    @State private var errorMessage: String?
    @State private var infoMessage: String?

    private var checkedCount: Int {
        items.filter(\.isChecked).count
    }

    private var pendingItems: [ShoppingItem] {
        items.filter { !$0.isChecked }
    }

    /// Por categoría; dentro de cada una, pendientes antes que comprados y luego por nombre.
    private var groups: [CategoryGroup<ShoppingItem>] {
        let sorted = items.sorted { lhs, rhs in
            if lhs.isChecked != rhs.isChecked { return !lhs.isChecked }
            return lhs.name.localizedStandardCompare(rhs.name) == .orderedAscending
        }
        return NutritionPlanningMath.groupedByCategory(sorted) { $0.category }
    }

    private var shareText: String {
        var lines = ["Lista de la compra"]
        for group in NutritionPlanningMath.groupedByCategory(pendingItems, category: { $0.category }) {
            lines.append("")
            lines.append(group.category.title)
            for item in group.items {
                lines.append("- \(QuantityText.format(item.quantity, unit: item.unit)) \(item.name)")
            }
        }
        return lines.joined(separator: "\n")
    }

    var body: some View {
        List {
            Section {
                quickAddRow
            }

            if items.isEmpty {
                Section {
                    EmptyStateView(
                        title: "Lista vacía",
                        symbol: "cart",
                        message: "Añade artículos aquí o genera la compra desde tu plan de comidas."
                    )
                    .frame(minHeight: 220)
                }
                .listRowBackground(Color.clear)
            }

            ForEach(groups, id: \.category) { group in
                Section(group.category.title) {
                    ForEach(group.items) { item in
                        row(item)
                    }
                }
            }
        }
        .listStyle(.insetGrouped)
        .navigationTitle("Lista de la compra")
        .navigationBarTitleDisplayMode(.inline)
        .toolbar {
            ToolbarItem(placement: .topBarTrailing) {
                ShareLink(item: shareText) {
                    Label("Compartir", systemImage: "square.and.arrow.up")
                }
                .disabled(pendingItems.isEmpty)
            }
            ToolbarItem(placement: .topBarTrailing) {
                Menu {
                    Button("Generar desde el plan", systemImage: "calendar.badge.plus") {
                        isGenerating = true
                    }
                    Button("Añadir lo que se acaba", systemImage: "exclamationmark.triangle") {
                        addLowItems()
                    }
                    Section {
                        Button("Pasar comprados a la despensa", systemImage: "shippingbox") {
                            transferChecked()
                        }
                        .disabled(checkedCount == 0)
                        Button("Borrar comprados", systemImage: "trash", role: .destructive) {
                            confirmingDelete = true
                        }
                        .disabled(checkedCount == 0)
                    }
                } label: {
                    Label("Más opciones", systemImage: "ellipsis.circle")
                }
            }
        }
        .sheet(item: $editing) { item in
            NavigationStack {
                ShoppingItemForm(editing: item)
            }
        }
        .sheet(isPresented: $isGenerating) {
            NavigationStack {
                ShoppingGenerateSheet()
            }
        }
        .confirmationDialog(
            "¿Borrar los \(checkedCount) comprados?",
            isPresented: $confirmingDelete,
            titleVisibility: .visible
        ) {
            Button("Borrar comprados", role: .destructive) { deleteChecked() }
            Button("Cancelar", role: .cancel) {}
        } message: {
            Text("Se quitan de la lista sin pasarlos a la despensa.")
        }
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

    // MARK: Alta rápida

    private var quickAddRow: some View {
        HStack(spacing: Theme.Spacing.s) {
            TextField("Añadir artículo", text: $newName)
                .submitLabel(.done)
                .onSubmit { addQuick() }
            Button {
                addQuick()
            } label: {
                Image(systemName: "plus.circle.fill")
                    .font(.title2)
                    .foregroundStyle(Theme.nutrition)
            }
            .buttonStyle(.plain)
            .disabled(newName.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty)
            .accessibilityLabel("Añadir artículo")
        }
    }

    // MARK: Fila

    private func row(_ item: ShoppingItem) -> some View {
        HStack(spacing: Theme.Spacing.m) {
            Button {
                item.isChecked.toggle()
                save()
            } label: {
                Image(systemName: item.isChecked ? "checkmark.circle.fill" : "circle")
                    .font(.title2)
                    .foregroundStyle(item.isChecked ? Theme.nutrition : .secondary)
            }
            .buttonStyle(.plain)
            .accessibilityLabel(item.isChecked ? "Desmarcar \(item.name)" : "Marcar \(item.name) como comprado")

            VStack(alignment: .leading, spacing: 2) {
                Text(item.name)
                    .font(.body)
                    .strikethrough(item.isChecked)
                    .foregroundStyle(item.isChecked ? .secondary : .primary)
                Text(detail(item))
                    .font(.caption)
                    .foregroundStyle(.secondary)
            }
            .contentShape(Rectangle())
            .onTapGesture { editing = item }
            .accessibilityAddTraits(.isButton)
            .accessibilityHint("Editar artículo")

            Spacer(minLength: 0)
        }
        .sensoryFeedback(.selection, trigger: item.isChecked)
        .swipeActions(edge: .trailing, allowsFullSwipe: true) {
            Button(role: .destructive) {
                context.delete(item)
                save()
            } label: {
                Label("Borrar", systemImage: "trash")
            }
        }
    }

    private func detail(_ item: ShoppingItem) -> String {
        let quantity = QuantityText.format(item.quantity, unit: item.unit)
        return item.notes.isEmpty ? quantity : "\(quantity) · \(item.notes)"
    }

    // MARK: Acciones

    private func addQuick() {
        let name = newName.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !name.isEmpty else { return }
        let candidate = ShoppingCandidate(
            name: name,
            quantity: 1,
            unit: "ud",
            category: NutritionPlanningMath.inferCategory(for: name)
        )
        do {
            try ShoppingActions.add([candidate], source: .manual, in: context)
            newName = ""
        } catch {
            errorMessage = error.localizedDescription
        }
    }

    private func addLowItems() {
        do {
            let count = try ShoppingActions.addLowPantryItems(in: context)
            infoMessage = count == 0
                ? "Nada se acaba en la despensa."
                : "Añadidos \(count) \(count == 1 ? "artículo" : "artículos") de la despensa que se acaban."
        } catch {
            errorMessage = error.localizedDescription
        }
    }

    private func transferChecked() {
        do {
            let count = try ShoppingActions.transferChecked(in: context)
            infoMessage = "Pasados \(count) \(count == 1 ? "artículo" : "artículos") a la despensa."
        } catch {
            errorMessage = error.localizedDescription
        }
    }

    private func deleteChecked() {
        do {
            try ShoppingActions.deleteChecked(in: context)
        } catch {
            errorMessage = error.localizedDescription
        }
    }

    private func save() {
        do {
            try context.save()
        } catch {
            errorMessage = error.localizedDescription
        }
    }
}

#Preview {
    NavigationStack {
        ShoppingListView()
    }
    .modelContainer(PreviewData.container)
}
