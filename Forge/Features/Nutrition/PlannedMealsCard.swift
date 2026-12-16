import SwiftData
import SwiftUI

/// Comidas planificadas del día que aún no se han registrado, con registro en un toque.
/// No muestra nada si no hay pendientes.
struct PlannedMealsCard: View {
    @Query private var planned: [MealPlanEntry]
    @Environment(\.modelContext) private var context
    @Environment(AppServices.self) private var services

    @State private var manualRequest: ManualDraftRequest?
    @State private var errorMessage: String?

    init(day: Date) {
        let interval = NutritionMath.dayInterval(containing: day)
        let start = interval.lowerBound
        let end = interval.upperBound
        _planned = Query(
            filter: #Predicate<MealPlanEntry> { $0.date >= start && $0.date < end && !$0.isLogged },
            sort: \MealPlanEntry.date
        )
    }

    var body: some View {
        if !planned.isEmpty {
            Card {
                VStack(alignment: .leading, spacing: Theme.Spacing.s) {
                    Label("Planificado", systemImage: "calendar")
                        .font(.headline)
                        .foregroundStyle(Theme.nutrition)
                        .accessibilityAddTraits(.isHeader)

                    ForEach(NutritionPlanningMath.sortedByMeal(planned, meal: { $0.meal }, name: { $0.displayName })) { entry in
                        row(entry)
                    }
                }
            }
            .sheet(item: $manualRequest) { request in
                NavigationStack {
                    FoodEntryFormView(editing: nil, initial: request.draft)
                }
            }
            .errorAlert($errorMessage)
        }
    }

    private func row(_ entry: MealPlanEntry) -> some View {
        HStack(spacing: Theme.Spacing.m) {
            Image(systemName: entry.meal.symbol)
                .foregroundStyle(Theme.nutrition)
                .frame(width: 24)
                .accessibilityHidden(true)

            VStack(alignment: .leading, spacing: 2) {
                Text(entry.displayName)
                    .font(.subheadline.weight(.semibold))
                    .lineLimit(1)
                Text("\(entry.meal.title) · \(entry.servings.formatted(.number.precision(.fractionLength(0...1)))) \(entry.servings == 1 ? "ración" : "raciones")")
                    .font(.caption)
                    .foregroundStyle(.secondary)
            }

            Spacer(minLength: Theme.Spacing.s)

            Button(entry.recipe == nil ? "Escribir" : "Registrar") {
                register(entry)
            }
            .buttonStyle(.borderedProminent)
            .tint(Theme.nutrition)
            .controlSize(.small)
            .accessibilityLabel("Registrar \(entry.displayName)")
        }
    }

    /// Con receta registra en un toque; de texto libre abre el formulario manual prellenado.
    private func register(_ entry: MealPlanEntry) {
        if entry.recipe == nil {
            manualRequest = ManualDraftRequest(draft: MealPlanActions.manualDraft(for: entry))
            return
        }
        do {
            try MealPlanActions.logRecipe(entry, in: context, healthKit: services.healthKit)
        } catch {
            errorMessage = error.localizedDescription
        }
    }
}

/// Envoltorio identificable para presentar un borrador manual desde una tarjeta.
private struct ManualDraftRequest: Identifiable {
    let id = UUID()
    let draft: FoodDraft
}

#Preview {
    List {
        PlannedMealsCard(day: .now)
    }
    .modelContainer(PreviewData.container)
    .environment(AppServices())
}
