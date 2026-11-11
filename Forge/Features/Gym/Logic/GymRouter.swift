import Observation

/// Estado de navegación compartido de la pestaña Gimnasio: qué entreno está abierto a pantalla completa.
@Observable
final class GymRouter {
    /// Entreno que se muestra a pantalla completa, o nil si está cerrado.
    var activeSession: WorkoutSession?
    /// Entreno descartado: se borra cuando termina de cerrarse la pantalla de entreno.
    var discardedSession: WorkoutSession?

    func open(_ session: WorkoutSession) {
        activeSession = session
    }
}
