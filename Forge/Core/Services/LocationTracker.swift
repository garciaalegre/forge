import CoreLocation
import Foundation
import Observation

enum TrackingState: String, Sendable {
    case idle, tracking, paused
}

/// Resultado de una grabación al detener el seguimiento. Lo convierte la feature de cardio en `CardioActivity`.
nonisolated struct LocationRecording: Sendable {
    var startedAt: Date
    var endedAt: Date
    var points: [RoutePoint]
    var distanceMeters: Double
    var elevationGainMeters: Double
    var durationSeconds: Double
}

/// Graba una ruta GPS con `CLLocationUpdate.liveUpdates(.fitness)`.
/// Filtra puntos con precisión horizontal mala y saltos imposibles. El tiempo excluye las pausas.
@Observable
final class LocationTracker {
    private(set) var state: TrackingState = .idle
    private(set) var points: [RoutePoint] = []
    private(set) var distanceMeters: Double = 0
    private(set) var elevationGainMeters: Double = 0
    private(set) var elapsedSeconds: Double = 0
    private(set) var currentPaceSecondsPerKm: Double = 0
    private(set) var authorization: CLAuthorizationStatus = .notDetermined
    private(set) var errorMessage: String?

    /// Precisión horizontal máxima aceptada, en metros.
    private static let maxHorizontalAccuracy: Double = 30
    /// Velocidad por encima de la que un salto se considera imposible, en m/s (108 km/h).
    private static let maxPlausibleSpeed: Double = 30
    /// Desnivel mínimo para contarlo como ganancia, en metros (filtra ruido del altímetro).
    private static let elevationThreshold: Double = 1

    @ObservationIgnored private let manager = CLLocationManager()
    @ObservationIgnored private var authorizationRelay: AuthorizationRelay?
    @ObservationIgnored private var updatesTask: Task<Void, Never>?
    @ObservationIgnored private var tickTask: Task<Void, Never>?
    @ObservationIgnored private var backgroundSession: CLBackgroundActivitySession?

    @ObservationIgnored private var startedAt: Date?
    @ObservationIgnored private var segmentStart: Date?
    @ObservationIgnored private var accumulatedSeconds: Double = 0
    @ObservationIgnored private var lastAcceptedLocation: CLLocation?
    @ObservationIgnored private var lastAltitude: Double?

    init() {
        authorization = manager.authorizationStatus
        let relay = AuthorizationRelay { [weak self] status in
            Task { @MainActor in
                self?.authorization = status
            }
        }
        authorizationRelay = relay
        manager.delegate = relay
    }

    func requestAuthorization() {
        manager.requestWhenInUseAuthorization()
    }

    func start() {
        guard state == .idle else { return }
        guard authorization == .authorizedWhenInUse || authorization == .authorizedAlways else {
            errorMessage = "Necesitas permiso de ubicación para grabar la actividad."
            return
        }
        resetRecording()
        errorMessage = nil
        startedAt = .now
        segmentStart = .now
        state = .tracking
        beginUpdates()
        beginTicking()
    }

    func pause() {
        guard state == .tracking else { return }
        accumulatedSeconds = currentElapsed()
        segmentStart = nil
        elapsedSeconds = accumulatedSeconds
        currentPaceSecondsPerKm = 0
        state = .paused
    }

    func resume() {
        guard state == .paused else { return }
        // El desplazamiento hecho durante la pausa no debe sumarse a la distancia ni al desnivel.
        lastAcceptedLocation = nil
        lastAltitude = nil
        segmentStart = .now
        state = .tracking
    }

    /// Detiene la grabación, libera los recursos y devuelve el resultado. Nil si no había nada en marcha.
    @discardableResult
    func stop() -> LocationRecording? {
        guard state != .idle, let startedAt else { return nil }
        accumulatedSeconds = currentElapsed()
        elapsedSeconds = accumulatedSeconds

        let recording = LocationRecording(
            startedAt: startedAt,
            endedAt: .now,
            points: points,
            distanceMeters: distanceMeters,
            elevationGainMeters: elevationGainMeters,
            durationSeconds: accumulatedSeconds
        )

        updatesTask?.cancel()
        tickTask?.cancel()
        backgroundSession?.invalidate()
        backgroundSession = nil
        state = .idle
        resetRecording()
        return recording
    }

    // MARK: - Privado

    private func beginUpdates() {
        backgroundSession = CLBackgroundActivitySession()
        updatesTask = Task { [weak self] in
            do {
                for try await update in CLLocationUpdate.liveUpdates(.fitness) {
                    guard let self else { return }
                    if update.authorizationDenied {
                        self.errorMessage = "Permiso de ubicación denegado. Actívalo en Ajustes."
                        self.stop()
                        return
                    }
                    if let location = update.location {
                        self.ingest(location)
                    }
                }
            } catch {
                self?.errorMessage = "No se pudo leer la ubicación: \(error.localizedDescription)"
            }
        }
    }

    private func beginTicking() {
        tickTask = Task { [weak self] in
            while true {
                do {
                    try await Task.sleep(for: .seconds(1))
                } catch {
                    return
                }
                guard let self else { return }
                self.elapsedSeconds = self.currentElapsed()
            }
        }
    }

    private func currentElapsed() -> Double {
        accumulatedSeconds + (segmentStart.map { Date.now.timeIntervalSince($0) } ?? 0)
    }

    private func ingest(_ location: CLLocation) {
        guard state == .tracking else { return }
        guard location.horizontalAccuracy >= 0, location.horizontalAccuracy <= Self.maxHorizontalAccuracy else {
            return
        }

        if location.speed > 0.5 {
            currentPaceSecondsPerKm = 1000 / location.speed
        }

        if let last = lastAcceptedLocation {
            let delta = location.distance(from: last)
            let interval = location.timestamp.timeIntervalSince(last.timestamp)
            if interval > 0, delta / interval > Self.maxPlausibleSpeed {
                return
            }
            guard delta >= 1 else { return }
            distanceMeters += delta
        }

        if location.verticalAccuracy >= 0 {
            if let lastAltitude {
                let difference = location.altitude - lastAltitude
                if abs(difference) >= Self.elevationThreshold {
                    if difference > 0 {
                        elevationGainMeters += difference
                    }
                    self.lastAltitude = location.altitude
                }
            } else {
                lastAltitude = location.altitude
            }
        }

        points.append(
            RoutePoint(
                latitude: location.coordinate.latitude,
                longitude: location.coordinate.longitude,
                altitude: location.altitude,
                timestamp: location.timestamp
            )
        )
        lastAcceptedLocation = location
    }

    private func resetRecording() {
        points = []
        distanceMeters = 0
        elevationGainMeters = 0
        elapsedSeconds = 0
        currentPaceSecondsPerKm = 0
        accumulatedSeconds = 0
        segmentStart = nil
        startedAt = nil
        lastAcceptedLocation = nil
        lastAltitude = nil
    }
}

/// Recibe los cambios de autorización de CoreLocation y los reenvía al hilo principal.
nonisolated final class AuthorizationRelay: NSObject, CLLocationManagerDelegate {
    private let onChange: @Sendable (CLAuthorizationStatus) -> Void

    init(onChange: @escaping @Sendable (CLAuthorizationStatus) -> Void) {
        self.onChange = onChange
        super.init()
    }

    func locationManagerDidChangeAuthorization(_ manager: CLLocationManager) {
        onChange(manager.authorizationStatus)
    }
}
