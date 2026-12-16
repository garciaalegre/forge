import SwiftData
import SwiftUI

/// Días de una semana con sus comidas planificadas, totales frente al objetivo y acciones por fila.
struct MealPlanWeekList: View {
    let weekStart: Date
    let goals: NutritionGoals
    let onAdd: (Date) -> Void
    let onEdit: (MealPlanEntry) -> Void
    let onManual: (FoodDraft) -> Void

    @Environment(\.modelContext) private var context
    @Environment(AppServices.self) private var services
    @Query private var entries: [MealPlanEntry]
    @State private var errorMessage: String?

    init(
        weekStart: Date,
        goals: NutritionGoals,
        onAdd: @escaping (Date) -> Void,
        onEdit: @escaping (MealPlanEntry) -> Void,
        onManual: @escaping (FoodDraft) -> Void
    ) {
        self.weekStart = weekStart
        self.goals = goals
        self.onAdd = onAdd
        self.onEdit = onEdit
        self.onManual = onManual
        let interval = NutritionPlanningMath.weekInterval(startingAt: weekStart)
        let start = interval.lowerBound
        let end = interval.upperBound
        _entries = Query(
            filter: #Predicate<MealPlanEntry> { $0.date >= start && $0.date < end },
            sort: \MealPlanEntry.date
        )
    }

    var body: some View {
        let days = NutritionPlanningMath.weekDays(startingAt: weekStart)

        Group {
            if entries.isEmpty {
                EmptyStateView(
                    title: "Semana sin planificar",
                    symbol: "calendar",
                    message: "Añade comidas a cada día o copia la semana anterior.",
                    actionTitle: "Añadir comida",
                    action: { onAdd(days.first ?? weekStart) }
                )
            } else {
                List {
                    ForEach(days, id: \.self) { day in
                        daySection(day, entries: entries.filter { Calendar.current.isDate($0.date, inSameDayAs: day) })
                    }
                }
                .listStyle(.insetGrouped)
            }
        }
        .errorAlert($errorMessage)
    }

    // MARK: Día

    private func daySection(_ day: Date, entries dayEntries: [MealPlanEntry]) -> some View {
        let sorted = NutritionPlanningMath.sortedByMeal(
            dayEntries,
            meal: { $0.meal },
            name: { $0.displayName }
        )
        let totals = NutritionPlanningMath.dayTotals(sorted.map { macros($0) })

        return Section {
            ForEach(sorted) { entry in
                row(entry)
            }
            Button {
                onAdd(day)
            } label: {
                Label("Añadir comida", systemImage: "plus.circle")
                    .font(.subheadline)
            }
        } header: {
            dayHeader(day, totals: totals)
        }
    }

    private func dayHeader(_ day: Date, totals: MacroTotals) -> some View {
        let isToday = Calendar.current.isDateInToday(day)
        return HStack {
            Text(day.formatted(.dateTime.weekday(.wide).day().month(.abbreviated)))
                .font(.headline)
                .foregroundStyle(isToday ? Theme.nutrition : .primary)
            Spacer()
            Text("\(Fmt.kcal(totals.kcal)) de \(Fmt.kcal(goals.kcal))")
                .font(.subheadline)
                .monospacedDigit()
                .foregroundStyle(.secondary)
                .contentTransition(.numericText())
        }
        .textCase(nil)
        .accessibilityElement(children: .combine)
        .accessibilityAddTraits(.isHeader)
    }

    // MARK: Fila

    private func row(_ entry: MealPlanEntry) -> some View {
        HStack(spacing: Theme.Spacing.m) {
            NutritionThumbnail(photoData: entry.recipe?.photoData, symbol: entry.meal.symbol, size: 44)

            VStack(alignment: .leading, spacing: 2) {
                Text(entry.displayName)
                    .font(.headline)
                    .lineLimit(1)
                Text(detail(entry))
                    .font(.subheadline)
                    .foregroundStyle(.secondary)
                    .lineLimit(2)
            }
            .contentShape(Rectangle())
            .onTapGesture { onEdit(entry) }
            .accessibilityAddTraits(.isButton)
            .accessibilityHint("Editar comida")

            Spacer(minLength: Theme.Spacing.s)
            logControl(entry)
        }
        .swipeActions(edge: .trailing, allowsFullSwipe: true) {
            Button(role: .destructive) {
                delete(entry)
            } label: {
                Label("Borrar", systemImage: "trash")
            }
        }
    }

    @ViewBuilder
    private func logControl(_ entry: MealPlanEntry) -> some View {
        if entry.isLogged {
            Image(systemName: "checkmark.circle.fill")
                .font(.title3)
                .foregroundStyle(Theme.nutrition)
                .accessibilityLabel("Registrada")
        } else {
            Button(entry.recipe == nil ? "Escribir" : "Registrar") {
                logEntry(entry)
            }
            .buttonStyle(.borderedProminent)
            .tint(Theme.nutrition)
            .controlSize(.small)
            .accessibilityLabel("Registrar \(entry.displayName)")
        }
    }

    private func detail(_ entry: MealPlanEntry) -> String {
        guard entry.recipe != nil else {
            return entry.servings == 1 ? "Texto libre" : "\(servingsText(entry.servings)) · texto libre"
        }
        let totals = macros(entry)
        return [
            "\(servingsText(entry.servings)) \(entry.servings == 1 ? "ración" : "raciones")",
            Fmt.kcal(totals.kcal),
            "P \(Fmt.grams(totals.proteinG))",
        ].joined(separator: " · ")
    }

    private func servingsText(_ value: Double) -> String {
        value.formatted(.number.precision(.fractionLength(0...1)))
    }

    /// Macros planificados de una comida: los de la receta por raciones. Texto libre no aporta valores.
    private func macros(_ entry: MealPlanEntry) -> MacroTotals {
        let perServing = entry.recipe.map {
            MacroTotals(
                kcal: $0.kcalPerServing,
                proteinG: $0.proteinPerServing,
                carbsG: $0.carbsPerServing,
                fatG: $0.fatPerServing
            )
        }
        return NutritionPlanningMath.plannedTotals(perServing: perServing, servings: entry.servings)
    }

    // MARK: Acciones

    /// Con receta registra en un toque; de texto libre abre el formulario manual prellenado.
    private func logEntry(_ entry: MealPlanEntry) {
        if entry.recipe == nil {
            onManual(MealPlanActions.manualDraft(for: entry))
            return
        }
        do {
            try MealPlanActions.logRecipe(entry, in: context, healthKit: services.healthKit)
        } catch {
            errorMessage = error.localizedDescription
        }
    }

    private func delete(_ entry: MealPlanEntry) {
        context.delete(entry)
        do {
            try context.save()
        } catch {
            errorMessage = error.localizedDescription
        }
    }
}

#Preview {
    NavigationStack {
        MealPlanWeekList(
            weekStart: NutritionMath.weekStart(of: .now),
            goals: NutritionGoals(profile: nil),
            onAdd: { _ in },
            onEdit: { _ in },
            onManual: { _ in }
        )
    }
    .environment(AppServices())
    .modelContainer(PreviewData.container)
}
