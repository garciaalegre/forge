import Foundation
import Testing
@testable import Forge

struct NutritionMathTests {
    /// Gregoriano en Madrid, semana empieza en lunes.
    private var calendar: Calendar {
        var calendar = Calendar(identifier: .gregorian)
        calendar.timeZone = TimeZone(identifier: "Europe/Madrid") ?? .current
        calendar.firstWeekday = 2
        return calendar
    }

    private func date(_ year: Int, _ month: Int, _ day: Int, _ hour: Int = 12, _ minute: Int = 0) -> Date {
        calendar.date(from: DateComponents(year: year, month: month, day: day, hour: hour, minute: minute)) ?? .distantPast
    }

    private func log(_ meal: MealType, kcal: Double, p: Double = 0, c: Double = 0, f: Double = 0, on day: Date) -> NutritionLog {
        NutritionLog(date: day, meal: meal, totals: MacroTotals(kcal: kcal, proteinG: p, carbsG: c, fatG: f))
    }

    // MARK: Energía

    @Test func kcalFromMacrosUsesAtwaterFactors() {
        #expect(NutritionMath.kcalFromMacros(proteinG: 30, carbsG: 50, fatG: 10) == 410)
    }

    @Test func kcalSuggestionAppearsWhenMacrosDoNotMatch() {
        let totals = MacroTotals(kcal: 300, proteinG: 30, carbsG: 50, fatG: 10)
        #expect(NutritionMath.kcalSuggestion(for: totals) == 410)
    }

    @Test func kcalSuggestionHiddenWithinTolerance() {
        let totals = MacroTotals(kcal: 405, proteinG: 30, carbsG: 50, fatG: 10)
        #expect(NutritionMath.kcalSuggestion(for: totals) == nil)
    }

    @Test func kcalSuggestionHiddenWithoutMacros() {
        let totals = MacroTotals(kcal: 500)
        #expect(NutritionMath.kcalSuggestion(for: totals) == nil)
    }

    // MARK: Totales y restantes

    @Test func totalSumsAllLogs() {
        let day = date(2026, 11, 11)
        let logs = [
            log(.breakfast, kcal: 300, p: 10, c: 40, f: 10, on: day),
            log(.lunch, kcal: 600, p: 40, c: 60, f: 20, on: day),
        ]
        let total = NutritionMath.total(logs)
        #expect(total == MacroTotals(kcal: 900, proteinG: 50, carbsG: 100, fatG: 30))
    }

    @Test func remainingIsNegativeWhenOverGoal() {
        #expect(NutritionMath.remainingKcal(goal: 2000, consumed: 2350) == -350)
    }

    @Test func progressIsZeroWithoutGoal() {
        #expect(NutritionMath.progress(consumed: 500, goal: 0) == 0)
        #expect(NutritionMath.progress(consumed: 1000, goal: 2000) == 0.5)
    }

    // MARK: Agrupación

    @Test func groupsFollowMealOrderAndSkipEmptyTypes() {
        let day = date(2026, 11, 11)
        let logs = [
            log(.dinner, kcal: 500, on: day),
            log(.breakfast, kcal: 300, on: day),
            log(.dinner, kcal: 200, on: day),
        ]
        let groups = NutritionMath.groupedByMeal(logs) { $0.meal }
        #expect(groups.map(\.meal) == [.breakfast, .dinner])
        #expect(groups[1].items.count == 2)
    }

    @Test func defaultMealFollowsHour() {
        #expect(NutritionMath.defaultMeal(forHour: 8) == .breakfast)
        #expect(NutritionMath.defaultMeal(forHour: 14) == .lunch)
        #expect(NutritionMath.defaultMeal(forHour: 17) == .snack)
        #expect(NutritionMath.defaultMeal(forHour: 21) == .dinner)
        #expect(NutritionMath.defaultMeal(forHour: 2) == .dinner)
    }

    // MARK: Fechas

    @Test func dayIntervalCoversWholeDay() {
        let interval = NutritionMath.dayInterval(containing: date(2026, 11, 11, 23, 30), calendar: calendar)
        #expect(interval.lowerBound == date(2026, 11, 11, 0))
        #expect(interval.upperBound == date(2026, 11, 12, 0))
    }

