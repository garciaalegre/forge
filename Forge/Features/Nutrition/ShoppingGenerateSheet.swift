import SwiftData
import SwiftUI

/// Genera la compra desde las recetas planificadas de un periodo. Muestra una vista previa con casillas
/// para quitar elementos antes de añadirlos a la lista.
struct ShoppingGenerateSheet: View {
    @Environment(\.modelContext) private var context
    @Environment(\.dismiss) private var dismiss

    @State private var range: NutritionPlanningMath.PlanRange = .thisWeek
    @State private var candidates: [ShoppingCandidate] = []
    @State private var selected: Set<String> = []
    @State private var recipeMealCount = 0
    @State private var errorMessage: String?

    var body: some View {
        Form {
            Section {
                Picker("Periodo", selection: $range) {
                    ForEach(NutritionPlanningMath.PlanRange.allCases) { option in
                        Text(option.title).tag(option)
                    }
                }
            } footer: {
                Text("Usa las comidas con receta del periodo, escaladas por raciones, y resta lo que ya tienes en la despensa.")
            }

            if candidates.isEmpty {
                Section {
                    EmptyStateView(
                        title: "Nada que comprar",
                        symbol: "checkmark.seal",
                        message: recipeMealCount == 0
                            ? "No hay comidas con receta en este periodo."
                            : "La despensa ya cubre todos los ingredientes de este periodo."
                    )
                    .frame(minHeight: 200)
                }
                .listRowBackground(Color.clear)
            } else {
                Section {
                    ForEach(candidates) { candidate in
                        Toggle(isOn: binding(for: candidate)) {
                            VStack(alignment: .leading, spacing: 2) {
                                Text(candidate.name)
                                Text(detail(candidate))
                                    .font(.caption)
                                    .foregroundStyle(.secondary)
                            }
                        }
                    }
                } header: {
                    Text("Se añadirán \(selected.count) de \(candidates.count)")
                } footer: {
                    Text("Si ya hay un artículo pendiente con el mismo nombre y unidad, se suma la cantidad en vez de duplicarlo.")
                }
            }
        }
        .navigationTitle("Desde el plan")
        .navigationBarTitleDisplayMode(.inline)
        .toolbar {
            ToolbarItem(placement: .cancellationAction) {
                Button("Cancelar") { dismiss() }
            }
            ToolbarItem(placement: .confirmationAction) {
                Button("Añadir \(selected.count)") { confirm() }
                    .disabled(selected.isEmpty)
            }
        }
        .onChange(of: range, initial: true) {
            rebuild()
        }
        .errorAlert($errorMessage)
    }

    private func binding(for candidate: ShoppingCandidate) -> Binding<Bool> {
        Binding(
            get: { selected.contains(candidate.key) },
            set: { isOn in
                if isOn {
                    selected.insert(candidate.key)
                } else {
                    selected.remove(candidate.key)
                }
            }
        )
    }

    private func detail(_ candidate: ShoppingCandidate) -> String {
        var parts = [QuantityText.format(candidate.quantity, unit: candidate.unit), candidate.category.title]
        if !candidate.notes.isEmpty {
            parts.append(candidate.notes)
        }
        return parts.joined(separator: " · ")
    }

    /// Recalcula la propuesta para el periodo elegido.
    private func rebuild() {
        do {
            let interval = range.interval(now: .now)
            let entries = try MealPlanActions.entries(in: interval, context: context)
            let pantry = try context.fetch(FetchDescriptor<PantryItem>()).map { PantryStock($0) }
            let needed = ShoppingListMath.aggregate(MealPlanActions.recipeUses(entries))
            let remaining = ShoppingListMath.subtractingPantry(needed, pantry: pantry)

            recipeMealCount = entries.filter { $0.recipe != nil }.count
            candidates = remaining
            selected = Set(remaining.map(\.key))
        } catch {
            errorMessage = error.localizedDescription
        }
    }

    private func confirm() {
        let chosen = candidates.filter { selected.contains($0.key) }
        do {
            try ShoppingActions.add(chosen, source: .mealPlan, in: context)
            dismiss()
        } catch {
            errorMessage = error.localizedDescription
        }
    }
}

#Preview {
    NavigationStack {
        ShoppingGenerateSheet()
    }
    .modelContainer(PreviewData.container)
}
