import Foundation
import SwiftData

@Model
final class BodyMeasurement {
    var id: UUID = UUID()
    var date: Date = Date.now
    var weightKg: Double = 0
    var bodyFatPercent: Double?
    var notes: String = ""

    init(date: Date = .now, weightKg: Double = 0, bodyFatPercent: Double? = nil, notes: String = "") {
        self.date = date
        self.weightKg = weightKg
        self.bodyFatPercent = bodyFatPercent
        self.notes = notes
    }
}