    @Test func lastDaysAreAscendingAndEndOnToday() {
        let days = NutritionMath.lastDays(endingOn: date(2026, 11, 11, 18), count: 7, calendar: calendar)
        #expect(days.count == 7)
        #expect(days.first == date(2026, 11, 5, 0))
        #expect(days.last == date(2026, 11, 11, 0))
    }

    @Test func weekStartIsMondayWhenMondayFirst() {
        // 11 de noviembre de 2026 es miércoles; su semana empieza el lunes 9.
        #expect(NutritionMath.weekStart(of: date(2026, 11, 11), calendar: calendar) == date(2026, 11, 9, 0))
    }

    @Test func combineKeepsDayAndTakesTime() {
        let combined = NutritionMath.combine(day: date(2026, 11, 3, 0), timeOf: date(2026, 1, 1, 19, 45), calendar: calendar)
        #expect(combined == date(2026, 11, 3, 19, 45))
    }

    // MARK: Medias semanales

    @Test func averageIgnoresDaysWithoutLogs() {
        let days = [
            DailyTotals(day: date(2026, 11, 9, 0), totals: MacroTotals(kcal: 2000, proteinG: 100, carbsG: 200, fatG: 60)),
            DailyTotals(day: date(2026, 11, 10, 0), totals: .zero),
            DailyTotals(day: date(2026, 11, 11, 0), totals: MacroTotals(kcal: 1600, proteinG: 140, carbsG: 150, fatG: 50)),
        ]
        let average = NutritionMath.averageOverLoggedDays(days)
        #expect(average == MacroTotals(kcal: 1800, proteinG: 120, carbsG: 175, fatG: 55))
    }

    @Test func averageIsZeroWithoutAnyLog() {
        #expect(NutritionMath.averageOverLoggedDays([DailyTotals(day: .now, totals: .zero)]) == .zero)
    }

    @Test func dailyTotalsMatchByCalendarDay() {
        let days = NutritionMath.lastDays(endingOn: date(2026, 11, 11), count: 2, calendar: calendar)
        let logs = [
            log(.lunch, kcal: 500, on: date(2026, 11, 10, 14)),
            log(.dinner, kcal: 700, on: date(2026, 11, 10, 21)),
        ]
        let totals = NutritionMath.dailyTotals(logs, days: days, calendar: calendar)
        #expect(totals.map(\.totals.kcal) == [1200, 0])
    }

    // MARK: Recetas

    @Test func recipeScalesByPortionsIncludingHalves() {
        let perServing = MacroTotals(kcal: 480, proteinG: 38, carbsG: 50, fatG: 12)
        let half = NutritionMath.scaledRecipe(perServing: perServing, portions: 0.5)
        #expect(half == MacroTotals(kcal: 240, proteinG: 19, carbsG: 25, fatG: 6))
    }

    @Test func portionsRoundToHalfAndStayInRange() {
        #expect(NutritionMath.clampedPortions(0.2) == 0.5)
        #expect(NutritionMath.clampedPortions(2.3) == 2.5)
        #expect(NutritionMath.clampedPortions(2.2) == 2)
        #expect(NutritionMath.clampedPortions(50) == 20)
        #expect(NutritionMath.clampedPortions(.nan) == 1)
    }

    @Test func kcalStatusStaysUnderGoalUntilExceeded() {
        #expect(NutritionMath.kcalStatus(consumed: 2200, goal: 2200) == .underGoal)
        #expect(NutritionMath.kcalStatus(consumed: 1000, goal: 2200) == .underGoal)
        #expect(NutritionMath.kcalStatus(consumed: 2300, goal: 2200) == .slightlyOver)
        #expect(NutritionMath.kcalStatus(consumed: 2420, goal: 2200) == .slightlyOver)
        #expect(NutritionMath.kcalStatus(consumed: 2421, goal: 2200) == .over)
    }

    @Test func kcalStatusWithoutGoalIsNeverOver() {
        #expect(NutritionMath.kcalStatus(consumed: 500, goal: 0) == .underGoal)
    }
}
