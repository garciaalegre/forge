import SwiftData
import SwiftUI

@main
struct ForgeApp: App {
    private let modelContainer: ModelContainer
    @State private var services = AppServices()
    @State private var startupError: String?

    init() {
        do {
            modelContainer = try AppContainer.makeModelContainer()
        } catch {
            // Sin base de datos la app no puede funcionar: fallo fatal y explícito.
            fatalError("No se pudo abrir la base de datos de Forge: \(error)")
        }
    }

    var body: some Scene {
        WindowGroup {
            RootView()
                .environment(services)
                .modelContainer(modelContainer)
                .task { prepareData() }
                .alert(
                    "No se pudo preparar Forge",
                    isPresented: Binding(
                        get: { startupError != nil },
                        set: { if !$0 { startupError = nil } }
                    )
                ) {
                    Button("Aceptar", role: .cancel) {}
                } message: {
                    Text(startupError ?? "")
                }
        }
    }

    @MainActor
    private func prepareData() {
        do {
            try AppContainer.seedIfNeeded(in: modelContainer.mainContext)
            #if DEBUG
            // `-seedSampleData YES` fills an empty store with demo data (simulator smoke tests).
            let context = modelContainer.mainContext
            if UserDefaults.standard.bool(forKey: "seedSampleData"),
               try context.fetchCount(FetchDescriptor<FoodEntry>()) == 0 {
                try SampleDataGenerator.populate(context)
            }
            #endif
        } catch {
            startupError = error.localizedDescription
        }
    }
}
