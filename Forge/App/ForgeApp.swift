import SwiftData
import SwiftUI

@main
struct ForgeApp: App {
    private let modelContainer: ModelContainer
    @State private var services: AppServices
    @State private var startupError: String?
    @Environment(\.scenePhase) private var scenePhase

    init() {
        let container: ModelContainer
        do {
            container = try AppContainer.makeModelContainer()
        } catch {
            // Sin base de datos la app no puede funcionar: fallo fatal y explícito.
            fatalError("No se pudo abrir la base de datos de Forge: \(error)")
        }
        modelContainer = container

        let services = AppServices()
        // Avisos con la app abierta, y el entreno en curso (con su Live Activity) listo antes de cualquier botón.
        services.notifications.install()
        services.workoutLive.configure(context: container.mainContext)
        _services = State(initialValue: services)
    }

    var body: some Scene {
        WindowGroup {
            RootView()
                .environment(services)
                .modelContainer(modelContainer)
                .task { prepareData() }
                .onChange(of: scenePhase) { _, phase in
                    // Al volver a primer plano, el descanso pudo vencer con la app suspendida.
                    if phase == .active {
                        services.workoutLive.refresh()
                    }
                }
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
