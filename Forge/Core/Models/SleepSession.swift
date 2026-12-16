import Foundation
import SwiftData

enum SleepSource: String, Codable, CaseIterable, Identifiable {
    case manual, health

    var id: String { rawValue }

    var title: String {
        switch self {
        case .manual: "Manual"
        case .health: "Salud"
        }
    }

    var symbol: String {
        switch self {
        case .manual: "pencil"
        case .health: "heart.fill"
        }
    }
}

@Model
final class SleepSession {
    var id: UUID = UUID()
    var bedtime: Date = Date.now
    var wakeTime: Date = Date.now
    /// Valoración de 1 a 5. 0 = sin valorar.
    var quality: Int = 0
    var awakenings: Int = 0
    var notes: String = ""
    var sourceRaw: String = SleepSource.manual.rawValue
    /// Identificador de la muestra de Salud, para no duplicar al importar.
    var healthSampleID: String?

    var source: SleepSource {
        get { SleepSource(rawValue: sourceRaw) ?? .manual }
        set { sourceRaw = newValue.rawValue }
    }

    /// Duración del sueño en segundos.
    var durationSeconds: Double {
        max(0, wakeTime.timeIntervalSince(bedtime))
    }

    /// Día de la noche: el inicio del día en que te despiertas (la noche del 15 al 16 cuenta para el 16).
    var nightOf: Date {
        Calendar.current.startOfDay(for: wakeTime)
    }

    init(
        bedtime: Date = .now,
        wakeTime: Date = .now,
        quality: Int = 0,
        awakenings: Int = 0,
        notes: String = "",
        source: SleepSource = .manual,
        healthSampleID: String? = nil
    ) {
        self.bedtime = bedtime
        self.wakeTime = wakeTime
        self.quality = quality
        self.awakenings = awakenings
        self.notes = notes
        self.sourceRaw = source.rawValue
        self.healthSampleID = healthSampleID
    }
}
