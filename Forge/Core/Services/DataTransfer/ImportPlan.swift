import Foundation

enum ImportSeverity: Sendable {
    /// Impide importar: hay que corregir el archivo.
    case error
    /// Se puede importar, pero conviene saberlo (p. ej. ejercicios que se crearán).
    case warning
}

/// Aviso o error de validación. `path` es la ruta del campo, p. ej. "routines[2].exercises[0].sets".
struct ImportIssue: Identifiable {
    let id = UUID()
    let severity: ImportSeverity
    let path: String
    let message: String

    var text: String {
        path.isEmpty ? message : "\(path): \(message)"
    }
}

/// Tipos de contenido importables, en el orden en que se muestran.
enum ImportKind: CaseIterable {
    case exercises, routines, workouts, recipes, foodEntries, pantry, mealPlan, shopping, cardio, bodyMeasurements, sleep

    var title: String {
        switch self {
        case .exercises: "Ejercicios"
        case .routines: "Rutinas"
        case .workouts: "Entrenos"
        case .recipes: "Recetas"
        case .foodEntries: "Comidas registradas"
        case .pantry: "Despensa"
        case .mealPlan: "Plan de comidas"
        case .shopping: "Lista de la compra"
        case .cardio: "Cardio"
        case .bodyMeasurements: "Pesajes"
        case .sleep: "Sueño"
        }
    }
}

/// Contenido normalizado y validado, listo para aplicar. Solo contiene valores, nunca modelos de SwiftData.
struct ImportPlan {
    var exercises: [PlanExercise] = []
    var routines: [PlanRoutine] = []
    var workouts: [PlanWorkout] = []
    var recipes: [PlanRecipe] = []
    var foodEntries: [PlanFoodEntry] = []
    var pantry: [PlanPantryItem] = []
    var mealPlan: [PlanMealEntry] = []
    var shopping: [PlanShoppingItem] = []
    var cardio: [PlanCardio] = []
    var bodyMeasurements: [PlanBodyMeasurement] = []
    var sleep: [PlanSleep] = []

    func count(of kind: ImportKind) -> Int {
        switch kind {
        case .exercises: exercises.count
        case .routines: routines.count
        case .workouts: workouts.count
        case .recipes: recipes.count
        case .foodEntries: foodEntries.count
        case .pantry: pantry.count
        case .mealPlan: mealPlan.count
        case .shopping: shopping.count
        case .cardio: cardio.count
        case .bodyMeasurements: bodyMeasurements.count
        case .sleep: sleep.count
        }
    }

    var isEmpty: Bool {
        ImportKind.allCases.allSatisfy { count(of: $0) == 0 }
    }
}

struct PlanExercise {
    var name: String
    var muscle: MuscleGroup?
    var equipment: Equipment?
    var notes: String
}

struct PlanRoutine {
    var name: String
    var notes: String
    var weekday: Int?
    var exercises: [PlanRoutineExercise]
}

struct PlanRoutineExercise {
    var exerciseName: String
    var muscle: MuscleGroup?
    var equipment: Equipment?
    var sets: Int
    var repsMin: Int
    var repsMax: Int
    var restSeconds: Double
    var notes: String
}

struct PlanWorkout {
    var name: String
    var startedAt: Date
    var endedAt: Date
    var notes: String
    var exercises: [PlanWorkoutExercise]
}

struct PlanWorkoutExercise {
    var exerciseName: String
    var notes: String
    var sets: [PlanSet]
}

struct PlanSet {
    var weightKg: Double
    var reps: Int
    var rpe: Double?
    var kind: SetKind
}

struct PlanRecipe {
    var name: String
    var summary: String
    var servings: Int
    var prepMinutes: Int
    var kcalPerServing: Double
    var proteinPerServing: Double
    var carbsPerServing: Double
    var fatPerServing: Double
    var ingredients: [PlanIngredient]
    var steps: [String]
    var isFavorite: Bool
}

struct PlanIngredient {
    var name: String
    var quantity: String
    var amount: Double?
    var unit: String?
}

struct PlanFoodEntry {
    var date: Date
    var meal: MealType
    var name: String
    var servingDescription: String
    var kcal: Double
    var proteinG: Double
    var carbsG: Double
    var fatG: Double
    var source: FoodSource
    var notes: String
    var recipeName: String?
}

struct PlanPantryItem {
    var name: String
    var quantity: Double
    var unit: String
    var category: PantryCategory
    var expiresAt: Date?
    var minimumQuantity: Double?
    var notes: String
}

struct PlanMealEntry {
    var date: Date
    var meal: MealType
    var recipeName: String?
    var customName: String
    var servings: Double
    var notes: String
    var isLogged: Bool
}

struct PlanShoppingItem {
    var name: String
    var quantity: Double
    var unit: String
    var category: PantryCategory
    var isChecked: Bool
    var source: ShoppingSource
    var notes: String
}

struct PlanCardio {
    var kind: CardioKind
    var name: String
    var startedAt: Date
    var durationSeconds: Double
    var distanceMeters: Double
    var elevationGainMeters: Double
    var kcal: Double
    var avgHeartRate: Double?
    var notes: String
    var route: [RoutePoint]
}

struct PlanBodyMeasurement {
    var date: Date
    var weightKg: Double
    var bodyFatPercent: Double?
    var notes: String
}

struct PlanSleep {
    var bedtime: Date
    var wakeTime: Date
    var quality: Int
    var awakenings: Int
    var notes: String
    var source: SleepSource
    var healthSampleID: String?
}
