import Foundation

/// Resultado de validar un documento: contenido normalizado y avisos/errores con su ruta.
struct ImportValidation {
    let plan: ImportPlan
    let issues: [ImportIssue]
}

/// Valida un `ForgeDocument` y lo convierte en un `ImportPlan`. No toca la base de datos.
/// Las funciones de esta clase y de sus extensiones (`ForgeValidator+Life.swift`) acumulan avisos en `issues`.
final class ForgeValidator {
    var issues: [ImportIssue] = []

    func validate(_ document: ForgeDocument) -> ImportValidation {
        checkHeader(document)

        var plan = ImportPlan()
        plan.exercises = list(document.exercises, "exercises", exercise)
        plan.routines = list(document.routines, "routines", routine)
        plan.workouts = list(document.workouts, "workouts", workout)
        plan.recipes = list(document.recipes, "recipes", recipe)
        plan.foodEntries = list(document.foodEntries, "foodEntries", foodEntry)
        plan.pantry = list(document.pantry, "pantry", pantryItem)
        plan.mealPlan = list(document.mealPlan, "mealPlan", mealEntry)
        plan.shopping = list(document.shopping, "shopping", shoppingItem)
        plan.cardio = list(document.cardio, "cardio", cardioSession)
        plan.bodyMeasurements = list(document.bodyMeasurements, "bodyMeasurements", bodyMeasurement)
        plan.sleep = list(document.sleep, "sleep", sleepSession)

        if plan.isEmpty {
            error("", "el archivo no contiene ningún dato importable")
        }
        return ImportValidation(plan: plan, issues: issues)
    }

    // MARK: Cabecera

    private func checkHeader(_ document: ForgeDocument) {
        if document.format?.lowercased() != ForgeDocument.formatName {
            error("format", "falta o no es \"forge\". Añade \"format\": \"forge\" y \"version\": 1 en la raíz")
        }
        if let version = document.version, version != ForgeDocument.currentVersion {
            error("version", "la versión \(version) no es compatible; esta app entiende la versión \(ForgeDocument.currentVersion)")
        }
    }

    // MARK: Entrenamiento

    func exercise(_ dto: ExerciseDTO, _ path: String) -> PlanExercise? {
        let name = requiredText(dto.name, "\(path).name")
        guard let name else { return nil }
        return PlanExercise(
            name: name,
            muscle: muscle(dto.muscle, "\(path).muscle"),
            equipment: equipment(dto.equipment, "\(path).equipment"),
            notes: text(dto.notes)
        )
    }

    func routine(_ dto: RoutineDTO, _ path: String) -> PlanRoutine? {
        let name = requiredText(dto.name, "\(path).name")
        var weekday: Int?
        if let value = dto.weekday {
            if (1...7).contains(value) {
                weekday = value
            } else {
                error("\(path).weekday", "debe ser 1 (lunes) a 7 (domingo)")
            }
        }
        let exercises = list(dto.exercises, "\(path).exercises", routineExercise)
        guard let name else { return nil }
        return PlanRoutine(name: name, notes: text(dto.notes), weekday: weekday, exercises: exercises)
    }

    func routineExercise(_ dto: RoutineExerciseDTO, _ path: String) -> PlanRoutineExercise? {
        let name = requiredText(dto.name, "\(path).name")
        let repsMin = integer(dto.repsMin, "\(path).repsMin", 1...100, default: 8)
        let repsMax = integer(dto.repsMax, "\(path).repsMax", 1...100, default: max(12, repsMin))
        if repsMax < repsMin {
            error("\(path).repsMax", "no puede ser menor que repsMin")
        }
        let sets = integer(dto.sets, "\(path).sets", 1...50, default: 3)
        let rest = number(dto.restSeconds, "\(path).restSeconds", 0...3600, default: 90)
        guard let name else { return nil }
        return PlanRoutineExercise(
            exerciseName: name,
            muscle: muscle(dto.muscle, "\(path).muscle"),
            equipment: equipment(dto.equipment, "\(path).equipment"),
            sets: sets,
            repsMin: repsMin,
            repsMax: repsMax,
            restSeconds: rest,
            notes: text(dto.notes)
        )
    }

    func workout(_ dto: WorkoutDTO, _ path: String) -> PlanWorkout? {
        let start = requiredDate(dto.startedAt, "\(path).startedAt")
        let end = requiredDate(dto.endedAt, "\(path).endedAt")
        if let start, let end, end < start {
            error("\(path).endedAt", "es anterior a startedAt")
        }
        let exercises = list(dto.exercises, "\(path).exercises", workoutExercise)
        guard let start, let end else { return nil }
        let name = text(dto.name)
        return PlanWorkout(
            name: name.isEmpty ? "Entreno importado" : name,
            startedAt: start,
            endedAt: end,
            notes: text(dto.notes),
            exercises: exercises
        )
    }

    func workoutExercise(_ dto: WorkoutExerciseDTO, _ path: String) -> PlanWorkoutExercise? {
        let name = requiredText(dto.name, "\(path).name")
        let sets = list(dto.sets, "\(path).sets", workoutSet)
        guard let name else { return nil }
        return PlanWorkoutExercise(exerciseName: name, notes: text(dto.notes), sets: sets)
    }

    func workoutSet(_ dto: WorkoutSetDTO, _ path: String) -> PlanSet? {
        PlanSet(
            weightKg: number(dto.weightKg, "\(path).weightKg", 0...1000, default: 0),
            reps: integer(dto.reps, "\(path).reps", 0...1000, default: 0),
            rpe: optionalNumber(dto.rpe, "\(path).rpe", 0...10),
            kind: setKind(dto.kind, "\(path).kind") ?? .normal
        )
    }

