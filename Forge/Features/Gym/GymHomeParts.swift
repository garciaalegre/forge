import SwiftUI
import SwiftData

/// Tarjeta de la rutina asignada a hoy, con botón para empezar.
struct TodayRoutineCard: View {
    let routine: Routine
    let onStart: () -> Void

    var body: some View {
        Card {
            VStack(alignment: .leading, spacing: Theme.Spacing.m) {
                Label("Rutina de hoy", systemImage: "calendar")
                    .font(.subheadline)
                    .foregroundStyle(.secondary)
                Text(routine.name.isEmpty ? "Sin nombre" : routine.name)
                    .font(.title2.weight(.bold))
                Text(GymMath.routineSummary(routine))
                    .font(.subheadline)
                    .foregroundStyle(.secondary)
                Button("Empezar", systemImage: "play.fill", action: onStart)
                    .buttonStyle(PrimaryButton(tint: Theme.gym))
                    .padding(.top, Theme.Spacing.xs)
            }
        }
    }
}

/// Fila de rutina: nombre, día asignado y resumen.
struct RoutineRow: View {
    let routine: Routine

    var body: some View {
        VStack(alignment: .leading, spacing: 2) {
            Text(routine.name.isEmpty ? "Sin nombre" : routine.name)
                .font(.body.weight(.medium))
            Text(subtitle)
                .font(.caption)
                .foregroundStyle(.secondary)
        }
    }

    private var subtitle: String {
        let day = routine.weekday.map { GymMath.weekdayName($0) } ?? "Sin día"
        return "\(day) · \(GymMath.routineSummary(routine))"
    }
}

/// Banner fijo arriba con el entreno en curso y su cronómetro. Toca para reanudar.
struct ActiveWorkoutBanner: View {
    let session: WorkoutSession
    let onResume: () -> Void

    var body: some View {
        TimelineView(.periodic(from: .now, by: 1)) { timeline in
            Button(action: onResume) {
                HStack(spacing: Theme.Spacing.m) {
                    Image(systemName: "figure.strengthtraining.traditional")
                        .font(.title3)
                        .foregroundStyle(Theme.gym)
                    VStack(alignment: .leading, spacing: 2) {
                        Text("Entrenamiento en curso")
                            .font(.headline)
                        Text(Fmt.duration(timeline.date.timeIntervalSince(session.startedAt)))
                            .font(.subheadline)
                            .monospacedDigit()
                            .foregroundStyle(.secondary)
                    }
                    Spacer()
                    Text("Reanudar")
                        .font(.subheadline.weight(.semibold))
                        .foregroundStyle(Theme.gym)
                    Image(systemName: "chevron.right")
                        .font(.caption.weight(.bold))
                        .foregroundStyle(.secondary)
                }
                .padding(Theme.Spacing.m)
                .background(.regularMaterial, in: RoundedRectangle(cornerRadius: Theme.Radius.card, style: .continuous))
            }
            .buttonStyle(.plain)
            .padding(.horizontal, Theme.Spacing.m)
            .padding(.bottom, Theme.Spacing.s)
        }
    }
}

#Preview {
    let routine = (try? PreviewData.container.mainContext.fetch(FetchDescriptor<Routine>()))?.first ?? Routine(name: "Empuje")
    return VStack(spacing: Theme.Spacing.m) {
        TodayRoutineCard(routine: routine) {}
        RoutineRow(routine: routine)
    }
    .padding()
    .modelContainer(PreviewData.container)
}
