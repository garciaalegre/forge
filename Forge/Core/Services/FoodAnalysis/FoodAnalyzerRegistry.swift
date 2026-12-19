import Foundation
import Observation

/// Lista de analizadores disponibles y el seleccionado por el usuario (persistido en UserDefaults).
///
/// Sin proveedores (lista vacía) la app sigue funcionando: `isAvailable` es false, `current`
/// devuelve un analizador que siempre falla con `FoodAnalysisError.unavailable`.
/// Para añadir un proveedor: crear el tipo y añadirlo en `defaultAnalyzers`.
@Observable
final class FoodAnalyzerRegistry {
    static let defaultsKey = "foodAnalysis.selectedAnalyzerID"

    let analyzers: [any FoodAnalyzer]

    var selectedID: String {
        didSet { defaults.set(selectedID, forKey: Self.defaultsKey) }
    }

    @ObservationIgnored private let defaults: UserDefaults

    /// Hay al menos un analizador que la UI puede ofrecer. El mock solo cuenta con el flag activo.
    var isAvailable: Bool {
        !analyzers.isEmpty
    }

    /// Analizador activo. Si el ID guardado ya no existe, usa el primero disponible.
    var current: any FoodAnalyzer {
        analyzers.first { $0.id == selectedID } ?? analyzers.first ?? UnavailableFoodAnalyzer()
    }

    init(
        analyzers: [any FoodAnalyzer] = FoodAnalyzerRegistry.defaultAnalyzers(),
        defaults: UserDefaults = .standard
    ) {
        self.analyzers = analyzers
        self.defaults = defaults
        let savedID = defaults.string(forKey: Self.defaultsKey)
        let fallbackID = analyzers.first?.id ?? ""
        self.selectedID = analyzers.contains { $0.id == savedID } ? (savedID ?? fallbackID) : fallbackID
    }

    /// Proveedores que existen en esta compilación. Sin flag activo no hay ninguno.
    static func defaultAnalyzers(foodPhotoAnalysis: Bool = FeatureFlags.foodPhotoAnalysis) -> [any FoodAnalyzer] {
        foodPhotoAnalysis ? [MockFoodAnalyzer()] : []
    }
}

/// Analizador vacío que usa el registro cuando no hay proveedores. Nunca analiza nada.
nonisolated struct UnavailableFoodAnalyzer: FoodAnalyzer {
    nonisolated var id: String { "unavailable" }
    nonisolated var displayName: String { "No disponible" }
    nonisolated var requiresAPIKey: Bool { false }

    nonisolated func analyze(imageData: Data, hint: String?) async throws -> FoodAnalysisResult {
        throw FoodAnalysisError.unavailable
    }
}
