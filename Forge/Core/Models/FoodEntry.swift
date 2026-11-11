import Foundation
import SwiftData

enum MealType: String, Codable, CaseIterable, Identifiable {
    case breakfast, lunch, dinner, snack

    var id: String { rawValue }

    var title: String {
        switch self {
        case .breakfast: "Desayuno"
        case .lunch: "Comida"
        case .dinner: "Cena"
        case .snack: "Snack"
        }
    }

    var symbol: String {
        switch self {
        case .breakfast: "sunrise.fill"
        case .lunch: "sun.max.fill"
        case .dinner: "moon.fill"
        case .snack: "carrot.fill"
        }
    }
}

enum FoodSource: String, Codable, CaseIterable, Identifiable {
    case manual, photo, recipe

    var id: String { rawValue }

    var title: String {
        switch self {
        case .manual: "Manual"
        case .photo: "Foto"
        case .recipe: "Receta"
        }
    }

    var symbol: String {
        switch self {
        case .manual: "pencil"
        case .photo: "camera.fill"
        case .recipe: "book.fill"
        }
    }
}

@Model
final class FoodEntry {
    var id: UUID = UUID()
    var date: Date = Date.now
    var mealRaw: String = MealType.snack.rawValue
    var name: String = ""
    var servingDescription: String = ""
    var kcal: Double = 0
    var proteinG: Double = 0
    var carbsG: Double = 0
    var fatG: Double = 0
    @Attribute(.externalStorage) var photoData: Data?
    var sourceRaw: String = FoodSource.manual.rawValue
    var notes: String = ""
    @Relationship(deleteRule: .nullify)
    var recipe: Recipe?

    var meal: MealType {
        get { MealType(rawValue: mealRaw) ?? .snack }
        set { mealRaw = newValue.rawValue }
    }

    var source: FoodSource {
        get { FoodSource(rawValue: sourceRaw) ?? .manual }
        set { sourceRaw = newValue.rawValue }
    }

    init(
        date: Date = .now,
        meal: MealType = .snack,
        name: String = "",
        servingDescription: String = "",
        kcal: Double = 0,
        proteinG: Double = 0,
        carbsG: Double = 0,
        fatG: Double = 0,
        source: FoodSource = .manual
    ) {
        self.date = date
        self.mealRaw = meal.rawValue
        self.name = name
        self.servingDescription = servingDescription
        self.kcal = kcal
        self.proteinG = proteinG
        self.carbsG = carbsG
        self.fatG = fatG
        self.sourceRaw = source.rawValue
    }
}
