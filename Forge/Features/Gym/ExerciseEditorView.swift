import SwiftUI
import SwiftData

/// Alta o edición de un ejercicio personalizado (`isCustom`).
struct ExerciseEditorView: View {
    @Environment(\.modelContext) private var context
    @Environment(\.dismiss) private var dismiss
    let exercise: Exercise?
    @State private var name: String
    @State private var muscle: MuscleGroup
    @State private var equipment: Equipment
    @State private var notes: String

    init(exercise: Exercise?) {
        self.exercise = exercise
        _name = State(initialValue: exercise?.name ?? "")
        _muscle = State(initialValue: exercise?.muscle ?? .fullBody)
        _equipment = State(initialValue: exercise?.equipment ?? .other)
        _notes = State(initialValue: exercise?.notes ?? "")
    }

    private var canSave: Bool {
        !name.trimmingCharacters(in: .whitespaces).isEmpty
    }

    var body: some View {
        Form {
            Section {
                TextField("Nombre", text: $name)
                Picker("Grupo muscular", selection: $muscle) {
                    ForEach(MuscleGroup.allCases) { group in
                        Text(group.title).tag(group)
                    }
                }
                Picker("Material", selection: $equipment) {
                    ForEach(Equipment.allCases) { item in
                        Text(item.title).tag(item)
                    }
                }
            }
            Section("Notas") {
                TextField("Notas (técnica, agarre, ajustes...)", text: $notes, axis: .vertical)
            }
        }
        .navigationTitle(exercise == nil ? "Nuevo ejercicio" : "Editar ejercicio")
        .navigationBarTitleDisplayMode(.inline)
        .toolbar {
            ToolbarItem(placement: .cancellationAction) {
                Button("Cancelar") { dismiss() }
            }
            ToolbarItem(placement: .confirmationAction) {
                Button("Guardar", action: save)
                    .disabled(!canSave)
            }
        }
    }

    private func save() {
        let trimmed = name.trimmingCharacters(in: .whitespaces)
        if let exercise {
            exercise.name = trimmed
            exercise.muscle = muscle
            exercise.equipment = equipment
            exercise.notes = notes
        } else {
            context.insert(Exercise(
                name: trimmed,
                muscle: muscle,
                equipment: equipment,
                isCustom: true,
                notes: notes
            ))
        }
        dismiss()
    }
}

#Preview {
    NavigationStack {
        ExerciseEditorView(exercise: nil)
    }
    .modelContainer(PreviewData.container)
}
