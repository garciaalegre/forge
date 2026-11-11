import SwiftUI
import SwiftData

/// Biblioteca de ejercicios: búsqueda, filtros, alta de ejercicios personalizados y borrado de los propios.
struct ExerciseLibraryView: View {
    @Environment(\.modelContext) private var context
    @Query(sort: \Exercise.name) private var exercises: [Exercise]
    @State private var search = ""
    @State private var muscle: MuscleGroup?
    @State private var equipment: Equipment?
    @State private var isCreating = false
    @State private var exerciseToDelete: Exercise?
    @State private var isConfirmingDelete = false

    private var filtered: [Exercise] {
        GymMath.filterExercises(exercises, search: search, muscle: muscle, equipment: equipment)
    }

    var body: some View {
        List {
            Section {
                ExerciseFilterBar(muscle: $muscle, equipment: $equipment)
                    .listRowInsets(EdgeInsets())
                    .listRowBackground(Color.clear)
            }

            if filtered.isEmpty {
                EmptyStateView(
                    title: "Sin resultados",
                    symbol: "magnifyingglass",
                    message: "Prueba con otro nombre o quita los filtros."
                )
                .listRowBackground(Color.clear)
            }

            Section {
                ForEach(filtered, id: \.id) { exercise in
                    NavigationLink {
                        ExerciseDetailView(exercise: exercise)
                    } label: {
                        ExerciseRow(exercise: exercise)
                    }
                    .swipeActions {
                        if exercise.isCustom {
                            Button("Borrar", systemImage: "trash", role: .destructive) {
                                exerciseToDelete = exercise
                                isConfirmingDelete = true
                            }
                        }
                    }
                }
            }
        }
        .listStyle(.insetGrouped)
        .searchable(text: $search, prompt: "Buscar ejercicio")
        .navigationTitle("Biblioteca")
        .toolbar {
            Button("Nuevo ejercicio", systemImage: "plus") {
                isCreating = true
            }
        }
        .sheet(isPresented: $isCreating) {
            NavigationStack {
                ExerciseEditorView(exercise: nil)
            }
        }
        .confirmationDialog(
            "¿Borrar este ejercicio?",
            isPresented: $isConfirmingDelete,
            presenting: exerciseToDelete
        ) { exercise in
            Button("Borrar ejercicio", role: .destructive) {
                context.delete(exercise)
            }
        } message: { _ in
            Text("Las rutinas y entrenos antiguos que lo usan conservarán sus datos sin enlace al ejercicio.")
        }
    }
}

#Preview {
    NavigationStack {
        ExerciseLibraryView()
    }
    .modelContainer(PreviewData.container)
}
