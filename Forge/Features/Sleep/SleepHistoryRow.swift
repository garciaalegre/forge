import SwiftUI

/// Fila del historial: fecha de la noche, horario, duración y calidad. Tocarla abre la edición.
struct SleepHistoryRow: View {
    let session: SleepSession

    var body: some View {
        HStack(alignment: .center, spacing: Theme.Spacing.m) {
            VStack(alignment: .leading, spacing: Theme.Spacing.xs) {
                Text(Fmt.shortDate(session.nightOf))
                    .font(.headline)
                Text(SleepFormat.range(bedtime: session.bedtime, wakeTime: session.wakeTime))
                    .font(.subheadline)
                    .monospacedDigit()
                    .foregroundStyle(.secondary)
                if session.source == .health {
                    Label(session.source.title, systemImage: session.source.symbol)
                        .font(.caption)
                        .foregroundStyle(.secondary)
                }
            }
            Spacer(minLength: Theme.Spacing.s)
            VStack(alignment: .trailing, spacing: Theme.Spacing.xs) {
                Text(SleepFormat.duration(session.durationSeconds))
                    .font(.headline)
                    .monospacedDigit()
                Text(SleepFormat.stars(session.quality))
                    .font(.caption)
                    .foregroundStyle(Theme.sleep)
                    .accessibilityLabel(SleepFormat.qualityLabel(session.quality))
            }
        }
        .contentShape(Rectangle())
        .accessibilityElement(children: .combine)
        .accessibilityHint("Abre la noche para editarla")
    }
}

#Preview {
    List {
        SleepHistoryRow(session: SleepSession(
            bedtime: .now.addingTimeInterval(-8 * 3600),
            wakeTime: .now,
            quality: 4,
            source: .health
        ))
    }
    .modelContainer(PreviewData.container)
}
