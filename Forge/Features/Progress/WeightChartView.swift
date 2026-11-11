import Charts
import SwiftUI

/// Gráfica de peso: pesajes, media móvil de 7 días y línea de objetivo.
struct WeightChartView: View {
    let points: [WeightPoint]
    let targetKg: Double?

    var body: some View {
        VStack(alignment: .leading, spacing: Theme.Spacing.s) {
            Chart {
                ForEach(points) { point in
                    PointMark(
                        x: .value("Fecha", point.date),
                        y: .value("Peso", point.weightKg)
                    )
                    .foregroundStyle(Theme.progress.opacity(0.45))
                    .symbolSize(28)
                }
                ForEach(points) { point in
                    if let average = point.movingAverageKg {
                        LineMark(
                            x: .value("Fecha", point.date),
                            y: .value("Media 7 días", average)
                        )
                        .foregroundStyle(Theme.progress)
                        .interpolationMethod(.monotone)
                        .lineStyle(StrokeStyle(lineWidth: 2.5, lineCap: .round))
                    }
                }
                if let targetKg {
                    RuleMark(y: .value("Objetivo", targetKg))
                        .foregroundStyle(Theme.nutrition)
                        .lineStyle(StrokeStyle(lineWidth: 1.5, dash: [5, 4]))
                        .annotation(position: .top, alignment: .trailing) {
                            Text("Objetivo \(Fmt.weight(targetKg))")
                                .font(.caption2)
                                .foregroundStyle(Theme.nutrition)
                        }
                }
            }
            .chartYScale(domain: .automatic(includesZero: false))
            .chartXAxis {
                AxisMarks(values: .automatic(desiredCount: 4)) {
                    AxisGridLine()
                    AxisValueLabel(format: .dateTime.day().month(.abbreviated))
                }
            }
            .frame(height: 220)
            .animation(.smooth(duration: 0.4), value: points)

            HStack(spacing: Theme.Spacing.m) {
                legend("Pesaje", color: Theme.progress.opacity(0.45))
                legend("Media 7 días", color: Theme.progress)
            }
            .font(.caption)
            .foregroundStyle(.secondary)
        }
    }

    private func legend(_ title: String, color: Color) -> some View {
        HStack(spacing: Theme.Spacing.xs) {
            Circle().fill(color).frame(width: 8, height: 8)
            Text(title)
        }
    }
}

#Preview {
    WeightChartView(
        points: (0..<10).map { index in
            WeightPoint(
                id: UUID(),
                date: Calendar.current.date(byAdding: .day, value: -index * 7, to: .now) ?? .now,
                weightKg: 84 - Double(index) * 0.4,
                movingAverageKg: 84 - Double(index) * 0.4
            )
        },
        targetKg: 78
    )
    .padding()
}
