import Foundation
import SwiftData

/// Datos de una noche introducida a mano, antes de guardarla.
struct SleepDraft {
    var bedtime: Date
    var wakeTime: Date
    var quality: Int
    var awakenings: Int
    var notes: String
}

/// Escrituras de sueño en SwiftData. Los errores se lanzan para que la vista los muestre en un alert.
@MainActor
enum SleepPersistence {
    static let streakTitle = "Siete noches seguidas en tu objetivo de sueño"
    static let streakLength = 7

    /// Crea una noche manual.
    @discardableResult
    static func insertManual(_ draft: SleepDraft, in context: ModelContext) throws -> SleepSession {
        let session = SleepSession(
            bedtime: draft.bedtime,
            wakeTime: draft.wakeTime,
            quality: draft.quality,
            awakenings: draft.awakenings,
            notes: draft.notes,
            source: .manual
        )
        context.insert(session)
        try context.save()
        return session
    }

    /// Aplica los cambios de una noche existente.
    static func update(_ session: SleepSession, with draft: SleepDraft, in context: ModelContext) throws {
        session.bedtime = draft.bedtime
        session.wakeTime = draft.wakeTime
        session.quality = draft.quality
        session.awakenings = draft.awakenings
        session.notes = draft.notes
        try context.save()
    }

    /// Importa las noches de Salud que aún no están en Forge. Devuelve cuántas se añadieron.
    static func importNights(_ nights: [HealthSleepNight], existing sessions: [SleepSession], in context: ModelContext) throws -> Int {
        let fresh = SleepHealthGrouping.importable(
            nights,
            existingHealthIDs: Set(sessions.compactMap(\.healthSampleID)),
            existing: sessions.map { (bedtime: $0.bedtime, wakeTime: $0.wakeTime) }
        )
        for night in fresh {
            context.insert(SleepSession(
                bedtime: night.bedtime,
                wakeTime: night.wakeTime,
                awakenings: night.awakenings,
                source: .health,
                healthSampleID: night.id
            ))
        }
        if !fresh.isEmpty {
            try context.save()
        }
        return fresh.count
    }

    /// Crea el logro de racha la primera vez que se llega a 7 noches seguidas en objetivo.
    /// `sessions` debe incluir la noche recién guardada. Devuelve true si se creó el logro.
    @discardableResult
    static func recordStreakIfReached(
        sessions: [SleepSession],
        goalHours: Double,
        achievements: [Achievement],
        in context: ModelContext
    ) throws -> Bool {
        guard !achievements.contains(where: { $0.title == streakTitle }),
              SleepMath.goalStreak(sessions, goalHours: goalHours) >= streakLength,
              let last = sessions.max(by: { $0.wakeTime < $1.wakeTime }) else { return false }
        context.insert(Achievement(
            date: last.wakeTime,
            kind: .milestone,
            title: streakTitle,
            detail: "Objetivo de \(SleepFormat.hours(goalHours)) cumplido",
            value: Double(streakLength)
        ))
        try context.save()
        return true
    }
}
