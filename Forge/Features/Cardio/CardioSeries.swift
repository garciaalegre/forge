import Foundation

/// Series para gráficas y miniaturas: ritmo suavizado, perfil de altitud, simplificación y caja envolvente.
nonisolated extension CardioMath {
    // MARK: - Series para gráficas

    /// Serie de ritmo suavizada (ventana móvil de tramos), limitada a `maxPoints` elementos.
    static func paceSeries(_ points: [RoutePoint], maxPoints: Int = 200) -> [CardioPacePoint] {
        let segments = segments(points)
        guard !segments.isEmpty else { return [] }

        var series: [CardioPacePoint] = []
        var cumulative = 0.0
        for end in segments.indices {
            cumulative += segments[end].distance
            let window = segments[max(0, end - paceWindow + 1)...end]
            let distance = window.reduce(0) { $0 + $1.distance }
            let duration = window.reduce(0) { $0 + $1.duration }
            guard distance >= 5, duration > 0 else { continue }
            series.append(CardioPacePoint(distanceMeters: cumulative, paceSecondsPerKm: duration / (distance / 1000)))
        }
        return downsample(series, maxPoints: maxPoints)
    }

    /// Perfil de altitud suavizado frente a la distancia acumulada, limitado a `maxPoints` elementos.
    static func elevationProfile(_ points: [RoutePoint], maxPoints: Int = 200) -> [CardioElevationPoint] {
        guard let first = points.first else { return [] }
        var profile = [CardioElevationPoint(distanceMeters: 0, altitude: first.altitude)]
        var cumulative = 0.0
        for (a, b) in zip(points, points.dropFirst()) {
            cumulative += pair(a, b)?.distance ?? 0
            profile.append(CardioElevationPoint(distanceMeters: cumulative, altitude: b.altitude))
        }

        let smoothed = profile.indices.map { index -> CardioElevationPoint in
            let window = profile[max(0, index - elevationWindow / 2)...min(profile.count - 1, index + elevationWindow / 2)]
            let mean = window.reduce(0) { $0 + $1.altitude } / Double(window.count)
            return CardioElevationPoint(distanceMeters: profile[index].distanceMeters, altitude: mean)
        }
        return downsample(smoothed, maxPoints: maxPoints)
    }

    /// Parte la ruta en tramos continuos. Se corta entre dos puntos consecutivos cuyo hueco de tiempo
    /// supera `maxGapSeconds` (pausa), para no unir con una recta el último punto anterior y el primero posterior.
    static func routeSegments(_ points: [RoutePoint]) -> [[RoutePoint]] {
        guard let first = points.first else { return [] }
        var segments: [[RoutePoint]] = [[first]]
        for (previous, next) in zip(points, points.dropFirst()) {
            if next.timestamp.timeIntervalSince(previous.timestamp) > maxGapSeconds {
                segments.append([next])
            } else {
                segments[segments.count - 1].append(next)
            }
        }
        return segments
    }

    /// Reduce una ruta a `maxCount` puntos repartidos uniformemente (incluye inicio y fin). Para miniaturas.
    static func simplify(_ points: [RoutePoint], maxCount: Int = 100) -> [RoutePoint] {
        guard maxCount >= 2, points.count > maxCount else { return points }
        let last = points.count - 1
        return (0..<maxCount).map { step in
            let index = Int((Double(step) * Double(last) / Double(maxCount - 1)).rounded())
            return points[index]
        }
    }

    /// Caja envolvente de la ruta. Nil si no hay puntos.
    static func bounds(_ points: [RoutePoint]) -> CardioBounds? {
        guard let first = points.first else { return nil }
        var result = CardioBounds(
            minLatitude: first.latitude,
            maxLatitude: first.latitude,
            minLongitude: first.longitude,
            maxLongitude: first.longitude
        )
        for point in points {
            result.minLatitude = min(result.minLatitude, point.latitude)
            result.maxLatitude = max(result.maxLatitude, point.latitude)
            result.minLongitude = min(result.minLongitude, point.longitude)
            result.maxLongitude = max(result.maxLongitude, point.longitude)
        }
        return result
    }

    static func downsample<T>(_ values: [T], maxPoints: Int) -> [T] {
        guard maxPoints > 0, values.count > maxPoints else { return values }
        let stride = Int((Double(values.count) / Double(maxPoints)).rounded(.up))
        return Swift.stride(from: 0, to: values.count, by: stride).map { values[$0] }
    }
}
