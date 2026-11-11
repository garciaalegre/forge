import CoreLocation
import MapKit
import SwiftUI

/// Mapa con la ruta, inicio y fin marcados y el encuadre ajustado a la ruta.
struct CardioRouteMap: View {
    let points: [RoutePoint]
    var tint: Color = Theme.cardio

    var body: some View {
        if let bounds = CardioMath.bounds(points), let first = points.first, let last = points.last {
            let segments = CardioMath.routeSegments(points).filter { $0.count > 1 }
            Map(initialPosition: .region(region(for: bounds))) {
                // Un trazo por tramo continuo: las pausas no se unen con una recta.
                ForEach(Array(segments.enumerated()), id: \.offset) { _, segment in
                    MapPolyline(coordinates: segment.map { CLLocationCoordinate2D(latitude: $0.latitude, longitude: $0.longitude) })
                        .stroke(tint, style: StrokeStyle(lineWidth: 4, lineCap: .round, lineJoin: .round))
                }
                Marker("Inicio", systemImage: "play.fill", coordinate: CLLocationCoordinate2D(latitude: first.latitude, longitude: first.longitude))
                    .tint(.green)
                Marker("Fin", systemImage: "flag.checkered", coordinate: CLLocationCoordinate2D(latitude: last.latitude, longitude: last.longitude))
                    .tint(.red)
            }
            .mapStyle(.standard(elevation: .flat))
            .accessibilityLabel("Mapa de la ruta")
        } else {
            ContentUnavailableView("Sin ruta", systemImage: "map", description: Text("Esta actividad no tiene recorrido GPS."))
        }
    }

    private func region(for bounds: CardioBounds) -> MKCoordinateRegion {
        let latitudeSpan = max((bounds.maxLatitude - bounds.minLatitude) * 1.3, 0.004)
        let longitudeSpan = max((bounds.maxLongitude - bounds.minLongitude) * 1.3, 0.004)
        return MKCoordinateRegion(
            center: CLLocationCoordinate2D(latitude: bounds.centerLatitude, longitude: bounds.centerLongitude),
            span: MKCoordinateSpan(latitudeDelta: latitudeSpan, longitudeDelta: longitudeSpan)
        )
    }
}

/// Dibuja la ruta con su proporción real (corrigiendo la longitud según la latitud), ajustada al área.
nonisolated struct CardioRouteShape: Shape {
    /// Tramos continuos de la ruta (ver `CardioMath.routeSegments`). Cada tramo es un subtrazo independiente.
    let segments: [[RoutePoint]]

    func path(in rect: CGRect) -> Path {
        var path = Path()
        let points = segments.flatMap { $0 }
        guard let bounds = CardioMath.bounds(points), points.count > 1 else { return path }

        let midLatitude = bounds.centerLatitude * .pi / 180
        let width = max((bounds.maxLongitude - bounds.minLongitude) * cos(midLatitude), 1e-6)
        let height = max(bounds.maxLatitude - bounds.minLatitude, 1e-6)
        let scale = min(rect.width / width, rect.height / height)
        let offsetX = rect.minX + (rect.width - width * scale) / 2
        let offsetY = rect.minY + (rect.height - height * scale) / 2

        func project(_ point: RoutePoint) -> CGPoint {
            CGPoint(
                x: offsetX + (point.longitude - bounds.minLongitude) * cos(midLatitude) * scale,
                y: offsetY + (bounds.maxLatitude - point.latitude) * scale
            )
        }

        for segment in segments where segment.count > 1 {
            path.move(to: project(segment[0]))
            for point in segment.dropFirst() {
                path.addLine(to: project(point))
            }
        }
        return path
    }
}

/// Miniatura de la ruta para el feed: trazo y puntos de inicio y fin sobre una superficie suave.
struct CardioRouteThumbnail: View {
    let points: [RoutePoint]
    var tint: Color = Theme.cardio

    var body: some View {
        // Primero se separan los tramos (pausas) y después se simplifica cada uno.
        let segments = CardioMath.routeSegments(points).map { CardioMath.simplify($0, maxCount: 100) }
        ZStack {
            RoundedRectangle(cornerRadius: Theme.Radius.small, style: .continuous)
                .fill(tint.opacity(0.12))
            CardioRouteShape(segments: segments)
                .stroke(tint, style: StrokeStyle(lineWidth: 2.5, lineCap: .round, lineJoin: .round))
                .padding(Theme.Spacing.s)
        }
        .accessibilityHidden(true)
    }
}

#Preview {
    HStack {
        CardioRouteThumbnail(points: CardioSampleRoute.points)
            .frame(width: 96, height: 96)
        CardioRouteMap(points: CardioSampleRoute.points)
            .frame(height: 160)
    }
    .padding()
}

/// Ruta de ejemplo para previews de cardio.
enum CardioSampleRoute {
    static let points: [RoutePoint] = {
        let start = Date.now.addingTimeInterval(-1800)
        return (0..<120).map { step in
            let fraction = Double(step) / 119
            let angle = 2 * Double.pi * fraction
            return RoutePoint(
                latitude: 40.4153 + 0.004 * sin(angle),
                longitude: -3.6844 + 0.0055 * cos(angle),
                altitude: 650 + 15 * sin(angle * 2),
                timestamp: start.addingTimeInterval(1800 * fraction)
            )
        }
    }()
}
