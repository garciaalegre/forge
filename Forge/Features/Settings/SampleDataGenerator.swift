#if DEBUG
import Foundation
import SwiftData

/// Datos de ejemplo realistas de las últimas 3 semanas para todas las features. Solo DEBUG; no toca PreviewData.
@MainActor
enum SampleDataGenerator {
    static func populate(_ context: ModelContext) throws {
        let exercises = try context.fetch(FetchDescriptor<Exercise>())
        func exercise(_ name: String) -> Exercise? {
            exercises.first { $0.name == name }
        }

        let routines = insertRoutines(context, exercise: exercise)
        insertSessions(context, routines: routines)
        insertMeals(context)
        try insertCardio(context)
        insertWeighIns(context)
        insertRecipes(context)
        insertAchievements(context)
        try insertPlanningData(context)

        try context.save()
    }

    // MARK: Rutinas

    private static func insertRoutines(_ context: ModelContext, exercise: (String) -> Exercise?) -> [Routine] {
        let plans: [(name: String, notes: String, weekday: Int, items: [(String, Int, Int, Int, Double)])] = [
            ("Empuje", "Pecho, hombros y tríceps", 1, [
                ("Press de banca", 4, 6, 8, 120),
                ("Press militar con barra", 3, 8, 10, 90),
                ("Elevaciones laterales", 3, 12, 15, 60),
                ("Extensión de tríceps en polea", 3, 10, 12, 60),
            ]),
            ("Tirón", "Espalda y bíceps", 3, [
                ("Dominadas", 4, 6, 10, 120),
                ("Remo con barra", 4, 8, 10, 90),
                ("Jalón al pecho", 3, 10, 12, 75),
                ("Curl con barra", 3, 8, 12, 60),
            ]),
        ]

        return plans.enumerated().map { order, plan in
            let routine = Routine(name: plan.name, notes: plan.notes, order: order, weekday: plan.weekday)
            context.insert(routine)
            for (index, item) in plan.items.enumerated() {
                let routineExercise = RoutineExercise(
                    order: index,
                    exercise: exercise(item.0),
                    targetSets: item.1,
                    targetRepsMin: item.2,
                    targetRepsMax: item.3,
                    restSeconds: item.4
                )
                routineExercise.routine = routine
                context.insert(routineExercise)
            }
            return routine
        }
    }

    // MARK: Entrenos (6 sesiones alternando rutinas)

    private static func insertSessions(_ context: ModelContext, routines: [Routine]) {
        let daysAgo = [20, 17, 13, 10, 6, 2]
        for (index, days) in daysAgo.enumerated() {
            let routine = routines[index % routines.count]
            let start = date(daysAgo: days, hour: 18)
            let session = WorkoutSession(
                name: routine.name,
                startedAt: start,
                endedAt: start.addingTimeInterval(TimeInterval(50 + (index % 3) * 6) * 60),
                routine: routine
            )
            context.insert(session)

            for (order, routineExercise) in routine.sortedExercises.enumerated() {
                let workoutExercise = WorkoutExercise(order: order, exercise: routineExercise.exercise, session: session)
                context.insert(workoutExercise)

                let isBodyweight = routineExercise.exercise?.equipment == .bodyweight
                let working = isBodyweight ? 0 : 30 + Double(order) * 10 + Double(index) * 1.25

                if order == 0 && !isBodyweight {
                    context.insert(WorkoutSet(order: 0, weightKg: (working * 0.5).rounded(), reps: 10, kind: .warmup, isCompleted: true, workoutExercise: workoutExercise))
                }
                for setIndex in 0..<routineExercise.targetSets {
                    context.insert(WorkoutSet(
                        order: setIndex + 1,
                        weightKg: working,
                        reps: routineExercise.targetRepsMin + setIndex % 2,
                        rpe: 8,
                        isCompleted: true,
                        workoutExercise: workoutExercise
                    ))
                }
            }
        }
    }

    // MARK: Nutrición (21 días, cinco comidas con variación)

    private static func insertMeals(_ context: ModelContext) {
        let meals: [(MealType, String, Double, Double, Double, Double, Int)] = [
            (.breakfast, "Tostadas con aguacate", 380, 14, 40, 20, 8),
            (.lunch, "Pollo con arroz", 620, 46, 66, 14, 14),
            (.snack, "Yogur griego con fruta", 200, 16, 22, 5, 17),
            (.dinner, "Salmón con verduras", 560, 38, 22, 30, 21),
            (.snack, "Caseína con leche", 180, 25, 12, 3, 22),
        ]
        let factors = [1.0, 0.92, 1.08, 0.97, 1.03, 0.88, 1.12]
        for day in 0...20 {
            let factor = factors[day % factors.count]
            for (index, meal) in meals.enumerated() {
                // Un día de cada cinco se omite el último snack.
                if index == 4 && day % 5 == 0 { continue }
                context.insert(FoodEntry(
                    date: date(daysAgo: day, hour: meal.6),
                    meal: meal.0,
                    name: meal.1,
                    servingDescription: "1 ración",
                    kcal: (meal.2 * factor).rounded(),
                    proteinG: (meal.3 * factor).rounded(),
                    carbsG: (meal.4 * factor).rounded(),
                    fatG: (meal.5 * factor).rounded(),
                    source: day % 4 == 0 && index == 1 ? .photo : .manual
                ))
            }
        }
    }

