import Charts
import SwiftUI

/// Resumen de los últimos 7 días o 8 semanas con gráfica de distancia.
struct CardioWeeklySummary: View {
    let entries: [CardioEntry]

    @State private var period: Period = .days

    private enum Period: String, CaseIterable, Identifiable {
        case days = "7 días"
        case weeks = "8 semanas"

        var id: String { rawValue }

        var unit: Calendar.Component {
            switch self {
            case .days: .day
            case .weeks: .weekOfYear
            }
        }

        var count: Int {
            switch self {
            case .days: 7
            case .weeks: 8
            }
        }
    }

    private var buckets: [CardioBucket] {
        CardioStats.buckets(entries, unit: period.unit, count: period.count)
    }

    /// Totales de la semana en curso, siempre, para el encabezado.
    private var thisWeek: CardioTotals {
        CardioStats.buckets(entries, unit: .weekOfYear, count: 1).first?.totals ?? CardioTotals()
    }

    var body: some View {
        Card {
            VStack(alignment: .leading, spacing: Theme.Spacing.m) {
                Text("Esta semana")
                    .font(.title3.weight(.semibold))

                LazyVGrid(columns: [GridItem(.flexible(), spacing: Theme.Spacing.m), GridItem(.flexible(), spacing: Theme.Spacing.m)], spacing: Theme.Spacing.m) {
                    StatTile(title: "Distancia", value: Fmt.distance(thisWeek.distanceMeters), symbol: "ruler", tint: Theme.cardio)
                    StatTile(title: "Tiempo", value: Fmt.duration(thisWeek.durationSeconds), symbol: "stopwatch", tint: Theme.cardio)
                    StatTile(title: "Actividades", value: "\(thisWeek.count)", symbol: "figure.run", tint: Theme.cardio)
                    StatTile(title: "Calorías", value: Fmt.kcal(thisWeek.kcal), symbol: "flame.fill", tint: Theme.gym)
                }

                Picker("Periodo", selection: $period) {
                    ForEach(Period.allCases) { period in
                        Text(period.rawValue).tag(period)
                    }
                }
                .pickerStyle(.segmented)

                chart
            }
        }
    }

    private var chart: some View {
        Chart(buckets) { bucket in
            BarMark(
                x: .value("Periodo", bucket.start, unit: period.unit),
                y: .value("Distancia", bucket.totals.distanceMeters / 1000)
            )
            .foregroundStyle(Theme.cardio.gradient)
            .clipShape(RoundedRectangle(cornerRadius: 4, style: .continuous))
        }
        .chartYAxis {
            AxisMarks(position: .leading) { value in
                AxisGridLine()
                AxisValueLabel {
                    if let km = value.as(Double.self) {
                        Text("\(CardioFormat.decimal(km, digits: 0)) km")
                    }
                }
            }
        }
        .chartXAxis {
            AxisMarks(values: .automatic(desiredCount: period == .days ? 7 : 4)) { _ in
                AxisValueLabel(format: period == .days
                    ? Date.FormatStyle().weekday(.narrow)
                    : Date.FormatStyle().day().month(.abbreviated))
            }
        }
        .frame(height: 180)
        .accessibilityLabel("Distancia por \(period == .days ? "día" : "semana")")
        .animation(.smooth, value: period)
    }
}

#Preview {
    ScrollView {
        CardioWeeklySummary(entries: [])
            .padding()
    }
}
