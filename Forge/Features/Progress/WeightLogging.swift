import Foundation
import SwiftData

/// Reglas de negocio al registrar pesajes.
@MainActor
enum WeightLogging {
    /// Crea el logro "Objetivo de peso" la primera vez que un pesaje alcanza el objetivo. Devuelve el logro creado, si lo hay.
    @discardableResult
    static func recordGoalAchievementIfReached(
        weightKg: Double,
        date: Date,
        targetKg: Double?,
        existingMeasurements: [BodyMeasurement],
        achievements: [Achievement],
        in context: ModelContext
    ) -> Achievement? {
        guard targetKg != nil, !achievements.contains(where: { $0.kind == .weightGoal }) else { return nil }
        let firstWeight = existingMeasurements.min { $0.date < $1.date }?.weightKg
        guard ProgressMath.isWeightGoalReached(weightKg: weightKg, targetKg: targetKg, firstWeightKg: firstWeight),
              let targetKg else { return nil }
        let achievement = Achievement(
            date: date,
            kind: .weightGoal,
            title: "Peso objetivo alcanzado",
            detail: "\(Fmt.weight(weightKg)), objetivo \(Fmt.weight(targetKg))",
            value: weightKg
        )
        context.insert(achievement)
        return achievement
    }
}
