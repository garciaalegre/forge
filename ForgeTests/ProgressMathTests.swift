import Foundation
import Testing
@testable import Forge

struct ProgressMathTests {
    /// Calendario fijo (UTC, lunes primero) para resultados deterministas.
    private static let calendar: Calendar = {
        var calendar = Calendar(identifier: .gregorian)
        calendar.timeZone = TimeZone(identifier: "UTC")!
        calendar.firstWeekday = 2
        return calendar
    }()

    private func date(_ year: Int, _ month: Int, _ day: Int, hour: Int = 12) -> Date {
        Self.calendar.date(from: DateComponents(year: year, month: month, day: day, hour: hour))!
    }

    @Test func parsesDecimalWithComma() {
        #expect(ProgressMath.parseDecimal("82,5") == 82.5)
        #expect(ProgressMath.parseDecimal(" 78.25 ") == 78.25)
        #expect(ProgressMath.parseDecimal("abc") == nil)
    }

    @Test func calorieGoalToleranceIsTenPercent() {
        #expect(ProgressMath.isCalorieGoalMet(kcal: 2200, goal: 2200))
        #expect(ProgressMath.isCalorieGoalMet(kcal: 2420, goal: 2200))
        #expect(ProgressMath.isCalorieGoalMet(kcal: 1980, goal: 2200))
        #expect(!ProgressMath.isCalorieGoalMet(kcal: 2500, goal: 2200))
        #expect(!ProgressMath.isCalorieGoalMet(kcal: 2200, goal: 0))
    }

    @Test func streakCountsConsecutiveDaysEndingToday() {
        let today = date(2026, 11, 11)
        let active: Set<Date> = [
            Self.calendar.startOfDay(for: date(2026, 11, 11)),
            Self.calendar.startOfDay(for: date(2026, 11, 10)),
            Self.calendar.startOfDay(for: date(2026, 11, 9)),
            Self.calendar.startOfDay(for: date(2026, 11, 7)),
        ]
        #expect(ProgressMath.currentStreak(activeDays: active, today: today, calendar: Self.calendar) == 3)
    }

    @Test func streakKeepsCountingFromYesterdayWhileTodayIsOpen() {
        let today = date(2026, 11, 11)
        let active: Set<Date> = [
            Self.calendar.startOfDay(for: date(2026, 11, 10)),
            Self.calendar.startOfDay(for: date(2026, 11, 9)),
        ]
        #expect(ProgressMath.currentStreak(activeDays: active, today: today, calendar: Self.calendar) == 2)
        #expect(ProgressMath.currentStreak(activeDays: [], today: today, calendar: Self.calendar) == 0)
    }

    @Test func monthCellsStartOnMondayGrid() {
        // 1 de noviembre de 2026 es domingo: con lunes primero hay 6 huecos antes del día 1.
        let cells = ProgressMath.monthCells(for: date(2026, 11, 15), calendar: Self.calendar)
        #expect(cells.count % 7 == 0)
        #expect(cells.prefix(6).allSatisfy { $0 == nil })
        #expect(cells[6] != nil)
        #expect(cells.compactMap { $0 }.count == 30)
    }

    @Test func basalMetabolicRateUsesMifflinStJeor() {
        let bmr = ProgressMath.basalMetabolicRate(weightKg: 80, heightCm: 180, ageYears: 30, sex: .male)
        #expect(bmr == 1780)
        let female = ProgressMath.basalMetabolicRate(weightKg: 80, heightCm: 180, ageYears: 30, sex: .female)
        #expect(female == 1614)
    }

    @Test func calorieSuggestionAppliesActivityAndGoal() {
        let suggestion = ProgressMath.suggestCalories(
            weightKg: 80, heightCm: 180, ageYears: 30, sex: .male, activity: .moderate, direction: .lose
        )
        // 1780 × 1,55 = 2759; menos 500 = 2259, redondeado a 2260.
        #expect(suggestion.targetKcal == 2260)
        #expect(suggestion.proteinG == 160)
        let macros = ProgressMath.macroKcal(proteinG: suggestion.proteinG, carbsG: suggestion.carbsG, fatG: suggestion.fatG)
        #expect(abs(macros - suggestion.targetKcal) < 15)
    }

