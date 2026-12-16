import SwiftUI

/// Estado de "me voy a dormir": botón para empezar, o el tiempo transcurrido desde que te acostaste.
struct SleepPendingCard: View {
    /// Hora de acostarse pendiente, o nil si no hay ninguna.
    let bedtime: Date?
    let onStart: () -> Void
    let onWake: () -> Void
    let onCancel: () -> Void

    var body: some View {
        Card {
            if let bedtime {
                TimelineView(.everyMinute) { timeline in
                    VStack(alignment: .leading, spacing: Theme.Spacing.m) {
                        Label("Durmiendo", systemImage: "moon.zzz.fill")
                            .font(.subheadline)
                            .foregroundStyle(Theme.sleep)
                        Text("Durmiendo desde las \(SleepFormat.time(bedtime)) · \(SleepFormat.duration(timeline.date.timeIntervalSince(bedtime)))")
                            .font(.title3.weight(.semibold))
                            .contentTransition(.numericText())
                        Button("Me he despertado", systemImage: "sun.max.fill", action: onWake)
                            .buttonStyle(PrimaryButton(tint: Theme.sleep))
                        Button("Cancelar sueño pendiente", role: .cancel, action: onCancel)
                            // Borderless: inside a List row, a default-style button makes the whole row trigger every button.
                            .buttonStyle(.borderless)
                            .tint(Theme.sleep)
                            .font(.subheadline)
                            .frame(maxWidth: .infinity)
                    }
                }
            } else {
                VStack(alignment: .leading, spacing: Theme.Spacing.m) {
                    Text("¿Te vas a dormir?")
                        .font(.headline)
                    Text("Pulsa al acostarte y, al levantarte, Forge completa la noche.")
                        .font(.subheadline)
                        .foregroundStyle(.secondary)
                    Button("Me voy a dormir", systemImage: "moon.fill", action: onStart)
                        .buttonStyle(PrimaryButton(tint: Theme.sleep))
                }
            }
        }
    }
}

#Preview {
    VStack {
        SleepPendingCard(bedtime: nil, onStart: {}, onWake: {}, onCancel: {})
        SleepPendingCard(bedtime: .now.addingTimeInterval(-750), onStart: {}, onWake: {}, onCancel: {})
    }
    .padding()
}
