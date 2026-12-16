import Foundation
import Observation
import SwiftData

/// Fuente de verdad del entreno en curso para la vista, las notificaciones y la Live Activity.
/// Vive en `AppServices`, así que sobrevive a cerrar la pantalla de entreno y también a los botones de la Live Activity.
@Observable
final class WorkoutLiveController {
    /// Entreno abierto (sin terminar), o nil.
    private(set) var session: WorkoutSession?
    /// Descanso en curso. La vista lo lee directamente.
    let rest: RestTimer
    /// Último error para que la vista muestre una alerta.
    var lastError: String?

    @ObservationIgnored private var context: ModelContext?
    @ObservationIgnored private let notifications: any RestNotificationScheduling
    @ObservationIgnored private let activity: any WorkoutActivityManaging

    init(
        notifications: any RestNotificationScheduling = NotificationService(),
        activity: any WorkoutActivityManaging = WorkoutActivityManager()
    ) {
        self.notifications = notifications
        self.activity = activity
        self.rest = RestTimer()
        rest.onFinish = { [weak self] in self?.refresh() }
    }

    // MARK: Ciclo de vida

    /// Registra el contexto de SwiftData, instala el puente de la Live Activity y reengancha un entreno abierto.
    func configure(context: ModelContext) {
        self.context = context
        LiveActivityActions.handler = { [weak self] action in
            await self?.handle(action)
        }
        restoreUnfinishedSession()
    }

    /// Se llama al mostrar el entreno. Es idempotente: pide permiso de avisos y asegura la Live Activity.
    func begin(_ session: WorkoutSession) {
        if self.session?.persistentModelID != session.persistentModelID {
            rest.skip()
            self.session = session
        }
        Task { await notifications.requestAuthorizationIfNeeded() }
        refresh()
    }

    /// Cierra el entreno (terminado o descartado): corta el descanso, el aviso y la Live Activity.
    /// Quien llama debe haber guardado antes los cambios de la sesión.
    func endWorkout() {
        rest.skip()
        notifications.cancelRestEnd()
        activity.end()
        session = nil
    }

    /// Sincroniza notificación y Live Activity con el estado actual. Idempotente; llamar tras cada cambio.
    func refresh() {
        guard let session, let context else {
            notifications.cancelRestEnd()
            return
        }
        do {
            let history = try GymSessions.finishedHistory(in: context)
            // Un descanso ya vencido no debe dejar un aviso pendiente.
            let restEnd = rest.endDate.flatMap { $0 > .now ? $0 : nil }
            let state = WorkoutLiveMath.contentState(
                session: session,
                history: history,
                restEndsAt: restEnd,
                restTotalSeconds: restEnd == nil ? 0 : rest.totalSeconds
            )
            if let restEnd {
                notifications.scheduleRestEnd(
                    at: restEnd,
                    body: state.nextUpLabel ?? "Ya no quedan series. Termina el entreno cuando quieras."
                )
            } else {
                notifications.cancelRestEnd()
            }
            try activity.show(workoutName: session.name, startedAt: session.startedAt, state: state)
        } catch {
            lastError = error.localizedDescription
        }
    }

    // MARK: Acciones de la vista

    /// Marca o desmarca una serie. Al completarla arranca el descanso.
    func toggleCompletion(of set: WorkoutSet, restSeconds: Double) {
        set.isCompleted.toggle()
        if set.isCompleted {
            rest.start(seconds: restSeconds)
        }
        save()
        refresh()
    }

    func skipRest() {
        rest.skip()
        refresh()
    }

    func adjustRest(by seconds: Double) {
        rest.adjust(by: seconds)
        refresh()
    }

    // MARK: Acciones de la Live Activity

    /// Completa la serie actual con los datos que tenga (o los de la vez anterior si están vacíos) y arranca el descanso.
    func completeCurrentSet() {
        guard let session, let context else { return }
        do {
            guard let placement = WorkoutLiveMath.currentPlacement(in: session) else { return }
            let history = try GymSessions.finishedHistory(in: context)
            let previous = WorkoutLiveMath.previousSet(for: placement, in: session, history: history)
            let target = WorkoutLiveMath.target(for: placement.set, previous: previous)

            placement.set.weightKg = target.weightKg
            placement.set.reps = target.reps
            placement.set.isCompleted = true
            rest.start(seconds: WorkoutLiveMath.restSeconds(for: placement.entry, in: session))
            try context.save()
        } catch {
            lastError = error.localizedDescription
        }
        refresh()
    }

    /// Entrada de los App Intents de la Live Activity.
    /// Waits for the Live Activity update before returning: iOS suspends the app as soon as the intent's
    /// `perform()` finishes, and an update still queued in a Task would never reach the Lock Screen.
    private func handle(_ action: LiveActivityAction) async {
        switch action {
        case .completeCurrentSet: completeCurrentSet()
        case .skipRest: skipRest()
        }
        await activity.waitForPendingUpdates()
    }

    // MARK: Auxiliares

    private func save() {
        guard let context else { return }
        do {
            try context.save()
        } catch {
            lastError = error.localizedDescription
        }
    }

    /// Al arrancar (o al despertar por un botón de la Live Activity) recupera el entreno abierto y su descanso.
    private func restoreUnfinishedSession() {
        guard let context else { return }
        do {
            guard let open = try GymSessions.unfinishedSession(in: context) else {
                activity.endAll()
                return
            }
            session = open
            if let existing = activity.attach(startedAt: open.startedAt),
               let end = existing.restEndsAt {
                rest.restore(endDate: end, totalSeconds: existing.restTotalSeconds)
            }
            refresh()
        } catch {
            lastError = error.localizedDescription
        }
    }
}
