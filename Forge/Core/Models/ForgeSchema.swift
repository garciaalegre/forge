import SwiftData

/// Lista única de modelos persistidos. Añadir un @Model nuevo implica registrarlo aquí.
enum ForgeSchema {
    static let models: [any PersistentModel.Type] = [
        UserProfile.self,
        FoodEntry.self,
        Recipe.self,
        RecipeIngredient.self,
        Exercise.self,
        Routine.self,
        RoutineExercise.self,
        WorkoutSession.self,
        WorkoutExercise.self,
        WorkoutSet.self,
        CardioActivity.self,
        BodyMeasurement.self,
        Achievement.self,
        PantryItem.self,
        ShoppingItem.self,
        MealPlanEntry.self,
        SleepSession.self,
    ]
}
