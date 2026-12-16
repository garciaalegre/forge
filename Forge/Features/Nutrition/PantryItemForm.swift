import SwiftData
import SwiftUI

/// Alta o edición de un artículo de despensa: nombre, cantidad, unidad, categoría, caducidad, mínimo y notas.
struct PantryItemForm: View {
    let editing: PantryItem?

    @State private var name: String
    @State private var quantity: Double
    @State private var unit: String
    @State private var category: PantryCategory
    @State private var hasExpiry: Bool
    @State private var expiresAt: Date
    @State private var hasMinimum: Bool
    @State private var minimum: Double
    @State private var notes: String
    @State private var errorMessage: String?

    @Environment(\.modelContext) private var context
    @Environment(\.dismiss) private var dismiss

    init(editing: PantryItem?) {
        self.editing = editing
        _name = State(initialValue: editing?.name ?? "")
        _quantity = State(initialValue: editing?.quantity ?? 1)
        _unit = State(initialValue: editing?.unit ?? "ud")
        _category = State(initialValue: editing?.category ?? .other)
        _hasExpiry = State(initialValue: editing?.expiresAt != nil)
        _expiresAt = State(initialValue: editing?.expiresAt ?? .now)
        _hasMinimum = State(initialValue: editing?.minimumQuantity != nil)
        _minimum = State(initialValue: editing?.minimumQuantity ?? 1)
        _notes = State(initialValue: editing?.notes ?? "")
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

            Section {
                Toggle("Fecha de caducidad", isOn: $hasExpiry)
                if hasExpiry {
                    DatePicker("Caduca el", selection: $expiresAt, displayedComponents: .date)
                }
                Toggle("Cantidad mínima", isOn: $hasMinimum)
                if hasMinimum {
                    NumberRow(title: "Mínimo", unit: NutritionPlanningMath.canonicalUnit(unit), value: $minimum)
                }
            } header: {
                Text("Control")
            } footer: {
                Text("Cuando la cantidad llega al mínimo aparece como \"Se acaba\" y puedes añadirlo a la compra.")
            }

            Section("Notas") {
                TextField("Opcional", text: $notes, axis: .vertical)
                    .lineLimit(1...4)
            }
        }
        .navigationTitle(editing == nil ? "Nuevo artículo" : "Editar artículo")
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
        let target: PantryItem
        let isNew = editing == nil
        if let editing {
            target = editing
        } else {
            target = PantryItem()
            context.insert(target)
        }
        target.name = trimmedName
        target.quantity = quantity
        target.unit = NutritionPlanningMath.canonicalUnit(unit)
        target.category = category
        target.expiresAt = hasExpiry ? Calendar.current.startOfDay(for: expiresAt) : nil
        target.minimumQuantity = hasMinimum ? minimum : nil
        target.notes = notes.trimmingCharacters(in: .whitespacesAndNewlines)
        target.updatedAt = .now

        do {
            try context.save()
            dismiss()
        } catch {
            if isNew {
                context.delete(target)
            }
            errorMessage = error.localizedDescription
        }
    }
}

#Preview("Nuevo") {
    NavigationStack {
        PantryItemForm(editing: nil)
    }
    .modelContainer(PreviewData.container)
}

#Preview("Editar") {
    let item = (try? PreviewData.container.mainContext.fetch(FetchDescriptor<PantryItem>()))?.first
    NavigationStack {
        PantryItemForm(editing: item)
    }
    .modelContainer(PreviewData.container)
}
