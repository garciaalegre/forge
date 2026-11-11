import SwiftUI
import SwiftData

/// Sección de un ejercicio del entreno activo: objetivo, notas, cabecera de columnas y series.
struct ActiveExerciseSection: View {
    @Environment(\.modelContext) private var context
    @Bindable var entry: WorkoutExercise
    let history: [WorkoutSession]
    let rest: RestTimer
    let showRPE: Bool
    let planned: RoutineExercise?

    var body: some View {
        let sets = entry.sortedSets
        let labels = setLabels(for: sets)

        Section {
            TextField("Notas del ejercicio", text: $entry.notes, axis: .vertical)
                .font(.subheadline)

            columnHeader

            ForEach(Array(sets.enumerated()), id: \.element.id) { index, workoutSet in
                ActiveSetRow(
                    workoutSet: workoutSet,
                    label: labels[index],
                    previous: previousSet(at: index),
                    showRPE: showRPE,
                    rest: rest,
                    restSeconds: planned?.restSeconds ?? 90
                )
                .swipeActions(edge: .trailing, allowsFullSwipe: true) {
                    Button("Borrar", systemImage: "trash", role: .destructive) {
                        context.delete(workoutSet)
                    }
                }
            }

            Button("Añadir serie", systemImage: "plus") {
                GymSessions.appendSet(to: entry, history: history, in: context)
            }
            .font(.subheadline.weight(.medium))
        } header: {
            header
        }
    }

    // MARK: Subvistas

    private var header: some View {
        HStack(alignment: .top) {
            VStack(alignment: .leading, spacing: 2) {
                Text(entry.exercise?.name ?? "Ejercicio eliminado")
                    .font(.headline)
                    .foregroundStyle(.primary)
                    .textCase(nil)
                if let planned {
                    Text("Objetivo \(planned.targetSets) × \(planned.targetRepsMin)–\(planned.targetRepsMax) · descanso \(Fmt.duration(planned.restSeconds))")
                        .font(.caption)
                        .foregroundStyle(.secondary)
                        .textCase(nil)
                }
            }
            Spacer()
            Menu {
                Button("Quitar ejercicio", systemImage: "trash", role: .destructive) {
                    context.delete(entry)
                }
            } label: {
                Image(systemName: "ellipsis.circle")
                    .font(.title3)
                    .accessibilityLabel("Opciones del ejercicio")
            }
        }
    }

    private var columnHeader: some View {
        HStack(spacing: Theme.Spacing.xs) {
            Text("Serie").frame(maxWidth: .infinity)
            Text("Anterior").frame(minWidth: ActiveSetRow.Columns.previousMinWidth, maxWidth: .infinity)
            Text("kg").frame(maxWidth: .infinity)
            Text("Reps").frame(maxWidth: .infinity)
            if showRPE {
                Text("RPE").frame(maxWidth: .infinity)
            }
            Image(systemName: "checkmark").frame(width: ActiveSetRow.Columns.check)
        }
        .font(.caption.weight(.medium))
        .foregroundStyle(.secondary)
        .frame(maxWidth: .infinity, alignment: .leading)
    }

    // MARK: Datos

    private func previousSet(at index: Int) -> WorkoutSet? {
        guard let exercise = entry.exercise else { return nil }
        return GymMath.previousSet(for: exercise, index: index, history: history, excluding: entry.session)
    }

    /// Números de serie: normales numeradas; W calentamiento, D drop, F al fallo.
    private func setLabels(for sets: [WorkoutSet]) -> [String] {
        var number = 0
        return sets.map { (workoutSet) -> String in
            switch workoutSet.kind {
            case .warmup: return "W"
            case .drop: return "D"
            case .failure: return "F"
            case .normal:
                number += 1
                return "\(number)"
            }
        }
    }
}
