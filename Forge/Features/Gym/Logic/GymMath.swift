import Foundation

/// Funciones puras del gimnasio: parseo de cifras, serie anterior, récords y agregados.
/// Los pesos están en kg. Trabajan sobre los @Model existentes sin efectos secundarios.
enum GymMath {

    // MARK: Cifras

    /// Acepta coma o punto decimal. Devuelve nil si no es un número válido o es negativo.
    static func parseNumber(_ text: String) -> Double? {
        let normalized = text.trimmingCharacters(in: .whitespaces).replacingOccurrences(of: ",", with: ".")
        guard let value = Double(normalized), value.isFinite, value >= 0 else { return nil }
        return value
    }

    static func parseReps(_ text: String) -> Int? {
        guard let value = Int(text.trimmingCharacters(in: .whitespaces)), value >= 0 else { return nil }
        return value
    }

    /// Cifra para campos de edición: sin separadores de miles y hasta dos decimales.
    static func formatNumber(_ value: Double, locale: Locale = .current) -> String {
        value.formatted(.number.precision(.fractionLength(0...2)).grouping(.never).locale(locale))
    }

    /// "100 kg × 5", o "100 kg" si no hay repeticiones.
    static func setLabel(weightKg: Double, reps: Int) -> String {
        let weight = "\(formatNumber(weightKg)) kg"
        return reps > 0 ? "\(weight) × \(reps)" : weight
    }

    /// Nombre de un día con lunes = 1 ... domingo = 7.
    static func weekdayName(_ day: Int, calendar: Calendar = .current) -> String {
        // En Calendar, el índice 0 es el domingo.
        calendar.weekdaySymbols[day % 7].capitalized
    }

    /// Día de la semana de una fecha con lunes = 1 ... domingo = 7.
    static func weekday(of date: Date, calendar: Calendar = .current) -> Int {
        (calendar.component(.weekday, from: date) + 5) % 7 + 1
    }

    /// Rutina planificada para el día de la fecha indicada.
    static func routine(scheduledFor date: Date, in routines: [Routine], calendar: Calendar = .current) -> Routine? {
        let day = weekday(of: date, calendar: calendar)
        return routines.first { $0.weekday == day }
    }

    /// "4 ejercicios · 14 series"
    static func routineSummary(_ routine: Routine) -> String {
        let exercises = routine.exercises.count
        let sets = routine.exercises.reduce(0) { $0 + $1.targetSets }
        let exerciseText = exercises == 1 ? "1 ejercicio" : "\(exercises) ejercicios"
        let setText = sets == 1 ? "1 serie" : "\(sets) series"
        return "\(exerciseText) · \(setText)"
    }

    /// Estimación simple de kcal para Salud: 5 kcal por minuto.
    static func estimatedKcal(durationSeconds: Double) -> Double {
        max(0, durationSeconds) / 60 * 5
    }

    /// Reordena y reasigna `order` = índice tras el movimiento.
    static func reorder<T>(_ items: [T], from source: IndexSet, to destination: Int, assign: (T, Int) -> Void) {
        var moved = items
        moved.move(fromOffsets: source, toOffset: destination)
        for (index, item) in moved.enumerated() {
            assign(item, index)
        }
    }

    /// Filtra la biblioteca por texto, grupo muscular y material.
    static func filterExercises(
        _ exercises: [Exercise],
        search: String,
        muscle: MuscleGroup?,
        equipment: Equipment?
    ) -> [Exercise] {
        let query = search.trimmingCharacters(in: .whitespaces)
        return exercises.filter { exercise in
            (query.isEmpty || exercise.name.localizedStandardContains(query))
                && (muscle == nil || exercise.muscle == muscle)
                && (equipment == nil || exercise.equipment == equipment)
        }
    }

    // MARK: Historial

    /// Sesiones terminadas, de la más reciente a la más antigua.
    static func finishedSessions(_ sessions: [WorkoutSession]) -> [WorkoutSession] {
        sessions
            .filter(\.isFinished)
            .sorted { ($0.endedAt ?? .distantPast) > ($1.endedAt ?? .distantPast) }
    }

    /// Serie de la misma posición en la última sesión terminada que contuvo ese ejercicio.
    static func previousSet(
        for exercise: Exercise,
        index: Int,
        history: [WorkoutSession],
        excluding current: WorkoutSession? = nil
    ) -> WorkoutSet? {
        for session in finishedSessions(history) where session !== current {
            guard let entry = session.exercises.first(where: { $0.exercise === exercise }) else { continue }
            let sets = entry.sortedSets
            return sets.indices.contains(index) ? sets[index] : nil
        }
        return nil
    }

    /// Series de trabajo: completadas, sin calentamiento y con repeticiones.
    static func workingSets(_ entry: WorkoutExercise) -> [WorkoutSet] {
        entry.sets.filter { $0.isCompleted && $0.kind != .warmup && $0.reps > 0 }
    }

    // MARK: Agregados por ejercicio

    struct SetPerformance: Equatable {
        let weightKg: Double
        let reps: Int
        let oneRepMax: Double
        let date: Date

        var label: String { GymMath.setLabel(weightKg: weightKg, reps: reps) }
    }

