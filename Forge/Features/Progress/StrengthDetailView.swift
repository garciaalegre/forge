import Charts
import SwiftData
import SwiftUI

/// Fuerza: evolución del 1RM estimado por sesión para un ejercicio y mejores series.
struct StrengthDetailView: View {
    @Query(sort: \WorkoutSession.startedAt) private var sessions: [WorkoutSession]

    @State private var selectedID: UUID?

    private var histories: [ExerciseHistory] {
        ProgressMath.strengthHistories(sessions: sessions)
    }

    private var selected: ExerciseHistory? {
        histories.first { $0.id == selectedID } ?? histories.first
    }

    var body: some View {
        Group {
            if histories.isEmpty {
                EmptyStateView(
                    title: "Sin historial de fuerza",
                    symbol: "dumbbell.fill",
                    message: "Termina entrenos con series completadas para ver tu evolución."
                )
            } else {
                ScrollView {
                    VStack(spacing: Theme.Spacing.l) {
                        if let selected {
                            exerciseCard(selected)
                        }
                        topLifts
                    }
                    .padding(Theme.Spacing.m)
                }
            }
        }
        .navigationTitle("Fuerza")
        .navigationBarTitleDisplayMode(.inline)
    }

    private func exerciseCard(_ history: ExerciseHistory) -> some View {
        Card {
            VStack(alignment: .leading, spacing: Theme.Spacing.m) {
                HStack {
                    Text("Ejercicio")
                        .font(.subheadline)
                        .foregroundStyle(.secondary)
                    Spacer()
                    Picker("Ejercicio", selection: Binding(get: { history.id as UUID? }, set: { selectedID = $0 })) {
                        ForEach(histories) { option in
                            Text(option.name).tag(option.id as UUID?)
                        }
                    }
                    .pickerStyle(.menu)
                }

                VStack(alignment: .leading, spacing: Theme.Spacing.xs) {
                    Text("1RM estimado máximo")
                        .font(.caption)
                        .foregroundStyle(.secondary)
                    Text(Fmt.weight(history.bestOneRepMaxKg))
                        .font(Theme.figure(.title))
                        .contentTransition(.numericText())
                    Text("Mejor serie: \(Fmt.weight(history.bestWeightKg)) × \(history.bestReps) · \(Fmt.shortDate(history.bestDate))")
                        .font(.caption)
                        .foregroundStyle(.secondary)
                }

                Chart(history.points) { point in
                    LineMark(
                        x: .value("Fecha", point.date),
                        y: .value("1RM", point.oneRepMaxKg)
                    )
                    .foregroundStyle(Theme.gym)
                    .interpolationMethod(.monotone)
                    PointMark(
                        x: .value("Fecha", point.date),
                        y: .value("1RM", point.oneRepMaxKg)
                    )
                    .foregroundStyle(Theme.gym)
                }
                .chartYScale(domain: .automatic(includesZero: false))
                .chartXAxis {
                    AxisMarks(values: .automatic(desiredCount: 4)) {
                        AxisGridLine()
                        AxisValueLabel(format: .dateTime.day().month(.abbreviated))
                    }
                }
                .frame(height: 200)
                .animation(.smooth(duration: 0.4), value: history.id)
            }
        }
    }

    private var topLifts: some View {
        VStack(alignment: .leading, spacing: Theme.Spacing.s) {
            SectionHeader("Mejores levantamientos")
            Card {
                VStack(spacing: 0) {
                    ForEach(Array(histories.prefix(8).enumerated()), id: \.element.id) { index, history in
                        HStack(spacing: Theme.Spacing.m) {
                            Text("\(index + 1)")
                                .font(.subheadline.weight(.bold))
                                .foregroundStyle(Theme.gym)
                                .frame(width: 22)
                            VStack(alignment: .leading, spacing: 2) {
                                Text(history.name)
                                    .font(.subheadline.weight(.semibold))
                                    .lineLimit(1)
                                Text("\(Fmt.weight(history.bestWeightKg)) × \(history.bestReps)")
                                    .font(.caption)
                                    .foregroundStyle(.secondary)
                            }
                            Spacer()
                            Text(Fmt.weight(history.bestOneRepMaxKg))
                                .font(Theme.figure(.subheadline))
                        }
                        .padding(.vertical, Theme.Spacing.s)
                        if index < min(histories.count, 8) - 1 {
                            Divider()
                        }
                    }
                }
            }
        }
    }
}

#Preview {
    NavigationStack {
        StrengthDetailView()
    }
    .modelContainer(PreviewData.container)
}
