import SwiftUI
import SwiftData

/// Detalle de un entreno terminado: todas sus series y la opción de repetirlo.
struct SessionDetailView: View {
    @Environment(\.modelContext) private var context
    @Environment(GymRouter.self) private var router
    let session: WorkoutSession
    @State private var errorMessage: String?

    private var completedSets: Int {
        session.exercises.flatMap(\.sets).filter(\.isCompleted).count
    }

    var body: some View {
        List {
            Section {
                LabeledContent("Fecha", value: session.startedAt.formatted(date: .abbreviated, time: .shortened))
                LabeledContent("Duración", value: Fmt.duration(session.duration))
                LabeledContent("Volumen", value: Fmt.weight(session.totalVolumeKg))
                LabeledContent("Series", value: "\(completedSets)")
            }

            if !session.notes.isEmpty {
                Section("Notas") {
                    Text(session.notes)
                }
            }

            ForEach(session.sortedExercises, id: \.id) { entry in
                Section(entry.exercise?.name ?? "Ejercicio eliminado") {
                    let sets = entry.sortedSets.filter(\.isCompleted)
                    ForEach(Array(sets.enumerated()), id: \.element.id) { index, workoutSet in
                        SetSummaryRow(number: index + 1, workoutSet: workoutSet)
                    }
                }
            }

            Section {
                Button("Repetir entrenamiento", systemImage: "arrow.clockwise", action: repeatWorkout)
            }
        }
        .listStyle(.insetGrouped)
        .navigationTitle(session.name)
        .navigationBarTitleDisplayMode(.inline)
        .gymErrorAlert($errorMessage)
    }

    private func repeatWorkout() {
        do {
            if let open = try GymSessions.unfinishedSession(in: context) {
                router.open(open)
                return
            }
            let copy = try GymSessions.repeatSession(session, in: context)
            router.open(copy)
        } catch {
            errorMessage = error.localizedDescription
        }
    }
}

/// Una serie completada: número, peso × repeticiones, tipo y RPE.
private struct SetSummaryRow: View {
    let number: Int
    let workoutSet: WorkoutSet

    var body: some View {
        HStack {
            Text("\(number)")
                .font(.subheadline.monospacedDigit())
                .foregroundStyle(.secondary)
                .frame(width: 28, alignment: .leading)
            Text(GymMath.setLabel(weightKg: workoutSet.weightKg, reps: workoutSet.reps))
                .font(.body.monospacedDigit())
            Spacer()
            if workoutSet.kind != .normal {
                Text(workoutSet.kind.title)
                    .font(.caption)
                    .foregroundStyle(.secondary)
            }
            if let rpe = workoutSet.rpe {
                Text("RPE \(GymMath.formatNumber(rpe))")
                    .font(.caption)
                    .foregroundStyle(.secondary)
            }
        }
    }
}

#Preview {
    NavigationStack {
        SessionDetailView(session: (try? PreviewData.container.mainContext.fetch(FetchDescriptor<WorkoutSession>()))?.first ?? WorkoutSession(name: "Empuje"))
    }
    .environment(GymRouter())
    .modelContainer(PreviewData.container)
}
