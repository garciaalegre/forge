import Foundation
import Observation
import SwiftData

enum OnboardingError: LocalizedError {
    case invalidDraft

    var errorDescription: String? {
        switch self {
        case .invalidDraft: "Revisa los datos antes de empezar."
        }
    }
}

/// Borrador del onboarding de primer arranque: datos, validación por paso y guardado del perfil.
@Observable
final class OnboardingStore {
    enum Step: Int, CaseIterable {
        case welcome, about, body, activity, plan, health
    }

    /// Steps shown in this run. The Apple Health step only appears while the integration is enabled.
    let steps: [Step]

    static let ageRange: ClosedRange<Int> = 14...100
    static let heightRange: ClosedRange<Double> = 100...250
    static let weightRange: ClosedRange<Double> = 30...300
    /// Ajuste manual máximo sobre la sugerencia, en kcal, y su paso.
    static let adjustmentRange: ClosedRange<Double> = -500...500
    static let adjustmentStep: Double = 50

    private(set) var step: Step = .welcome
    var name: String = ""
    var sex: Sex = .other
    var birthDate: Date
    var heightText: String
    var weightText: String
    var activity: ActivityLevel = .moderate {
        didSet { if oldValue != activity { kcalAdjustment = 0 } }
    }
    var goal: WeightGoalDirection = .maintain {
        didSet { if oldValue != goal { kcalAdjustment = 0 } }
    }
    /// Ajuste manual de la sugerencia, dentro de `adjustmentRange` y en pasos de `adjustmentStep`.
    var kcalAdjustment: Double = 0

    let now: Date
    let calendar: Calendar

    /// Prefill desde el perfil existente y el último pesaje, si los hay.
    init(
        profile: UserProfile?,
        latestWeightKg: Double?,
        now: Date = .now,
        calendar: Calendar = .current,
        includesHealthStep: Bool = FeatureFlags.appleHealth
    ) {
        steps = Step.allCases.filter { $0 != .health || includesHealthStep }
        self.now = now
        self.calendar = calendar
        let defaultBirth = calendar.date(byAdding: .year, value: -30, to: now) ?? now
        if let profile {
            name = profile.name
            sex = profile.sex
            birthDate = profile.birthDate ?? defaultBirth
            heightText = Self.text(profile.heightCm)
            activity = profile.activityLevel
            goal = profile.goalDirection
        } else {
            birthDate = defaultBirth
            heightText = Self.text(175)
        }
        weightText = latestWeightKg.map { Self.text($0) } ?? ""
    }

    // MARK: Valores validados

    var age: Int? {
        EnergyMath.age(from: birthDate, now: now, calendar: calendar)
    }

    var heightCm: Double? {
        Self.parse(heightText).flatMap { Self.heightRange.contains($0) ? $0 : nil }
    }

    var weightKg: Double? {
        Self.parse(weightText).flatMap { Self.weightRange.contains($0) ? $0 : nil }
    }

    /// Rango de fechas de nacimiento permitido (14–100 años).
    var birthDateRange: ClosedRange<Date> {
        let earliest = calendar.date(byAdding: .year, value: -Self.ageRange.upperBound, to: now) ?? now
        let latest = calendar.date(byAdding: .year, value: -Self.ageRange.lowerBound, to: now) ?? now
        return earliest...latest
    }

    /// Sugerencia calórica con los datos válidos. Nil si falta algún dato.
    var suggestion: CalorieSuggestion? {
        guard let age, let heightCm, let weightKg, Self.ageRange.contains(age) else { return nil }
        return EnergyMath.suggestCalories(
            weightKg: weightKg,
            heightCm: heightCm,
            ageYears: age,
            sex: sex,
            activity: activity,
            direction: goal
        )
    }

    /// Objetivo diario final: sugerencia más ajuste manual.
    var targetKcal: Double? {
        suggestion.map { $0.targetKcal + kcalAdjustment }
    }

    /// Macros del objetivo final (se recalculan al ajustar kcal).
    var macros: (proteinG: Double, fatG: Double, carbsG: Double)? {
        guard let targetKcal, let weightKg else { return nil }
        return EnergyMath.macroTargets(targetKcal: targetKcal, weightKg: weightKg)
    }

    // MARK: Validación y navegación

    /// Validación del paso actual: el botón Continuar solo se habilita si es true.
    var canContinue: Bool {
        switch step {
        case .welcome, .activity, .health: true
        case .about: age.map { Self.ageRange.contains($0) } ?? false
        case .body: heightCm != nil && weightKg != nil
        case .plan: targetKcal != nil
        }
    }

    /// Position of the current step in `steps`, starting at 0.
    var stepIndex: Int {
        steps.firstIndex(of: step) ?? 0
    }

    var isLastStep: Bool {
        stepIndex == steps.count - 1
    }

    var canGoBack: Bool {
        stepIndex > 0
    }

    func goForward() {
        guard canContinue, !isLastStep else { return }
        step = steps[stepIndex + 1]
    }

    func goBack() {
        guard canGoBack else { return }
        step = steps[stepIndex - 1]
    }

    // MARK: Guardado

    /// Escribe el perfil (con objetivos), registra el peso de hoy y marca el onboarding como terminado.
    func finish(context: ModelContext, savedAt: Date = .now) throws {
        guard let heightCm, let weightKg, let macros, let targetKcal else {
            throw OnboardingError.invalidDraft
        }
        let profile: UserProfile
        if let existing = try context.fetch(FetchDescriptor<UserProfile>()).first {
            profile = existing
        } else {
            profile = UserProfile()
            context.insert(profile)
        }
        profile.name = name.trimmingCharacters(in: .whitespacesAndNewlines)
        profile.sex = sex
        profile.birthDate = birthDate
        profile.heightCm = heightCm
        profile.activityLevel = activity
        profile.goalDirection = goal
        profile.calorieGoal = targetKcal
        profile.proteinGoal = macros.proteinG
        profile.fatGoal = macros.fatG
        profile.carbsGoal = macros.carbsG
        profile.hasCompletedOnboarding = true
        context.insert(BodyMeasurement(date: savedAt, weightKg: weightKg))
        do {
            try context.save()
        } catch {
            context.rollback()
            throw error
        }
    }

    // MARK: Helpers

    /// Acepta coma o punto decimal y redondea a una cifra decimal.
    static func parse(_ text: String) -> Double? {
        let normalized = text.trimmingCharacters(in: .whitespaces).replacingOccurrences(of: ",", with: ".")
        guard let value = Double(normalized), value.isFinite else { return nil }
        return (value * 10).rounded() / 10
    }

    private static func text(_ value: Double) -> String {
        value.formatted(.number.precision(.fractionLength(0...1)))
    }
}
