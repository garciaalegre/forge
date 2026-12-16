import Foundation
import SwiftData

extension ForgeImporter {
    /// Escribe una vista previa válida en la base de datos. Es la única parte de la importación que modifica datos.
    static func apply(_ preview: ImportPreview, options: ImportOptions = ImportOptions(), in context: ModelContext) throws -> ImportResult {
        guard preview.canImport else { throw DataTransferError.invalidPreview }
        let application = try ImportApplication(context: context, policy: options.existingPolicy)
        try application.insertAll(preview.plan)
        try context.save()
        return application.result()
    }
}

/// Estado de una importación en curso: biblioteca de ejercicios, recetas ya conocidas y contadores.
final class ImportApplication {
    let context: ModelContext
    let policy: ExistingItemPolicy
    private var exercises: [String: Exercise] = [:]
    private var recipes: [String: Recipe] = [:]
    private var inserted: [ImportKind: Int] = [:]
    private var skipped = 0

    init(context: ModelContext, policy: ExistingItemPolicy) throws {
        self.context = context
        self.policy = policy
        for exercise in try context.fetch(FetchDescriptor<Exercise>()) {
            let key = DataTransferText.key(exercise.name)
            if exercises[key] == nil {
                exercises[key] = exercise
            }
        }
        for recipe in try context.fetch(FetchDescriptor<Recipe>()) {
            let key = DataTransferText.key(recipe.name)
            if recipes[key] == nil {
                recipes[key] = recipe
            }
        }
    }

    func result() -> ImportResult {
        let rows = ImportKind.allCases
            .map { ImportCountRow(title: $0.title, count: inserted[$0] ?? 0) }
            .filter { $0.count > 0 }
        let created = inserted[.exercises] ?? 0
        return ImportResult(rows: rows, skipped: skipped, createdExercises: created)
    }

    func insertAll(_ plan: ImportPlan) throws {
        for item in plan.exercises {
            _ = libraryExercise(named: item.name, muscle: item.muscle, equipment: item.equipment, notes: item.notes)
        }
        try insertRoutines(plan.routines)
        try insertWorkouts(plan.workouts)
        try insertRecipes(plan.recipes)
        insertFoodEntries(plan.foodEntries)
        insertMealPlan(plan.mealPlan)
        insertPantry(plan.pantry)
        insertShopping(plan.shopping)
        try insertCardio(plan.cardio)
        insertBodyMeasurements(plan.bodyMeasurements)
        insertSleep(plan.sleep)
    }

    // MARK: Ejercicios

    /// Devuelve el ejercicio de la biblioteca con ese nombre, o crea uno personalizado.
    func libraryExercise(named name: String, muscle: MuscleGroup?, equipment: Equipment?, notes: String = "") -> Exercise {
        let key = DataTransferText.key(name)
        if let existing = exercises[key] {
            return existing
        }
        let created = Exercise(name: name, muscle: muscle ?? .fullBody, equipment: equipment ?? .other, isCustom: true, notes: notes)
        context.insert(created)
        exercises[key] = created
        count(.exercises)
        return created
    }

    // MARK: Rutinas y entrenos

    private func insertRoutines(_ items: [PlanRoutine]) throws {
        var existing = try context.fetch(FetchDescriptor<Routine>())
        for item in items {
            let key = DataTransferText.key(item.name)
            if let index = existing.firstIndex(where: { DataTransferText.key($0.name) == key }) {
                if policy == .skip {
                    skipped += 1
                    continue
                }
                context.delete(existing[index])
                existing.remove(at: index)
            }

            let routine = Routine(
                name: item.name,
                notes: item.notes,
                order: (existing.map(\.order).max() ?? -1) + 1,
                weekday: item.weekday
            )
            context.insert(routine)
            for (index, planned) in item.exercises.enumerated() {
                let entry = RoutineExercise(
                    order: index,
                    exercise: libraryExercise(named: planned.exerciseName, muscle: planned.muscle, equipment: planned.equipment),
                    targetSets: planned.sets,
                    targetRepsMin: planned.repsMin,
                    targetRepsMax: planned.repsMax,
                    restSeconds: planned.restSeconds
                )
                entry.notes = planned.notes
                entry.routine = routine
                context.insert(entry)
            }
            existing.append(routine)
            count(.routines)
        }
    }

    private func insertWorkouts(_ items: [PlanWorkout]) throws {
        for item in items {
            let session = WorkoutSession(name: item.name, startedAt: item.startedAt, endedAt: item.endedAt)
            session.notes = item.notes
            context.insert(session)
            for (index, planned) in item.exercises.enumerated() {
                let entry = WorkoutExercise(
                    order: index,
                    exercise: libraryExercise(named: planned.exerciseName, muscle: nil, equipment: nil),
                    session: session
                )
                entry.notes = planned.notes
                context.insert(entry)
                for (setIndex, set) in planned.sets.enumerated() {
                    context.insert(WorkoutSet(
                        order: setIndex,
                        weightKg: set.weightKg,
                        reps: set.reps,
                        rpe: set.rpe,
                        kind: set.kind,
                        isCompleted: true,
                        workoutExercise: entry
                    ))
                }
            }
            count(.workouts)
        }
    }

