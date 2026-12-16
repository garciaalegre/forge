import SwiftData
import SwiftUI
import UniformTypeIdentifiers

/// Datos: carga de ejemplo (solo DEBUG) y borrado completo con confirmación.
struct SettingsDataSection: View {
    @Environment(\.modelContext) private var context

    @State private var confirmDelete = false
    @State private var statusMessage: String?
    @State private var errorMessage: String?
    @State private var isImportPresented = false
    @State private var isExporting = false
    @State private var backup = ForgeBackupDocument(data: Data())
    @State private var backupName = ForgeExporter.suggestedFileName()

    var body: some View {
        Section {
            Button("Importar datos", systemImage: "square.and.arrow.down") {
                isImportPresented = true
            }
            Button("Exportar copia de seguridad", systemImage: "square.and.arrow.up") {
                prepareBackup()
            }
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
            Text("Importa rutinas, recetas, planes o entrenos desde JSON o CSV. La copia de seguridad guarda todo salvo las fotos. Borrar elimina entrenos, rutinas, comidas, recetas, despensa, compra, plan, cardio, pesajes, sueño y tus ejercicios personalizados. Se conservan tu perfil y la biblioteca de ejercicios incluida.")
        }
        .sheet(isPresented: $isImportPresented) {
            DataImportView()
        }
        .fileExporter(
            isPresented: $isExporting,
            document: backup,
            contentType: .json,
            defaultFilename: backupName
        ) { outcome in
            if case .failure(let error) = outcome {
                errorMessage = "No se pudo guardar la copia: \(error.localizedDescription)"
            }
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

    private func prepareBackup() {
        do {
            backup = ForgeBackupDocument(data: try ForgeExporter.backupData(in: context))
            backupName = ForgeExporter.suggestedFileName()
            isExporting = true
        } catch {
            errorMessage = "No se pudo preparar la copia: \(error.localizedDescription)"
        }
    }

    private func deleteEverything() {
        do {
            try deleteAll(WorkoutSession.self)
            try deleteAll(Routine.self)
            try deleteAll(FoodEntry.self)
            try deleteAll(Recipe.self)
            try deleteAll(CardioActivity.self)
            try deleteAll(BodyMeasurement.self)
            try deleteAll(Achievement.self)
            try deleteAll(PantryItem.self)
            try deleteAll(ShoppingItem.self)
            try deleteAll(MealPlanEntry.self)
            try deleteAll(SleepSession.self)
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
