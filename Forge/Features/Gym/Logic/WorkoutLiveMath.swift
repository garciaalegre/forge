import Foundation

/// Funciones puras del entreno en curso: serie actual, objetivos, textos y contenido de la Live Activity.
enum WorkoutLiveMath {
    /// Descanso por defecto si el ejercicio no viene de una rutina (igual que la vista).
    static let defaultRestSeconds: Double = 90

    /// Peso y repeticiones con los que se da por hecha una serie.
    struct Target: Equatable {
        let weightKg: Double
        let reps: Int
    }

    /// Serie actual dentro de su ejercicio.
    struct Placement {
        let entry: WorkoutExercise
        let set: WorkoutSet
        /// Índice 0-based de la serie dentro de su ejercicio.
        let indexInExercise: Int
        let setCount: Int
    }

    // MARK: Serie actual

    /// Primera serie no completada, en orden de ejercicio y luego de serie. Nil si todo está hecho.
    static func currentPlacement(in session: WorkoutSession) -> Placement? {
        for entry in session.sortedExercises {
            let sets = entry.sortedSets
            if let index = sets.firstIndex(where: { !$0.isCompleted }) {
                return Placement(entry: entry, set: sets[index], indexInExercise: index, setCount: sets.count)
            }
        }
        return nil
    }

    /// Serie de la vez anterior en la misma posición, para usar de respaldo en el objetivo.
    static func previousSet(for placement: Placement, in session: WorkoutSession, history: [WorkoutSession]) -> WorkoutSet? {
        guard let exercise = placement.entry.exercise else { return nil }
        return GymMath.previousSet(
            for: exercise,
            index: placement.indexInExercise,
            history: history,
            excluding: session
        )
    }

    /// Descanso de un ejercicio: el de su rutina planificada o el por defecto.
    static func restSeconds(for entry: WorkoutExercise, in session: WorkoutSession) -> Double {
        session.routine?.exercises.first { $0.exercise === entry.exercise }?.restSeconds ?? defaultRestSeconds
    }

    // MARK: Objetivo y textos

    /// Peso y reps de la serie; si alguno está a cero, el de la vez anterior.
    static func target(for set: WorkoutSet, previous: WorkoutSet?) -> Target {
        Target(
            weightKg: set.weightKg > 0 ? set.weightKg : (previous?.weightKg ?? 0),
            reps: set.reps > 0 ? set.reps : (previous?.reps ?? 0)
        )
    }

    /// "80 kg × 8"; sin peso, "8 reps"; sin nada, "Sin objetivo".
    static func targetLabel(_ target: Target) -> String {
        if target.weightKg > 0 {
            return GymMath.setLabel(weightKg: target.weightKg, reps: target.reps)
        }
        if target.reps > 0 {
            return "\(target.reps) reps"
        }
        return "Sin objetivo"
    }

    /// "Serie 2 de 4".
    static func setPositionText(number: Int, total: Int) -> String {
        "Serie \(number) de \(total)"
    }

    /// "Press de banca · Serie 3 de 4 · 80 kg × 8".
    static func nextUpLabel(exerciseName: String, positionText: String, targetLabel: String) -> String {
        "\(exerciseName) · \(positionText) · \(targetLabel)"
    }

    // MARK: Contenido de la Live Activity

    /// Estado que se publica en la Live Activity y se usa para la notificación de descanso.
    static func contentState(
        session: WorkoutSession,
        history: [WorkoutSession],
        restEndsAt: Date?,
        restTotalSeconds: Double
    ) -> WorkoutActivityAttributes.ContentState {
        let allSets = session.sortedExercises.flatMap(\.sets)
        let completed = allSets.filter(\.isCompleted).count

        guard let placement = currentPlacement(in: session) else {
            return WorkoutActivityAttributes.ContentState(
                exerciseName: "",
                setLabel: "",
                targetLabel: "",
                completedSets: completed,
                totalSets: allSets.count,
                restEndsAt: restEndsAt,
                restTotalSeconds: restTotalSeconds,
                nextUpLabel: nil,
                isFinishedAllSets: true
            )
        }

        let exerciseName = placement.entry.exercise?.name ?? "Ejercicio eliminado"
        let positionText = setPositionText(number: placement.indexInExercise + 1, total: placement.setCount)
        let target = targetLabel(target(for: placement.set, previous: previousSet(for: placement, in: session, history: history)))

        return WorkoutActivityAttributes.ContentState(
            exerciseName: exerciseName,
            setLabel: positionText,
            targetLabel: target,
            completedSets: completed,
            totalSets: allSets.count,
            restEndsAt: restEndsAt,
            restTotalSeconds: restTotalSeconds,
            nextUpLabel: nextUpLabel(exerciseName: exerciseName, positionText: positionText, targetLabel: target),
            isFinishedAllSets: false
        )
    }
}