    // MARK: Recetas

    private func insertRecipes(_ items: [PlanRecipe]) throws {
        for item in items {
            let key = DataTransferText.key(item.name)
            if let existing = recipes[key] {
                if policy == .skip {
                    skipped += 1
                    continue
                }
                context.delete(existing)
            }

            let recipe = Recipe(
                name: item.name,
                summary: item.summary,
                servings: item.servings,
                prepMinutes: item.prepMinutes,
                steps: item.steps,
                isFavorite: item.isFavorite
            )
            recipe.kcalPerServing = item.kcalPerServing
            recipe.proteinPerServing = item.proteinPerServing
            recipe.carbsPerServing = item.carbsPerServing
            recipe.fatPerServing = item.fatPerServing
            context.insert(recipe)
            for (index, ingredient) in item.ingredients.enumerated() {
                context.insert(RecipeIngredient(
                    name: ingredient.name,
                    quantity: ingredient.quantity,
                    order: index,
                    recipe: recipe,
                    amount: ingredient.amount,
                    unit: ingredient.unit
                ))
            }
            recipes[key] = recipe
            count(.recipes)
        }
    }

    /// Receta conocida (del archivo o de la app) por nombre, si existe.
    private func recipe(named name: String?) -> Recipe? {
        guard let name else { return nil }
        return recipes[DataTransferText.key(name)]
    }

    // MARK: Nutrición, despensa y compra

    private func insertFoodEntries(_ items: [PlanFoodEntry]) {
        for item in items {
            let entry = FoodEntry(
                date: item.date,
                meal: item.meal,
                name: item.name,
                servingDescription: item.servingDescription,
                kcal: item.kcal,
                proteinG: item.proteinG,
                carbsG: item.carbsG,
                fatG: item.fatG,
                source: item.source
            )
            entry.notes = item.notes
            entry.recipe = recipe(named: item.recipeName)
            context.insert(entry)
            count(.foodEntries)
        }
    }

    private func insertMealPlan(_ items: [PlanMealEntry]) {
        for item in items {
            let linked = recipe(named: item.recipeName)
            var customName = item.customName
            if linked == nil, let recipeName = item.recipeName {
                customName = recipeName
            }
            context.insert(MealPlanEntry(
                date: item.date,
                meal: item.meal,
                customName: customName,
                recipe: linked,
                servings: item.servings,
                notes: item.notes,
                isLogged: item.isLogged
            ))
            count(.mealPlan)
        }
    }

    private func insertPantry(_ items: [PlanPantryItem]) {
        for item in items {
            context.insert(PantryItem(
                name: item.name,
                quantity: item.quantity,
                unit: item.unit,
                category: item.category,
                expiresAt: item.expiresAt,
                minimumQuantity: item.minimumQuantity,
                notes: item.notes
            ))
            count(.pantry)
        }
    }

    private func insertShopping(_ items: [PlanShoppingItem]) {
        for item in items {
            context.insert(ShoppingItem(
                name: item.name,
                quantity: item.quantity,
                unit: item.unit,
                category: item.category,
                isChecked: item.isChecked,
                source: item.source,
                notes: item.notes
            ))
            count(.shopping)
        }
    }

    // MARK: Cardio, pesajes y sueño

    private func insertCardio(_ items: [PlanCardio]) throws {
        for item in items {
            let activity = CardioActivity(
                kind: item.kind,
                name: item.name,
                startedAt: item.startedAt,
                durationSeconds: item.durationSeconds,
                distanceMeters: item.distanceMeters,
                elevationGainMeters: item.elevationGainMeters,
                kcal: item.kcal,
                avgHeartRate: item.avgHeartRate
            )
            activity.notes = item.notes
            try activity.setRoute(item.route)
            context.insert(activity)
            count(.cardio)
        }
    }

    private func insertBodyMeasurements(_ items: [PlanBodyMeasurement]) {
        for item in items {
            context.insert(BodyMeasurement(
                date: item.date,
                weightKg: item.weightKg,
                bodyFatPercent: item.bodyFatPercent,
                notes: item.notes
            ))
            count(.bodyMeasurements)
        }
    }

    private func insertSleep(_ items: [PlanSleep]) {
        for item in items {
            context.insert(SleepSession(
                bedtime: item.bedtime,
                wakeTime: item.wakeTime,
                quality: item.quality,
                awakenings: item.awakenings,
                notes: item.notes,
                source: item.source,
                healthSampleID: item.healthSampleID
            ))
            count(.sleep)
        }
    }

    private func count(_ kind: ImportKind) {
        inserted[kind, default: 0] += 1
    }
}