    struct ExerciseBests: Equatable {
        var heaviest: SetPerformance?
        var bestOneRepMax: SetPerformance?
        var maxSessionVolumeKg: Double = 0
        var maxVolumeDate: Date?
    }

    struct SessionPoint: Identifiable, Equatable {
        let id: UUID
        let date: Date
        let maxWeightKg: Double
        let bestOneRepMax: Double
        let volumeKg: Double
    }

    /// Mejores marcas de un ejercicio en el historial dado.
    static func bests(for exercise: Exercise, history: [WorkoutSession]) -> ExerciseBests {
        var result = ExerciseBests()
        for session in finishedSessions(history) {
            let date = session.endedAt ?? session.startedAt
            let sets = session.exercises
                .filter { $0.exercise === exercise }
                .flatMap { workingSets($0) }
            guard !sets.isEmpty else { continue }

            for set in sets {
                let performance = performance(of: set, date: date)
                if set.weightKg > (result.heaviest?.weightKg ?? -1) {
                    result.heaviest = performance
                }
                if set.estimatedOneRepMax > (result.bestOneRepMax?.oneRepMax ?? -1) {
                    result.bestOneRepMax = performance
                }
            }

            let volume = sets.reduce(0) { $0 + $1.weightKg * Double($1.reps) }
            if volume > result.maxSessionVolumeKg {
                result.maxSessionVolumeKg = volume
                result.maxVolumeDate = date
            }
        }
        return result
    }

    /// Un punto por sesión (ascendente por fecha) para las gráficas del ejercicio.
    static func points(for exercise: Exercise, history: [WorkoutSession]) -> [SessionPoint] {
        finishedSessions(history).compactMap { session -> SessionPoint? in
            let sets = session.exercises
                .filter { $0.exercise === exercise }
                .flatMap { workingSets($0) }
            guard !sets.isEmpty else { return nil }
            return SessionPoint(
                id: session.id,
                date: session.endedAt ?? session.startedAt,
                maxWeightKg: sets.map(\.weightKg).max() ?? 0,
                bestOneRepMax: sets.map(\.estimatedOneRepMax).max() ?? 0,
                volumeKg: sets.reduce(0) { $0 + $1.weightKg * Double($1.reps) }
            )
        }
        .sorted { $0.date < $1.date }
    }

    // MARK: Récords

    enum RecordKind: Equatable {
        case weight
        case oneRepMax
    }

    struct PersonalRecord: Equatable {
        let kind: RecordKind
        let exerciseName: String
        let performance: SetPerformance

        var title: String {
            switch kind {
            case .weight: "\(exerciseName): récord de peso"
            case .oneRepMax: "\(exerciseName): 1RM estimado"
            }
        }

        var value: Double {
            switch kind {
            case .weight: performance.weightKg
            case .oneRepMax: performance.oneRepMax
            }
        }
    }

    /// Récords batidos en `session` frente al historial previo. Solo cuenta si ya existía
    /// una marca anterior de ese ejercicio: la primera vez no genera récord.
    static func records(in session: WorkoutSession, history: [WorkoutSession]) -> [PersonalRecord] {
        let others = history.filter { $0 !== session }
        let date = session.endedAt ?? .now
        var records: [PersonalRecord] = []

        for entry in session.sortedExercises {
            guard let exercise = entry.exercise else { continue }
            let sets = workingSets(entry)
            guard !sets.isEmpty else { continue }
            let previous = bests(for: exercise, history: others)

            if let heaviest = sets.max(by: { $0.weightKg < $1.weightKg }),
               heaviest.weightKg > 0,
               let before = previous.heaviest,
               heaviest.weightKg > before.weightKg {
                records.append(PersonalRecord(
                    kind: .weight,
                    exerciseName: exercise.name,
                    performance: performance(of: heaviest, date: date)
                ))
            }

            if let best = sets.max(by: { $0.estimatedOneRepMax < $1.estimatedOneRepMax }),
               let before = previous.bestOneRepMax,
               best.estimatedOneRepMax > before.oneRepMax {
                records.append(PersonalRecord(
                    kind: .oneRepMax,
                    exerciseName: exercise.name,
                    performance: performance(of: best, date: date)
                ))
            }
        }
        return records
    }

    private static func performance(of set: WorkoutSet, date: Date) -> SetPerformance {
        SetPerformance(weightKg: set.weightKg, reps: set.reps, oneRepMax: set.estimatedOneRepMax, date: date)
    }

    // MARK: Agrupación

    struct MonthGroup: Identifiable {
        let id: Date
        let title: String
        let sessions: [WorkoutSession]
    }

    /// Sesiones terminadas agrupadas por mes, del más reciente al más antiguo.
    static func groupedByMonth(_ sessions: [WorkoutSession], calendar: Calendar = .current) -> [MonthGroup] {
        let grouped = Dictionary(grouping: finishedSessions(sessions)) { session -> Date in
            let date = session.endedAt ?? session.startedAt
            return calendar.dateInterval(of: .month, for: date)?.start ?? date
        }
        return grouped.keys.sorted(by: >).map { start in
            MonthGroup(
                id: start,
                title: start.formatted(.dateTime.month(.wide).year()).capitalized,
                sessions: grouped[start] ?? []
            )
        }
    }
}
