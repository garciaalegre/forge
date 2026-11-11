import SwiftUI

/// Resumen: racha, entrenos de la semana frente al objetivo y totales del mes mostrado.
struct ProgressSummaryCard: View {
    let streak: Int
    let weekSessions: Int
    let weeklyGoal: Int
    let monthTitle: String
    let month: MonthSummary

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
