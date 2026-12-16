import SwiftUI

/// Cabecera del entreno activo: cronómetro de sesión, volumen total y series completadas.
struct ActiveWorkoutHeader: View {
    let session: WorkoutSession
    let completedSets: Int

    var body: some View {
        TimelineView(.periodic(from: .now, by: 1)) { timeline in
            // Al terminar el entreno, la duración se congela en endedAt.
            let end = session.endedAt ?? timeline.date
            HStack(spacing: Theme.Spacing.s) {
                metric(
                    Fmt.duration(end.timeIntervalSince(session.startedAt)),
                    title: "Duración"
                )
                metric(Fmt.weight(session.totalVolumeKg), title: "Volumen")
                metric("\(completedSets)", title: "Series")
            }
        }
        .padding(.vertical, Theme.Spacing.xs)
    }

    private func metric(_ value: String, title: String) -> some View {
        VStack(spacing: 2) {
            Text(value)
                .font(Theme.figure(.title3))
                .monospacedDigit()
                .contentTransition(.numericText())
                .lineLimit(1)
                .minimumScaleFactor(0.6)
            Text(title)
                .font(.caption)
                .foregroundStyle(.secondary)
        }
        .frame(maxWidth: .infinity)
        .accessibilityElement(children: .combine)
    }
}

/// Barra inferior del descanso: cuenta atrás con ajustes de ±15 s y salto.
struct RestTimerBar: View {
    let live: WorkoutLiveController

    var body: some View {
        TimelineView(.periodic(from: .now, by: 1)) { timeline in
            HStack(spacing: Theme.Spacing.m) {
                Image(systemName: "timer")
                    .font(.title3)
                    .foregroundStyle(Theme.gym)
                VStack(alignment: .leading, spacing: 0) {
                    Text("Descanso")
                        .font(.caption)
                        .foregroundStyle(.secondary)
                    Text(Fmt.duration(live.rest.remaining(at: timeline.date)))
                        .font(Theme.figure(.title3))
                        .monospacedDigit()
                        .contentTransition(.numericText())
                }
                Spacer()
                Button("−15 s") { live.adjustRest(by: -15) }
                    .accessibilityLabel("Quitar 15 segundos")
                    .fixedSize()
                Button("+15 s") { live.adjustRest(by: 15) }
                    .accessibilityLabel("Añadir 15 segundos")
                    .fixedSize()
                Button("Saltar") { live.skipRest() }
                    .buttonStyle(.borderedProminent)
                    .tint(Theme.gym)
                    .lineLimit(1)
                    .fixedSize()
            }
            .buttonStyle(.bordered)
            .padding(Theme.Spacing.m)
            .background(.regularMaterial)
        }
    }
}

#Preview {
    VStack {
        Spacer()
        RestTimerBar(live: WorkoutLiveController())
    }
}
