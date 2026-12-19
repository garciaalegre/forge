import Foundation
import SwiftData
import Testing
@testable import Forge

struct OnboardingStoreTests {
    /// Calendario y "hoy" fijos para que las edades sean deterministas.
    private static let calendar: Calendar = {
        var calendar = Calendar(identifier: .gregorian)
        calendar.timeZone = TimeZone(identifier: "UTC")!
        return calendar
    }()
    private static let now = date(2026, 12, 19)

    private static func date(_ year: Int, _ month: Int, _ day: Int) -> Date {
        calendar.date(from: DateComponents(year: year, month: month, day: day, hour: 12))!
    }

    private func makeStore(profile: UserProfile? = nil, latestWeightKg: Double? = nil) -> OnboardingStore {
        OnboardingStore(profile: profile, latestWeightKg: latestWeightKg, now: Self.now, calendar: Self.calendar)
    }

    /// Borrador completo y válido: hombre de 30 años, 180 cm, 82,5 kg.
    private func validStore() -> OnboardingStore {
        let store = makeStore()
        store.name = "  Alex  "
        store.sex = .male
        store.birthDate = Self.date(1996, 12, 19)
        store.heightText = "180"
        store.weightText = "82,5"
        store.activity = .moderate
        store.goal = .lose
        return store
    }

    private func makeContainer() throws -> ModelContainer {
        try AppContainer.makeModelContainer(inMemory: true)
    }

    @Test func parsesWeightWithCommaAndRoundsToOneDecimal() {
        #expect(OnboardingStore.parse("82,5") == 82.5)
        #expect(OnboardingStore.parse(" 78.25 ") == 78.3)
        #expect(OnboardingStore.parse("abc") == nil)
        #expect(OnboardingStore.parse("") == nil)
    }

    @Test func ageMustBeBetween14And100() {
        let store = makeStore()
        store.birthDate = Self.date(2012, 12, 19)
        #expect(store.age == 14)
        store.birthDate = Self.date(2012, 12, 20)
        #expect(store.age == 13)
        store.birthDate = Self.date(1926, 12, 19)
        #expect(store.age == 100)
        store.birthDate = Self.date(1925, 12, 19)
        #expect(store.age == 101)
    }

    @Test func aboutStepBlocksContinueOutsideAgeRange() {
        let store = makeStore()
        store.goForward()
        #expect(store.step == .about)
        store.birthDate = Self.date(2013, 12, 19)
        #expect(!store.canContinue)
        store.goForward()
        #expect(store.step == .about)
        store.birthDate = Self.date(1996, 12, 19)
        #expect(store.canContinue)
    }

    @Test func heightAndWeightBounds() {
        let store = makeStore()
        store.heightText = "99"
        #expect(store.heightCm == nil)
        store.heightText = "100"
        #expect(store.heightCm == 100)
        store.heightText = "250"
        #expect(store.heightCm == 250)
        store.heightText = "251"
        #expect(store.heightCm == nil)

        store.weightText = "29,9"
        #expect(store.weightKg == nil)
        store.weightText = "30"
        #expect(store.weightKg == 30)
        store.weightText = "300"
        #expect(store.weightKg == 300)
        store.weightText = "300,1"
        #expect(store.weightKg == nil)
    }

    @Test func bodyStepRequiresHeightAndWeight() {
        let store = validStore()
        store.goForward() // welcome -> about
        store.goForward() // about -> body
        #expect(store.step == .body)
        #expect(store.canContinue)
        store.weightText = ""
        #expect(!store.canContinue)
    }

