import SwiftUI

/// Campos compartidos de una comida: datos básicos, valores, tipo, fecha y notas.
/// Se usa dentro de un `Form` (formulario manual, edición y revisión de foto).
struct FoodDraftFields: View {
    @Binding var draft: FoodDraft

    var body: some View {
        Section("Comida") {
            TextField("Nombre", text: $draft.name)
                .textInputAutocapitalization(.sentences)
            TextField("Ración (p. ej. 1 plato, 250 g)", text: $draft.servingDescription)
            Picker("Tipo", selection: $draft.meal) {
                ForEach(MealType.allCases) { meal in
                    Label(meal.title, systemImage: meal.symbol).tag(meal)
                }
            }
            DatePicker("Fecha", selection: $draft.date, displayedComponents: [.date, .hourAndMinute])
        }

        Section {
            NumberRow(title: "Calorías", unit: "kcal", value: $draft.kcal)
            NumberRow(title: "Proteína", value: $draft.proteinG)
            NumberRow(title: "Carbohidratos", value: $draft.carbsG)
            NumberRow(title: "Grasa", value: $draft.fatG)
            if let suggestion = draft.kcalSuggestion {
                Button {
                    draft.kcal = suggestion.rounded()
                } label: {
                    Label(
                        "Los macros suman \(Int(suggestion.rounded()).formatted()) kcal. Usar ese valor",
                        systemImage: "wand.and.stars"
                    )
                    .font(.subheadline)
                }
            }
        } header: {
            Text("Valores")
        } footer: {
            if !draft.issues.isEmpty {
                Text(draft.issues.joined(separator: "\n"))
                    .foregroundStyle(.red)
            }
        }

        Section("Notas") {
            TextField("Opcional", text: $draft.notes, axis: .vertical)
                .lineLimit(1...4)
        }
    }
}
