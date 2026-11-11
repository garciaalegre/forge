import SwiftUI

/// Tira de días de la semana, paginada por semanas. Deslizar cambia de semana.
/// Los días futuros no se pueden seleccionar.
struct WeekStripView: View {
    @Binding var selectedDay: Date
    @Environment(\.calendar) private var calendar

    private let pastWeeks = 104

    private var today: Date {
        calendar.startOfDay(for: .now)
    }

    private var currentWeekStart: Date {
        NutritionMath.weekStart(of: today, calendar: calendar)
    }

    /// 0 = semana actual; valores negativos = semanas pasadas.
    private var weekOffset: Int {
        let selectedWeek = NutritionMath.weekStart(of: selectedDay, calendar: calendar)
        return calendar.dateComponents([.weekOfYear], from: currentWeekStart, to: selectedWeek).weekOfYear ?? 0
    }

    private var pageBinding: Binding<Int> {
        Binding(
            get: { weekOffset },
            set: { newOffset in
                let weeks = newOffset - weekOffset
                guard weeks != 0,
                      let moved = calendar.date(byAdding: .day, value: weeks * 7, to: selectedDay)
                else { return }
                selectedDay = min(calendar.startOfDay(for: moved), today)
            }
        )
    }

    var body: some View {
        TabView(selection: pageBinding) {
            ForEach(-pastWeeks...0, id: \.self) { offset in
                WeekRow(
                    days: days(forWeekOffset: offset),
                    selectedDay: selectedDay,
                    today: today
                ) { day in
                    selectedDay = day
                }
                .tag(offset)
            }
        }
        .tabViewStyle(.page(indexDisplayMode: .never))
        .frame(height: 78)
    }

    private func days(forWeekOffset offset: Int) -> [Date] {
        (0..<7).compactMap { index in
            calendar.date(byAdding: .day, value: offset * 7 + index, to: currentWeekStart)
        }
    }
}

private struct WeekRow: View {
    let days: [Date]
    let selectedDay: Date
    let today: Date
    let onSelect: (Date) -> Void

    @Environment(\.calendar) private var calendar

    var body: some View {
        HStack(spacing: 0) {
            ForEach(days, id: \.self) { day in
                let isSelected = calendar.isDate(day, inSameDayAs: selectedDay)
                let isToday = calendar.isDate(day, inSameDayAs: today)
                let isFuture = day > today

                Button {
                    onSelect(day)
                } label: {
                    DayCell(day: day, isSelected: isSelected, isToday: isToday)
                }
                .buttonStyle(.plain)
                .disabled(isFuture)
                .opacity(isFuture ? 0.35 : 1)
                .frame(maxWidth: .infinity)
                .accessibilityAddTraits(isSelected ? .isSelected : [])
            }
        }
        .padding(.horizontal, Theme.Spacing.s)
    }
}

private struct DayCell: View {
    let day: Date
    let isSelected: Bool
    let isToday: Bool

    var body: some View {
        VStack(spacing: Theme.Spacing.xs) {
            Text(day.formatted(.dateTime.weekday(.narrow)))
                .font(.caption2.weight(.medium))
                .foregroundStyle(.secondary)
            Text(day.formatted(.dateTime.day()))
                .font(.body.weight(.semibold))
                .monospacedDigit()
                .foregroundStyle(isSelected ? Color.white : Color.primary)
                .frame(width: 36, height: 36)
                .background {
                    if isSelected {
                        Circle().fill(Theme.nutrition)
                    } else if isToday {
                        Circle().strokeBorder(Theme.nutrition, lineWidth: 1.5)
                    }
                }
        }
        .contentShape(Rectangle())
        .accessibilityLabel(day.formatted(date: .complete, time: .omitted))
    }
}

#Preview {
    @Previewable @State var day = Calendar.current.startOfDay(for: .now)
    WeekStripView(selectedDay: $day)
        .padding()
}
