import SwiftUI

/// Resumen: racha, entrenos de la semana frente al objetivo y totales del mes mostrado.
struct ProgressSummaryCard: View {
    let streak: Int
    let weekSessions: Int
    let weeklyGoal: Int
    let monthTitle: String
    let month: MonthSummary
    /// Media de sueño de la semana actual en segundos. Nil si no hay noches.
    var sleepWeekAverage: TimeInterval?
    var sleepGoalHours: Double = 8

    private let columns = [
        GridItem(.flexible(), spacing: Theme.Spacing.m),
        GridItem(.flexible(), spacing: Theme.Spacing.m),
    ]

    var body: some View {
        VStack(alignment: .leading, spacing: Theme.Spacing.m) {
            SectionHeader("Resumen")

            HStack(alignment: .top, spacing: Theme.Spacing.m) {
                StatTile(
                    title: "Racha",
                    value: "\(streak)",
                    unit: streak == 1 ? "día" : "días",
                    symbol: "flame.fill",
                    tint: Theme.gym
                )
                weekCard
            }

            sleepCard

            Text(monthTitle)
                .font(.subheadline.weight(.semibold))
                .foregroundStyle(.secondary)

            LazyVGrid(columns: columns, spacing: Theme.Spacing.m) {
                StatTile(title: "Sesiones", value: "\(month.sessionCount)", symbol: "dumbbell.fill", tint: Theme.gym)
                StatTile(
                    title: "Distancia",
                    value: (month.distanceMeters / 1000).formatted(.number.precision(.fractionLength(1))),
                    unit: "km",
                    symbol: "figure.run",
                    tint: Theme.cardio
                )
                volumeTile
                StatTile(
                    title: "Media diaria",
                    value: month.averageKcal.map(ProgressFormat.integer) ?? "—",
                    unit: "kcal",
                    symbol: "fork.knife",
                    tint: Theme.nutrition
                )
            }
        }
    }

    private var weekCard: some View {
        let ratio = weeklyGoal > 0 ? Double(weekSessions) / Double(weeklyGoal) : 0
        return Card {
            VStack(spacing: Theme.Spacing.s) {
                Label("Esta semana", systemImage: "calendar")
                    .font(.subheadline)
                    .foregroundStyle(.secondary)
                    .frame(maxWidth: .infinity, alignment: .leading)
                ProgressRing(progress: ratio, tint: Theme.gym, lineWidth: 10, diameter: 84) {
                    Text("\(weekSessions)/\(weeklyGoal)")
                        .font(Theme.figure(.headline))
                        .contentTransition(.numericText())
                }
                .frame(maxWidth: .infinity)
            }
        }
        .accessibilityElement(children: .combine)
        .accessibilityLabel("Esta semana: \(weekSessions) de \(weeklyGoal) entrenos")
    }

    /// Media de sueño de la semana frente al objetivo.
    private var sleepCard: some View {
        let goalSeconds = sleepGoalHours * 3600
        let ratio = sleepWeekAverage.map { goalSeconds > 0 ? $0 / goalSeconds : 0 } ?? 0
        return Card {
            HStack(spacing: Theme.Spacing.m) {
                ProgressRing(progress: ratio, tint: Theme.sleep, lineWidth: 8, diameter: 56) {
                    EmptyView()
                }
                .accessibilityHidden(true)
                VStack(alignment: .leading, spacing: Theme.Spacing.xs) {
                    Label("Sueño esta semana", systemImage: "moon.zzz.fill")
                        .font(.subheadline)
                        .foregroundStyle(.secondary)
                    Text(sleepWeekAverage.map { "\(SleepFormat.duration($0)) de media" } ?? "Sin noches esta semana")
                        .font(Theme.figure(.headline))
                        .contentTransition(.numericText())
                    Text("Objetivo \(SleepFormat.hours(sleepGoalHours)) por noche")
                        .font(.caption)
                        .foregroundStyle(.secondary)
                }
                Spacer(minLength: 0)
            }
        }
        .accessibilityElement(children: .combine)
    }

    private var volumeTile: some View {
        let volume = ProgressFormat.volume(month.volumeKg)
        return StatTile(title: "Volumen", value: volume.value, unit: volume.unit, symbol: "scalemass.fill", tint: Theme.gym)
    }
}

#Preview {
    ProgressSummaryCard(
        streak: 5,
        weekSessions: 2,
        weeklyGoal: 4,
        monthTitle: "Noviembre 2026",
        month: MonthSummary(sessionCount: 6, distanceMeters: 19_300, volumeKg: 12_400, averageKcal: 2140)
    )
    .padding()
}
