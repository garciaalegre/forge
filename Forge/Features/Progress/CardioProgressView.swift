import Charts
import SwiftData
import SwiftUI

/// Cardio: distancia semanal de las últimas 12 semanas y tendencia de ritmo en carreras.
struct CardioProgressView: View {
    @Query(sort: \CardioActivity.startedAt) private var activities: [CardioActivity]

    private var weeks: [WeeklyDistance] {
        ProgressMath.weeklyDistances(cardio: activities)
    }

    private var paces: [PacePoint] {
        ProgressMath.runPaceTrend(cardio: activities)
    }

    var body: some View {
        Group {
            if activities.isEmpty {
                EmptyStateView(
                    title: "Sin actividades de cardio",
                    symbol: "figure.run",
                    message: "Las actividades que registres aparecerán aquí."
                )
            } else {
                ScrollView {
                    VStack(spacing: Theme.Spacing.l) {
                        weeklyCard
                        paceCard
                    }
                    .padding(Theme.Spacing.m)
                }
            }
        }
        .navigationTitle("Cardio")
        .navigationBarTitleDisplayMode(.inline)
    }

    private var weeklyCard: some View {
        let total = weeks.reduce(0) { $0 + $1.meters }
        let count = weeks.filter { $0.meters > 0 }.count
        return Card {
            VStack(alignment: .leading, spacing: Theme.Spacing.m) {
                SectionHeader("Distancia semanal")
                HStack(alignment: .firstTextBaseline, spacing: Theme.Spacing.xs) {
                    Text((total / 1000).formatted(.number.precision(.fractionLength(1))))
                        .font(Theme.figure(.title))
                    Text("km en 12 semanas")
                        .font(.subheadline)
                        .foregroundStyle(.secondary)
                }
                Text("\(count) de 12 semanas con actividad")
                    .font(.caption)
                    .foregroundStyle(.secondary)

                Chart(weeks) { week in
                    BarMark(
                        x: .value("Semana", week.weekStart, unit: .weekOfYear),
                        y: .value("km", week.meters / 1000)
                    )
                    .foregroundStyle(Theme.cardio.gradient)
                    .cornerRadius(4)
                }
                .chartXAxis {
                    AxisMarks(values: .stride(by: .weekOfYear, count: 2)) {
                        AxisGridLine()
                        AxisValueLabel(format: .dateTime.day().month(.abbreviated))
                    }
                }
                .chartYAxis {
                    AxisMarks(position: .leading)
                }
                .frame(height: 200)
            }
        }
    }

    private var paceCard: some View {
        Card {
            VStack(alignment: .leading, spacing: Theme.Spacing.m) {
                SectionHeader("Ritmo medio en carreras")
                if paces.isEmpty {
                    Text("Registra carreras de al menos 1 km para ver la tendencia de ritmo.")
                        .font(.subheadline)
                        .foregroundStyle(.secondary)
                } else {
                    HStack(spacing: Theme.Spacing.l) {
                        paceMetric("Último", Fmt.pace(paces.last?.secondsPerKm ?? 0))
                        paceMetric("Mejor", Fmt.pace(paces.map(\.secondsPerKm).min() ?? 0))
                    }
                    Chart(paces) { point in
                        LineMark(
                            x: .value("Fecha", point.date),
                            y: .value("Ritmo", point.secondsPerKm)
                        )
                        .foregroundStyle(Theme.cardio)
                        .interpolationMethod(.monotone)
                        PointMark(
                            x: .value("Fecha", point.date),
                            y: .value("Ritmo", point.secondsPerKm)
                        )
                        .foregroundStyle(Theme.cardio)
                    }
                    .chartYScale(domain: .automatic(includesZero: false))
                    .chartYAxis {
                        AxisMarks { value in
                            AxisGridLine()
                            AxisValueLabel {
                                if let seconds = value.as(Double.self) {
                                    Text(Fmt.pace(seconds))
                                        .font(.caption2)
                                }
                            }
                        }
                    }
                    .chartXAxis {
                        AxisMarks(values: .automatic(desiredCount: 4)) {
                            AxisValueLabel(format: .dateTime.day().month(.abbreviated))
                        }
                    }
                    .frame(height: 200)
                    Text("Un ritmo más bajo es más rápido.")
                        .font(.caption)
                        .foregroundStyle(.secondary)
                }
            }
        }
    }

    private func paceMetric(_ title: String, _ value: String) -> some View {
        VStack(alignment: .leading, spacing: Theme.Spacing.xs) {
            Text(title)
                .font(.caption)
                .foregroundStyle(.secondary)
            Text(value)
                .font(Theme.figure(.headline))
        }
    }
}

#Preview {
    NavigationStack {
        CardioProgressView()
    }
    .modelContainer(PreviewData.container)
}