    @Test func weightGoalDirectionFollowsFirstWeighIn() {
        // Pérdida: empezó en 90 kg y el objetivo es 80.
        #expect(ProgressMath.isWeightGoalReached(weightKg: 79.8, targetKg: 80, firstWeightKg: 90))
        #expect(!ProgressMath.isWeightGoalReached(weightKg: 81, targetKg: 80, firstWeightKg: 90))
        // Ganancia: empezó en 60 kg y el objetivo es 65.
        #expect(ProgressMath.isWeightGoalReached(weightKg: 65.2, targetKg: 65, firstWeightKg: 60))
        #expect(!ProgressMath.isWeightGoalReached(weightKg: 64, targetKg: 65, firstWeightKg: 60))
        #expect(!ProgressMath.isWeightGoalReached(weightKg: 70, targetKg: nil, firstWeightKg: 60))
    }

    @Test func movingAverageUsesTrailingSevenDays() {
        let measurements = [
            BodyMeasurement(date: date(2026, 11, 1), weightKg: 80),
            BodyMeasurement(date: date(2026, 11, 3), weightKg: 82),
            BodyMeasurement(date: date(2026, 11, 20), weightKg: 70),
        ]
        let sorted = measurements.sorted { $0.date < $1.date }
        let average = ProgressMath.movingAverage(at: date(2026, 11, 3), in: sorted, days: 7, calendar: Self.calendar)
        #expect(average == 81)
        let lone = ProgressMath.movingAverage(at: date(2026, 11, 20), in: sorted, days: 7, calendar: Self.calendar)
        #expect(lone == 70)
    }

    @Test func dayActivitiesCountsEachDomainOnce() {
        let session = WorkoutSession(name: "Empuje", startedAt: date(2026, 11, 4, hour: 18), endedAt: date(2026, 11, 4, hour: 19))
        let open = WorkoutSession(name: "Abierta", startedAt: date(2026, 11, 5, hour: 18))
        let run = CardioActivity(kind: .run, startedAt: date(2026, 11, 4, hour: 7), distanceMeters: 5000)
        let breakfast = FoodEntry(date: date(2026, 11, 4, hour: 8), kcal: 1000)
        let lunch = FoodEntry(date: date(2026, 11, 4, hour: 14), kcal: 1200)
        let weighIn = BodyMeasurement(date: date(2026, 11, 4, hour: 7), weightKg: 80)
        let achievement = Achievement(date: date(2026, 11, 4), kind: .streak, title: "Racha")

        let activities = ProgressMath.dayActivities(
            inMonthOf: date(2026, 11, 1),
            sessions: [session, open],
            cardio: [run],
            meals: [breakfast, lunch],
            weighIns: [weighIn],
            achievements: [achievement],
            calorieGoal: 2200,
            calendar: Self.calendar
        )

        let day = activities[Self.calendar.startOfDay(for: date(2026, 11, 4))]
        #expect(day?.workoutCount == 1)
        #expect(day?.cardioCount == 1)
        #expect(day?.mealCount == 2)
        #expect(day?.kcal == 2200)
        #expect(day?.calorieGoalMet == true)
        #expect(day?.weighInCount == 1)
        #expect(day?.achievementCount == 1)
        // La sesión abierta no cuenta como entreno terminado.
        #expect(activities[Self.calendar.startOfDay(for: date(2026, 11, 5))] == nil)
    }

