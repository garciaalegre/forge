import SwiftData
import SwiftUI

/// Hojas del plan de comidas.
enum MealPlanSheet: Identifiable {
    case new(day: Date)
    case edit(MealPlanEntry)
    case manual(FoodDraft)

    var id: String {
        switch self {
        case .new(let day): "new-\(day.timeIntervalSinceReferenceDate)"
        case .edit(let entry): "edit-\(entry.id.uuidString)"
        case .manual(let draft): "manual-\(draft.date.timeIntervalSinceReferenceDate)-\(draft.name)"
        }
    }
}

/// Plan de comidas semanal: navegación por semanas, comidas por día y copia de la semana anterior.
struct MealPlanView: View {
    @Environment(\.modelContext) private var context
    @Query private var profiles: [UserProfile]

    @State private var weekStart = NutritionMath.weekStart(of: .now)
    @State private var sheet: MealPlanSheet?
    @State private var confirmingCopy = false
    @State private var errorMessage: String?

    private var goals: NutritionGoals {
        NutritionGoals(profile: profiles.first)
    }

    private var defaultAddDay: Date {
        let today = Calendar.current.startOfDay(for: .now)
        let days = NutritionPlanningMath.weekDays(startingAt: weekStart)
        return days.contains(today) ? today : weekStart
    }

    var body: some View {
        VStack(spacing: 0) {
            weekHeader
            MealPlanWeekList(
                weekStart: weekStart,
                goals: goals,
                onAdd: { sheet = .new(day: $0) },
                onEdit: { sheet = .edit($0) },
                onManual: { sheet = .manual($0) }
            )
        }
        .navigationTitle("Plan de comidas")
        .navigationBarTitleDisplayMode(.inline)
        .toolbar {
            ToolbarItem(placement: .topBarTrailing) {
                Menu {
                    Button("Copiar semana anterior", systemImage: "doc.on.doc") {
                        requestCopy()
                    }
                } label: {
                    Label("Más opciones", systemImage: "ellipsis.circle")
                }
            }
            ToolbarItem(placement: .topBarTrailing) {
                Button("Añadir comida", systemImage: "plus") {
                    sheet = .new(day: defaultAddDay)
                }
            }
        }
        .confirmationDialog(
            "Esta semana ya tiene comidas",
            isPresented: $confirmingCopy,
            titleVisibility: .visible
        ) {
            Button("Añadir copia de la semana anterior") { copyWeek() }
            Button("Cancelar", role: .cancel) {}
        } message: {
            Text("La copia se añadirá a las comidas que ya tienes.")
        }
        .sheet(item: $sheet) { sheetContent($0) }
        .errorAlert($errorMessage)
    }

    // MARK: Cabecera de semana

    private var weekHeader: some View {
        let days = NutritionPlanningMath.weekDays(startingAt: weekStart)
        let first = days.first ?? weekStart
        let last = days.last ?? weekStart
        return HStack(spacing: Theme.Spacing.s) {
            Button {
                shiftWeek(by: -1)
            } label: {
                Image(systemName: "chevron.left")
                    .font(.headline)
            }
            .accessibilityLabel("Semana anterior")

            Text("\(first.formatted(.dateTime.day().month(.abbreviated))) – \(last.formatted(.dateTime.day().month(.abbreviated)))")
                .font(.headline)
                .monospacedDigit()
                .frame(maxWidth: .infinity)
                .contentTransition(.numericText())

            Button {
                shiftWeek(by: 1)
            } label: {
                Image(systemName: "chevron.right")
                    .font(.headline)
            }
            .accessibilityLabel("Semana siguiente")

            Button("Hoy") {
                withAnimation(.snappy) {
                    weekStart = NutritionMath.weekStart(of: .now)
                }
            }
            .buttonStyle(.bordered)
            .clipShape(Capsule())
        }
        .padding(.horizontal, Theme.Spacing.m)
        .padding(.vertical, Theme.Spacing.s)
    }

    private func shiftWeek(by weeks: Int) {
        let shifted = Calendar.current.date(byAdding: .day, value: 7 * weeks, to: weekStart) ?? weekStart
        withAnimation(.snappy) {
            weekStart = shifted
        }
    }

    // MARK: Copia

    /// Si la semana ya tiene comidas, pide confirmación antes de añadir la copia.
    private func requestCopy() {
        do {
            let existing = try MealPlanActions.entries(in: NutritionPlanningMath.weekInterval(startingAt: weekStart), context: context)
            if existing.isEmpty {
                copyWeek()
            } else {
                confirmingCopy = true
            }
        } catch {
            errorMessage = error.localizedDescription
        }
    }

    private func copyWeek() {
        do {
            let copied = try MealPlanActions.copyPreviousWeek(to: weekStart, in: context)
            if copied == 0 {
                errorMessage = "La semana anterior no tiene comidas que copiar."
            }
        } catch {
            errorMessage = error.localizedDescription
        }
    }

    // MARK: Hojas

    @ViewBuilder
    private func sheetContent(_ sheet: MealPlanSheet) -> some View {
        switch sheet {
        case .new(let day):
            NavigationStack {
                MealPlanEntryForm(editing: nil, defaultDay: day)
            }
        case .edit(let entry):
            NavigationStack {
                MealPlanEntryForm(editing: entry, defaultDay: entry.date)
            }
        case .manual(let draft):
            NavigationStack {
                FoodEntryFormView(editing: nil, initial: draft)
            }
        }
    }
}

#Preview {
    NavigationStack {
        MealPlanView()
    }
    .modelContainer(PreviewData.container)
}
