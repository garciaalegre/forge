import Foundation

/// Errores de importación y exportación, con mensaje en español para mostrar al usuario.
enum DataTransferError: LocalizedError {
    case emptyFile
    case invalidJSON
    case decoding(String)
    case csv(String)
    case unknownCSV
    case unreadableFile
    case invalidPreview
    case emptyClipboard

    var errorDescription: String? {
        switch self {
        case .emptyFile:
            "El archivo o el texto está vacío."
        case .invalidJSON:
            "El texto no es un JSON válido. Revisa comas, comillas y llaves."
        case .decoding(let message):
            "No se pudo leer el JSON: \(message)"
        case .csv(let message):
            "Error en el CSV: \(message)"
        case .unknownCSV:
            "No reconozco este CSV. Usa workouts.csv de Hevy o la plantilla de rutinas con la cabecera routine, weekday, exercise, sets, reps_min, reps_max, rest_seconds, notes."
        case .unreadableFile:
            "No se pudo leer el archivo."
        case .invalidPreview:
            "La vista previa ya no es válida. Vuelve a cargar el archivo."
        case .emptyClipboard:
            "El portapapeles no contiene texto."
        }
    }
}
