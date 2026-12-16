import SwiftData
import SwiftUI

/// Detalle de un día: totales de nutrición y línea temporal de todos los dominios. Solo lectura.
/// Las consultas filtran por el rango del día en SwiftData, sin cargar el historial completo.
struct ProgressDayDetailView: View {
    let date: Date

    @Environment(\.dismiss) private var dismiss
    @Query private var sessions: [WorkoutSession]
    @Query private var cardio: [CardioActivity]
    @Query private var meals: [FoodEntry]
    @Query private var weighIns: [BodyMeasurement]
    @Query private var achievements: [Achievement]
    @Query private var sleep: [SleepSession]

    private let calendar = ProgressMath.calendar

    init(date: Date) {
        self.date = date
        let calendar = ProgressMath.calendar
        let start = calendar.startOfDay(for: date)
        let end = calendar.date(byAdding: .day, value: 1, to: start) ?? start.addingTimeInterval(86_400)
        _sessions = Query(
            filter: #Predicate<WorkoutSession> { $0.startedAt >= start && $0.startedAt < end },
            sort: \WorkoutSession.startedAt
        )
        _cardio = Query(
            filter: #Predicate<CardioActivity> { $0.startedAt >= start && $0.startedAt < end },
            sort: \CardioActivity.startedAt
        )
        _meals = Query(
            filter: #Predicate<FoodEntry> { $0.date >= start && $0.date < end },
            sort: \FoodEntry.date
        )
        _weighIns = Query(
            filter: #Predicate<BodyMeasurement> { $0.date >= start && $0.date < end },
            sort: \BodyMeasurement.date
        )
        _achievements = Query(
            filter: #Predicate<Achievement> { $0.date >= start && $0.date < end },
            sort: \Achievement.date
        )
        // La noche pertenece al día en que te despiertas.
        _sleep = Query(
            filter: #Predicate<SleepSession> { $0.wakeTime >= start && $0.wakeTime < end },
            sort: \SleepSession.wakeTime
        )
    }

    private var items: [DayTimelineItem] {
        DayTimeline.items(
            on: date,
            sessions: sessions,
            cardio: cardio,
            meals: meals,
            weighIns: weighIns,
            achievements: achievements,
            sleep: sleep,
            calendar: calendar
        )
    }

    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(spacing: Theme.Spacing.m) {
                    if !meals.isEmpty {
                        nutritionCard
                    }
                    if !sleep.isEmpty {
                        sleepCard
                    }
                    if items.isEmpty {
                        EmptyStateView(
                            title: "Sin actividad",
                            symbol: "calendar",
                            message: "No hay entrenos, comidas, cardio, pesajes ni sueño este día."
                        )
                        .padding(.top, Theme.Spacing.xl)
                    } else {
                        timelineCard
                    }
                }
                .padding(Theme.Spacing.m)
            }
            .navigationTitle(date.formatted(.dateTime.weekday(.wide).day().month(.wide)))
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .confirmationAction) {
                    Button("Hecho") { dismiss() }
                }
            }
        }
    }

    private var nutritionCard: some View {
        let kcal = meals.reduce(0) { $0 + $1.kcal }
        let protein = meals.reduce(0) { $0 + $1.proteinG }
        let carbs = meals.reduce(0) { $0 + $1.carbsG }
        let fat = meals.reduce(0) { $0 + $1.fatG }
        return Card {
            VStack(alignment: .leading, spacing: Theme.Spacing.s) {
                Label("Nutrición del día", systemImage: "fork.knife")
                    .font(.subheadline)
                    .foregroundStyle(Theme.nutrition)
                Text(Fmt.kcal(kcal))
                    .font(Theme.figure(.title))
                HStack(spacing: Theme.Spacing.l) {
                    macro("Proteína", protein, Theme.protein)
                    macro("Hidratos", carbs, Theme.carbs)
                    macro("Grasa", fat, Theme.fat)
                }
            }
        }
    }

    private var sleepCard: some View {
        Card {
            VStack(alignment: .leading, spacing: Theme.Spacing.s) {
                Label("Sueño", systemImage: "moon.zzz.fill")
                    .font(.subheadline)
                    .foregroundStyle(Theme.sleep)
                ForEach(sleep) { night in
                    Text(SleepFormat.summary(night))
                        .font(.headline)
                        .monospacedDigit()
                }
            }
        }
    }

    private func macro(_ title: String, _ grams: Double, _ tint: Color) -> some View {
        VStack(alignment: .leading, spacing: Theme.Spacing.xs) {
            Text(title)
                .font(.caption)
                .foregroundStyle(.secondary)
            Text(Fmt.grams(grams))
                .font(.subheadline.weight(.semibold))
                .foregroundStyle(tint)
        }
    }

    private var timelineCard: some View {
        Card {
            VStack(spacing: 0) {
                ForEach(items) { item in
                    TimelineRow(item: item, isLast: item.id == items.last?.id)
                }
            }
        }
    }
}

private struct TimelineRow: View {
    let item: DayTimelineItem
    let isLast: Bool

    private var tint: Color {
        switch item.kind {
        case .meal: Theme.nutrition
        case .workout: Theme.gym
        case .cardio: Theme.cardio
        case .weighIn: Theme.progress
        case .achievement: Color.yellow
        case .sleep: Theme.sleep
        }
    }

    var body: some View {
        HStack(alignment: .top, spacing: Theme.Spacing.m) {
            Text(item.date.formatted(date: .omitted, time: .shortened))
                .font(.caption)
                .monospacedDigit()
                .foregroundStyle(.secondary)
                .frame(width: 46, alignment: .trailing)

            VStack(spacing: 0) {
                Image(systemName: item.symbol)
                    .font(.caption.weight(.semibold))
                    .foregroundStyle(.white)
                    .frame(width: 26, height: 26)
                    .background(tint, in: Circle())
                if !isLast {
                    Rectangle()
                        .fill(tint.opacity(0.3))
                        .frame(width: 2)
                        .frame(maxHeight: .infinity)
                }
            }

            VStack(alignment: .leading, spacing: Theme.Spacing.xs) {
                Text(item.title)
                    .font(.subheadline.weight(.semibold))
                Text(item.detail)
                    .font(.caption)
                    .foregroundStyle(.secondary)
            }
            .padding(.bottom, isLast ? 0 : Theme.Spacing.m)
            .frame(maxWidth: .infinity, alignment: .leading)
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .accessibilityElement(children: .combine)
    }
}

#Preview {
    ProgressDayDetailView(date: .now)
        .modelContainer(PreviewData.container)
}
