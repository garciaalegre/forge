import Foundation

/// Proveedor de análisis de fotos de comida. Añadir uno = crear un tipo que lo implemente y registrarlo en `FoodAnalyzerRegistry`.
nonisolated protocol FoodAnalyzer: Sendable {
    /// Identificador estable, usado para persistir la selección.
    nonisolated var id: String { get }
    nonisolated var displayName: String { get }
    nonisolated var requiresAPIKey: Bool { get }

    /// `imageData` ya viene preprocesada (JPEG reducido, ver `ImagePreprocessor`).
    nonisolated func analyze(imageData: Data, hint: String?) async throws -> FoodAnalysisResult
}

nonisolated enum FoodAnalysisError: LocalizedError, Sendable {
    case missingAPIKey
    case invalidImage
    case network
    case invalidResponse
    case rateLimited
    /// No hay ningún proveedor de análisis disponible en esta versión.
    case unavailable

    var errorDescription: String? {
        switch self {
        case .missingAPIKey: "Falta la clave de API del proveedor. Añádela en Ajustes."
        case .invalidImage: "No se pudo leer la imagen."
        case .network: "Sin conexión o el servicio no responde. Inténtalo de nuevo."
        case .invalidResponse: "La respuesta del análisis no tiene el formato esperado."
        case .rateLimited: "Has alcanzado el límite de análisis. Espera un momento."
        case .unavailable: "El análisis de fotos con IA todavía no está disponible."
        }
    }
}
