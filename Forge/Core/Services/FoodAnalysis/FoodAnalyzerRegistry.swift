import Foundation
import Observation

/// Lista de analizadores disponibles y el seleccionado por el usuario (persistido en UserDefaults).
/// Para añadir un proveedor: crear el tipo, y añadirlo al array `analyzers` del init.
@Observable
final class FoodAnalyzerRegistry {
    static let defaultsKey = "foodAnalysis.selectedAnalyzerID"

    let analyzers: [any FoodAnalyzer]

    var selectedID: String {
        didSet { defaults.set(selectedID, forKey: Self.defaultsKey) }
    }

    @ObservationIgnored private let defaults: UserDefaults

    /// Analizador activo. Si el ID guardado ya no existe, usa el primero disponible.
    var current: any FoodAnalyzer {
        analyzers.first { $0.id == selectedID } ?? analyzers[0]
    }

    init(
        analyzers: [any FoodAnalyzer] = [MockFoodAnalyzer()],
        defaults: UserDefaults = .standard
    ) {
        precondition(!analyzers.isEmpty, "Hace falta al menos un analizador de comida")
        self.analyzers = analyzers
        self.defaults = defaults
        let saved = defaults.string(forKey: Self.defaultsKey)
        self.selectedID = analyzers.contains { $0.id == saved } ? (saved ?? analyzers[0].id) : analyzers[0].id
    }
}
