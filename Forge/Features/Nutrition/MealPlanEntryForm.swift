import SwiftData
import SwiftUI

/// Alta o edición de una comida planificada: día, tipo, receta o texto libre, raciones y notas.
struct MealPlanEntryForm: View {
    let editing: MealPlanEntry?

    @State private var date: Date
    @State private var meal: MealType
    @State private var recipe: Recipe?
    @State private var customName: String
    @State private var servings: Double
    @State private var notes: String
    @State private var isPickingRecipe = false
    @State private var errorMessage: String?

    @Environment(\.modelContext) private var context
    @Environment(\.dismiss) private var dismiss

    init(editing: MealPlanEntry?, defaultDay: Date) {
        self.editing = editing
        _date = State(initialValue: editing?.date ?? Calendar.current.startOfDay(for: defaultDay))
        _meal = State(initialValue: editing?.meal ?? NutritionMath.defaultMeal(forHour: Calendar.current.component(.hour, from: .now)))
        _recipe = State(initialValue: editing?.recipe)
        _customName = State(initialValue: editing?.customName ?? "")
        _servings = State(initialValue: editing?.servings ?? 1)
        _notes = State(initialValue: editing?.notes ?? "")
    }

    private var trimmedName: String {
        customName.trimmingCharacters(in: .whitespacesAndNewlines)
    }

    private var canSave: Bool {
        recipe != nil || !trimmedName.isEmpty
    }

    var body: some View {
        Form {
            Section("Cuándo") {
                DatePicker("Día", selection: $date, displayedComponents: .date)
                Picker("Comida", selection: $meal) {
                    ForEach(MealType.allCases) { type in
                        Label(type.title, systemImage: type.symbol).tag(type)
                    }
                }
            }

            Section("Qué") {
                if let recipe {
                    LabeledContent("Receta", value: recipe.name)
                    Button("Quitar receta", role: .destructive) {
                        self.recipe = nil
                    }
                } else {
                    TextField("Texto libre, p. ej. tortilla francesa", text: $customName)
                        .textInputAutocapitalization(.sentences)
                }
                Button(recipe == nil ? "Elegir receta" : "Cambiar receta") {
                    isPickingRecipe = true
                }
            }

            Section {
                Stepper(value: $servings, in: 0.5...20, step: 0.5) {
                    LabeledContent("Raciones", value: servingsText)
                        .monospacedDigit()
                }
            } footer: {
                Text("Con receta, los macros se calculan como una ración de la receta por las raciones indicadas.")
            }

            Section("Notas") {
                TextField("Opcional", text: $notes, axis: .vertical)
                    .lineLimit(1...4)
            }
        }
        .navigationTitle(editing == nil ? "Nueva comida" : "Editar comida")
        .navigationBarTitleDisplayMode(.inline)
        .toolbar {
            ToolbarItem(placement: .cancellationAction) {
                Button("Cancelar") { dismiss() }
            }
            ToolbarItem(placement: .confirmationAction) {
                Button("Guardar") { save() }
                    .disabled(!canSave)
            }
        }
        .sheet(isPresented: $isPickingRecipe) {
            NavigationStack {
                RecipeListView(mode: .pick { picked in
                    recipe = picked
                    isPickingRecipe = false
                })
                .toolbar {
                    ToolbarItem(placement: .cancellationAction) {
                        Button("Cerrar") { isPickingRecipe = false }
                    }
                }
            }
        }
        .errorAlert($errorMessage)
    }

    private var servingsText: String {
        "\(servings.formatted(.number.precision(.fractionLength(0...1)))) \(servings == 1 ? "ración" : "raciones")"
    }

    private func save() {
        let target: MealPlanEntry
        let isNew = editing == nil
        if let editing {
            target = editing
        } else {
            target = MealPlanEntry()
            context.insert(target)
        }
        target.date = Calendar.current.startOfDay(for: date)
        target.meal = meal
        target.recipe = recipe
        target.customName = trimmedName
        target.servings = servings
        target.notes = notes.trimmingCharacters(in: .whitespacesAndNewlines)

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

#Preview("Nueva") {
    NavigationStack {
        MealPlanEntryForm(editing: nil, defaultDay: .now)
    }
    .modelContainer(PreviewData.container)
}

#Preview("Editar") {
    let entry = (try? PreviewData.container.mainContext.fetch(FetchDescriptor<MealPlanEntry>()))?.first
    NavigationStack {
        MealPlanEntryForm(editing: entry, defaultDay: .now)
    }
    .modelContainer(PreviewData.container)
}
