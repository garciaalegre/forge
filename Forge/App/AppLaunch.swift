import SwiftData

/// Arranque de la app: abre la base de datos y construye los servicios.
/// Si la base de datos no se puede abrir, deja el error para mostrarlo y permitir reintentar sin borrar nada.
@Observable
final class AppLaunch {
    enum Phase {
        case ready(container: ModelContainer, services: AppServices)
        case failed(message: String)
    }

    private(set) var phase: Phase

    init() {
        phase = Self.start()
    }

    /// Vuelve a intentar abrir la base de datos tras un fallo.
    func retry() {
        phase = Self.start()
    }

    private static func start() -> Phase {
        do {
            let container = try AppContainer.makeModelContainer()
            let services = AppServices()
            // Avisos con la app abierta, y el entreno en curso (con su Live Activity) listo antes de cualquier botón.
            services.notifications.install()
            services.workoutLive.configure(context: container.mainContext)
            return .ready(container: container, services: services)
        } catch {
            // Solo el tipo del error: el mensaje completo puede contener rutas o datos del usuario.
            Log.data.error("Could not open the data store: \(String(describing: type(of: error)), privacy: .public)")
            return .failed(message: error.localizedDescription)
        }
    }
}
