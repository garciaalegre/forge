import Foundation
import SwiftData

/// Entrada del importador: lee texto JSON o CSV, valida y calcula la vista previa.
/// La escritura está en `ForgeImporter+Apply.swift`.
enum ForgeImporter {
    /// Lee el texto (JSON "forge" o CSV), lo valida y devuelve la vista previa. No modifica la base de datos.
    /// Lanza `DataTransferError` si el texto no se puede leer; los problemas de contenido van en `issues`.
    static func preview(text: String, fileName: String? = nil, in context: ModelContext) throws -> ImportPreview {
        let document = try parseDocument(text: text, fileName: fileName)
        let validation = ForgeValidator().validate(document)
        return try makePreview(validation, in: context)
    }

    /// Decodifica un documento JSON "forge" (acepta también JSON envuelto en un bloque de código).
    static func decodeJSON(_ text: String) throws -> ForgeDocument {
        let json = DataTransferText.extractJSONObject(text)
        guard let data = json.data(using: .utf8) else {
            throw DataTransferError.invalidJSON
        }
        let decoder = JSONDecoder()
        decoder.dateDecodingStrategy = .custom(DataTransferDate.decodeJSON)
        do {
            return try decoder.decode(ForgeDocument.self, from: data)
        } catch let error as DecodingError {
            throw DataTransferError.decoding(describe(error))
        } catch {
            throw DataTransferError.invalidJSON
        }
    }

    /// Detecta si el texto es JSON o CSV por extensión y, si no la hay, por el contenido.
    static func parseDocument(text: String, fileName: String?) throws -> ForgeDocument {
        let trimmed = text.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !trimmed.isEmpty else { throw DataTransferError.emptyFile }

        let name = fileName?.lowercased() ?? ""
        let looksLikeJSON = trimmed.hasPrefix("{") || trimmed.hasPrefix("```")
        if name.hasSuffix(".csv") {
            return try CSVImportMapper.document(from: trimmed)
        }
        if name.hasSuffix(".json") || looksLikeJSON {
            return try decodeJSON(trimmed)
        }
        return try CSVImportMapper.document(from: trimmed)
    }

    /// Añade a la validación los avisos que dependen de la base de datos (ejercicios nuevos, recetas desconocidas).
    static func makePreview(_ validation: ImportValidation, in context: ModelContext) throws -> ImportPreview {
        let plan = validation.plan
        var issues = validation.issues

        let libraryKeys = Set(try context.fetch(FetchDescriptor<Exercise>()).map { DataTransferText.key($0.name) })
        let recipeNames = try context.fetch(FetchDescriptor<Recipe>()).map(\.name)
        let routineNames = try context.fetch(FetchDescriptor<Routine>()).map(\.name)

        // Ejercicios referenciados que no existen en la biblioteca.
        var referenced = plan.exercises.map(\.name)
        referenced += plan.routines.flatMap { $0.exercises.map(\.exerciseName) }
        referenced += plan.workouts.flatMap { $0.exercises.map(\.exerciseName) }
        var seen = Set<String>()
        var newExercises: [String] = []
        for name in referenced {
            let key = DataTransferText.key(name)
            if !libraryKeys.contains(key), seen.insert(key).inserted {
                newExercises.append(name)
            }
        }
        if !newExercises.isEmpty {
            issues.append(ImportIssue(
                severity: .warning,
                path: "",
                message: "\(newExercises.count) ejercicio(s) no están en la biblioteca y se crearán como personalizados: \(newExercises.prefix(8).joined(separator: ", "))"
            ))
        }

        // Recetas citadas en el plan que no existen ni en el archivo ni en la app.
        let knownRecipes = Set(recipeNames.map { DataTransferText.key($0) }).union(plan.recipes.map { DataTransferText.key($0.name) })
        var reportedRecipes = Set<String>()
        for entry in plan.mealPlan {
            guard let recipeName = entry.recipeName else { continue }
            let key = DataTransferText.key(recipeName)
            if !knownRecipes.contains(key), reportedRecipes.insert(key).inserted {
                issues.append(ImportIssue(
                    severity: .warning,
                    path: "mealPlan",
                    message: "la receta \"\(recipeName)\" no existe; se guardará como texto libre"
                ))
            }
        }

        let routineKeys = Set(routineNames.map { DataTransferText.key($0) })
        let recipeKeys = Set(recipeNames.map { DataTransferText.key($0) })
        return ImportPreview(
            plan: plan,
            issues: issues,
            newExerciseNames: newExercises,
            routineConflicts: plan.routines.map(\.name).filter { routineKeys.contains(DataTransferText.key($0)) },
            recipeConflicts: plan.recipes.map(\.name).filter { recipeKeys.contains(DataTransferText.key($0)) }
        )
    }

    // MARK: Descripción de errores de decodificación

    static func describe(_ error: DecodingError) -> String {
        switch error {
        case .keyNotFound(let key, let context):
            return "\(pathString(context.codingPath + [key])): falta un campo obligatorio"
        case .typeMismatch(let type, let context):
            let expected: String
            if type == String.self {
                expected = "texto"
            } else if type == Bool.self {
                expected = "true o false"
            } else if type == Int.self || type == Double.self {
                expected = "un número"
            } else {
                expected = "otro tipo de valor"
            }
            return "\(pathString(context.codingPath)): se esperaba \(expected)"
        case .valueNotFound(_, let context):
            return "\(pathString(context.codingPath)): valor vacío no permitido"
        case .dataCorrupted(let context):
            return "\(pathString(context.codingPath)): \(context.debugDescription)"
        @unknown default:
            return "estructura no válida"
        }
    }

    private static func pathString(_ path: [CodingKey]) -> String {
        var result = ""
        for key in path {
            if let index = key.intValue {
                result += "[\(index)]"
            } else {
                result += result.isEmpty ? key.stringValue : ".\(key.stringValue)"
            }
        }
        return result.isEmpty ? "raíz" : result
    }
}
