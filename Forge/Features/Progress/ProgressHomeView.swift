import SwiftData
import SwiftUI

/// Destinos de detalle de la pestaña Progreso.
enum ProgressRoute: Hashable {
    case weight, strength, cardio, achievements
}

/// Día seleccionado en el calendario (Identifiable para `sheet(item:)`).
struct SelectedDay: Identifiable {
    let date: Date
    var id: Date { date }
}

/// Pestaña Progreso: calendario unificado, resumen y accesos a los detalles.
struct ProgressHomeView: View {
    @Query(sort: \WorkoutSession.startedAt) private var sessions: [WorkoutSession]
    @Query(sort: \CardioActivity.startedAt) private var cardio: [CardioActivity]
    @Query(sort: \FoodEntry.date) private var meals: [FoodEntry]
    @Query(sort: \BodyMeasurement.date) private var measurements: [BodyMeasurement]
    @Query(sort: \Achievement.date) private var achievements: [Achievement]
    @Query(sort: \SleepSession.wakeTime) private var sleep: [SleepSession]
    @Query private var profiles: [UserProfile]

    @State private var displayedMonth: Date = .now
    @State private var selectedDay: SelectedDay?

    private let calendar = ProgressMath.calendar

    private var profile: UserProfile? { profiles.first }

    /// Indicadores del mes mostrado, calculados una sola vez por render.
    private var monthActivities: [Date: DayActivity] {
        ProgressMath.dayActivities(
            inMonthOf: displayedMonth,
            sessions: sessions,
            cardio: cardio,
            meals: meals,
            weighIns: measurements,
            achievements: achievements,
            calorieGoal: profile?.calorieGoal ?? 0,
            sleep: sleep,
            calendar: calendar
        )
    }

    private var monthSummary: MonthSummary {
        ProgressMath.monthSummary(inMonthOf: displayedMonth, sessions: sessions, cardio: cardio, meals: meals, calendar: calendar)
    }

    private var streak: Int {
        ProgressMath.currentStreak(activeDays: ProgressMath.activeDays(sessions: sessions, cardio: cardio))
    }

    private var weekSessions: Int {
        ProgressMath.finishedSessionCount(inWeekOf: .now, sessions: sessions)
    }

    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(spacing: Theme.Spacing.l) {
                    ProgressCalendarCard(
                        month: displayedMonth,
                        activities: monthActivities,
                        selectedDay: selectedDay?.date,
                        onShift: { months in
                            withAnimation(.smooth) {
                                displayedMonth = ProgressMath.shiftMonth(displayedMonth, by: months)
                            }
                        },
                        onToday: {
                            withAnimation(.smooth) { displayedMonth = .now }
                        },
                        onSelect: { day in
                            selectedDay = SelectedDay(date: day)
                        }
                    )

                    ProgressSummaryCard(
                        streak: streak,
                        weekSessions: weekSessions,
                        weeklyGoal: profile?.weeklyWorkoutGoal ?? 0,
                        monthTitle: ProgressFormat.monthTitle(displayedMonth),
                        month: monthSummary,
                        sleepWeekAverage: SleepMath.weekAverageDuration(sleep, around: .now),
                        sleepGoalHours: profile?.sleepGoalHours ?? 8
                    )

                    detailLinks
                }
                .padding(Theme.Spacing.m)
            }
            .navigationTitle("Progreso")
            .navigationDestination(for: ProgressRoute.self) { route in
                destination(for: route)
            }
            .settingsToolbar()
            .sheet(item: $selectedDay) { day in
                ProgressDayDetailView(date: day.date)
                    .presentationDetents([.medium, .large])
            }
        }
    }

    private var detailLinks: some View {
        VStack(spacing: Theme.Spacing.m) {
            SectionHeader("Detalles")
                .frame(maxWidth: .infinity, alignment: .leading)
            ProgressLinkCard(
                route: .weight,
                title: "Peso corporal",
                symbol: "scalemass.fill",
                tint: Theme.progress,
                value: measurements.last.map { Fmt.weight($0.weightKg) } ?? "—",
                detail: weightDetail
            )
            ProgressLinkCard(
                route: .strength,
                title: "Fuerza",
                symbol: "dumbbell.fill",
                tint: Theme.gym,
                value: strengthValue,
                detail: strengthDetail
            )
            ProgressLinkCard(
                route: .cardio,
                title: "Cardio",
                symbol: "figure.run",
                tint: Theme.cardio,
                value: cardioValue,
                detail: "Últimas 12 semanas"
            )
            ProgressLinkCard(
                route: .achievements,
                title: "Logros",
                symbol: "medal.fill",
                tint: Color.yellow,
                value: "\(achievements.count)",
                detail: achievements.last?.title ?? "Aún no hay logros"
            )
        }
    }

    private var weightDetail: String {
        if let target = profile?.targetWeightKg {
            return "Objetivo \(Fmt.weight(target))"
        }
        return measurements.isEmpty ? "Sin pesajes" : "Sin objetivo de peso"
    }

    private var strengthValue: String {
        ProgressMath.strengthHistories(sessions: sessions).first.map { Fmt.weight($0.bestOneRepMaxKg) } ?? "—"
    }

    private var strengthDetail: String {
        let count = ProgressMath.strengthHistories(sessions: sessions).count
        return count == 0 ? "Sin historial de fuerza" : "Mejor 1RM · \(count) ejercicios"
    }

    private var cardioValue: String {
        let total = ProgressMath.weeklyDistances(cardio: cardio).reduce(0) { $0 + $1.meters }
        return Fmt.distance(total)
    }

    @ViewBuilder
    private func destination(for route: ProgressRoute) -> some View {
        switch route {
        case .weight: WeightDetailView()
        case .strength: StrengthDetailView()
        case .cardio: CardioProgressView()
        case .achievements: AchievementsView()
        }
    }
}

/// Fila de navegación con cifra destacada hacia un detalle de Progreso.
private struct ProgressLinkCard: View {
    let route: ProgressRoute
    let title: String
    let symbol: String
    let tint: Color
    let value: String
    let detail: String

    var body: some View {
        NavigationLink(value: route) {
            Card {
                HStack(spacing: Theme.Spacing.m) {
                    Image(systemName: symbol)
                        .font(.title2)
                        .foregroundStyle(tint)
                        .frame(width: 36)
                    VStack(alignment: .leading, spacing: Theme.Spacing.xs) {
                        Text(title)
                            .font(.headline)
                        Text(detail)
                            .font(.subheadline)
                            .foregroundStyle(.secondary)
                            .lineLimit(1)
                    }
                    Spacer(minLength: Theme.Spacing.s)
                    Text(value)
                        .font(Theme.figure(.title3))
                        .lineLimit(1)
                        .minimumScaleFactor(0.7)
                    Image(systemName: "chevron.right")
                        .font(.footnote.weight(.semibold))
                        .foregroundStyle(.tertiary)
                }
            }
        }
        .buttonStyle(.plain)
    }
}

#Preview {
    ProgressHomeView()
        .environment(AppServices())
        .modelContainer(PreviewData.container)
}
