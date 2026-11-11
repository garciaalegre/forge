import Foundation

/// Analizador de pruebas: espera unos segundos y devuelve uno de varios platos de ejemplo.
nonisolated struct MockFoodAnalyzer: FoodAnalyzer {
    nonisolated var id: String { "mock" }
    nonisolated var displayName: String { "Simulado (pruebas)" }
    nonisolated var requiresAPIKey: Bool { false }

    nonisolated func analyze(imageData: Data, hint: String?) async throws -> FoodAnalysisResult {
        try await Task.sleep(for: .milliseconds(1200))
        return Self.samples[Int.random(in: 0..<Self.samples.count)]
    }

    static let samples: [FoodAnalysisResult] = [
        FoodAnalysisResult(
            dishName: "Pollo a la plancha con arroz",
            servingDescription: "1 plato (350 g)",
            kcal: 540, proteinG: 42, carbsG: 58, fatG: 12,
            confidence: 0.86,
            items: [
                FoodAnalysisItem(name: "Pechuga de pollo", estimatedGrams: 180, kcal: 300, proteinG: 38, carbsG: 0, fatG: 7),
                FoodAnalysisItem(name: "Arroz blanco cocido", estimatedGrams: 150, kcal: 195, proteinG: 4, carbsG: 43, fatG: 0.5),
                FoodAnalysisItem(name: "Aceite de oliva", estimatedGrams: 5, kcal: 45, proteinG: 0, carbsG: 0, fatG: 5),
            ],
            notes: "Porción estimada a ojo; el aceite puede variar."
        ),
        FoodAnalysisResult(
            dishName: "Ensalada César",
            servingDescription: "1 ración (300 g)",
            kcal: 420, proteinG: 24, carbsG: 18, fatG: 28,
            confidence: 0.78,
            items: [
                FoodAnalysisItem(name: "Lechuga romana", estimatedGrams: 120, kcal: 20, proteinG: 1.5, carbsG: 3, fatG: 0.3),
                FoodAnalysisItem(name: "Pollo", estimatedGrams: 90, kcal: 150, proteinG: 19, carbsG: 0, fatG: 8),
                FoodAnalysisItem(name: "Aliño césar", estimatedGrams: 40, kcal: 180, proteinG: 2, carbsG: 2, fatG: 18),
                FoodAnalysisItem(name: "Queso parmesano", estimatedGrams: 15, kcal: 65, proteinG: 5.5, carbsG: 0.5, fatG: 4.5),
            ],
            notes: ""
        ),
        FoodAnalysisResult(
            dishName: "Tortilla de patatas",
            servingDescription: "1 porción (150 g)",
            kcal: 260, proteinG: 10, carbsG: 22, fatG: 15,
            confidence: 0.82,
            items: [
                FoodAnalysisItem(name: "Huevo", estimatedGrams: 90, kcal: 135, proteinG: 11, carbsG: 1, fatG: 9),
                FoodAnalysisItem(name: "Patata", estimatedGrams: 110, kcal: 90, proteinG: 2, carbsG: 20, fatG: 0.2),
                FoodAnalysisItem(name: "Aceite de girasol", estimatedGrams: 8, kcal: 72, proteinG: 0, carbsG: 0, fatG: 8),
            ],
            notes: "Se asume fritura moderada."
        ),
        FoodAnalysisResult(
            dishName: "Salmón con verduras al vapor",
            servingDescription: "1 plato (380 g)",
            kcal: 480, proteinG: 36, carbsG: 20, fatG: 26,
            confidence: 0.74,
            items: [
                FoodAnalysisItem(name: "Salmón", estimatedGrams: 160, kcal: 330, proteinG: 32, carbsG: 0, fatG: 20),
                FoodAnalysisItem(name: "Brócoli y calabacín", estimatedGrams: 180, kcal: 60, proteinG: 4, carbsG: 10, fatG: 0.5),
                FoodAnalysisItem(name: "Patata cocida", estimatedGrams: 100, kcal: 90, proteinG: 0, carbsG: 20, fatG: 0),
            ],
            notes: ""
        ),
        FoodAnalysisResult(
            dishName: "Pasta boloñesa",
            servingDescription: "1 plato (400 g)",
            kcal: 650, proteinG: 28, carbsG: 80, fatG: 22,
            confidence: 0.69,
            items: [
                FoodAnalysisItem(name: "Pasta cocida", estimatedGrams: 220, kcal: 290, proteinG: 8, carbsG: 60, fatG: 1.5),
                FoodAnalysisItem(name: "Carne picada con tomate", estimatedGrams: 150, kcal: 300, proteinG: 18, carbsG: 12, fatG: 20),
                FoodAnalysisItem(name: "Queso rallado", estimatedGrams: 15, kcal: 60, proteinG: 2, carbsG: 0, fatG: 0.5),
            ],
            notes: "La salsa puede tener más aceite del estimado."
        ),
    ]
}
