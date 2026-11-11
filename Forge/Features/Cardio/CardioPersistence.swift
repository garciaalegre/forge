import Foundation
import HealthKit
import SwiftData

/// Datos de una actividad antes de guardarla, sea grabada con GPS o introducida a mano.
nonisolated struct CardioDraft: Sendable {
    var kind: CardioKind
    var name: String
    var notes: String = ""
    var startedAt: Date
    var durationSeconds: Double
    var distanceMeters: Double
    var elevationGainMeters: Double
    var kcal: Double
    var route: [RoutePoint] = []

    /// Borrador a partir de una grabación en vivo. Las kcal se estiman con el peso indicado.
    static func recorded(_ recording: LocationRecording, kind: CardioKind, name: String, notes: String, weightKg: Double?) -> CardioDraft {
        CardioDraft(
            kind: kind,
            name: name,
            notes: notes,
            startedAt: recording.startedAt,
            durationSeconds: recording.durationSeconds,
            distanceMeters: recording.distanceMeters,
            elevationGainMeters: recording.elevationGainMeters,
            kcal: CardioMath.estimateKcal(kind: kind, durationSeconds: recording.durationSeconds, weightKg: weightKg),
            route: recording.points
        )
    }

    /// Avisos antes de guardar: actividades muy cortas o sin distancia. Vacío si no hay nada que avisar.
    var warnings: [String] {
        var result: [String] = []
        if durationSeconds < 10 {
            result.append("La actividad dura menos de 10 segundos.")
        }
        if distanceMeters <= 0 {
            result.append("No hay distancia registrada.")
        }
        return result
    }
}

extension CardioKind {
    var healthKitActivityType: HKWorkoutActivityType {
        switch self {
        case .run: .running
        case .walk: .walking
        case .hike: .hiking
        case .cycle: .cycling
        }
    }
}

/// Guarda actividades: crea el modelo con su ruta, genera los logros y sincroniza con Salud.
@MainActor
enum CardioPersistence {
    /// Inserta la actividad y sus logros, y guarda el contexto. Lanza si SwiftData falla.
    @discardableResult
    static func save(_ draft: CardioDraft, in context: ModelContext, history: [CardioActivity]) throws -> CardioActivity {
        let activity = CardioActivity(
            kind: draft.kind,
            name: draft.name.trimmingCharacters(in: .whitespacesAndNewlines),
            startedAt: draft.startedAt,
            durationSeconds: draft.durationSeconds,
            distanceMeters: draft.distanceMeters,
            elevationGainMeters: draft.elevationGainMeters,
            kcal: draft.kcal
        )
        activity.notes = draft.notes.trimmingCharacters(in: .whitespacesAndNewlines)
        try activity.setRoute(draft.route)

        let candidate = CardioEntry(id: activity.id, startedAt: draft.startedAt, kind: draft.kind, distanceMeters: draft.distanceMeters, durationSeconds: draft.durationSeconds, kcal: draft.kcal)
        let events = CardioStats.newRecords(candidate, history: history.map(CardioEntry.init))

        context.insert(activity)
        for event in events {
            context.insert(achievement(for: event, activity: activity))
        }
        try context.save()
        return activity
    }

    /// Escribe el entreno en Salud si está autorizado. Es opcional: si falla, la actividad ya está guardada en Forge.
    static func syncHealth(of activity: CardioActivity, healthKit: HealthKitService) async {
        let start = activity.startedAt
        let end = start.addingTimeInterval(activity.durationSeconds)
        let type = activity.kind.healthKitActivityType
        let kcal = activity.kcal
        let distance = activity.distanceMeters
        // Sin pedir autorización aquí: saveWorkout solo escribe si ya está concedida.
        do {
            try await healthKit.saveWorkout(activityType: type, start: start, end: end, kcal: kcal, distanceMeters: distance)
        } catch {
            // Salud no bloquea el guardado. Sin permiso o sin datos, la actividad sigue en Forge.
        }
    }

    private static func achievement(for event: CardioRecordEvent, activity: CardioActivity) -> Achievement {
        switch event {
        case .longestRun(let meters):
            Achievement(
                date: activity.startedAt,
                kind: .longestRun,
                title: "Tirada más larga",
                detail: "\(Fmt.distance(meters)) en «\(activity.name)»",
                value: meters
            )
        case .fastestPace(let secondsPerKm):
            Achievement(
                date: activity.startedAt,
                kind: .fastestPace,
                title: "Mejor ritmo",
                detail: "\(Fmt.pace(secondsPerKm)) en «\(activity.name)»",
                value: secondsPerKm
            )
        }
    }
}
