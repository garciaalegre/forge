import Foundation

/// Política cuando ya existe una rutina o receta con el mismo nombre.
enum ExistingItemPolicy: String, CaseIterable, Identifiable {
    case replace, skip

    var id: String { rawValue }

    var title: String {
        switch self {
        case .replace: "Reemplazar"
        case .skip: "Omitir"
        }
    }
}

struct ImportOptions {
    var existingPolicy: ExistingItemPolicy = .replace
}

/// Fila del resumen: tipo y número de elementos.
struct ImportCountRow: Identifiable {
    let id = UUID()
    let title: String
    let count: Int
}

/// Vista previa de una importación. Se calcula sin escribir en la base de datos.
struct ImportPreview {
    let plan: ImportPlan
    let issues: [ImportIssue]
    /// Ejercicios que no están en la biblioteca y se crearán como personalizados.
    let newExerciseNames: [String]
    /// Rutinas que ya existen con el mismo nombre (se reemplazan u omiten según la política).
    let routineConflicts: [String]
    /// Recetas que ya existen con el mismo nombre (se reemplazan u omiten según la política).
    let recipeConflicts: [String]

    var hasErrors: Bool {
        issues.contains { $0.severity == .error }
    }

    var canImport: Bool {
        !hasErrors && !plan.isEmpty
    }

    var countRows: [ImportCountRow] {
        ImportKind.allCases
            .map { ImportCountRow(title: $0.title, count: plan.count(of: $0)) }
            .filter { $0.count > 0 }
    }
}

/// Resultado de aplicar una importación.
struct ImportResult {
    let rows: [ImportCountRow]
    let skipped: Int
    let createdExercises: Int
}