    // MARK: Recetas

    func recipe(_ dto: RecipeDTO, _ path: String) -> PlanRecipe? {
        let name = requiredText(dto.name, "\(path).name")
        let ingredients = list(dto.ingredients, "\(path).ingredients", ingredient)
        let steps = (dto.steps ?? []).map { text($0) }.filter { !$0.isEmpty }
        guard let name else { return nil }
        return PlanRecipe(
            name: name,
            summary: text(dto.summary),
            servings: integer(dto.servings, "\(path).servings", 1...100, default: 1),
            prepMinutes: integer(dto.prepMinutes, "\(path).prepMinutes", 0...10_000, default: 0),
            kcalPerServing: number(dto.kcalPerServing, "\(path).kcalPerServing", 0...10_000, default: 0),
            proteinPerServing: number(dto.proteinPerServing, "\(path).proteinPerServing", 0...2_000, default: 0),
            carbsPerServing: number(dto.carbsPerServing, "\(path).carbsPerServing", 0...2_000, default: 0),
            fatPerServing: number(dto.fatPerServing, "\(path).fatPerServing", 0...2_000, default: 0),
            ingredients: ingredients,
            steps: steps,
            isFavorite: dto.isFavorite ?? false
        )
    }

    func ingredient(_ dto: IngredientDTO, _ path: String) -> PlanIngredient? {
        let name = requiredText(dto.name, "\(path).name")
        let unit = text(dto.unit)
        guard let name else { return nil }
        return PlanIngredient(
            name: name,
            quantity: text(dto.quantity),
            amount: optionalNumber(dto.amount, "\(path).amount", 0...100_000),
            unit: unit.isEmpty ? nil : unit
        )
    }

    // MARK: Helpers de campo

    /// Acumula el resultado de validar cada elemento de una lista opcional. La ruta de cada elemento es "nombre[i]".
    func list<Input, Output>(_ items: [Input]?, _ name: String, _ transform: (Input, String) -> Output?) -> [Output] {
        (items ?? []).enumerated().compactMap { index, item in
            transform(item, "\(name)[\(index)]")
        }
    }

    func error(_ path: String, _ message: String) {
        issues.append(ImportIssue(severity: .error, path: path, message: message))
    }

    func warning(_ path: String, _ message: String) {
        issues.append(ImportIssue(severity: .warning, path: path, message: message))
    }

    /// Texto recortado; vacío si no existe.
    func text(_ value: String?) -> String {
        value?.trimmingCharacters(in: .whitespacesAndNewlines) ?? ""
    }

    func requiredText(_ value: String?, _ path: String) -> String? {
        let result = text(value)
        if result.isEmpty {
            error(path, "es obligatorio")
            return nil
        }
        return result
    }

    func requiredDate(_ value: Date?, _ path: String) -> Date? {
        if value == nil {
            error(path, "es obligatorio (fecha ISO 8601 como 2026-12-16T18:30:00 o yyyy-MM-dd)")
        }
        return value
    }

    func integer(_ value: Int?, _ path: String, _ range: ClosedRange<Int>, default fallback: Int) -> Int {
        guard let value else { return fallback }
        if !range.contains(value) {
            error(path, "debe estar entre \(range.lowerBound) y \(range.upperBound) (es \(value))")
        }
        return value
    }

    func number(_ value: Double?, _ path: String, _ range: ClosedRange<Double>, default fallback: Double) -> Double {
        guard let value else { return fallback }
        if !range.contains(value) {
            error(path, "debe estar entre \(range.lowerBound) y \(range.upperBound) (es \(value))")
        }
        return value
    }

    func optionalNumber(_ value: Double?, _ path: String, _ range: ClosedRange<Double>) -> Double? {
        guard let value else { return nil }
        if !range.contains(value) {
            error(path, "debe estar entre \(range.lowerBound) y \(range.upperBound) (es \(value))")
        }
        return value
    }

    func requiredNumber(_ value: Double?, _ path: String, _ range: ClosedRange<Double>) -> Double? {
        guard value != nil else {
            error(path, "es obligatorio")
            return nil
        }
        return optionalNumber(value, path, range)
    }

    /// Enum por rawValue o por título en español, sin distinguir tildes, mayúsculas ni espacios.
    func choice<T: CaseIterable>(_ type: T.Type, _ value: String?, _ path: String, keys: (T) -> [String]) -> T? {
        let wanted = text(value)
        guard !wanted.isEmpty else { return nil }
        let target = DataTransferText.key(wanted)
        for item in T.allCases where keys(item).contains(where: { DataTransferText.key($0) == target }) {
            return item
        }
        let options = T.allCases.compactMap { keys($0).last }.joined(separator: ", ")
        error(path, "valor \"\(wanted)\" no válido. Valores admitidos: \(options)")
        return nil
    }

    func muscle(_ value: String?, _ path: String) -> MuscleGroup? {
        choice(MuscleGroup.self, value, path) { [$0.rawValue, $0.title] }
    }

    func equipment(_ value: String?, _ path: String) -> Equipment? {
        choice(Equipment.self, value, path) { [$0.rawValue, $0.title] }
    }

    func setKind(_ value: String?, _ path: String) -> SetKind? {
        choice(SetKind.self, value, path) { [$0.rawValue, $0.title] }
    }
}
