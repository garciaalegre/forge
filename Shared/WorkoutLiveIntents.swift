import AppIntents

/// Marca como hecha la serie actual (con peso y reps de la vez anterior si están vacíos) y arranca el descanso.
struct CompleteCurrentSetIntent: LiveActivityIntent {
    static let title: LocalizedStringResource = "Completar serie"
    static let description = IntentDescription("Marca la serie actual como hecha y arranca el descanso.")
    static let openAppWhenRun: Bool = false

    func perform() async throws -> some IntentResult {
        await LiveActivityActions.send(.completeCurrentSet)
        return .result()
    }
}

/// Termina el descanso en curso y deja lista la siguiente serie.
struct SkipRestIntent: LiveActivityIntent {
    static let title: LocalizedStringResource = "Saltar descanso"
    static let description = IntentDescription("Termina el descanso y pasa a la siguiente serie.")
    static let openAppWhenRun: Bool = false

    func perform() async throws -> some IntentResult {
        await LiveActivityActions.send(.skipRest)
        return .result()
    }
}
