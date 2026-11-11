import SwiftUI
import Charts

/// Gráficas de evolución de un ejercicio: 1RM estimado y peso máximo por sesión.
struct ExerciseChartsView: View {
    let points: [GymMath.SessionPoint]

    var body: some View {
        if points.isEmpty {
            Card {
                Text("Completa series de este ejercicio para ver su evolución.")
                    .font(.subheadline)
                    .foregroundStyle(.secondary)
                    .frame(maxWidth: .infinity, alignment: .leading)
            }
        } else {
            VStack(spacing: Theme.Spacing.m) {
                Card {
                    VStack(alignment: .leading, spacing: Theme.Spacing.s) {
                        Text("1RM estimado (kg)")
                            .font(.headline)
                        Chart(points) { point in
                            LineMark(
                                x: .value("Fecha", point.date),
                                y: .value("1RM", point.bestOneRepMax)
                            )
                            .interpolationMethod(.catmullRom)
                            .foregroundStyle(Theme.progress)
                            PointMark(
                                x: .value("Fecha", point.date),
                                y: .value("1RM", point.bestOneRepMax)
                            )
                            .foregroundStyle(Theme.progress)
                        }
                        .frame(height: 180)
                    }
                }

                Card {
                    VStack(alignment: .leading, spacing: Theme.Spacing.s) {
                        Text("Peso máximo por sesión (kg)")
                            .font(.headline)
                        Chart(points) { point in
                            BarMark(
                                x: .value("Fecha", point.date),
                                y: .value("Peso", point.maxWeightKg)
                            )
                            .foregroundStyle(Theme.gym)
                            .cornerRadius(4)
                        }
                        .frame(height: 180)
                    }
                }
            }
        }
    }
}

#Preview {
    ExerciseChartsView(points: [
        GymMath.SessionPoint(id: UUID(), date: .now.addingTimeInterval(-86_400 * 14), maxWeightKg: 80, bestOneRepMax: 93, volumeKg: 1200),
        GymMath.SessionPoint(id: UUID(), date: .now.addingTimeInterval(-86_400 * 7), maxWeightKg: 85, bestOneRepMax: 98, volumeKg: 1350),
        GymMath.SessionPoint(id: UUID(), date: .now, maxWeightKg: 90, bestOneRepMax: 104, volumeKg: 1500),
    ])
    .padding()
}
