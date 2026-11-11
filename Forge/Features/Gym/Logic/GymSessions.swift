import Foundation
import SwiftData

/// Operaciones de persistencia del gimnasio: sesiones, series, rutinas y cierre con récords y Salud.
enum GymSessions {
    enum HealthOutcome: Equatable {
        case saving
        case saved
        case notConnected
        case unavailable
        case failed(String)
    }

    struct FinishResult {
        let durationSeconds: Double
        let volumeKg: Double
        let completedSets: Int
        let exerciseCount: Int
        let records: [GymMath.PersonalRecord]
        /// Estado de Salud. Empieza en `.saving` si hay que escribir; la vista lo actualiza al terminar.
        var health: HealthOutcome
    }

    // MARK: Consultas

    static func finishedHistory(in context: ModelContext) throws -> [WorkoutSession] {
        let descriptor = FetchDescriptor<WorkoutSession>(predicate: #Predicate { $0.endedAt != nil })
        return GymMath.finishedSessions(try context.fetch(descriptor))
    }

    static func unfinishedSession(in context: ModelContext) throws -> WorkoutSession? {
        var descriptor = FetchDescriptor<WorkoutSession>(
            predicate: #Predicate { $0.endedAt == nil },
            sortBy: [SortDescriptor(\.startedAt, order: .reverse)]
        )
        descriptor.fetchLimit = 1
        return try context.fetch(descriptor).first
    }

    // MARK: Sesiones

    /// Crea un entreno. Con rutina, precarga sus ejercicios y series objetivo con los valores anteriores.
    static func startSession(from routine: Routine?, in context: ModelContext) throws -> WorkoutSession {
        let history = try finishedHistory(in: context)
        let session = WorkoutSession(name: routine?.name ?? "Entrenamiento", routine: routine)
        context.insert(session)

        for planned in routine?.sortedExercises ?? [] {
            guard let exercise = planned.exercise else { continue }
            let entry = WorkoutExercise(order: nextExerciseOrder(in: session), exercise: exercise, session: session)
            entry.notes = planned.notes
            context.insert(entry)
            for _ in 0..<max(planned.targetSets, 1) {
                insertPrefilledSet(into: entry, history: history, context: context)
            }
        }
        try context.save()
        return session
    }

    /// Añade ejercicios a un entreno en curso, con tres series precargadas.
    static func addExercises(_ exercises: [Exercise], to session: WorkoutSession, history: [WorkoutSession], in context: ModelContext) {
        for exercise in exercises {
            let entry = WorkoutExercise(order: nextExerciseOrder(in: session), exercise: exercise, session: session)
            context.insert(entry)
            for _ in 0..<3 {
                insertPrefilledSet(into: entry, history: history, context: context)
            }
        }
    }

    /// Añade una serie copiando peso y repeticiones de la última.
    static func appendSet(to entry: WorkoutExercise, history: [WorkoutSession], in context: ModelContext) {
        guard let last = entry.sortedSets.last else {
            insertPrefilledSet(into: entry, history: history, context: context)
            return
        }
        context.insert(WorkoutSet(
            order: (last.order) + 1,
            weightKg: last.weightKg,
            reps: last.reps,
            workoutExercise: entry
        ))
    }

    /// Cierra el entreno: descarta series sin completar y guarda récords. No espera a Salud:
    /// el estado inicial de Salud se decide aquí y el guardado real lo hace `saveToHealth`.
    static func finish(_ session: WorkoutSession, services: AppServices, in context: ModelContext) throws -> FinishResult {
        let history = try finishedHistory(in: context)
        let end = Date.now
        session.endedAt = end

        let records = GymMath.records(in: session, history: history)
        let exerciseCount = session.exercises.filter { $0.sets.contains(where: \.isCompleted) }.count
        let completedSets = session.exercises.flatMap(\.sets).filter(\.isCompleted).count
        let volume = session.totalVolumeKg

        for entry in session.exercises {
            guard entry.sets.contains(where: \.isCompleted) else {
                context.delete(entry)
                continue
            }
            for workoutSet in entry.sets where !workoutSet.isCompleted {
                context.delete(workoutSet)
            }
        }

        for record in records {
            context.insert(Achievement(
                date: end,
                kind: .personalRecord,
                title: record.title,
                detail: record.performance.label,
                value: record.value
            ))
        }
        try context.save()

        let duration = end.timeIntervalSince(session.startedAt)
        let health: HealthOutcome
        if !services.healthKit.isAvailable {
            health = .unavailable
        } else if !services.healthKit.isWorkoutWriteAuthorized {
            health = .notConnected
        } else {
            health = .saving
        }

        return FinishResult(
            durationSeconds: duration,
            volumeKg: volume,
            completedSets: completedSets,
            exerciseCount: exerciseCount,
            records: records,
            health: health
        )
    }

    /// Escribe el entreno terminado en Salud. Llamar después de presentar el resumen.
    /// Nunca pide autorización: si no está concedida, devuelve `.notConnected` sin tocar Salud.
    static func saveToHealth(_ session: WorkoutSession, services: AppServices) async -> HealthOutcome {
        let healthKit = services.healthKit
        guard healthKit.isAvailable else { return .unavailable }
        guard healthKit.isWorkoutWriteAuthorized, let end = session.endedAt else { return .notConnected }
        do {
            try await healthKit.saveWorkout(
                activityType: .traditionalStrengthTraining,
                start: session.startedAt,
                end: end,
                kcal: GymMath.estimatedKcal(durationSeconds: end.timeIntervalSince(session.startedAt)),
                distanceMeters: 0
            )
            return .saved
        } catch {
            return .failed(error.localizedDescription)
        }
    }

    /// Crea un entreno nuevo con los mismos ejercicios y series que otro terminado.
    static func repeatSession(_ source: WorkoutSession, in context: ModelContext) throws -> WorkoutSession {
        let session = WorkoutSession(name: source.name, routine: source.routine)
        context.insert(session)
        for original in source.sortedExercises {
            let entry = WorkoutExercise(order: original.order, exercise: original.exercise, session: session)
            entry.notes = original.notes
            context.insert(entry)
            for set in original.sortedSets {
                context.insert(WorkoutSet(
                    order: set.order,
                    weightKg: set.weightKg,
                    reps: set.reps,
                    kind: set.kind,
                    workoutExercise: entry
                ))
            }
        }
        try context.save()
        return session
    }

    // MARK: Rutinas

    static func createRoutine(in context: ModelContext) throws -> Routine {
        let routine = Routine(name: "", order: try context.fetchCount(FetchDescriptor<Routine>()))
        context.insert(routine)
        try context.save()
        return routine
    }

    static func duplicateRoutine(_ routine: Routine, in context: ModelContext) throws {
        let copy = Routine(
            name: "\(routine.name) (copia)",
            notes: routine.notes,
            order: try context.fetchCount(FetchDescriptor<Routine>())
        )
        context.insert(copy)
        for planned in routine.sortedExercises {
            let item = RoutineExercise(
                order: planned.order,
                exercise: planned.exercise,
                targetSets: planned.targetSets,
                targetRepsMin: planned.targetRepsMin,
                targetRepsMax: planned.targetRepsMax,
                restSeconds: planned.restSeconds
            )
            item.notes = planned.notes
            item.routine = copy
            context.insert(item)
        }
        try context.save()
    }

    static func addExercisesToRoutine(_ exercises: [Exercise], to routine: Routine, in context: ModelContext) {
        var order = (routine.exercises.map(\.order).max() ?? -1) + 1
        for exercise in exercises {
            let item = RoutineExercise(order: order, exercise: exercise)
            item.routine = routine
            context.insert(item)
            order += 1
        }
    }

    // MARK: Auxiliares

    private static func nextExerciseOrder(in session: WorkoutSession) -> Int {
        (session.exercises.map(\.order).max() ?? -1) + 1
    }

    /// Inserta una serie con peso y repeticiones de la misma posición en la última sesión.
    private static func insertPrefilledSet(into entry: WorkoutExercise, history: [WorkoutSession], context: ModelContext) {
        let index = entry.sets.count
        let previous = entry.exercise.flatMap {
            GymMath.previousSet(for: $0, index: index, history: history, excluding: entry.session)
        }
        context.insert(WorkoutSet(
            order: (entry.sets.map(\.order).max() ?? -1) + 1,
            weightKg: previous?.weightKg ?? 0,
            reps: previous?.reps ?? 0,
            workoutExercise: entry
        ))
    }
}