    // MARK: Cardio con ruta

    private static func insertCardio(_ context: ModelContext) throws {
        let specs: [(CardioKind, String, Int, Double, Double, Double)] = [
            (.run, "Rodaje suave", 1, 5230, 1910, 40),
            (.run, "Tirada larga", 5, 10120, 3300, 60),
            (.walk, "Paseo de recuperación", 8, 3400, 2520, 15),
            (.cycle, "Ruta en bici", 12, 22500, 3900, 120),
            (.run, "Series en pista", 16, 6200, 1650, 30),
        ]
        for spec in specs {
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
            try activity.setRoute(samplePoints(start: start, duration: spec.4))
            context.insert(activity)
        }
    }

    /// Ruta circular aproximada alrededor del Retiro, de Madrid.
    private static func samplePoints(start: Date, duration: Double) -> [RoutePoint] {
        let count = 60
        return (0..<count).map { step in
            let fraction = Double(step) / Double(count - 1)
            let angle = 2 * Double.pi * fraction
            return RoutePoint(
                latitude: 40.4153 + 0.004 * sin(angle),
                longitude: -3.6844 + 0.0055 * cos(angle),
                altitude: 650 + 15 * sin(angle * 2),
                timestamp: start.addingTimeInterval(duration * fraction)
            )
        }
    }

    // MARK: Peso (10 pesajes)

    private static func insertWeighIns(_ context: ModelContext) {
        let daysAgo = [20, 18, 16, 14, 12, 10, 7, 5, 3, 1]
        let weights = [83.6, 83.4, 83.5, 83.1, 83.0, 82.8, 82.9, 82.5, 82.6, 82.4]
        for (index, days) in daysAgo.enumerated() {
            context.insert(BodyMeasurement(
                date: date(daysAgo: days, hour: 7),
                weightKg: weights[index],
                bodyFatPercent: index % 2 == 0 ? 18.8 - Double(index) * 0.15 : nil,
                notes: index == 3 ? "Tras el entreno de empuje" : ""
            ))
        }
    }

    // MARK: Recetas

    private static func insertRecipes(_ context: ModelContext) {
        let wrap = Recipe(
            name: "Wrap de pavo y verduras",
            summary: "Comida rápida con mucha proteína.",
            servings: 2,
            prepMinutes: 15,
            steps: ["Saltea el pavo con especias.", "Rellena la tortilla con verduras.", "Enrolla y sirve."],
            isFavorite: true
        )
        wrap.kcalPerServing = 430
        wrap.proteinPerServing = 34
        wrap.carbsPerServing = 42
        wrap.fatPerServing = 13
        context.insert(wrap)
        context.insert(RecipeIngredient(name: "Pechuga de pavo", quantity: "200 g", order: 0, recipe: wrap))
        context.insert(RecipeIngredient(name: "Tortilla integral", quantity: "2 unidades", order: 1, recipe: wrap))
        context.insert(RecipeIngredient(name: "Lechuga y tomate", quantity: "100 g", order: 2, recipe: wrap))

        let smoothie = Recipe(name: "Batido de frutos rojos", summary: "Desayuno o merienda rápida.", servings: 1, prepMinutes: 5, steps: ["Tritura todo con hielo."])
        smoothie.kcalPerServing = 280
        smoothie.proteinPerServing = 22
        smoothie.carbsPerServing = 36
        smoothie.fatPerServing = 5
        context.insert(smoothie)
        context.insert(RecipeIngredient(name: "Frutos rojos congelados", quantity: "150 g", order: 0, recipe: smoothie))
        context.insert(RecipeIngredient(name: "Proteína de suero", quantity: "1 cacito", order: 1, recipe: smoothie))
        context.insert(RecipeIngredient(name: "Leche", quantity: "250 ml", order: 2, recipe: smoothie))
    }

    // MARK: Logros

    private static func insertAchievements(_ context: ModelContext) {
        context.insert(Achievement(date: date(daysAgo: 2), kind: .personalRecord, title: "Récord en press de banca", detail: "1RM estimado de 100 kg", value: 100))
        context.insert(Achievement(date: date(daysAgo: 4), kind: .streak, title: "Racha de 5 días", detail: "Entreno o cardio cinco días seguidos", value: 5))
        context.insert(Achievement(date: date(daysAgo: 6), kind: .longestRun, title: "Tirada más larga", detail: "10,1 km", value: 10120))
        context.insert(Achievement(date: date(daysAgo: 16), kind: .fastestPace, title: "Mejor ritmo", detail: "6:10 /km en series", value: 370))
    }

    private static func date(daysAgo: Int, hour: Int = 12) -> Date {
        let calendar = Calendar.current
        let day = calendar.date(byAdding: .day, value: -daysAgo, to: .now) ?? .now
        return calendar.date(bySettingHour: hour, minute: 0, second: 0, of: day) ?? day
    }
}
#endif
