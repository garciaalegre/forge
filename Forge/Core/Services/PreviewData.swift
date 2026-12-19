import Foundation
import SwiftData

/// Contenedor en memoria con datos de ejemplo para previews.
@MainActor
enum PreviewData {
    static let container: ModelContainer = {
        do {
            let container = try AppContainer.makeModelContainer(inMemory: true)
            try populate(container.mainContext)
            return container
        } catch {
            fatalError("No se pudo crear PreviewData: \(error)")
        }
    }()

    private static func populate(_ context: ModelContext) throws {
        try AppContainer.seedIfNeeded(in: context)

        if let profile = try context.fetch(FetchDescriptor<UserProfile>()).first {
            profile.name = "Alex"
            profile.heightCm = 178
            profile.sex = .male
            profile.targetWeightKg = 78
            profile.sleepGoalHours = 8
            profile.hasCompletedOnboarding = true
        }

        let exercises = try context.fetch(FetchDescriptor<Exercise>())
        func exercise(_ name: String) -> Exercise? {
            exercises.first { $0.name == name }
        }

        // Nutrición: 2 semanas de cuatro comidas al día.
        let meals: [(MealType, String, Double, Double, Double, Double)] = [
            (.breakfast, "Tostadas con aguacate", 320, 12, 35, 16),
            (.lunch, "Pollo con arroz", 580, 45, 60, 12),
            (.snack, "Yogur griego con fruta", 180, 15, 20, 4),
            (.dinner, "Salmón con verduras", 480, 36, 20, 26),
        ]
        for day in 0..<14 {
            for (index, meal) in meals.enumerated() {
                context.insert(
                    FoodEntry(
                        date: date(daysAgo: day, hour: 8 + index * 4),
                        meal: meal.0,
                        name: meal.1,
                        servingDescription: "1 ración",
                        kcal: meal.2 + Double(day % 3) * 10,
                        proteinG: meal.3,
                        carbsG: meal.4,
                        fatG: meal.5,
                        source: day % 4 == 0 ? .photo : .manual
                    )
                )
            }
        }

        // Recetas
        let bowl = Recipe(
            name: "Bowl de pollo y quinoa",
            summary: "Bowl alto en proteína para la semana.",
            servings: 2,
            prepMinutes: 25,
            steps: ["Cuece la quinoa.", "Saltea el pollo con especias.", "Monta el bowl con verduras."],
            isFavorite: true
        )
        bowl.kcalPerServing = 480
        bowl.proteinPerServing = 38
        bowl.carbsPerServing = 50
        bowl.fatPerServing = 12
        context.insert(bowl)
        for (order, item) in [("Pechuga de pollo", "300 g"), ("Quinoa cocida", "160 g"), ("Pepino", "1 unidad"), ("Aguacate", "1/2 unidad")].enumerated() {
            context.insert(RecipeIngredient(name: item.0, quantity: item.1, order: order, recipe: bowl))
        }

        let oats = Recipe(name: "Overnight oats", summary: "Desayuno preparado la noche anterior.", servings: 1, prepMinutes: 5, steps: ["Mezcla avena, leche y yogur.", "Reposa en nevera toda la noche."])
        oats.kcalPerServing = 390
        oats.proteinPerServing = 18
        oats.carbsPerServing = 52
        oats.fatPerServing = 11
        context.insert(oats)
        context.insert(RecipeIngredient(name: "Copos de avena", quantity: "60 g", order: 0, recipe: oats))
        context.insert(RecipeIngredient(name: "Leche semidesnatada", quantity: "150 ml", order: 1, recipe: oats))
        context.insert(RecipeIngredient(name: "Yogur griego", quantity: "100 g", order: 2, recipe: oats))

        // Rutinas
        let push = Routine(name: "Empuje", notes: "Pecho, hombros y tríceps", order: 0, weekday: 1)
        let pull = Routine(name: "Tirón", notes: "Espalda y bíceps", order: 1, weekday: 3)
        let plans: [(Routine, [(String, Int, Int, Int, Double)])] = [
            (push, [
                ("Press de banca", 4, 6, 8, 120),
                ("Press militar con barra", 3, 8, 10, 90),
                ("Elevaciones laterales", 3, 12, 15, 60),
                ("Extensión de tríceps en polea", 3, 10, 12, 60),
            ]),
            (pull, [
                ("Dominadas", 4, 6, 10, 120),
                ("Remo con barra", 4, 8, 10, 90),
                ("Jalón al pecho", 3, 10, 12, 75),
                ("Curl con barra", 3, 8, 12, 60),
            ]),
        ]
        for (routine, items) in plans {
            context.insert(routine)
            for (order, item) in items.enumerated() {
                let routineExercise = RoutineExercise(
                    order: order,
                    exercise: exercise(item.0),
                    targetSets: item.1,
                    targetRepsMin: item.2,
                    targetRepsMax: item.3,
                    restSeconds: item.4
                )
                routineExercise.routine = routine
                context.insert(routineExercise)
            }
        }

        // Entrenos: 6 sesiones en las últimas 2 semanas, alternando rutinas.
        for index in 0..<6 {
            let routine = index % 2 == 0 ? push : pull
            let start = date(daysAgo: 2 * index + 1, hour: 18)
            let session = WorkoutSession(
                name: routine.name,
                startedAt: start,
                endedAt: start.addingTimeInterval(55 * 60),
                routine: routine
            )
            context.insert(session)
            for (order, routineExercise) in routine.sortedExercises.enumerated() {
                let workoutExercise = WorkoutExercise(order: order, exercise: routineExercise.exercise, session: session)
                context.insert(workoutExercise)
                let baseWeight = routineExercise.exercise?.equipment == .bodyweight ? 0 : 30 + Double(order) * 10 + Double(index) * 1.25
                for setIndex in 0..<routineExercise.targetSets {
                    context.insert(
                        WorkoutSet(
                            order: setIndex,
                            weightKg: baseWeight,
                            reps: routineExercise.targetRepsMin + setIndex % 2,
                            rpe: 8,
                            isCompleted: true,
                            workoutExercise: workoutExercise
                        )
                    )
                }
            }
        }

        // Cardio: 5 actividades con ruta simulada.
        let cardioSpecs: [(CardioKind, String, Int, Double, Double, Double)] = [
            (.run, "Rodaje por el Retiro", 1, 5230, 1910, 40),
            (.run, "Tirada larga", 4, 10120, 3300, 60),
            (.walk, "Paseo de recuperación", 6, 3400, 2520, 15),
            (.cycle, "Ruta en bici", 9, 22500, 3900, 120),
            (.hike, "Senderismo en la sierra", 13, 8900, 9600, 620),
        ]
        for spec in cardioSpecs {
            let start = date(daysAgo: spec.2, hour: 7)
            let activity = CardioActivity(
                kind: spec.0,
                name: spec.1,
                startedAt: start,
                durationSeconds: spec.4,
                distanceMeters: spec.3,
                elevationGainMeters: spec.5,
                kcal: spec.3 / 1000 * 65,
                avgHeartRate: 148
            )
            try activity.setRoute(samplePoints(count: 60, start: start, duration: spec.4))
            context.insert(activity)
        }

        // Peso: 10 mediciones semanales a la baja.
        for index in 0..<10 {
            context.insert(
                BodyMeasurement(
                    date: date(daysAgo: (9 - index) * 7, hour: 7),
                    weightKg: 84 - Double(index) * 0.5,
                    bodyFatPercent: 19 - Double(index) * 0.2
                )
            )
        }

        context.insert(
            Achievement(
                date: date(daysAgo: 3),
                kind: .personalRecord,
                title: "Récord en press de banca",
                detail: "1RM estimado de 100 kg",
                value: 100
            )
        )
        context.insert(
            Achievement(
                date: date(daysAgo: 1),
                kind: .streak,
                title: "Racha de 7 días",
                detail: "Registro de comidas cada día",
                value: 7
            )
        )

        try populatePlanning(context)
        try context.save()
    }

    private static func date(daysAgo: Int, hour: Int = 12) -> Date {
        let calendar = Calendar.current
        let day = calendar.date(byAdding: .day, value: -daysAgo, to: .now) ?? .now
        return calendar.date(bySettingHour: hour, minute: 0, second: 0, of: day) ?? day
    }

    /// Ruta circular aproximada alrededor del Retiro, de Madrid.
    private static func samplePoints(count: Int, start: Date, duration: Double) -> [RoutePoint] {
        let centerLatitude = 40.4153
        let centerLongitude = -3.6844
        return (0..<count).map { step in
            let fraction = Double(step) / Double(count - 1)
            let angle = 2 * Double.pi * fraction
            return RoutePoint(
                latitude: centerLatitude + 0.004 * sin(angle),
                longitude: centerLongitude + 0.0055 * cos(angle),
                altitude: 650 + 15 * sin(angle * 2),
                timestamp: start.addingTimeInterval(duration * fraction)
            )
        }
    }
}
