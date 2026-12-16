import SwiftData
import SwiftUI

/// Edición completa de un artículo de la lista: nombre, cantidad, unidad, categoría y notas.
struct ShoppingItemForm: View {
    let editing: ShoppingItem

    @State private var name: String
    @State private var quantity: Double
    @State private var unit: String
    @State private var category: PantryCategory
    @State private var notes: String
    @State private var errorMessage: String?

    @Environment(\.modelContext) private var context
    @Environment(\.dismiss) private var dismiss

    init(editing: ShoppingItem) {
        self.editing = editing
        _name = State(initialValue: editing.name)
        _quantity = State(initialValue: editing.quantity)
        _unit = State(initialValue: editing.unit)
        _category = State(initialValue: editing.category)
        _notes = State(initialValue: editing.notes)
    }

    private var trimmedName: String {
        name.trimmingCharacters(in: .whitespacesAndNewlines)
    }

    var body: some View {
        Form {
            Section("Artículo") {
                TextField("Nombre", text: $name)
                    .textInputAutocapitalization(.sentences)
                Picker("Categoría", selection: $category) {
                    ForEach(PantryCategory.allCases) { value in
                        Label(value.title, systemImage: value.symbol).tag(value)
                    }
                }
            }

            Section("Cantidad") {
                NumberRow(title: "Cantidad", unit: NutritionPlanningMath.canonicalUnit(unit), value: $quantity)
                UnitPicker(unit: $unit)
            }

            Section("Notas") {
                TextField("Opcional", text: $notes, axis: .vertical)
                    .lineLimit(1...4)
            }
        }
        .navigationTitle("Editar artículo")
        .navigationBarTitleDisplayMode(.inline)
        .toolbar {
            ToolbarItem(placement: .cancellationAction) {
                Button("Cancelar") { dismiss() }
            }
            ToolbarItem(placement: .confirmationAction) {
                Button("Guardar") { save() }
                    .disabled(trimmedName.isEmpty || quantity < 0)
            }
        }
        .errorAlert($errorMessage)
    }

    private func save() {
        editing.name = trimmedName
        editing.quantity = quantity
        editing.unit = NutritionPlanningMath.canonicalUnit(unit)
        editing.category = category
        editing.notes = notes.trimmingCharacters(in: .whitespacesAndNewlines)
        do {
            try context.save()
            dismiss()
        } catch {
            errorMessage = error.localizedDescription
        }
    }
}

#Preview {
    let item = (try? PreviewData.container.mainContext.fetch(FetchDescriptor<ShoppingItem>()))?.first
    NavigationStack {
        if let item {
            ShoppingItemForm(editing: item)
        }
    }
    .modelContainer(PreviewData.container)
}
