import SwiftUI

/// Tarjeta de la última noche: duración frente al objetivo, horario, calidad y despertares.
struct SleepLastNightCard: View {
    let night: SleepSession
    let goalHours: Double
    let isToday: Bool

    private var seconds: TimeInterval { night.durationSeconds }
    private var progress: Double {
        goalHours > 0 ? seconds / (goalHours * 3600) : 0
    }

    var body: some View {
        Card {
            VStack(alignment: .leading, spacing: Theme.Spacing.m) {
                Label(title, systemImage: "bed.double.fill")
                    .font(.subheadline)
                    .foregroundStyle(Theme.sleep)

                HStack(alignment: .center, spacing: Theme.Spacing.l) {
                    ProgressRing(progress: progress, tint: Theme.sleep, lineWidth: 10, diameter: 104) {
                        Text(SleepFormat.compactDuration(seconds))
                            .font(Theme.figure(.headline))
                            .contentTransition(.numericText())
                    }
                    .accessibilityHidden(true)

                    VStack(alignment: .leading, spacing: Theme.Spacing.s) {
                        Text(SleepFormat.duration(seconds))
                            .font(Theme.figure(.title2))
                            .contentTransition(.numericText())
                        Text(SleepFormat.range(bedtime: night.bedtime, wakeTime: night.wakeTime))
                            .font(.subheadline)
                            .monospacedDigit()
                            .foregroundStyle(.secondary)
                        Text(SleepFormat.stars(night.quality))
                            .font(.subheadline)
                            .foregroundStyle(Theme.sleep)
                            .accessibilityLabel(SleepFormat.qualityLabel(night.quality))
                        Text(awakeningsText)
                            .font(.caption)
                            .foregroundStyle(.secondary)
                    }
                }

                Text("Objetivo \(SleepFormat.hours(goalHours)) · \(progress.formatted(.percent.precision(.fractionLength(0)))) cumplido")
                    .font(.caption)
                    .foregroundStyle(.secondary)
            }
        }
        .accessibilityElement(children: .combine)
    }

    private var title: String {
        isToday ? "Anoche" : "Última noche · \(Fmt.shortDate(night.nightOf))"
    }

    private var awakeningsText: String {
        night.awakenings == 1 ? "1 despertar" : "\(night.awakenings) despertares"
    }
}

#Preview {
    SleepLastNightCard(
        night: SleepSession(
            bedtime: .now.addingTimeInterval(-8.5 * 3600),
            wakeTime: .now.addingTimeInterval(-0.5 * 3600),
            quality: 4,
            awakenings: 1
        ),
        goalHours: 8,
        isToday: true
    )
    .padding()
}
