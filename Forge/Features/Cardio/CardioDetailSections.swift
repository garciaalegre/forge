import Charts
import SwiftUI

/// Tabla de parciales por kilómetro con barra proporcional al mejor parcial.
struct CardioSplitsSection: View {
    let splits: [CardioSplit]
    let kind: CardioKind
    var bestKilometerSeconds: Double?

    private var isSpeed: Bool { kind == .cycle }

    private var fastestPace: Double {
        splits
            .filter { $0.distanceMeters >= CardioMath.kilometerTolerance && $0.paceSecondsPerKm > 0 }
            .map(\.paceSecondsPerKm)
            .min() ?? 0
    }

    var body: some View {
        Card {
            VStack(alignment: .leading, spacing: Theme.Spacing.m) {
                Text("Parciales")
                    .font(.headline)

                ForEach(splits) { split in
                    row(for: split)
                }

                if let bestKilometerSeconds {
                    Text("Mejor kilómetro seguido: \(Fmt.duration(bestKilometerSeconds))")
                        .font(.footnote)
                        .foregroundStyle(.secondary)
                }
            }
        }
    }

    private func row(for split: CardioSplit) -> some View {
        let isFull = split.distanceMeters >= CardioMath.kilometerTolerance
        let pace = split.paceSecondsPerKm
        let fraction = pace > 0 && fastestPace > 0 ? min(fastestPace / pace, 1) : 0
        let value = isSpeed
            ? (pace > 0 ? CardioFormat.decimal(3600 / pace) + " km/h" : "—")
            : CardioFormat.paceValue(pace) + " /km"

        return HStack(spacing: Theme.Spacing.s) {
            Text(isFull ? "Km \(split.index)" : Fmt.distance(split.distanceMeters))
                .font(.subheadline.weight(.medium))
                .monospacedDigit()
                .frame(width: 72, alignment: .leading)
            ProgressView(value: fraction, total: 1)
                .tint(Theme.cardio)
            Text(value)
                .font(.subheadline)
                .monospacedDigit()
                .frame(width: 92, alignment: .trailing)
        }
        .accessibilityElement(children: .combine)
    }
}

/// Gráfica de ritmo (o velocidad en bici) a lo largo de la distancia. El eje de ritmo es invertido: más rápido arriba.
struct CardioPaceChart: View {
    let series: [CardioPacePoint]
    let kind: CardioKind

    private var isSpeed: Bool { kind == .cycle }

    var body: some View {
        Card {
            VStack(alignment: .leading, spacing: Theme.Spacing.s) {
                Text(isSpeed ? "Velocidad" : "Ritmo")
                    .font(.headline)
                Chart(series) { point in
                    LineMark(
                        x: .value("Distancia", point.distanceMeters / 1000),
                        y: .value(isSpeed ? "Velocidad" : "Ritmo", value(for: point))
                    )
                    .interpolationMethod(.catmullRom)
                    .foregroundStyle(Theme.cardio)
                }
                .chartYScale(domain: .automatic(reversed: !isSpeed))
                .chartYAxis {
                    AxisMarks(position: .leading) { axisValue in
                        AxisGridLine()
                        AxisValueLabel {
                            if let number = axisValue.as(Double.self) {
                                Text(isSpeed ? "\(CardioFormat.decimal(number, digits: 0)) km/h" : CardioFormat.paceValue(number))
                            }
                        }
                    }
                }
                .chartXAxisLabel("km")
                .frame(height: 170)
                .accessibilityLabel(isSpeed ? "Gráfica de velocidad" : "Gráfica de ritmo")
            }
        }
    }

    private func value(for point: CardioPacePoint) -> Double {
        isSpeed ? 3600 / point.paceSecondsPerKm : point.paceSecondsPerKm
    }
}

/// Perfil de altitud frente a la distancia.
struct CardioElevationChart: View {
    let profile: [CardioElevationPoint]
    let minimum: Double
    let maximum: Double

    var body: some View {
        Card {
            VStack(alignment: .leading, spacing: Theme.Spacing.s) {
                Text("Altitud")
                    .font(.headline)
                Chart(profile) { point in
                    AreaMark(
                        x: .value("Distancia", point.distanceMeters / 1000),
                        yStart: .value("Base", minimum - 5),
                        yEnd: .value("Altitud", point.altitude)
                    )
                    .foregroundStyle(Theme.cardio.opacity(0.2))
                    LineMark(
                        x: .value("Distancia", point.distanceMeters / 1000),
                        y: .value("Altitud", point.altitude)
                    )
                    .interpolationMethod(.catmullRom)
                    .foregroundStyle(Theme.cardio)
                }
                .chartYScale(domain: (minimum - 5)...(maximum + 5))
                .chartXAxisLabel("km")
                .chartYAxisLabel("m")
                .frame(height: 150)
                .accessibilityLabel("Gráfica de altitud")
            }
        }
    }
}
