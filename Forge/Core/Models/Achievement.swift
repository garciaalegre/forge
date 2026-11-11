import Foundation
import SwiftData

enum AchievementKind: String, Codable, CaseIterable, Identifiable {
    case personalRecord, longestRun, fastestPace, streak, weightGoal, milestone

    var id: String { rawValue }

    var title: String {
        switch self {
        case .personalRecord: "Récord personal"
        case .longestRun: "Tirada más larga"
        case .fastestPace: "Mejor ritmo"
        case .streak: "Racha"
        case .weightGoal: "Objetivo de peso"
        case .milestone: "Hito"
        }
    }

    var symbol: String {
        switch self {
        case .personalRecord: "medal.fill"
        case .longestRun: "figure.run"
        case .fastestPace: "speedometer"
        case .streak: "flame.fill"
        case .weightGoal: "scalemass.fill"
        case .milestone: "flag.checkered"
        }
    }
}

@Model
final class Achievement {
    var id: UUID = UUID()
    var date: Date = Date.now
    var kindRaw: String = AchievementKind.milestone.rawValue
    var title: String = ""
    var detail: String = ""
    /// Valor numérico del logro en unidades base (kg, metros, segundos, días...).
    var value: Double = 0

    var kind: AchievementKind {
        get { AchievementKind(rawValue: kindRaw) ?? .milestone }
        set { kindRaw = newValue.rawValue }
    }

    init(date: Date = .now, kind: AchievementKind = .milestone, title: String = "", detail: String = "", value: Double = 0) {
        self.date = date
        self.kindRaw = kind.rawValue
        self.title = title
        self.detail = detail
        self.value = value
    }
}
