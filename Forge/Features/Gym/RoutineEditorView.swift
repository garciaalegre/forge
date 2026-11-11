import SwiftUI
import SwiftData

/// Editor de rutina. Con `routine == nil` crea un borrador que se elimina si se sale sin contenido.
struct RoutineEditorView: View {
    @Environment(\.modelContext) private var context
    let routine: Routine?
    @State private var draft: Routine?
    @State private var errorMessage: String?

    var body: some View {
        Group {
            if let current = routine ?? draft {
                RoutineEditorForm(routine: current, isDraft: routine == nil)
            } else {
                ProgressView()
            }
        }
        .onAppear(perform: createDraftIfNeeded)
        .gymErrorAlert($errorMessage)
    }

    private func createDraftIfNeeded() {
        guard routine == nil, draft == nil else { return }
        do {
            draft = try GymSessions.createRoutine(in: context)
        } catch {
            errorMessage = error.localizedDescription
        }
    }
}

/// Formulario de edición de una rutina: datos generales y lista de ejercicios.
struct RoutineEditorForm: View {
    @Environment(\.modelContext) private var context
    @Bindable var routine: Routine
    let isDraft: Bool
    @State private var isPickingExercises = false

    var body: some View {
        Form {
            Section("Rutina") {
                TextField("Nombre (p. ej. Empuje)", text: $routine.name)
                Picker("Día de la semana", selection: $routine.weekday) {
                    Text("Sin asignar").tag(Int?.none)
                    ForEach(1...7, id: \.self) { day in
                        Text(GymMath.weekdayName(day)).tag(Int?.some(day))
                    }
                }
                TextField("Notas", text: $routine.notes, axis: .vertical)
            }

            Section {
                ForEach(routine.sortedExercises, id: \.id) { item in
                    NavigationLink {
                        RoutineExerciseEditView(item: item)
                    } label: {
                        RoutineExerciseRow(item: item)
                    }
                }
                .onMove { source, destination in
                    GymMath.reorder(routine.sortedExercises, from: source, to: destination) { item, order in
                        item.order = order
                    }
                }
                .onDelete { offsets in
                    let items = routine.sortedExercises
                    for index in offsets {
                        context.delete(items[index])
                    }
                }

                Button("Añadir ejercicios", systemImage: "plus") {
                    isPickingExercises = true
                }
            } header: {
                Text("Ejercicios")
            } footer: {
                Text("Mantén pulsado para reordenar con el botón Editar.")
            }
        }
        .navigationTitle(routine.name.isEmpty ? "Nueva rutina" : routine.name)
        .toolbar {
            EditButton()
        }
        .sheet(isPresented: $isPickingExercises) {
            ExercisePickerView { exercises in
                GymSessions.addExercisesToRoutine(exercises, to: routine, in: context)
            }
        }
        .onDisappear {
            // Borrador vacío: no dejamos rutinas sin nombre ni ejercicios.
            if isDraft, !isPickingExercises,
               routine.name.trimmingCharacters(in: .whitespaces).isEmpty,
               routine.exercises.isEmpty {
                context.delete(routine)
            }
        }
    }
}

/// Fila de un ejercicio planificado: series, rango de repeticiones y descanso.
struct RoutineExerciseRow: View {
    let item: RoutineExercise

    var body: some View {
        VStack(alignment: .leading, spacing: 2) {
            Text(item.exercise?.name ?? "Ejercicio eliminado")
                .font(.body)
            Text("\(item.targetSets) × \(item.targetRepsMin)–\(item.targetRepsMax) · descanso \(Fmt.duration(item.restSeconds))")
                .font(.caption)
                .foregroundStyle(.secondary)
        }
    }
}

#Preview {
    NavigationStack {
        RoutineEditorView(routine: (try? PreviewData.container.mainContext.fetch(FetchDescriptor<Routine>()))?.first)
    }
    .modelContainer(PreviewData.container)
}
