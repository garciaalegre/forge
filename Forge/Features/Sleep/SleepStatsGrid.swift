import SwiftUI

/// Estadísticas del periodo elegido. La deuda usa siempre los últimos 7 días.
struct SleepStatsGrid: View {
    let sessions: [SleepSession]
    let goalHours: Double
    let range: SleepRange

    private let columns = [
        GridItem(.flexible(), spacing: Theme.Spacing.m),
        GridItem(.flexible(), spacing: Theme.Spacing.m),
    ]

    private var nights: [SleepSession] {
        SleepMath.recentNights(sessions, days: range.rawValue)
    }

    var body: some View {
        LazyVGrid(columns: columns, spacing: Theme.Spacing.m) {
            StatTile(
                title: "Duración media",
                value: SleepMath.averageDuration(nights).map { SleepFormat.hours($0 / 3600) } ?? "—",
                symbol: "clock.fill",
                tint: Theme.sleep
            )
            StatTile(
                title: "Acostarse (media)",
                value: SleepMath.averageBedtimeMinute(nights).map(SleepFormat.clock(minuteOfDay:)) ?? "—",
                symbol: "moon.fill",
                tint: Theme.sleep
            )
            StatTile(
                title: "Levantarse (media)",
                value: SleepMath.averageWakeMinute(nights).map(SleepFormat.clock(minuteOfDay:)) ?? "—",
                symbol: "sun.max.fill",
                tint: Theme.gym
            )
            StatTile(
                title: "Regularidad",
                value: SleepMath.bedtimeSpreadMinutes(nights).map { "±\(Int($0.rounded()))" } ?? "—",
                unit: "min",
                symbol: "waveform.path.ecg",
                tint: Theme.cardio
            )
            debtTile
        }
    }

    private var debtTile: some View {
        let debt = SleepMath.debtSeconds(sessions, goalHours: goalHours)
        return StatTile(
            title: "Deuda · 7 días",
            value: debt > 0 ? SleepFormat.hours(debt / 3600) : "Sin deuda",
            symbol: "exclamationmark.circle.fill",
            tint: debt > 0 ? Color.orange : Theme.nutrition
        )
    }
}

#Preview {
    SleepStatsGrid(sessions: [], goalHours: 8, range: .week)
        .padding()
}
