import Foundation

/// Tramo entre dos puntos consecutivos de una ruta, válido (sin saltos de pausa).
nonisolated struct CardioSegment: Sendable, Equatable {
    var distance: Double
    var duration: Double
    var altitudeChange: Double
}

/// Parcial de un kilómetro (o del último tramo parcial).
nonisolated struct CardioSplit: Identifiable, Sendable, Equatable {
    var index: Int
    var distanceMeters: Double
    var durationSeconds: Double
    var elevationGainMeters: Double

    var id: Int { index }

    var paceSecondsPerKm: Double {
        distanceMeters > 0 ? durationSeconds / (distanceMeters / 1000) : 0
    }
}

/// Punto de la serie de ritmo: distancia acumulada y ritmo suavizado.
nonisolated struct CardioPacePoint: Identifiable, Sendable, Equatable {
    var distanceMeters: Double
    var paceSecondsPerKm: Double

    var id: Double { distanceMeters }
}

/// Punto del perfil de altitud: distancia acumulada y altitud.
nonisolated struct CardioElevationPoint: Identifiable, Sendable, Equatable {
    var distanceMeters: Double
    var altitude: Double

    var id: Double { distanceMeters }
}

/// Caja envolvente de una ruta, en grados.
nonisolated struct CardioBounds: Sendable, Equatable {
    var minLatitude: Double
    var maxLatitude: Double
    var minLongitude: Double
    var maxLongitude: Double

    var centerLatitude: Double { (minLatitude + maxLatitude) / 2 }
    var centerLongitude: Double { (minLongitude + maxLongitude) / 2 }
}

