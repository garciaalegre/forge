import CoreLocation
import Foundation
import Observation

/// Estado de una grabación en vivo: tipo elegido, fase de la pantalla y métricas derivadas.
/// Envuelve `LocationTracker`, que vive aquí y no es un singleton.
@Observable
final class CardioRecordingSession {
    enum Phase: Equatable {
        case setup
        case recording
        case review
    }

    private(set) var phase: Phase = .setup
    var kind: CardioKind = .run
    /// Peso corporal para estimar kcal (último BodyMeasurement). Nil usa el valor por defecto.
    var weightKg: Double?
    /// Resultado de la grabación, disponible en la fase de revisión.
    private(set) var recording: LocationRecording?

    let tracker = LocationTracker()

    var isAuthorized: Bool {
        tracker.authorization == .authorizedWhenInUse || tracker.authorization == .authorizedAlways
    }

    var isPaused: Bool {
        tracker.state == .paused
    }

    var elapsedSeconds: Double { tracker.elapsedSeconds }
    var distanceMeters: Double { tracker.distanceMeters }
    var elevationGainMeters: Double { tracker.elevationGainMeters }

    /// Ritmo medio desde el inicio (s/km). Cero si no hay distancia.
    var averagePaceSecondsPerKm: Double {
        CardioMath.paceSecondsPerKm(distanceMeters: distanceMeters, durationSeconds: elapsedSeconds)
    }

    /// Velocidad media en km/h.
    var averageSpeedKmh: Double {
        CardioMath.speedKmh(distanceMeters: distanceMeters, durationSeconds: elapsedSeconds)
    }

    /// Ritmo de los últimos 30 s (s/km). Cero si no hay movimiento suficiente.
    var currentPaceSecondsPerKm: Double {
        CardioMath.recentPaceSecondsPerKm(tracker.points)
    }

    var estimatedKcal: Double {
        CardioMath.estimateKcal(kind: kind, durationSeconds: elapsedSeconds, weightKg: weightKg)
    }

    var errorMessage: String? {
        tracker.errorMessage
    }

    /// Set when the user tapped Start before granting location: recording begins as soon as permission arrives.
    private(set) var isWaitingForAuthorization = false

    /// Starts recording, asking for location first if it was never requested.
    func requestStart() {
        if isAuthorized {
            start()
        } else if tracker.authorization == .notDetermined {
            isWaitingForAuthorization = true
            tracker.requestAuthorization()
        }
    }

    /// Call when the location authorization changes, to resume a start that was waiting for it.
    func authorizationChanged() {
        guard isWaitingForAuthorization, tracker.authorization != .notDetermined else { return }
        isWaitingForAuthorization = false
        if isAuthorized {
            start()
        }
    }

    /// Empieza a grabar. Devuelve false si falta el permiso de ubicación.
    @discardableResult
    func start() -> Bool {
        guard isAuthorized else { return false }
        tracker.start()
        guard tracker.state == .tracking else { return false }
        phase = .recording
        return true
    }

    func togglePause() {
        if isPaused {
            tracker.resume()
        } else {
            tracker.pause()
        }
    }

    /// Termina la grabación y pasa a la revisión. Si no había nada en marcha, vuelve a la configuración.
    func finish() {
        guard let result = tracker.stop() else {
            phase = .setup
            return
        }
        recording = result
        phase = .review
    }

    /// Descarta la grabación en curso o revisada y vuelve a la configuración.
    func discard() {
        if tracker.state != .idle {
            tracker.stop()
        }
        recording = nil
        phase = .setup
    }

    /// Vuelve a la configuración tras guardar.
    func reset() {
        recording = nil
        phase = .setup
    }
}
