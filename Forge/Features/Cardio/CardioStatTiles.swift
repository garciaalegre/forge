import SwiftUI

/// Rejilla de métricas de una actividad: distancia, tiempo, ritmo o velocidad, desnivel, kcal y FC media.
struct CardioStatTiles: View {
    let kind: CardioKind
    let distanceMeters: Double
    let durationSeconds: Double
    let elevationGainMeters: Double
    let kcal: Double
    var avgHeartRate: Double?

    private let columns = [
        GridItem(.flexible(), spacing: Theme.Spacing.m),
        GridItem(.flexible(), spacing: Theme.Spacing.m),
    ]

    var body: some View {
        let pace = CardioFormat.paceOrSpeed(kind: kind, distanceMeters: distanceMeters, durationSeconds: durationSeconds)
        LazyVGrid(columns: columns, spacing: Theme.Spacing.m) {
            StatTile(title: "Distancia", value: Fmt.distance(distanceMeters), symbol: "ruler", tint: Theme.cardio)
            StatTile(title: "Tiempo", value: Fmt.duration(durationSeconds), symbol: "stopwatch", tint: Theme.cardio)
            StatTile(title: CardioFormat.averageTitle(for: kind), value: pace.value, unit: pace.unit, symbol: "speedometer", tint: Theme.cardio)
            StatTile(title: "Desnivel", value: CardioFormat.elevation(elevationGainMeters), symbol: "mountain.2.fill", tint: Theme.cardio)
            StatTile(title: "Calorías", value: Fmt.kcal(kcal), symbol: "flame.fill", tint: Theme.gym)
            if let avgHeartRate, avgHeartRate > 0 {
                StatTile(title: "FC media", value: "\(Int(avgHeartRate.rounded()))", unit: "ppm", symbol: "heart.fill", tint: Theme.protein)
            }
        }
    }
}

#Preview {
    ScrollView {
        CardioStatTiles(kind: .run, distanceMeters: 10120, durationSeconds: 3300, elevationGainMeters: 60, kcal: 650, avgHeartRate: 152)
            .padding()
    }
}
