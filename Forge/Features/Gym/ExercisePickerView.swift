import SwiftUI
import SwiftData

/// Selección múltiple de ejercicios de la biblioteca, para añadir a una rutina o a un entreno.
struct ExercisePickerView: View {
    @Environment(\.dismiss) private var dismiss
    @Query(sort: \Exercise.name) private var exercises: [Exercise]
    @State private var search = ""
    @State private var muscle: MuscleGroup?
    @State private var equipment: Equipment?
    @State private var selected: Set<UUID> = []
    let onConfirm: ([Exercise]) -> Void

    init(onConfirm: @escaping ([Exercise]) -> Void) {
        self.onConfirm = onConfirm
    }

    private var filtered: [Exercise] {
        GymMath.filterExercises(exercises, search: search, muscle: muscle, equipment: equipment)
    }

    var body: some View {
        NavigationStack {
            List {
                Section {
                    ExerciseFilterBar(muscle: $muscle, equipment: $equipment)
                        .listRowInsets(EdgeInsets())
                        .listRowBackground(Color.clear)
                }
                Section {
                    ForEach(filtered, id: \.id) { exercise in
                        Button {
                            toggle(exercise)
                        } label: {
                            HStack {
                                ExerciseRow(exercise: exercise)
                                Spacer()
                                Image(systemName: selected.contains(exercise.id) ? "checkmark.circle.fill" : "circle")
                                    .font(.title3)
                                    .foregroundStyle(selected.contains(exercise.id) ? Theme.gym : Color.secondary)
                            }
                            .contentShape(Rectangle())
                        }
                        .buttonStyle(.plain)
                        .accessibilityAddTraits(selected.contains(exercise.id) ? .isSelected : [])
                    }
                }
            }
            .listStyle(.insetGrouped)
            .searchable(text: $search, prompt: "Buscar ejercicio")
            .navigationTitle("Añadir ejercicios")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("Cancelar") { dismiss() }
                }
                ToolbarItem(placement: .confirmationAction) {
                    Button("Añadir (\(selected.count))") {
                        onConfirm(exercises.filter { selected.contains($0.id) })
                        dismiss()
                    }
                    .disabled(selected.isEmpty)
                }
            }
        }
    }

    private func toggle(_ exercise: Exercise) {
        if selected.contains(exercise.id) {
            selected.remove(exercise.id)
        } else {
            selected.insert(exercise.id)
        }
    }
}

#Preview {
    ExercisePickerView { _ in }
        .modelContainer(PreviewData.container)
}
