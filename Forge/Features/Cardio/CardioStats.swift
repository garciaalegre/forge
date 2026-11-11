import Foundation

/// Copia ligera de una actividad para cálculos puros (agregados, récords, logros) sin tocar SwiftData.
nonisolated struct CardioEntry: Identifiable, Sendable, Equatable {
    var id: UUID
    var startedAt: Date
    var kind: CardioKind
    var distanceMeters: Double
    var durationSeconds: Double
    var kcal: Double

    var paceSecondsPerKm: Double {
        CardioMath.paceSecondsPerKm(distanceMeters: distanceMeters, durationSeconds: durationSeconds)
    }
}

@MainActor
extension CardioEntry {
    init(_ activity: CardioActivity) {
        self.init(
            id: activity.id,
            startedAt: activity.startedAt,
            kind: activity.kind,
            distanceMeters: activity.distanceMeters,
            durationSeconds: activity.durationSeconds,
            kcal: activity.kcal
        )
    }
}

/// Sumas de un conjunto de actividades.
nonisolated struct CardioTotals: Sendable, Equatable {
    var count: Int = 0
    var distanceMeters: Double = 0
    var durationSeconds: Double = 0
    var kcal: Double = 0
}

/// Sumas de un intervalo (día o semana) que empieza en `start`.
nonisolated struct CardioBucket: Identifiable, Sendable, Equatable {
    var start: Date
    var totals: CardioTotals

    var id: Date { start }
}

/// Logro que se genera al guardar una actividad frente al historial.
nonisolated enum CardioRecordEvent: Sendable, Equatable {
    case longestRun(meters: Double)
    case fastestPace(secondsPerKm: Double)
}

/// Mejor tiempo estimado para una distancia fija, a partir de los parciales de una actividad.
nonisolated struct CardioBestTime: Sendable, Equatable {
    var activityID: UUID
    var seconds: Double
}

/// Datos de una actividad necesarios para los récords: resumen más sus parciales.
nonisolated struct CardioRecordInput: Sendable {
    var entry: CardioEntry
    var splits: [CardioSplit]
}

/// Récords personales calculados sobre todo el historial.
nonisolated struct CardioPersonalBests: Sendable, Equatable {
    /// Actividad más larga por distancia.
    var longest: CardioEntry?
    /// Actividad con mejor ritmo medio, entre las de al menos 1 km.
    var fastest: CardioEntry?
    /// Mejor tiempo en 1, 5 y 10 km (clave: kilómetros).
    var bestTimes: [Int: CardioBestTime] = [:]
}

/// Agregados, récords y detección de logros. Funciones puras.
nonisolated enum CardioStats {
    /// Distancia mínima para que una actividad cuente para ritmo y logros.
    static let minimumPaceDistance: Double = 1000

    static func totals(_ entries: [CardioEntry]) -> CardioTotals {
        entries.reduce(into: CardioTotals()) { totals, entry in
            totals.count += 1
            totals.distanceMeters += entry.distanceMeters
            totals.durationSeconds += entry.durationSeconds
            totals.kcal += entry.kcal
        }
    }

    /// Agrupa por día o por semana (según `unit`) los últimos `count` intervalos hasta `now`, incluido el actual.
    /// Devuelve los intervalos en orden cronológico, aunque no tengan actividades.
    static func buckets(
        _ entries: [CardioEntry],
        unit: Calendar.Component,
        count: Int,
        now: Date = .now,
        calendar: Calendar = .current
    ) -> [CardioBucket] {
        guard count > 0, let currentStart = calendar.dateInterval(of: unit, for: now)?.start else { return [] }

        var grouped: [Date: [CardioEntry]] = [:]
        for entry in entries {
            guard let start = calendar.dateInterval(of: unit, for: entry.startedAt)?.start else { continue }
            grouped[start, default: []].append(entry)
        }

        return (0..<count).reversed().compactMap { offset in
            guard let start = calendar.date(byAdding: unit, value: -offset, to: currentStart) else { return nil }
            return CardioBucket(start: start, totals: totals(grouped[start] ?? []))
        }
    }

    /// Logros que consigue `candidate` frente a `history` (sin contar la propia actividad).
    /// Un logro exige que exista al menos una actividad previa con la que compararse.
    static func newRecords(_ candidate: CardioEntry, history: [CardioEntry]) -> [CardioRecordEvent] {
        var events: [CardioRecordEvent] = []

        let previousDistances = history.map(\.distanceMeters)
        if candidate.distanceMeters > 0, let bestPrevious = previousDistances.max(), candidate.distanceMeters > bestPrevious {
            events.append(.longestRun(meters: candidate.distanceMeters))
        }

        let pace = candidate.paceSecondsPerKm
        if candidate.distanceMeters >= minimumPaceDistance, pace > 0 {
            let previousPaces = history
                .filter { $0.distanceMeters >= minimumPaceDistance && $0.paceSecondsPerKm > 0 }
                .map(\.paceSecondsPerKm)
            if let bestPrevious = previousPaces.min(), pace < bestPrevious {
                events.append(.fastestPace(secondsPerKm: pace))
            }
        }
        return events
    }

    /// Récords sobre el historial completo. Los tiempos de 1, 5 y 10 km salen de bloques de kilómetros completos consecutivos.
    static func personalBests(_ inputs: [CardioRecordInput]) -> CardioPersonalBests {
        var result = CardioPersonalBests()

        result.longest = inputs.map(\.entry).max { $0.distanceMeters < $1.distanceMeters }
        result.fastest = inputs
            .map(\.entry)
            .filter { $0.distanceMeters >= minimumPaceDistance && $0.paceSecondsPerKm > 0 }
            .min { $0.paceSecondsPerKm < $1.paceSecondsPerKm }

        for kilometers in [1, 5, 10] {
            var best: CardioBestTime?
            for input in inputs {
                guard let seconds = bestBlockSeconds(input.splits, kilometers: kilometers) else { continue }
                if best == nil || seconds < best!.seconds {
                    best = CardioBestTime(activityID: input.entry.id, seconds: seconds)
                }
            }
            if let best {
                result.bestTimes[kilometers] = best
            }
        }
        return result
    }

    /// Mejor duración de `kilometers` km consecutivos completos entre los parciales. Nil si no hay bloque completo.
    static func bestBlockSeconds(_ splits: [CardioSplit], kilometers: Int) -> Double? {
        let full = splits.filter { $0.distanceMeters >= CardioMath.kilometerTolerance }
        guard kilometers > 0, full.count >= kilometers else { return nil }
        return (0...(full.count - kilometers)).map { start in
            full[start..<(start + kilometers)].reduce(0) { $0 + $1.durationSeconds }
        }.min()
    }
}
