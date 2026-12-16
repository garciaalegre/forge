import SwiftUI

/// Calendario mensual propio (lunes primero). Muestra indicadores por dominio y permite elegir un día.
struct ProgressCalendarCard: View {
    let month: Date
    let activities: [Date: DayActivity]
    let selectedDay: Date?
    let onShift: (Int) -> Void
    let onToday: () -> Void
    let onSelect: (Date) -> Void

    private let calendar = ProgressMath.calendar

    var body: some View {
        Card {
            VStack(spacing: Theme.Spacing.m) {
                header
                weekdayRow
                grid
                legend
            }
        }
    }

    private var isCurrentMonth: Bool {
        calendar.isDate(month, equalTo: .now, toGranularity: .month)
    }

    private var header: some View {
        HStack {
            Button { onShift(-1) } label: {
                Image(systemName: "chevron.left")
                    .font(.body.weight(.semibold))
            }
            .accessibilityLabel("Mes anterior")

            Spacer()

            VStack(spacing: Theme.Spacing.xs) {
                Text(ProgressFormat.monthTitle(month))
                    .font(.headline)
                    .contentTransition(.numericText())
                if !isCurrentMonth {
                    Button("Hoy", action: onToday)
                        .font(.caption.weight(.semibold))
                }
            }

            Spacer()

            Button { onShift(1) } label: {
                Image(systemName: "chevron.right")
                    .font(.body.weight(.semibold))
            }
            .accessibilityLabel("Mes siguiente")
        }
        .foregroundStyle(Theme.progress)
        .buttonStyle(.plain)
    }

    private var weekdayRow: some View {
        let symbols = calendar.veryShortStandaloneWeekdaySymbols
        return HStack(spacing: 4) {
            ForEach(0..<7, id: \.self) { index in
                Text(symbols[(index + 1) % 7])
                    .font(.caption2.weight(.semibold))
                    .foregroundStyle(.secondary)
                    .frame(maxWidth: .infinity)
            }
        }
    }

    private var grid: some View {
        let cells = ProgressMath.monthCells(for: month, calendar: calendar)
        return LazyVGrid(columns: Array(repeating: GridItem(.flexible(), spacing: 4), count: 7), spacing: 6) {
            ForEach(cells.indices, id: \.self) { index in
                if let day = cells[index] {
                    let key = calendar.startOfDay(for: day)
                    DayCell(
                        date: day,
                        activity: activities[key],
                        isToday: calendar.isDateInToday(day),
                        isSelected: selectedDay.map { calendar.isDate($0, inSameDayAs: day) } ?? false,
                        action: { onSelect(day) }
                    )
                } else {
                    Color.clear.frame(height: 48)
                }
            }
        }
    }

    private var legend: some View {
        LazyVGrid(columns: [GridItem(.adaptive(minimum: 96), spacing: Theme.Spacing.s)], alignment: .leading, spacing: Theme.Spacing.s) {
            LegendItem(title: "Entreno", color: Theme.gym, filled: true)
            LegendItem(title: "Cardio", color: Theme.cardio, filled: true)
            LegendItem(title: "Comidas", color: Theme.nutrition, filled: false)
            LegendItem(title: "En objetivo", color: Theme.nutrition, filled: true)
            LegendItem(title: "Peso", color: Theme.progress, filled: true)
            LegendItem(title: "Sueño", color: Theme.sleep, filled: true)
            HStack(spacing: Theme.Spacing.xs) {
                Image(systemName: "star.fill")
                    .font(.system(size: 9))
                    .foregroundStyle(.yellow)
                Text("Logro")
            }
            .font(.caption2)
            .foregroundStyle(.secondary)
        }
    }
}

private struct DayCell: View {
    let date: Date
    let activity: DayActivity?
    let isToday: Bool
    let isSelected: Bool
    let action: () -> Void

    var body: some View {
        Button(action: action) {
            VStack(spacing: 3) {
                Text(date.formatted(.dateTime.day()))
                    .font(.subheadline.weight(isToday ? .bold : .regular))
                    .foregroundStyle(isSelected ? Color.white : Color.primary)
                    .frame(width: 30, height: 30)
                    .background(isSelected ? Theme.progress : Color.clear, in: Circle())
                    .overlay {
                        if isToday && !isSelected {
                            Circle().stroke(Theme.progress, lineWidth: 1.5)
                        }
                    }
                    .overlay(alignment: .topTrailing) {
                        if (activity?.achievementCount ?? 0) > 0 {
                            Image(systemName: "star.fill")
                                .font(.system(size: 8))
                                .foregroundStyle(.yellow)
                                .offset(x: 3, y: -2)
                        }
                    }
                indicators
            }
            .frame(maxWidth: .infinity, minHeight: 48)
            .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
        .accessibilityLabel(accessibilityText)
    }

    private var indicators: some View {
        HStack(spacing: 2) {
            if let activity {
                if activity.workoutCount > 0 { Dot(color: Theme.gym, filled: true) }
                if activity.cardioCount > 0 { Dot(color: Theme.cardio, filled: true) }
                if activity.mealCount > 0 { Dot(color: Theme.nutrition, filled: activity.calorieGoalMet) }
                if activity.weighInCount > 0 { Dot(color: Theme.progress, filled: true) }
                if activity.sleepCount > 0 { Dot(color: Theme.sleep, filled: true) }
            }
        }
        .frame(height: 6)
    }

    private var accessibilityText: String {
        let dateText = date.formatted(.dateTime.day().month(.wide))
        guard let activity, activity.hasActivity else { return "\(dateText), sin actividad" }
        var parts: [String] = []
        if activity.workoutCount > 0 { parts.append("entreno") }
        if activity.cardioCount > 0 { parts.append("cardio") }
        if activity.mealCount > 0 { parts.append(activity.calorieGoalMet ? "comidas en objetivo" : "comidas") }
        if activity.weighInCount > 0 { parts.append("peso") }
        if activity.sleepCount > 0 { parts.append("sueño") }
        if activity.achievementCount > 0 { parts.append("logro") }
        return "\(dateText), \(parts.joined(separator: ", "))"
    }
}

private struct Dot: View {
    let color: Color
    let filled: Bool

    var body: some View {
        Circle()
            .fill(filled ? color : Color.clear)
            .overlay(Circle().stroke(color, lineWidth: 1))
            .frame(width: 5, height: 5)
    }
}

private struct LegendItem: View {
    let title: String
    let color: Color
    let filled: Bool

    var body: some View {
        HStack(spacing: Theme.Spacing.xs) {
            Dot(color: color, filled: filled)
            Text(title)
        }
        .font(.caption2)
        .foregroundStyle(.secondary)
    }
}
