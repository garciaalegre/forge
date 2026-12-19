import Foundation
import Testing
@testable import Forge

struct EnergyMathTests {
    /// Calendario fijo (UTC) para que la edad sea determinista.
    private static let calendar: Calendar = {
        var calendar = Calendar(identifier: .gregorian)
        calendar.timeZone = TimeZone(identifier: "UTC")!
        return calendar
    }()

    private func date(_ year: Int, _ month: Int, _ day: Int) -> Date {
        Self.calendar.date(from: DateComponents(year: year, month: month, day: day, hour: 12))!
    }

    @Test func basalMetabolicRateUsesMifflinStJeor() {
        let bmr = EnergyMath.basalMetabolicRate(weightKg: 80, heightCm: 180, ageYears: 30, sex: .male)
        #expect(bmr == 1780)
        let female = EnergyMath.basalMetabolicRate(weightKg: 80, heightCm: 180, ageYears: 30, sex: .female)
        #expect(female == 1614)
        // "Otro" es la media de hombre y mujer (+5 y -161 → -78).
        let other = EnergyMath.basalMetabolicRate(weightKg: 80, heightCm: 180, ageYears: 30, sex: .other)
        #expect(other == (bmr + female) / 2)
    }

    @Test func calorieSuggestionAppliesActivityAndGoal() {
        let suggestion = EnergyMath.suggestCalories(
            weightKg: 80, heightCm: 180, ageYears: 30, sex: .male, activity: .moderate, direction: .lose
        )
        // 1780 × 1,55 = 2759; menos 500 = 2259, redondeado a 2260.
        #expect(suggestion.targetKcal == 2260)
        #expect(suggestion.proteinG == 160)
        // Proteína y hidratos 4 kcal/g, grasa 9 kcal/g.
        let macroKcal = suggestion.proteinG * 4 + suggestion.carbsG * 4 + suggestion.fatG * 9
        #expect(abs(macroKcal - suggestion.targetKcal) < 15)
    }

    @Test func activityMultipliersMatchHarrisBenedictValues() {
        #expect(ActivityLevel.sedentary.multiplier == 1.2)
        #expect(ActivityLevel.light.multiplier == 1.375)
        #expect(ActivityLevel.moderate.multiplier == 1.55)
        #expect(ActivityLevel.active.multiplier == 1.725)
        #expect(ActivityLevel.veryActive.multiplier == 1.9)
    }

    @Test func activityLevelRawValuesAreStableForPersistence() {
        #expect(ActivityLevel.allCases.map(\.rawValue) == ["sedentary", "light", "moderate", "active", "veryActive"])
        #expect(WeightGoalDirection(rawValue: "gain") == .gain)
    }

    @Test func goalDirectionAdjustsMaintenance() {
        let lose = EnergyMath.suggestCalories(weightKg: 80, heightCm: 180, ageYears: 30, sex: .male, activity: .moderate, direction: .lose)
        let maintain = EnergyMath.suggestCalories(weightKg: 80, heightCm: 180, ageYears: 30, sex: .male, activity: .moderate, direction: .maintain)
        let gain = EnergyMath.suggestCalories(weightKg: 80, heightCm: 180, ageYears: 30, sex: .male, activity: .moderate, direction: .gain)
        #expect(maintain.targetKcal == 2760)
        #expect(lose.targetKcal == 2260)
        #expect(gain.targetKcal == 3060)
    }

    @Test func ageCountsCompletedYears() {
        let birth = date(1990, 6, 15)
        #expect(EnergyMath.age(from: birth, now: date(2026, 6, 14), calendar: Self.calendar) == 35)
        #expect(EnergyMath.age(from: birth, now: date(2026, 6, 15), calendar: Self.calendar) == 36)
    }
}