    @Test func suggestionComesFromEnergyMath() {
        let store = validStore()
        let suggestion = store.suggestion
        #expect(suggestion == EnergyMath.suggestCalories(
            weightKg: 82.5, heightCm: 180, ageYears: 30, sex: .male, activity: .moderate, direction: .lose
        ))
        #expect(store.targetKcal == suggestion?.targetKcal)
    }

    @Test func adjustmentMovesTargetAndRecalculatesCarbs() {
        let store = validStore()
        guard let base = store.suggestion else {
            Issue.record("Sin sugerencia con datos válidos")
            return
        }
        store.kcalAdjustment = 50
        #expect(store.targetKcal == base.targetKcal + 50)
        let macros = EnergyMath.macroTargets(targetKcal: base.targetKcal + 50, weightKg: 82.5)
        #expect(store.macros?.carbsG == macros.carbsG)
        #expect(store.macros?.proteinG == base.proteinG)
    }

    @Test func changingActivityResetsAdjustment() {
        let store = validStore()
        store.kcalAdjustment = -30
        store.activity = .active
        #expect(store.kcalAdjustment == 0)
    }

    @Test func prefillsFromExistingProfileAndLatestWeight() {
        let profile = UserProfile(name: "Alex", birthDate: Self.date(1996, 12, 19), heightCm: 178, sex: .female)
        profile.activityLevel = .active
        profile.goalDirection = .gain
        let store = makeStore(profile: profile, latestWeightKg: 71.4)
        #expect(store.name == "Alex")
        #expect(store.sex == .female)
        #expect(store.heightCm == 178)
        #expect(store.weightKg == 71.4)
        #expect(store.activity == .active)
        #expect(store.goal == .gain)
    }

    @Test func finishWritesProfileGoalsAndWeighIn() throws {
        let container = try makeContainer()
        let context = container.mainContext
        let store = validStore()
        let target = try #require(store.targetKcal)
        let macros = try #require(store.macros)

        try store.finish(context: context, savedAt: Self.now)

        let profiles = try context.fetch(FetchDescriptor<UserProfile>())
        #expect(profiles.count == 1)
        let profile = try #require(profiles.first)
        #expect(profile.hasCompletedOnboarding)
        #expect(profile.name == "Alex")
        #expect(profile.sex == .male)
        #expect(profile.heightCm == 180)
        #expect(profile.birthDate == Self.date(1996, 12, 19))
        #expect(profile.activityLevel == .moderate)
        #expect(profile.goalDirection == .lose)
        #expect(profile.calorieGoal == target)
        #expect(profile.proteinGoal == macros.proteinG)
        #expect(profile.carbsGoal == macros.carbsG)
        #expect(profile.fatGoal == macros.fatG)

        let measurements = try context.fetch(FetchDescriptor<BodyMeasurement>())
        #expect(measurements.count == 1)
        #expect(measurements.first?.weightKg == 82.5)
    }

    @Test func finishReusesExistingProfileInsteadOfCreatingAnother() throws {
        let container = try makeContainer()
        let context = container.mainContext
        context.insert(UserProfile())
        try context.save()

        try validStore().finish(context: context, savedAt: Self.now)

        let profiles = try context.fetch(FetchDescriptor<UserProfile>())
        #expect(profiles.count == 1)
        #expect(profiles.first?.hasCompletedOnboarding == true)
    }

    @Test func finishThrowsWhenDraftIsInvalid() throws {
        let container = try makeContainer()
        let store = validStore()
        store.heightText = "50"
        #expect(throws: OnboardingError.self) {
            try store.finish(context: container.mainContext, savedAt: Self.now)
        }
        let profiles = try container.mainContext.fetch(FetchDescriptor<UserProfile>())
        #expect(profiles.isEmpty)
    }

    @Test func healthStepOnlyAppearsWhenHealthIsEnabled() {
        let withoutHealth = OnboardingStore(
            profile: nil, latestWeightKg: nil, now: Self.now, calendar: Self.calendar, includesHealthStep: false
        )
        #expect(withoutHealth.steps == [.welcome, .about, .body, .activity, .plan])

        let withHealth = OnboardingStore(
            profile: nil, latestWeightKg: nil, now: Self.now, calendar: Self.calendar, includesHealthStep: true
        )
        #expect(withHealth.steps.last == .health)
        #expect(withHealth.steps.count == OnboardingStore.Step.allCases.count)
    }

    @Test func lastStepIsPlanWithoutHealth() {
        let store = OnboardingStore(
            profile: nil, latestWeightKg: nil, now: Self.now, calendar: Self.calendar, includesHealthStep: false
        )
        #expect(!store.canGoBack)
        #expect(store.stepIndex == 0)
        #expect(!store.isLastStep)
    }
}
