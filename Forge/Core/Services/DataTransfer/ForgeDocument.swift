import Foundation

/// Documento de intercambio "forge" (versión 1). Todos los campos son opcionales a propósito:
/// la validación (`ForgeValidator`) informa con la ruta exacta del campo que falla.
/// Las fechas aceptan ISO 8601 o "yyyy-MM-dd"; los enums van por su rawValue o su título en español.
struct ForgeDocument: Codable {
    static let formatName = "forge"
    static let currentVersion = 1

    var format: String?
    var version: Int?
    var exercises: [ExerciseDTO]?
    var routines: [RoutineDTO]?
    var workouts: [WorkoutDTO]?
    var recipes: [RecipeDTO]?
    var foodEntries: [FoodEntryDTO]?
    var pantry: [PantryDTO]?
    var mealPlan: [MealPlanDTO]?
    var shopping: [ShoppingDTO]?
    var cardio: [CardioDTO]?
    var bodyMeasurements: [BodyMeasurementDTO]?
    var sleep: [SleepDTO]?
}

struct ExerciseDTO: Codable {
    var name: String?
    var muscle: String?
    var equipment: String?
    var notes: String?
}

struct RoutineDTO: Codable {
    var name: String?
    var weekday: Int?
    var notes: String?
    var exercises: [RoutineExerciseDTO]?
}

struct RoutineExerciseDTO: Codable {
    var name: String?
    var muscle: String?
    var equipment: String?
    var sets: Int?
    var repsMin: Int?
    var repsMax: Int?
    var restSeconds: Double?
    var notes: String?
}

struct WorkoutDTO: Codable {
    var name: String?
    var startedAt: Date?
    var endedAt: Date?
    var notes: String?
    var exercises: [WorkoutExerciseDTO]?
}

struct WorkoutExerciseDTO: Codable {
    var name: String?
    var notes: String?
    var sets: [WorkoutSetDTO]?
}

struct WorkoutSetDTO: Codable {
    var weightKg: Double?
    var reps: Int?
    var rpe: Double?
    var kind: String?
}

struct RecipeDTO: Codable {
    var name: String?
    var summary: String?
    var servings: Int?
    var prepMinutes: Int?
    var kcalPerServing: Double?
    var proteinPerServing: Double?
    var carbsPerServing: Double?
    var fatPerServing: Double?
    var ingredients: [IngredientDTO]?
    var steps: [String]?
    var isFavorite: Bool?
}

struct IngredientDTO: Codable {
    var name: String?
    var quantity: String?
    var amount: Double?
    var unit: String?
}

struct FoodEntryDTO: Codable {
    var date: Date?
    var meal: String?
    var name: String?
    var servingDescription: String?
    var kcal: Double?
    var proteinG: Double?
    var carbsG: Double?
    var fatG: Double?
    var source: String?
    var notes: String?
    /// Nombre de una receta de Forge (si existe, se enlaza).
    var recipe: String?
}

struct PantryDTO: Codable {
    var name: String?
    var quantity: Double?
    var unit: String?
    var category: String?
    var expiresAt: Date?
    var minimumQuantity: Double?
    var notes: String?
}

struct MealPlanDTO: Codable {
    var date: Date?
    var meal: String?
    /// Nombre de una receta. Si no existe, se guarda como texto libre.
    var recipe: String?
    var customName: String?
    var servings: Double?
    var notes: String?
    var isLogged: Bool?
}

struct ShoppingDTO: Codable {
    var name: String?
    var quantity: Double?
    var unit: String?
    var category: String?
    var isChecked: Bool?
    var source: String?
    var notes: String?
}

struct CardioDTO: Codable {
    var kind: String?
    var name: String?
    var startedAt: Date?
    var durationSeconds: Double?
    var distanceMeters: Double?
    var elevationGainMeters: Double?
    var kcal: Double?
    var avgHeartRate: Double?
    var notes: String?
    var route: [RoutePointDTO]?
}

struct RoutePointDTO: Codable {
    var lat: Double?
    var lon: Double?
    var alt: Double?
    var t: Date?
}

struct BodyMeasurementDTO: Codable {
    var date: Date?
    var weightKg: Double?
    var bodyFatPercent: Double?
    var notes: String?
}

struct SleepDTO: Codable {
    var bedtime: Date?
    var wakeTime: Date?
    var quality: Int?
    var awakenings: Int?
    var notes: String?
    var source: String?
    var healthSampleID: String?
}
