import Foundation

/// Resultado del análisis de una foto de comida. Valores totales de la porción visible.
nonisolated struct FoodAnalysisResult: Codable, Sendable, Equatable {
    var dishName: String
    var servingDescription: String
    var kcal: Double
    var proteinG: Double
    var carbsG: Double
    var fatG: Double
    /// Confianza del modelo, de 0 a 1.
    var confidence: Double
    var items: [FoodAnalysisItem]
    var notes: String
}

/// Ingrediente o componente detectado dentro del plato.
nonisolated struct FoodAnalysisItem: Codable, Sendable, Equatable {
    var name: String
    var estimatedGrams: Double
    var kcal: Double
    var proteinG: Double
    var carbsG: Double
    var fatG: Double
}
