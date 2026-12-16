import Charts
import SwiftUI

/// Periodo de la gráfica y de las estadísticas.
enum SleepRange: Int, CaseIterable, Identifiable {
    case week = 7
    case month = 30

    var id: Int { rawValue }

    var title: String {
        "\(rawValue) días"
    }
}

/// Barras de horas dormidas por noche, con línea de objetivo.
struct SleepChartCard: View {
    let sessions: [SleepSession]
    let goalHours: Double
    @Binding var range: SleepRange

    private var nights: [SleepSession] {
        SleepMath.recentNights(sessions, days: range.rawValue)
    }

    var body: some View {
        Card {
            VStack(spacing: Theme.Spacing.m) {
                Picker("Periodo", selection: $range) {
                    ForEach(SleepRange.allCases) { option in
                        Text(option.title).tag(option)
                    }
                }
                .pickerStyle(.segmented)

                if nights.isEmpty {
                    Text("No hay noches registradas en este periodo.")
                        .font(.subheadline)
                        .foregroundStyle(.secondary)
                        .frame(maxWidth: .infinity, minHeight: 160)
                } else {
                    chart
                }
            }
        }
        .accessibilityElement(children: .contain)
        .accessibilityLabel("Gráfica de sueño de los últimos \(range.rawValue) días")
    }

    private var chart: some View {
        Chart {
            ForEach(nights) { night in
                BarMark(
                    x: .value("Día", SleepMath.nightDay(wakeTime: night.wakeTime)),
                    y: .value("Horas", night.durationSeconds / 3600)
                )
                .foregroundStyle(Theme.sleep.gradient)
                .cornerRadius(4)
            }
            RuleMark(y: .value("Objetivo", goalHours))
                .foregroundStyle(.secondary)
                .lineStyle(StrokeStyle(lineWidth: 1.5, dash: [5, 4]))
                .annotation(position: .top, alignment: .trailing) {
                    Text("Objetivo \(SleepFormat.hours(goalHours))")
                        .font(.caption2)
                        .foregroundStyle(.secondary)
                }
        }
        .chartYScale(domain: 0...max(goalHours + 1, (nights.map { $0.durationSeconds / 3600 }.max() ?? 0) + 1))
        .chartXAxis {
            if range == .week {
                AxisMarks(values: .stride(by: .day)) {
                    AxisValueLabel(format: .dateTime.weekday(.abbreviated))
                }
            } else {
                AxisMarks(values: .stride(by: .day, count: 5)) {
                    AxisGridLine()
                    AxisValueLabel(format: .dateTime.day().month(.abbreviated))
                }
            }
        }
        .frame(height: 220)
        .animation(.smooth(duration: 0.4), value: range)
    }
}

#Preview {
    @Previewable @State var range: SleepRange = .week
    let sample = (0..<7).map { index in
        SleepSession(
            bedtime: .now.addingTimeInterval(-Double(index + 1) * 86_400 - 8 * 3600),
            wakeTime: .now.addingTimeInterval(-Double(index) * 86_400 - 0.5 * 3600)
        )
    }
    SleepChartCard(sessions: sample, goalHours: 8, range: $range)
        .padding()
}
