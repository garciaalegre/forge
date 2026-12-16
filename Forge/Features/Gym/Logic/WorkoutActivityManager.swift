import ActivityKit
import Foundation

/// Operaciones sobre la Live Activity del entreno. Detrás de un protocolo para poder testear el controlador.
@MainActor
protocol WorkoutActivityManaging: AnyObject {
    /// Se reengancha a la actividad del entreno que empezó en `startedAt`, si existe, y termina las demás.
    /// Devuelve su estado actual, o nil si no había ninguna.
    func attach(startedAt: Date) -> WorkoutActivityAttributes.ContentState?
    /// Muestra la actividad o la actualiza si ya existe.
    func show(workoutName: String, startedAt: Date, state: WorkoutActivityAttributes.ContentState) throws
    /// Termina la actividad adjunta.
    func end()
    /// Termina todas las actividades del entreno (huérfanas incluidas).
    func endAll()
    /// Waits until every queued update or end has been delivered to ActivityKit.
    func waitForPendingUpdates() async
}

/// Implementación con ActivityKit. Las actualizaciones se encadenan para que lleguen en orden.
@MainActor
final class WorkoutActivityManager: WorkoutActivityManaging {
    private var activity: Activity<WorkoutActivityAttributes>?
    private var pendingUpdate: Task<Void, Never>?

    /// Tolerancia para comparar fechas de inicio tras la codificación de las atributos.
    private static let startTolerance: TimeInterval = 1

    func attach(startedAt: Date) -> WorkoutActivityAttributes.ContentState? {
        let all = Activity<WorkoutActivityAttributes>.activities
        guard let match = all.first(where: { abs($0.attributes.startedAt.timeIntervalSince(startedAt)) < Self.startTolerance }) else {
            endAll()
            return nil
        }
        for other in all where other.id != match.id {
            finish(other)
        }
        activity = match
        return match.content.state
    }

    func show(workoutName: String, startedAt: Date, state: WorkoutActivityAttributes.ContentState) throws {
        guard ActivityAuthorizationInfo().areActivitiesEnabled else { return }
        let content = ActivityContent(state: state, staleDate: nil)

        if let current = activity, current.activityState == .active {
            push(content, to: current)
            return
        }
        activity = nil
        activity = try Activity.request(
            attributes: WorkoutActivityAttributes(workoutName: workoutName, startedAt: startedAt),
            content: content,
            pushType: nil
        )
    }

    func end() {
        if let activity {
            finish(activity)
        }
        activity = nil
    }

    func endAll() {
        for current in Activity<WorkoutActivityAttributes>.activities {
            finish(current)
        }
        activity = nil
    }

    func waitForPendingUpdates() async {
        await pendingUpdate?.value
    }

    // MARK: Auxiliares

    // Activity no es Sendable: las tareas solo pasan el id y el contenido, y la actividad se busca dentro.

    private func push(_ content: ActivityContent<WorkoutActivityAttributes.ContentState>, to current: Activity<WorkoutActivityAttributes>) {
        let id = current.id
        let previous = pendingUpdate
        pendingUpdate = Task {
            await previous?.value
            await Self.performUpdate(id: id, content: content)
        }
    }

    private func finish(_ current: Activity<WorkoutActivityAttributes>) {
        let id = current.id
        let previous = pendingUpdate
        pendingUpdate = Task {
            await previous?.value
            await Self.performEnd(id: id)
        }
    }

    nonisolated private static func performUpdate(id: String, content: ActivityContent<WorkoutActivityAttributes.ContentState>) async {
        guard let live = Activity<WorkoutActivityAttributes>.activities.first(where: { $0.id == id }) else { return }
        await live.update(content)
    }

    nonisolated private static func performEnd(id: String) async {
        guard let live = Activity<WorkoutActivityAttributes>.activities.first(where: { $0.id == id }) else { return }
        await live.end(nil, dismissalPolicy: .immediate)
    }
}