/// Funciones puras de cardio: distancias, parciales, series, calorías y nombres. Sin estado ni SwiftData.
nonisolated enum CardioMath {
    /// Hueco de tiempo entre dos puntos a partir del cual se considera pausa (sin distancia ni tiempo).
    static let maxGapSeconds: Double = 30
    /// Peso por defecto para estimar calorías cuando no hay medición corporal.
    static let defaultWeightKg: Double = 70
    /// Distancia mínima para considerar un parcial como kilómetro completo, en metros.
    static let kilometerTolerance: Double = 999.5
    /// Ventana de suavizado de la serie de ritmo, en tramos.
    static let paceWindow = 10
    /// Ventana de suavizado del perfil de altitud, en puntos.
    static let elevationWindow = 5

    // MARK: - Distancia y tramos

    /// Distancia sobre la esfera terrestre (fórmula de Haversine), en metros.
    static func distance(from a: RoutePoint, to b: RoutePoint) -> Double {
        let earthRadius = 6_371_000.0
        let lat1 = a.latitude * .pi / 180
        let lat2 = b.latitude * .pi / 180
        let dLat = (b.latitude - a.latitude) * .pi / 180
        let dLon = (b.longitude - a.longitude) * .pi / 180
        let h = sin(dLat / 2) * sin(dLat / 2) + cos(lat1) * cos(lat2) * sin(dLon / 2) * sin(dLon / 2)
        return 2 * earthRadius * asin(min(1, sqrt(h)))
    }

    /// Métricas de un par de puntos consecutivos, o nil si el par es un salto (pausa) o no tiene tiempo válido.
    static func pair(_ a: RoutePoint, _ b: RoutePoint) -> CardioSegment? {
        let duration = b.timestamp.timeIntervalSince(a.timestamp)
        guard duration > 0, duration <= maxGapSeconds else { return nil }
        return CardioSegment(
            distance: distance(from: a, to: b),
            duration: duration,
            altitudeChange: b.altitude - a.altitude
        )
    }

    /// Tramos válidos de la ruta. Los huecos largos (pausas) se descartan.
    static func segments(_ points: [RoutePoint]) -> [CardioSegment] {
        guard points.count >= 2 else { return [] }
        return zip(points, points.dropFirst()).compactMap { pair($0, $1) }
    }

    /// Distancia total de la ruta, en metros, sin contar pausas.
    static func totalDistance(_ points: [RoutePoint]) -> Double {
        segments(points).reduce(0) { $0 + $1.distance }
    }

    /// Parciales por kilómetro. El último tramo parcial solo aparece si mide al menos 100 m.
    static func splits(for points: [RoutePoint]) -> [CardioSplit] {
        let kilometer = 1000.0
        var result: [CardioSplit] = []
        var index = 1
        var accDistance = 0.0
        var accTime = 0.0
        var accElevation = 0.0

        for segment in segments(points) {
            var distance = segment.distance
            var time = segment.duration
            var elevation = segment.altitudeChange

            while distance > 0, accDistance + distance >= kilometer {
                let need = kilometer - accDistance
                let fraction = need / distance
                accTime += time * fraction
                accElevation += max(elevation * fraction, 0)
                result.append(
                    CardioSplit(index: index, distanceMeters: kilometer, durationSeconds: accTime, elevationGainMeters: accElevation)
                )
                index += 1
                accDistance = 0
                accTime = 0
                accElevation = 0
                distance -= need
                time -= time * fraction
                elevation -= elevation * fraction
            }

            accDistance += distance
            accTime += time
            accElevation += max(elevation, 0)
        }

        if accDistance >= 100 {
            result.append(
                CardioSplit(index: index, distanceMeters: accDistance, durationSeconds: accTime, elevationGainMeters: accElevation)
            )
        }
        return result
    }

    /// Mejor tiempo, en segundos, para recorrer `meters` de forma continua. Nil si la ruta es más corta.
    static func bestSegmentSeconds(_ points: [RoutePoint], meters: Double) -> Double? {
        guard meters > 0, points.count >= 2 else { return nil }
        var cumulativeDistance: [Double] = [0]
        var cumulativeTime: [Double] = [0]
        for (a, b) in zip(points, points.dropFirst()) {
            let segment = pair(a, b)
            cumulativeDistance.append(cumulativeDistance[cumulativeDistance.count - 1] + (segment?.distance ?? 0))
            cumulativeTime.append(cumulativeTime[cumulativeTime.count - 1] + (segment?.duration ?? 0))
        }

        var best: Double?
        var startIndex = 0
        for end in cumulativeDistance.indices {
            let target = cumulativeDistance[end] - meters
            guard target >= 0 else { continue }
            while startIndex + 1 <= end, cumulativeDistance[startIndex + 1] <= target {
                startIndex += 1
            }
            var startTime = cumulativeTime[startIndex]
            if startIndex + 1 <= end {
                let span = cumulativeDistance[startIndex + 1] - cumulativeDistance[startIndex]
                if span > 0 {
                    let fraction = (target - cumulativeDistance[startIndex]) / span
                    startTime += fraction * (cumulativeTime[startIndex + 1] - cumulativeTime[startIndex])
                }
            }
            let elapsed = cumulativeTime[end] - startTime
            if elapsed > 0, best == nil || elapsed < best! {
                best = elapsed
            }
        }
        return best
    }

    /// Ritmo en segundos por km. Cero si no hay distancia.
    static func paceSecondsPerKm(distanceMeters: Double, durationSeconds: Double) -> Double {
        distanceMeters > 0 ? durationSeconds / (distanceMeters / 1000) : 0
    }

    /// Ritmo de los últimos `window` segundos, para la lectura en vivo. Cero si hay menos de 10 m recorridos (ruido de GPS).
    static func recentPaceSecondsPerKm(_ points: [RoutePoint], window: Double = 30, now: Date = .now) -> Double {
        let recent = points.filter { now.timeIntervalSince($0.timestamp) <= window }
        let recentSegments = segments(recent)
        let distance = recentSegments.reduce(0) { $0 + $1.distance }
        guard distance >= 10 else { return 0 }
        let duration = recentSegments.reduce(0) { $0 + $1.duration }
        return paceSecondsPerKm(distanceMeters: distance, durationSeconds: duration)
    }

    /// Velocidad en km/h. Cero si no hay duración.
    static func speedKmh(distanceMeters: Double, durationSeconds: Double) -> Double {
        durationSeconds > 0 ? distanceMeters / durationSeconds * 3.6 : 0
    }

    /// Equivalente metabólico aproximado por tipo de actividad.
    static func met(for kind: CardioKind) -> Double {
        switch kind {
        case .run: 9.8
        case .walk: 3.8
        case .hike: 6
        case .cycle: 7.5
        }
    }

    /// Kcal estimadas = MET × peso (kg) × horas. Usa 70 kg si no hay peso válido.
    static func estimateKcal(kind: CardioKind, durationSeconds: Double, weightKg: Double?) -> Double {
        let weight = weightKg.flatMap { $0 > 0 ? $0 : nil } ?? defaultWeightKg
        return met(for: kind) * weight * max(durationSeconds, 0) / 3600
    }

    // MARK: - Nombres

    /// Nombre por defecto según tipo y hora: "Carrera matutina", "Senderismo vespertino", etc.
    static func defaultName(kind: CardioKind, date: Date, calendar: Calendar = .current) -> String {
        let hour = calendar.component(.hour, from: date)
        let noun: String
        let period: String
        switch kind {
        case .run:
            noun = "Carrera"
            period = periodAdjective(hour: hour, masculine: false)
        case .walk:
            noun = "Caminata"
            period = periodAdjective(hour: hour, masculine: false)
        case .hike:
            noun = "Senderismo"
            period = periodAdjective(hour: hour, masculine: true)
        case .cycle:
            noun = "Salida en bici"
            period = periodAdjective(hour: hour, masculine: false)
        }
        return "\(noun) \(period)"
    }

    private static func periodAdjective(hour: Int, masculine: Bool) -> String {
        switch hour {
        case 5..<12: masculine ? "matutino" : "matutina"
        case 12..<14: "de mediodía"
        case 14..<20: masculine ? "vespertino" : "vespertina"
        default: masculine ? "nocturno" : "nocturna"
        }
    }

    // MARK: - Privado

}
