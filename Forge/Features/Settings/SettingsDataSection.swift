import SwiftData
import SwiftUI

/// Datos: carga de ejemplo (solo DEBUG) y borrado completo con confirmación.
struct SettingsDataSection: View {
    @Environment(\.modelContext) private var context

    @State private var confirmDelete = false
    @State private var statusMessage: String?
    @State private var errorMessage: String?

    var body: some View {
        Section {
            #if DEBUG
            Button("Cargar datos de ejemplo", systemImage: "wand.and.stars") {
                loadSampleData()
            }
            #endif
            Button("Borrar todos los datos", systemImage: "trash", role: .destructive) {
                confirmDelete = true
            }
            if let statusMessage {
                Text(statusMessage)
                    .font(.footnote)
                    .foregroundStyle(.secondary)
            }
        } header: {
            Text("Datos")
        } footer: {
            Text("Borrar elimina entrenos, rutinas, comidas, recetas, cardio, pesajes, logros y tus ejercicios personalizados. Se conservan tu perfil y la biblioteca de ejercicios incluida.")
        }
        .confirmationDialog(
            "¿Borrar todos los datos?",
            isPresented: $confirmDelete,
            titleVisibility: .visible
        ) {
            Button("Borrar todo", role: .destructive) {
                deleteEverything()
            }
        } message: {
            Text("Esta acción no se puede deshacer.")
        }
        .errorAlert("Datos", message: $errorMessage)
    }

    #if DEBUG
    private func loadSampleData() {
        do {
            try SampleDataGenerator.populate(context)
            statusMessage = "Datos de ejemplo cargados."
        } catch {
            errorMessage = "No se pudieron cargar los datos de ejemplo: \(error.localizedDescription)"
        }
    }
    #endif

    private func deleteEverything() {
        do {
            try deleteAll(WorkoutSession.self)
            try deleteAll(Routine.self)
            try deleteAll(FoodEntry.self)
            try deleteAll(Recipe.self)
            try deleteAll(CardioActivity.self)
            try deleteAll(BodyMeasurement.self)
            try deleteAll(Achievement.self)
            let customExercises = try context.fetch(FetchDescriptor<Exercise>(predicate: #Predicate { $0.isCustom }))
            customExercises.forEach { context.delete($0) }
            try context.save()
            statusMessage = "Datos borrados."
        } catch {
            errorMessage = "No se pudieron borrar los datos: \(error.localizedDescription)"
        }
    }

    private func deleteAll<T: PersistentModel>(_ type: T.Type) throws {
        for item in try context.fetch(FetchDescriptor<T>()) {
            context.delete(item)
        }
    }
}
