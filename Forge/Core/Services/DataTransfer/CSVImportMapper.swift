import Foundation

/// Convierte CSV en un `ForgeDocument`, detectando el tipo por la cabecera:
/// - workouts.csv de Hevy (title, start_time, exercise_title, ...): entrenos históricos.
/// - Plantilla genérica de rutinas (routine, weekday, exercise, sets, reps_min, reps_max, rest_seconds, notes).
enum CSVImportMapper {
    static func document(from text: String) throws -> ForgeDocument {
        let rows = CSVParser.parse(text)
        guard let header = rows.first else { throw DataTransferError.emptyFile }
        let columns = Columns(header: header)
        if columns.has("exercise_title") && columns.has("start_time") {
            return try hevyDocument(rows: rows, columns: columns)
        }
        if columns.has("routine") && columns.has("exercise") {
            return try routineDocument(rows: rows, columns: columns)
        }
        throw DataTransferError.unknownCSV
    }

    // MARK: Hevy

    private static func hevyDocument(rows: [[String]], columns: Columns) throws -> ForgeDocument {
        // Agrupa filas por (title, start_time), conservando el orden de aparición.
        var keys: [String] = []
        var grouped: [String: [CSVEntry]] = [:]
        for (offset, row) in rows.dropFirst().enumerated() {
            guard !columns.value(row, "exercise_title").isEmpty else { continue }
            let key = columns.value(row, "title") + "\u{1F}" + columns.value(row, "start_time")
            if grouped[key] == nil {
                keys.append(key)
            }
            grouped[key, default: []].append(CSVEntry(line: offset + 2, row: row))
        }

        var workouts: [WorkoutDTO] = []
        for key in keys {
            let entries = grouped[key] ?? []
            guard let first = entries.first else { continue }
            let title = columns.value(first.row, "title")
            let start = try hevyDate(columns.value(first.row, "start_time"), line: first.line)
            var end = start
            let endText = columns.value(first.row, "end_time")
            if !endText.isEmpty {
                end = try hevyDate(endText, line: first.line)
            }

            var exerciseOrder: [String] = []
            var setsByExercise: [String: [WorkoutSetDTO]] = [:]
            var notesByExercise: [String: String] = [:]
            for entry in entries {
                let exerciseTitle = columns.value(entry.row, "exercise_title")
                if setsByExercise[exerciseTitle] == nil {
                    exerciseOrder.append(exerciseTitle)
                }
                let set = try hevySet(entry, columns: columns)
                setsByExercise[exerciseTitle, default: []].append(set)
                let note = columns.value(entry.row, "exercise_notes")
                if !note.isEmpty, notesByExercise[exerciseTitle] == nil {
                    notesByExercise[exerciseTitle] = note
                }
            }

            let exercises = exerciseOrder.map { name in
                WorkoutExerciseDTO(name: name, notes: notesByExercise[name], sets: setsByExercise[name] ?? [])
            }
            workouts.append(WorkoutDTO(
                name: title.isEmpty ? "Entreno de Hevy" : title,
                startedAt: start,
                endedAt: end,
                notes: columns.value(first.row, "description"),
                exercises: exercises
            ))
        }
        return ForgeDocument(format: ForgeDocument.formatName, version: ForgeDocument.currentVersion, workouts: workouts)
    }

    private static func hevySet(_ entry: CSVEntry, columns: Columns) throws -> WorkoutSetDTO {
        let weight = try number(columns.value(entry.row, "weight_kg"), line: entry.line, column: "weight_kg")
        let reps = try number(columns.value(entry.row, "reps"), line: entry.line, column: "reps")
        let rpe = try number(columns.value(entry.row, "rpe"), line: entry.line, column: "rpe")
        let kind = columns.value(entry.row, "set_type")
        return WorkoutSetDTO(
            weightKg: weight ?? 0,
            reps: reps.map { Int($0.rounded()) } ?? 0,
            rpe: rpe,
            kind: kind.isEmpty ? "normal" : kind
        )
    }

    private static func hevyDate(_ text: String, line: Int) throws -> Date {
        guard let date = DataTransferDate.parse(text) else {
            throw DataTransferError.csv("fila \(line): fecha no válida \"\(text)\" (formato de Hevy: 11 Dec 2024, 18:02)")
        }
        return date
    }

    // MARK: Plantilla genérica de rutinas

