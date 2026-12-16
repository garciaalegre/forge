import Foundation
import SwiftData

/// Copia de seguridad en formato "forge". Sin fotos, para que el archivo no sea enorme.
/// Los ejercicios de la biblioteca incluida no se exportan: se resuelven por nombre al importar.
enum ForgeExporter {
    static func makeDocument(in context: ModelContext) throws -> ForgeDocument {
        var document = ForgeDocument(format: ForgeDocument.formatName, version: ForgeDocument.currentVersion)

        let customExercises = try context.fetch(FetchDescriptor<Exercise>(predicate: #Predicate { $0.isCustom }))
        document.exercises = customExercises.map {
            ExerciseDTO(name: $0.name, muscle: $0.muscle.rawValue, equipment: $0.equipment.rawValue, notes: optional($0.notes))
        }

        let routines = try context.fetch(FetchDescriptor<Routine>(sortBy: [SortDescriptor(\.order)]))
        document.routines = routines.map { routine in
            RoutineDTO(
                name: routine.name,
                weekday: routine.weekday,
                notes: optional(routine.notes),
                exercises: routine.sortedExercises.compactMap { entry in
                    guard let name = entry.exercise?.name else { return nil }
                    return RoutineExerciseDTO(
                        name: name,
                        sets: entry.targetSets,
                        repsMin: entry.targetRepsMin,
                        repsMax: entry.targetRepsMax,
                        restSeconds: entry.restSeconds,
                        notes: optional(entry.notes)
                    )
                }
            )
        }

        let sessions = try context.fetch(FetchDescriptor<WorkoutSession>(sortBy: [SortDescriptor(\.startedAt)]))
        document.workouts = sessions.filter(\.isFinished).map { session in
            WorkoutDTO(
                name: session.name,
                startedAt: session.startedAt,
                endedAt: session.endedAt,
                notes: optional(session.notes),
                exercises: session.sortedExercises.compactMap { entry in
                    guard let name = entry.exercise?.name else { return nil }
                    return WorkoutExerciseDTO(
                        name: name,
                        notes: optional(entry.notes),
                        sets: entry.sortedSets.filter(\.isCompleted).map { set in
                            WorkoutSetDTO(weightKg: set.weightKg, reps: set.reps, rpe: set.rpe, kind: set.kind.rawValue)
                        }
                    )
                }
            )
        }

        let recipes = try context.fetch(FetchDescriptor<Recipe>(sortBy: [SortDescriptor(\.createdAt)]))
        document.recipes = recipes.map { recipe in
            RecipeDTO(
                name: recipe.name,
                summary: optional(recipe.summary),
                servings: recipe.servings,
                prepMinutes: recipe.prepMinutes,
                kcalPerServing: recipe.kcalPerServing,
                proteinPerServing: recipe.proteinPerServing,
                carbsPerServing: recipe.carbsPerServing,
                fatPerServing: recipe.fatPerServing,
                ingredients: recipe.sortedIngredients.map {
                    IngredientDTO(name: $0.name, quantity: $0.quantity, amount: $0.amount, unit: $0.unit)
                },
                steps: recipe.steps,
                isFavorite: recipe.isFavorite
            )
        }

        let foods = try context.fetch(FetchDescriptor<FoodEntry>(sortBy: [SortDescriptor(\.date)]))
        document.foodEntries = foods.map { entry in
            FoodEntryDTO(
                date: entry.date,
                meal: entry.meal.rawValue,
                name: entry.name,
                servingDescription: optional(entry.servingDescription),
                kcal: entry.kcal,
                proteinG: entry.proteinG,
                carbsG: entry.carbsG,
                fatG: entry.fatG,
                source: entry.source.rawValue,
                notes: optional(entry.notes),
                recipe: entry.recipe?.name
            )
        }

        let pantry = try context.fetch(FetchDescriptor<PantryItem>(sortBy: [SortDescriptor(\.name)]))
        document.pantry = pantry.map { item in
            PantryDTO(
                name: item.name,
                quantity: item.quantity,
                unit: item.unit,
                category: item.category.rawValue,
                expiresAt: item.expiresAt,
                minimumQuantity: item.minimumQuantity,
                notes: optional(item.notes)
            )
        }

        let plan = try context.fetch(FetchDescriptor<MealPlanEntry>(sortBy: [SortDescriptor(\.date)]))
        document.mealPlan = plan.map { entry in
            MealPlanDTO(
                date: entry.date,
                meal: entry.meal.rawValue,
                recipe: entry.recipe?.name,
                customName: optional(entry.customName),
                servings: entry.servings,
                notes: optional(entry.notes),
                isLogged: entry.isLogged
            )
        }

        let shopping = try context.fetch(FetchDescriptor<ShoppingItem>(sortBy: [SortDescriptor(\.createdAt)]))
        document.shopping = shopping.map { item in
            ShoppingDTO(
                name: item.name,
                quantity: item.quantity,
                unit: item.unit,
                category: item.category.rawValue,
                isChecked: item.isChecked,
                source: item.source.rawValue,
                notes: optional(item.notes)
            )
        }

        let activities = try context.fetch(FetchDescriptor<CardioActivity>(sortBy: [SortDescriptor(\.startedAt)]))
        document.cardio = activities.map { activity in
            let route = activity.route
            return CardioDTO(
                kind: activity.kind.rawValue,
                name: activity.name,
                startedAt: activity.startedAt,
                durationSeconds: activity.durationSeconds,
                distanceMeters: activity.distanceMeters,
                elevationGainMeters: activity.elevationGainMeters,
                kcal: activity.kcal,
                avgHeartRate: activity.avgHeartRate,
                notes: optional(activity.notes),
                route: route.isEmpty ? nil : route.map {
                    RoutePointDTO(lat: $0.latitude, lon: $0.longitude, alt: $0.altitude, t: $0.timestamp)
                }
            )
        }

        let measurements = try context.fetch(FetchDescriptor<BodyMeasurement>(sortBy: [SortDescriptor(\.date)]))
        document.bodyMeasurements = measurements.map { measurement in
            BodyMeasurementDTO(
                date: measurement.date,
                weightKg: measurement.weightKg,
                bodyFatPercent: measurement.bodyFatPercent,
                notes: optional(measurement.notes)
            )
        }

        let sleep = try context.fetch(FetchDescriptor<SleepSession>(sortBy: [SortDescriptor(\.wakeTime)]))
        document.sleep = sleep.map { session in
            SleepDTO(
                bedtime: session.bedtime,
                wakeTime: session.wakeTime,
                quality: session.quality,
                awakenings: session.awakenings,
                notes: optional(session.notes),
                source: session.source.rawValue,
                healthSampleID: session.healthSampleID
            )
        }

        return document
    }

    /// JSON completo, con fechas ISO 8601 y legible.
    static func encode(_ document: ForgeDocument) throws -> Data {
        let encoder = JSONEncoder()
        encoder.dateEncodingStrategy = .iso8601
        encoder.outputFormatting = [.prettyPrinted, .sortedKeys]
        return try encoder.encode(document)
    }

    /// Copia de seguridad lista para guardar: JSON con todos los datos de la app.
    static func backupData(in context: ModelContext) throws -> Data {
        try encode(makeDocument(in: context))
    }

    /// Nombre sugerido: "Forge-copia-AAAA-MM-DD.json".
    static func suggestedFileName(for date: Date = .now) -> String {
        "Forge-copia-\(DataTransferDate.dayString(date)).json"
    }

    /// Texto no vacío, o nil si está vacío (para no escribir campos vacíos en el JSON).
    private static func optional(_ value: String) -> String? {
        value.isEmpty ? nil : value
    }
}
