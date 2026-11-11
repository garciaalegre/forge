import Charts
import SwiftData
import SwiftUI

/// Resumen de los 7 días que terminan en `day`: barras de kcal con línea de objetivo y medias de macros.
struct WeeklySummaryView: View {
    let goals: NutritionGoals
    let days: [Date]

    @Query private var entries: [FoodEntry]

    init(endingOn day: Date = .now, goals: NutritionGoals, calendar: Calendar = .current) {
        self.goals = goals
        let days = NutritionMath.lastDays(endingOn: day, count: 7, calendar: calendar)
        self.days = days
        let start = days.first ?? calendar.startOfDay(for: day)
        let end = NutritionMath.dayInterval(containing: day, calendar: calendar).upperBound
        _entries = Query(
            filter: #Predicate<FoodEntry> { $0.date >= start && $0.date < end },
            sort: \FoodEntry.date
        )
    }

    var body: some View {
        let logs = entries.map(NutritionLog.init(entry:))
        let daily = NutritionMath.dailyTotals(logs, days: days)
        let average = NutritionMath.averageOverLoggedDays(daily)
        let loggedDays = daily.filter(\.isLogged).count

        ScrollView {
            VStack(spacing: Theme.Spacing.l) {
                Card {
                    VStack(alignment: .leading, spacing: Theme.Spacing.m) {
                        Text("Últimos 7 días")
                            .font(.headline)
                        chart(daily: daily)
                            .frame(height: 230)
                    }
                }

                HStack(spacing: Theme.Spacing.m) {
                    StatTile(
                        title: "Media kcal",
                        value: Int(average.kcal.rounded()).formatted(),
                        unit: "kcal",
                        symbol: "flame.fill",
                        tint: Theme.nutrition
                    )
                    StatTile(
                        title: "Días registrados",
                        value: "\(loggedDays)",
                        unit: "de 7",
                        symbol: "calendar",
                        tint: Theme.nutrition
                    )
                }

                HStack(spacing: Theme.Spacing.m) {
                    StatTile(title: "Proteína", value: Int(average.proteinG.rounded()).formatted(), unit: "g", symbol: "fish.fill", tint: Theme.protein)
                    StatTile(title: "Carbos", value: Int(average.carbsG.rounded()).formatted(), unit: "g", symbol: "leaf.fill", tint: Theme.carbs)
                    StatTile(title: "Grasa", value: Int(average.fatG.rounded()).formatted(), unit: "g", symbol: "drop.fill", tint: Theme.fat)
                }

                Text(loggedDays == 0
                     ? "Aún no hay comidas registradas esta semana."
                     : "Medias calculadas solo sobre los días con registros. Objetivo diario: \(Fmt.kcal(goals.kcal)).")
                    .font(.footnote)
                    .foregroundStyle(.secondary)
                    .frame(maxWidth: .infinity, alignment: .leading)
            }
            .padding(Theme.Spacing.m)
        }
        .navigationTitle("Resumen semanal")
        .navigationBarTitleDisplayMode(.inline)
    }

    private func chart(daily: [DailyTotals]) -> some View {
        Chart {
            ForEach(daily) { day in
                BarMark(
                    x: .value("Día", day.day, unit: .day),
                    y: .value("kcal", day.totals.kcal)
                )
                .foregroundStyle(Theme.nutrition.gradient)
                .cornerRadius(6)
            }

            RuleMark(y: .value("Objetivo", goals.kcal))
                .foregroundStyle(.secondary)
                .lineStyle(StrokeStyle(lineWidth: 1.5, dash: [6, 4]))
                .annotation(position: .top, alignment: .trailing) {
                    Text("Objetivo")
                        .font(.caption2)
                        .foregroundStyle(.secondary)
                }
        }
        .chartXAxis {
            AxisMarks(values: .stride(by: .day)) { _ in
                AxisValueLabel(format: .dateTime.weekday(.narrow))
            }
        }
        .chartYAxis {
            AxisMarks(position: .leading)
        }
        .accessibilityLabel("Gráfica de kcal de los últimos 7 días frente al objetivo")
    }
}

#Preview {
    NavigationStack {
        WeeklySummaryView(goals: NutritionGoals(profile: nil))
    }
    .modelContainer(PreviewData.container)
}
