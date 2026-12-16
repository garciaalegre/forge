import ActivityKit
import Foundation

/// Contrato de la Live Activity del entreno. Lo compilan a la vez la app y la extensión de widgets.
nonisolated struct WorkoutActivityAttributes: ActivityAttributes {
    /// Datos fijos durante toda la actividad.
    var workoutName: String
    var startedAt: Date

    /// Datos que cambian: serie actual, descanso y progreso.
    nonisolated struct ContentState: Codable, Hashable {
        /// Ejercicio de la serie actual (la que toca hacer a continuación).
        var exerciseName: String
        /// "Serie 2 de 4".
        var setLabel: String
        /// "80 kg × 8", o "Sin objetivo".
        var targetLabel: String
        var completedSets: Int
        var totalSets: Int
        /// Fin del descanso en curso, o nil si no hay descanso.
        var restEndsAt: Date?
        /// Duración total del descanso (con ajustes), para la barra de progreso.
        var restTotalSeconds: Double
        /// "Press de banca · Serie 3 de 4 · 80 kg × 8", o nil si ya no quedan series.
        var nextUpLabel: String?
        var isFinishedAllSets: Bool
    }
}

/// Acciones que los botones de la Live Activity piden a la app.
enum LiveActivityAction: Sendable {
    case completeCurrentSet
    case skipRest
}

/// Puente entre los App Intents y el controlador de la app. Los `LiveActivityIntent` se ejecutan
/// en el proceso de la app, así que la app registra el manejador al arrancar. En la extensión queda nil.
enum LiveActivityActions {
    @MainActor static var handler: (@MainActor (LiveActivityAction) async -> Void)?

    @MainActor static func send(_ action: LiveActivityAction) async {
        await handler?(action)
    }
}
