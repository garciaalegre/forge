import CoreLocation
import MapKit
import SwiftUI

/// Grabación en curso: mapa que sigue al usuario, métricas grandes y controles de pausa y fin.
struct CardioLiveView: View {
    @Bindable var session: CardioRecordingSession

    @State private var camera: MapCameraPosition = .userLocation(followsHeading: false, fallback: .automatic)

    /// Un trazo por tramo continuo: tras una pausa no se une el último punto anterior con el primero posterior.
    private var routeSegments: [[CLLocationCoordinate2D]] {
        CardioMath.routeSegments(session.tracker.points)
            .filter { $0.count > 1 }
            .map { segment in segment.map { CLLocationCoordinate2D(latitude: $0.latitude, longitude: $0.longitude) } }
    }

    var body: some View {
        VStack(spacing: 0) {
            map
                .frame(maxWidth: .infinity, maxHeight: .infinity)

            metricsPanel
        }
        .navigationTitle(session.kind.title)
        .navigationBarTitleDisplayMode(.inline)
        .toolbar {
            ToolbarItem(placement: .topBarTrailing) {
                Label(session.isPaused ? "Pausada" : "Grabando", systemImage: session.isPaused ? "pause.circle.fill" : "record.circle")
                    .font(.subheadline.weight(.semibold))
                    .foregroundStyle(session.isPaused ? Color.orange : Color.red)
                    .labelStyle(.titleAndIcon)
            }
        }
    }

    private var map: some View {
        Map(position: $camera) {
            UserAnnotation()
            ForEach(Array(routeSegments.enumerated()), id: \.offset) { _, coordinates in
                MapPolyline(coordinates: coordinates)
                    .stroke(Theme.cardio, style: StrokeStyle(lineWidth: 5, lineCap: .round, lineJoin: .round))
            }
        }
        .mapStyle(.standard(elevation: .flat))
        .mapControls {
            MapUserLocationButton()
            MapScaleView()
        }
    }

    private var metricsPanel: some View {
        let average = CardioFormat.paceOrSpeed(kind: session.kind, distanceMeters: session.distanceMeters, durationSeconds: session.elapsedSeconds)
        let current = currentReadout

        return VStack(spacing: Theme.Spacing.m) {
            if let message = session.errorMessage {
                Text(message)
                    .font(.footnote)
                    .foregroundStyle(.red)
                    .multilineTextAlignment(.center)
            }

            VStack(spacing: Theme.Spacing.xs) {
                Text("Tiempo")
                    .font(.subheadline)
                    .foregroundStyle(.secondary)
                Text(Fmt.duration(session.elapsedSeconds))
                    .font(Theme.figure(.largeTitle))
                    .monospacedDigit()
                    .contentTransition(.numericText())
            }

            HStack(alignment: .top) {
                LiveMetric(title: "Distancia", value: CardioFormat.decimal(session.distanceMeters / 1000, digits: 2), unit: "km")
                LiveMetric(title: current.title, value: current.value, unit: current.unit)
                LiveMetric(title: "Desnivel", value: "\(Int(session.elevationGainMeters.rounded()))", unit: "m")
            }

            HStack(alignment: .top) {
                LiveMetric(title: CardioFormat.averageTitle(for: session.kind), value: average.value, unit: average.unit, compact: true)
                LiveMetric(title: "Kcal", value: "\(Int(session.estimatedKcal.rounded()))", unit: "kcal", compact: true)
            }

            HStack(spacing: Theme.Spacing.m) {
                Button {
                    session.togglePause()
                } label: {
                    Image(systemName: session.isPaused ? "play.fill" : "pause.fill")
                        .font(.title2)
                        .foregroundStyle(.white)
                        .frame(width: 60, height: 60)
                        .background(Theme.cardio, in: Circle())
                }
                .accessibilityLabel(session.isPaused ? "Reanudar" : "Pausar")
                .sensoryFeedback(.impact, trigger: session.isPaused)

                CardioHoldToEndButton {
                    session.finish()
                }
            }
        }
        .padding(Theme.Spacing.m)
        .frame(maxWidth: .infinity)
        .background {
            // Solo el fondo llega hasta el borde inferior; el contenido respeta el área segura.
            UnevenRoundedRectangle(topLeadingRadius: Theme.Radius.card, topTrailingRadius: Theme.Radius.card, style: .continuous)
                .fill(Theme.surface)
                .ignoresSafeArea(edges: .bottom)
        }
    }

    /// Lectura instantánea: ritmo de los últimos segundos (min/km), o velocidad en bici (km/h).
    private var currentReadout: (title: String, value: String, unit: String) {
        let pace = session.currentPaceSecondsPerKm
        if session.kind == .cycle {
            let kmh = pace > 0 ? 3600 / pace : 0
            return ("Velocidad", kmh > 0 ? CardioFormat.decimal(kmh) : "—", "km/h")
        }
        return ("Ritmo", CardioFormat.paceValue(pace), "/km")
    }
}

/// Métrica de la grabación en vivo. La versión compacta es para la segunda fila.
private struct LiveMetric: View {
    let title: String
    let value: String
    let unit: String
    var compact = false

    var body: some View {
        VStack(spacing: Theme.Spacing.xs) {
            Text(title)
                .font(.caption.weight(.medium))
                .foregroundStyle(.secondary)
                .lineLimit(1)
            Text(value)
                .font(compact ? Theme.figure(.title3) : Theme.figure(.title))
                .monospacedDigit()
                .lineLimit(1)
                .minimumScaleFactor(0.6)
                .contentTransition(.numericText())
            Text(unit)
                .font(.caption)
                .foregroundStyle(.secondary)
        }
        .frame(maxWidth: .infinity)
        .accessibilityElement(children: .combine)
    }
}

#Preview {
    NavigationStack {
        CardioLiveView(session: CardioRecordingSession())
    }
}
