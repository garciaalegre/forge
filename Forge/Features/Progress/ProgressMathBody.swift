import Foundation

/// Rango temporal de la gráfica de peso.
enum WeightRange: String, CaseIterable, Identifiable {
    case month1, month3, month6, year1, all

    var id: String { rawValue }

    var title: String {
        switch self {
        case .month1: "1 m"
        case .month3: "3 m"
        case .month6: "6 m"
        case .year1: "1 a"
        case .all: "Todo"
        }
    }

    /// Inicio del rango, o nil para todo el historial.
    func startDate(from now: Date, calendar: Calendar = ProgressMath.calendar) -> Date? {
        let months: Int
        switch self {
        case .month1: months = 1
        case .month3: months = 3
        case .month6: months = 6
        case .year1: months = 12
        case .all: return nil
        }
        return calendar.date(byAdding: .month, value: -months, to: now)
    }
}

struct WeightPoint: Identifiable, Equatable {
    let id: UUID
    let date: Date
    let weightKg: Double
    let movingAverageKg: Double?
}

extension ProgressMath {
    /// Serie de pesos del rango, con media móvil de 7 días. Usa todo el historial para la media de los primeros días.
    static func weightSeries(
        measurements: [BodyMeasurement],
        range: WeightRange,
        now: Date = .now,
        calendar: Calendar = ProgressMath.calendar
    ) -> [WeightPoint] {
        let sorted = measurements.sorted { $0.date < $1.date }
        let start = range.startDate(from: now, calendar: calendar)
        return sorted
            .filter { measurement in start.map { measurement.date >= $0 } ?? true }
            .map { measurement in
                WeightPoint(
                    id: measurement.id,
                    date: measurement.date,
                    weightKg: measurement.weightKg,
                    movingAverageKg: movingAverage(at: measurement.date, in: sorted, days: 7, calendar: calendar)
                )
            }
    }

    /// Media de los pesajes de los últimos `days` días naturales hasta `date` (incluido). Nil si no hay pesajes.
    static func movingAverage(
        at date: Date,
        in sorted: [BodyMeasurement],
        days: Int,
        calendar: Calendar = ProgressMath.calendar
    ) -> Double? {
        let dayStart = calendar.startOfDay(for: date)
        guard let windowStart = calendar.date(byAdding: .day, value: -(days - 1), to: dayStart) else { return nil }
        let window = sorted.filter { $0.date >= windowStart && $0.date <= date }
        guard !window.isEmpty else { return nil }
        return window.reduce(0) { $0 + $1.weightKg } / Double(window.count)
    }

    /// Variación entre el primer y el último punto del periodo. Nil con menos de dos pesajes.
    static func weightChange(_ points: [WeightPoint]) -> Double? {
        guard points.count > 1, let first = points.first, let last = points.last else { return nil }
        return last.weightKg - first.weightKg
    }

    /// Si `weightKg` alcanza el objetivo. La dirección (perder o ganar) se deduce del primer pesaje histórico.
    static func isWeightGoalReached(weightKg: Double, targetKg: Double?, firstWeightKg: Double?) -> Bool {
        guard let targetKg else { return false }
        let losing = (firstWeightKg ?? weightKg) >= targetKg
        return losing ? weightKg <= targetKg : weightKg >= targetKg
    }
}
