import Foundation
import Testing
@testable import Forge

struct FoodAnalysisPromptTests {
    private let plainJSON = """
    {
      "dishName": "Tortilla de patatas",
      "servingDescription": "1 porción (150 g)",
      "kcal": 260,
      "proteinG": 10,
      "carbsG": 22,
      "fatG": 15,
      "confidence": 0.8,
      "items": [
        { "name": "Huevo", "estimatedGrams": 90, "kcal": 135, "proteinG": 11, "carbsG": 1, "fatG": 9 }
      ],
      "notes": "Sin notas"
    }
    """

    @Test func decodesPlainJSON() throws {
        let result = try FoodAnalysisPrompt.decode(jsonText: plainJSON)

        #expect(result.dishName == "Tortilla de patatas")
        #expect(result.kcal == 260)
        #expect(result.confidence == 0.8)
        #expect(result.items.count == 1)
        #expect(result.items.first?.name == "Huevo")
    }

    @Test func decodesJSONWrappedInProseAndCodeFence() throws {
        let wrapped = """
        Aquí tienes el análisis:
        ```json
        \(plainJSON)
        ```
        ¡Buen provecho!
        """

        let result = try FoodAnalysisPrompt.decode(jsonText: wrapped)
        #expect(result.dishName == "Tortilla de patatas")
    }

    @Test func braceInsideStringDoesNotBreakExtraction() throws {
        let tricky = plainJSON.replacingOccurrences(of: "Sin notas", with: "Usa {llaves} y \\\"comillas\\\" aquí")

        let result = try FoodAnalysisPrompt.decode(jsonText: "Respuesta: \(tricky) fin")
        #expect(result.notes == "Usa {llaves} y \"comillas\" aquí")
    }

    @Test func textWithoutJSONThrowsInvalidResponse() {
        #expect(throws: FoodAnalysisError.self) {
            try FoodAnalysisPrompt.decode(jsonText: "No puedo analizar esta imagen.")
        }
    }

    @Test func incompleteJSONThrowsInvalidResponse() {
        #expect(throws: FoodAnalysisError.self) {
            try FoodAnalysisPrompt.decode(jsonText: "{ \"dishName\": \"Sopa\"")
        }
    }

    @Test func mockAnalyzerReturnsKnownSample() async throws {
        let analyzer = MockFoodAnalyzer()
        let result = try await analyzer.analyze(imageData: Data(), hint: nil)
        #expect(MockFoodAnalyzer.samples.contains(result))
    }
}
