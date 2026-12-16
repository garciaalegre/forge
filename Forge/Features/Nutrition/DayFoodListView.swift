import SwiftData
import SwiftUI

/// Contenido del día: anillo de kcal, macros frente a objetivos y comidas agrupadas por tipo.
/// El predicado de fecha se fija en el init, así que cada día tiene su propia consulta.
struct DayFoodListView: View {
    let day: Date
    let goals: NutritionGoals

    @Environment(\.modelContext) private var context
    @Query private var entries: [FoodEntry]

    @State private var editing: FoodEntry?
    @State private var errorMessage: String?

    init(day: Date, goals: NutritionGoals, calendar: Calendar = .current) {
        self.day = day
        self.goals = goals
        let interval = NutritionMath.dayInterval(containing: day, calendar: calendar)
        let start = interval.lowerBound
        let end = interval.upperBound
        _entries = Query(
            filter: #Predicate<FoodEntry> { $0.date >= start && $0.date < end },
            sort: \FoodEntry.date
        )
    }

    var body: some View {
        let totals = NutritionMath.total(entries.map(NutritionLog.init(entry:)))
        let groups = NutritionMath.groupedByMeal(entries) { $0.meal }

        List {
            PlannedMealsCard(day: day)
                .listRowInsets(EdgeInsets(top: 0, leading: Theme.Spacing.m, bottom: Theme.Spacing.s, trailing: Theme.Spacing.m))
                .listRowBackground(Color.clear)
                .listRowSeparator(.hidden)

            Section {
                summaryCard(totals: totals)
            }
            .listRowInsets(EdgeInsets(top: 0, leading: Theme.Spacing.m, bottom: Theme.Spacing.s, trailing: Theme.Spacing.m))
            .listRowBackground(Color.clear)
            .listRowSeparator(.hidden)

            if entries.isEmpty {
                Section {
                    EmptyStateView(
                        title: "Sin comidas registradas",
                        symbol: "fork.knife",
                        message: "Usa el botón Añadir para fotografiar un plato, elegir una receta o escribirlo a mano."
                    )
                    .frame(minHeight: 260)
                }
                .listRowBackground(Color.clear)
            }

            ForEach(groups, id: \.meal) { group in
                Section {
                    ForEach(group.items) { entry in
                        row(entry)
                    }
                } header: {
                    mealHeader(group)
                }
            }
        }
        .listStyle(.insetGrouped)
        // Margen para que la última comida quede por encima del botón flotante Añadir.
        .contentMargins(.bottom, Theme.Spacing.xl * 3, for: .scrollContent)
        .animation(.smooth, value: totals.kcal)
        .sheet(item: $editing) { entry in
            NavigationStack {
                FoodEntryFormView(editing: entry, initial: FoodDraft(entry: entry))
            }
        }
        .errorAlert($errorMessage)
    }

    // MARK: Resumen

    private func summaryCard(totals: MacroTotals) -> some View {
        let remaining = NutritionMath.remainingKcal(goal: goals.kcal, consumed: totals.kcal)
        return Card {
            VStack(spacing: Theme.Spacing.l) {
                ProgressRing(
                    progress: NutritionMath.progress(consumed: totals.kcal, goal: goals.kcal),
                    tint: ringTint(consumed: totals.kcal, goal: goals.kcal),
                    lineWidth: 18,
                    diameter: 210
                ) {
                    VStack(spacing: Theme.Spacing.xs) {
                        Text(Int(abs(remaining).rounded()).formatted())
                            .font(Theme.figure(.largeTitle))
                            .monospacedDigit()
                            .contentTransition(.numericText())
                        Text(remaining >= 0 ? "kcal restantes" : "kcal de más")
                            .font(.subheadline)
                            .foregroundStyle(.secondary)
                    }
                }
                .frame(maxWidth: .infinity)
                .accessibilityElement(children: .combine)
                .accessibilityValue("\(Fmt.kcal(totals.kcal)) de \(Fmt.kcal(goals.kcal))")

                Text("\(Fmt.kcal(totals.kcal)) de \(Fmt.kcal(goals.kcal))")
                    .font(.subheadline)
                    .foregroundStyle(.secondary)
                    .monospacedDigit()
                    .contentTransition(.numericText())

                VStack(spacing: Theme.Spacing.m) {
                    MacroBar(title: "Proteína", current: totals.proteinG, goal: goals.proteinG, tint: Theme.protein)
                    MacroBar(title: "Carbohidratos", current: totals.carbsG, goal: goals.carbsG, tint: Theme.carbs)
                    MacroBar(title: "Grasa", current: totals.fatG, goal: goals.fatG, tint: Theme.fat)
                }
            }
        }
    }

    /// Verde mientras no se supera el objetivo; naranja hasta un 10 % de exceso; rojo por encima.
    private func ringTint(consumed: Double, goal: Double) -> Color {
        switch NutritionMath.kcalStatus(consumed: consumed, goal: goal) {
        case .underGoal: Theme.nutrition
        case .slightlyOver: .orange
        case .over: .red
        }
    }

    // MARK: Comidas

    private func mealHeader(_ group: MealGroup<FoodEntry>) -> some View {
        let subtotal = group.items.reduce(0) { $0 + $1.kcal }
        return HStack {
            Label(group.meal.title, systemImage: group.meal.symbol)
                .font(.headline)
                .foregroundStyle(.primary)
            Spacer()
            Text(Fmt.kcal(subtotal))
                .font(.subheadline.weight(.medium))
                .monospacedDigit()
                .foregroundStyle(.secondary)
                .contentTransition(.numericText())
        }
        .textCase(nil)
    }

    private func row(_ entry: FoodEntry) -> some View {
        Button {
            editing = entry
        } label: {
            FoodRowView(entry: entry)
        }
        .buttonStyle(.plain)
        .swipeActions(edge: .trailing, allowsFullSwipe: true) {
            Button(role: .destructive) {
                delete(entry)
            } label: {
                Label("Borrar", systemImage: "trash")
            }
        }
    }

    private func delete(_ entry: FoodEntry) {
        context.delete(entry)
        do {
            try context.save()
        } catch {
            errorMessage = error.localizedDescription
        }
    }
}

/// Fila de comida: miniatura, nombre, ración, macros y kcal.
struct FoodRowView: View {
    let entry: FoodEntry

    var body: some View {
        HStack(spacing: Theme.Spacing.m) {
            NutritionThumbnail(photoData: entry.photoData, symbol: entry.source.symbol)

            VStack(alignment: .leading, spacing: 2) {
                Text(entry.name.isEmpty ? "Sin nombre" : entry.name)
                    .font(.headline)
                    .lineLimit(1)
                if !entry.servingDescription.isEmpty {
                    Text(entry.servingDescription)
                        .font(.subheadline)
                        .foregroundStyle(.secondary)
                        .lineLimit(1)
                }
                Text("P \(Fmt.grams(entry.proteinG)) · C \(Fmt.grams(entry.carbsG)) · G \(Fmt.grams(entry.fatG))")
                    .font(.caption)
                    .foregroundStyle(.secondary)
                    .monospacedDigit()
                    .lineLimit(1)
            }

            Spacer(minLength: Theme.Spacing.s)

            Text(Fmt.kcal(entry.kcal))
                .font(.subheadline.weight(.semibold))
                .monospacedDigit()
                .contentTransition(.numericText())
        }
        .contentShape(Rectangle())
        .accessibilityElement(children: .combine)
    }
}

#Preview {
    DayFoodListView(day: .now, goals: NutritionGoals(profile: nil))
        .modelContainer(PreviewData.container)
}
