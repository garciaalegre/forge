import Foundation
import UserNotifications

/// Programa y cancela el aviso de fin de descanso. Cuándo hay que avisar lo decide WorkoutLiveController.
@MainActor
protocol RestNotificationScheduling: AnyObject {
    /// Pide permiso solo si el usuario todavía no ha decidido; iOS no vuelve a preguntar después.
    func requestAuthorizationIfNeeded() async
    func scheduleRestEnd(at date: Date, body: String)
    func cancelRestEnd()
}

/// Notificaciones locales de Forge. Funcionan con cuenta gratuita: no requieren push ni entitlements.
final class NotificationService: NSObject, RestNotificationScheduling, UNUserNotificationCenterDelegate {
    /// Identificador fijo: programar otra notificación con el mismo id la reemplaza.
    static let restEndIdentifier = "forge.rest.finished"

    private let center = UNUserNotificationCenter.current()

    /// Llamar al arrancar la app: sin delegado, iOS no muestra avisos con la app en primer plano.
    func install() {
        center.delegate = self
    }

    func requestAuthorizationIfNeeded() async {
        let settings = await center.notificationSettings()
        guard settings.authorizationStatus == .notDetermined else { return }
        do {
            _ = try await center.requestAuthorization(options: [.alert, .sound])
        } catch {
            // Sin permiso no hay avisos, pero el descanso en pantalla sigue funcionando: no hay nada más que hacer.
        }
    }

    func scheduleRestEnd(at date: Date, body: String) {
        center.removePendingNotificationRequests(withIdentifiers: [Self.restEndIdentifier])

        let content = UNMutableNotificationContent()
        content.title = "¡Descanso terminado!"
        content.body = body
        content.sound = .default
        content.interruptionLevel = .active

        let delay = max(1, date.timeIntervalSinceNow)
        let request = UNNotificationRequest(
            identifier: Self.restEndIdentifier,
            content: content,
            trigger: UNTimeIntervalNotificationTrigger(timeInterval: delay, repeats: false)
        )
        center.add(request) { _ in
            // Un aviso que no se puede programar no bloquea el entreno: el descanso sigue visible en la app.
        }
    }

    func cancelRestEnd() {
        center.removePendingNotificationRequests(withIdentifiers: [Self.restEndIdentifier])
        center.removeDeliveredNotifications(withIdentifiers: [Self.restEndIdentifier])
    }

    // MARK: UNUserNotificationCenterDelegate

    /// Con la app abierta también mostramos banner y sonido.
    nonisolated func userNotificationCenter(
        _ center: UNUserNotificationCenter,
        willPresent notification: UNNotification,
        withCompletionHandler completionHandler: @escaping (UNNotificationPresentationOptions) -> Void
    ) {
        completionHandler([.banner, .sound])
    }
}
