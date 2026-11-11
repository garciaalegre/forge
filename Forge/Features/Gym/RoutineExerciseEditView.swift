import SwiftUI
import SwiftData

/// Objetivos de un ejercicio dentro de una rutina: series, repeticiones, descanso y notas.
struct RoutineExerciseEditView: View {
    @Bindable var item: RoutineExercise

    var body: some View {
        Form {
            Section("Series") {
                Stepper("Series objetivo: \(item.targetSets)", value: $item.targetSets, in: 1...10)
                Stepper(
                    "Repeticiones mínimas: \(item.targetRepsMin)",
                    value: $item.targetRepsMin,
                    in: 1...item.targetRepsMax
                )
                Stepper(
                    "Repeticiones máximas: \(item.targetRepsMax)",
                    value: $item.targetRepsMax,
                    in: item.targetRepsMin...50
                )
            }

            Section("Descanso entre series") {
                Stepper(
                    "Descanso: \(Fmt.duration(item.restSeconds))",
                    value: $item.restSeconds,
                    in: 0...600,
                    step: 15
                )
            }

            Section("Notas") {
                TextField("Notas del ejercicio", text: $item.notes, axis: .vertical)
            }
        }
        .navigationTitle(item.exercise?.name ?? "Ejercicio")
        .navigationBarTitleDisplayMode(.inline)
    }
}

#Preview {
    NavigationStack {
        RoutineExerciseEditView(item: RoutineExercise(order: 0, targetSets: 4, targetRepsMin: 6, targetRepsMax: 8, restSeconds: 120))
    }
}