    @Test func monthSummaryAveragesDaysWithMeals() {
        let meals = [
            FoodEntry(date: date(2026, 11, 2), kcal: 2000),
            FoodEntry(date: date(2026, 11, 2, hour: 20), kcal: 500),
            FoodEntry(date: date(2026, 11, 3), kcal: 2000),
        ]
        let session = WorkoutSession(name: "Piernas", startedAt: date(2026, 11, 2, hour: 18), endedAt: date(2026, 11, 2, hour: 19))
        let workout = WorkoutExercise(order: 0, session: session)
        workout.sets = [WorkoutSet(order: 0, weightKg: 100, reps: 5, isCompleted: true, workoutExercise: workout)]

        let summary = ProgressMath.monthSummary(
            inMonthOf: date(2026, 11, 1), sessions: [session], cardio: [], meals: meals, calendar: Self.calendar
        )
        #expect(summary.sessionCount == 1)
        #expect(summary.volumeKg == 500)
        #expect(summary.averageKcal == 2250)
    }

    @Test func strengthHistorySkipsWarmupsAndSortsByBestOneRepMax() {
        let bench = Exercise(name: "Press de banca", muscle: .chest)
        let curl = Exercise(name: "Curl con barra", muscle: .biceps)

        let first = WorkoutSession(name: "A", startedAt: date(2026, 10, 1), endedAt: date(2026, 10, 1))
        let benchFirst = WorkoutExercise(order: 0, exercise: bench, session: first)
        benchFirst.sets = [
            WorkoutSet(order: 0, weightKg: 200, reps: 10, kind: .warmup, isCompleted: true, workoutExercise: benchFirst),
            WorkoutSet(order: 1, weightKg: 80, reps: 8, isCompleted: true, workoutExercise: benchFirst),
        ]

        let second = WorkoutSession(name: "B", startedAt: date(2026, 11, 1), endedAt: date(2026, 11, 1))
        let benchSecond = WorkoutExercise(order: 0, exercise: bench, session: second)
        benchSecond.sets = [WorkoutSet(order: 0, weightKg: 90, reps: 5, isCompleted: true, workoutExercise: benchSecond)]
        let curlSecond = WorkoutExercise(order: 1, exercise: curl, session: second)
        curlSecond.sets = [WorkoutSet(order: 0, weightKg: 30, reps: 10, isCompleted: true, workoutExercise: curlSecond)]

        let histories = ProgressMath.strengthHistories(sessions: [first, second])
        #expect(histories.map(\.name) == ["Press de banca", "Curl con barra"])
        let benchHistory = histories[0]
        #expect(benchHistory.points.count == 2)
        #expect(benchHistory.bestWeightKg == 90)
        #expect(abs(benchHistory.bestOneRepMaxKg - 90 * (1 + 5.0 / 30)) < 0.0001)
    }

    @Test func weeklyDistancesCoverRequestedWeeksInOrder() {
        let now = date(2026, 11, 11)
        let runs = [CardioActivity(kind: .run, startedAt: date(2026, 11, 10), distanceMeters: 4000)]
        let weeks = ProgressMath.weeklyDistances(cardio: runs, weeks: 12, now: now, calendar: Self.calendar)
        #expect(weeks.count == 12)
        #expect(weeks.last?.meters == 4000)
        #expect(weeks.dropLast().allSatisfy { $0.meters == 0 })
        #expect(weeks.first!.weekStart < weeks.last!.weekStart)
    }

    @Test func runPaceTrendIgnoresShortRunsAndOtherKinds() {
        let valid = CardioActivity(kind: .run, startedAt: date(2026, 11, 1), durationSeconds: 1800, distanceMeters: 5000)
        let short = CardioActivity(kind: .run, startedAt: date(2026, 11, 2), durationSeconds: 100, distanceMeters: 500)
        let ride = CardioActivity(kind: .cycle, startedAt: date(2026, 11, 3), durationSeconds: 3600, distanceMeters: 20000)
        let trend = ProgressMath.runPaceTrend(cardio: [ride, short, valid])
        #expect(trend.count == 1)
        #expect(trend.first?.secondsPerKm == 360)
    }
}
