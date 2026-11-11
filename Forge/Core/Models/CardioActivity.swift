import Foundation
import SwiftData

enum CardioKind: String, Codable, CaseIterable, Identifiable {
    case run, walk, hike, cycle

    var id: String { rawValue }

    var title: String {
        switch self {
        case .run: "Carrera"
        case .walk: "Caminata"
        case .hike: "Senderismo"
        case .cycle: "Ciclismo"
        }
    }

    var symbol: String {
        switch self {
        case .run: "figure.run"
        case .walk: "figure.walk"
        case .hike: "figure.hiking"
        case .cycle: "bicycle"
        }
    }
}

/// Punto GPS de una ruta. Se guarda serializado (JSON) dentro de `CardioActivity.routeData`.
nonisolated struct RoutePoint: Codable, Sendable, Equatable {
    var latitude: Double
    var longitude: Double
    var altitude: Double
    var timestamp: Date
}

@Model
final class CardioActivity {
    var id: UUID = UUID()
    var kindRaw: String = CardioKind.run.rawValue
    var name: String = ""
    var startedAt: Date = Date.now
    var durationSeconds: Double = 0
    var distanceMeters: Double = 0
    var elevationGainMeters: Double = 0
    var kcal: Double = 0
    var avgHeartRate: Double?
    var notes: String = ""
    @Attribute(.externalStorage) var routeData: Data?

    var kind: CardioKind {
        get { CardioKind(rawValue: kindRaw) ?? .run }
        set { kindRaw = newValue.rawValue }
    }

    /// Ritmo medio en segundos por km. Devuelve 0 si no hay distancia.
    var paceSecondsPerKm: Double {
        distanceMeters > 0 ? durationSeconds / (distanceMeters / 1000) : 0
    }

    /// Velocidad media en km/h. Devuelve 0 si no hay duración.
    var speedKmh: Double {
        durationSeconds > 0 ? distanceMeters / durationSeconds * 3.6 : 0
    }

    /// Ruta decodificada. Una ruta corrupta no es crítica: se devuelve vacía en lugar de fallar la vista.
    var route: [RoutePoint] {
        guard let routeData else { return [] }
        return (try? JSONDecoder().decode([RoutePoint].self, from: routeData)) ?? []
    }

    func setRoute(_ points: [RoutePoint]) throws {
        routeData = points.isEmpty ? nil : try JSONEncoder().encode(points)
    }

    init(
        kind: CardioKind = .run,
        name: String = "",
        startedAt: Date = .now,
        durationSeconds: Double = 0,
        distanceMeters: Double = 0,
        elevationGainMeters: Double = 0,
        kcal: Double = 0,
        avgHeartRate: Double? = nil
    ) {
        self.kindRaw = kind.rawValue
        self.name = name
        self.startedAt = startedAt
        self.durationSeconds = durationSeconds
        self.distanceMeters = distanceMeters
        self.elevationGainMeters = elevationGainMeters
        self.kcal = kcal
        self.avgHeartRate = avgHeartRate
    }
}