    private static func routineDocument(rows: [[String]], columns: Columns) throws -> ForgeDocument {
        var keys: [String] = []
        var grouped: [String: [CSVEntry]] = [:]
        for (offset, row) in rows.dropFirst().enumerated() {
            let routine = columns.value(row, "routine")
            let exercise = columns.value(row, "exercise")
            if routine.isEmpty && exercise.isEmpty { continue }
            guard !routine.isEmpty else {
                throw DataTransferError.csv("fila \(offset + 2): falta el nombre de la rutina (columna routine)")
            }
            if grouped[routine] == nil {
                keys.append(routine)
            }
            grouped[routine, default: []].append(CSVEntry(line: offset + 2, row: row))
        }

        var routines: [RoutineDTO] = []
        for name in keys {
            var weekday: Int?
            var exercises: [RoutineExerciseDTO] = []
            for entry in grouped[name] ?? [] {
                if weekday == nil {
                    weekday = try weekdayValue(columns.value(entry.row, "weekday"), line: entry.line)
                }
                let exerciseName = columns.value(entry.row, "exercise")
                guard !exerciseName.isEmpty else {
                    throw DataTransferError.csv("fila \(entry.line): falta el ejercicio (columna exercise)")
                }
                let sets = try number(columns.value(entry.row, "sets"), line: entry.line, column: "sets")
                let repsMin = try number(columns.value(entry.row, "reps_min"), line: entry.line, column: "reps_min")
                let repsMax = try number(columns.value(entry.row, "reps_max"), line: entry.line, column: "reps_max")
                let rest = try number(columns.value(entry.row, "rest_seconds"), line: entry.line, column: "rest_seconds")
                let notes = columns.value(entry.row, "notes")
                exercises.append(RoutineExerciseDTO(
                    name: exerciseName,
                    sets: sets.map { Int($0.rounded()) },
                    repsMin: repsMin.map { Int($0.rounded()) },
                    repsMax: repsMax.map { Int($0.rounded()) },
                    restSeconds: rest,
                    notes: notes.isEmpty ? nil : notes
                ))
            }
            routines.append(RoutineDTO(name: name, weekday: weekday, exercises: exercises))
        }
        return ForgeDocument(format: ForgeDocument.formatName, version: ForgeDocument.currentVersion, routines: routines)
    }

    /// Acepta 1...7 o el nombre del día en español o inglés.
    private static func weekdayValue(_ text: String, line: Int) throws -> Int? {
        guard !text.isEmpty else { return nil }
        if let number = Int(text) {
            return number
        }
        let days = ["lunes", "martes", "miercoles", "jueves", "viernes", "sabado", "domingo"]
        let english = ["monday", "tuesday", "wednesday", "thursday", "friday", "saturday", "sunday"]
        let key = DataTransferText.key(text)
        if let index = days.firstIndex(of: key) ?? english.firstIndex(of: key) {
            return index + 1
        }
        throw DataTransferError.csv("fila \(line): día de la semana \"\(text)\" no válido (usa 1 a 7 o lunes a domingo)")
    }

    // MARK: Utilidades

    /// Número con coma o punto decimal. Vacío devuelve nil.
    private static func number(_ text: String, line: Int, column: String) throws -> Double? {
        guard !text.isEmpty else { return nil }
        let normalized = text.replacingOccurrences(of: ",", with: ".")
        guard let value = Double(normalized), value.isFinite else {
            throw DataTransferError.csv("fila \(line), columna \(column): \"\(text)\" no es un número")
        }
        return value
    }

    private struct CSVEntry {
        let line: Int
        let row: [String]
    }

    /// Índices de columna por nombre de cabecera (sin distinguir mayúsculas ni espacios).
    private struct Columns {
        let indexByName: [String: Int]

        init(header: [String]) {
            var map: [String: Int] = [:]
            for (index, name) in header.enumerated() {
                let key = name.trimmingCharacters(in: .whitespacesAndNewlines).lowercased()
                if map[key] == nil {
                    map[key] = index
                }
            }
            indexByName = map
        }

        func has(_ name: String) -> Bool {
            indexByName[name] != nil
        }

        func value(_ row: [String], _ name: String) -> String {
            guard let index = indexByName[name], index < row.count else { return "" }
            return row[index].trimmingCharacters(in: .whitespacesAndNewlines)
        }
    }
}
