import SwiftData
import SwiftUI

@main
struct ForgeApp: App {
    @State private var launch = AppLaunch()

    var body: some Scene {
        WindowGroup {
            switch launch.phase {
            case let .ready(container, services):
                ReadyAppView(container: container, services: services)
            case let .failed(message):
                StartupFailureView(message: message) {
                    launch.retry()
                }
            }
        }
    }
}

/// Contenido de la app una vez abierta la base de datos.
private struct ReadyAppView: View {
    let container: ModelContainer
    let services: AppServices

    @State private var startupError: String?
    @Environment(\.scenePhase) private var scenePhase

    var body: some View {
        RootView()
            .environment(services)
            .modelContainer(container)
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

    @MainActor
    private func prepareData() {
        do {
            try AppContainer.seedIfNeeded(in: container.mainContext)
            #if DEBUG
            // `-seedSampleData YES` fills an empty store with demo data (simulator smoke tests).
            let context = container.mainContext
            if UserDefaults.standard.bool(forKey: "seedSampleData"),
               try context.fetchCount(FetchDescriptor<FoodEntry>()) == 0 {
                try SampleDataGenerator.populate(context)
            }
            #endif
        } catch {
            Log.data.error("Startup seeding failed: \(String(describing: type(of: error)), privacy: .public)")
            startupError = error.localizedDescription
        }
    }
}
