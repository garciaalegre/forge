import SwiftUI

/// Resumen al terminar un entreno: métricas, récords personales batidos y estado de Salud.
struct WorkoutSummaryView: View {
    let session: WorkoutSession
    let result: GymSessions.FinishResult
    let onDone: () -> Void

    private let columns = [
        GridItem(.flexible(), spacing: Theme.Spacing.m),
        GridItem(.flexible(), spacing: Theme.Spacing.m),
    ]

    var body: some View {
        ScrollView {
            VStack(spacing: Theme.Spacing.l) {
                header

                LazyVGrid(columns: columns, spacing: Theme.Spacing.m) {
                    StatTile(title: "Duración", value: Fmt.duration(result.durationSeconds), symbol: "clock.fill", tint: Theme.gym)
                    StatTile(title: "Volumen", value: Fmt.weight(result.volumeKg), symbol: "scalemass.fill", tint: Theme.gym)
                    StatTile(title: "Series", value: "\(result.completedSets)", symbol: "list.number", tint: Theme.gym)
                    StatTile(title: "Ejercicios", value: "\(result.exerciseCount)", symbol: "dumbbell.fill", tint: Theme.gym)
                }

                recordsCard

                healthNote

                Button("Listo", action: onDone)
                    .buttonStyle(PrimaryButton(tint: Theme.gym))
            }
            .padding(Theme.Spacing.m)
        }
        .background(Theme.background)
    }

    private var header: some View {
        VStack(spacing: Theme.Spacing.s) {
            Image(systemName: "checkmark.seal.fill")
                .font(.system(size: 56))
                .foregroundStyle(Theme.gym)
            Text("Entreno terminado")
                .font(.title.bold())
            Text(session.name)
                .font(.subheadline)
                .foregroundStyle(.secondary)
        }
        .padding(.top, Theme.Spacing.xl)
    }

    private var recordsCard: some View {
        Card {
            VStack(alignment: .leading, spacing: Theme.Spacing.m) {
                Label("Récords personales", systemImage: "medal.fill")
                    .font(.headline)
                    .foregroundStyle(Theme.gym)

                if result.records.isEmpty {
                    Text("No has batido ningún récord en esta sesión.")
                        .font(.subheadline)
                        .foregroundStyle(.secondary)
                } else {
                    ForEach(result.records.indices, id: \.self) { index in
                        let record = result.records[index]
                        VStack(alignment: .leading, spacing: 2) {
                            Text(record.title)
                                .font(.subheadline.weight(.semibold))
                            Text(record.performance.label)
                                .font(.caption)
                                .foregroundStyle(.secondary)
                        }
                    }
                }
            }
        }
    }

    @ViewBuilder
    private var healthNote: some View {
        // `.unavailable` means the Health integration is off: nothing to tell the user.
        if case .unavailable = result.health {
            EmptyView()
        } else {
            healthLabel
        }
    }

    private var healthLabel: some View {
        let message: (text: String, symbol: String) = switch result.health {
        case .saving:
            ("Guardando en Salud…", "heart")
        case .saved:
            ("Entreno guardado en Salud", "heart.fill")
        case .notConnected:
            ("Salud no conectada: actívala en Ajustes para guardar tus entrenos", "heart.slash")
        case .unavailable:
            ("Salud no está disponible en este dispositivo", "heart.slash")
        case .failed(let reason):
            ("No se pudo guardar en Salud: \(reason)", "exclamationmark.triangle")
        }
        return Label(message.text, systemImage: message.symbol)
            .font(.footnote)
            .foregroundStyle(.secondary)
            .multilineTextAlignment(.center)
    }
}

#Preview {
    WorkoutSummaryView(
        session: WorkoutSession(name: "Empuje"),
        result: GymSessions.FinishResult(
            durationSeconds: 3300,
            volumeKg: 6420,
            completedSets: 14,
            exerciseCount: 4,
            records: [],
            health: .saved
        )
    ) {}
}
