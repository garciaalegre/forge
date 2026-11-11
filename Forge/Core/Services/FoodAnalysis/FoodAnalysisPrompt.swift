import Foundation

/// Prompt de sistema y esquema JSON compartidos. Cualquier proveedor real debe pedir este formato
/// y leer la respuesta con `decode(jsonText:)`.
nonisolated enum FoodAnalysisPrompt {
    static let systemPrompt = """
    Eres un nutricionista que estima las calorías y los macronutrientes de un plato a partir de una foto.
    Estima la porción visible completa y responde SOLO con un objeto JSON válido, sin texto adicional, \
    con exactamente esta forma:
    \(jsonSchema)
    Reglas: todos los valores numéricos son totales de la porción visible; kcal, gramos y confidence \
    (de 0 a 1) son números, no texto. Si no reconoces el plato, indícalo en dishName y baja confidence.
    """

    static let jsonSchema = """
    {
      "dishName": "string",
      "servingDescription": "string",
      "kcal": number,
      "proteinG": number,
      "carbsG": number,
      "fatG": number,
      "confidence": number,
      "items": [
        { "name": "string", "estimatedGrams": number, "kcal": number, "proteinG": number, "carbsG": number, "fatG": number }
      ],
      "notes": "string"
    }
    """

    /// Extrae el primer objeto JSON del texto (ignora prosa o bloques de código alrededor) y lo decodifica.
    /// Lanza `FoodAnalysisError.invalidResponse` si no encuentra un objeto válido.
    static func decode(jsonText: String) throws -> FoodAnalysisResult {
        guard let objectText = firstJSONObject(in: jsonText),
              let data = objectText.data(using: .utf8)
        else {
            throw FoodAnalysisError.invalidResponse
        }
        do {
            return try JSONDecoder().decode(FoodAnalysisResult.self, from: data)
        } catch {
            throw FoodAnalysisError.invalidResponse
        }
    }

    /// Devuelve el substring desde la primera "{" hasta su "}" de cierre, respetando cadenas y escapes.
    static func firstJSONObject(in text: String) -> String? {
        guard let start = text.firstIndex(of: "{") else { return nil }
        var depth = 0
        var inString = false
        var escaped = false
        var index = start

        while index < text.endIndex {
            let character = text[index]
            if inString {
                if escaped {
                    escaped = false
                } else if character == "\\" {
                    escaped = true
                } else if character == "\"" {
                    inString = false
                }
            } else {
                switch character {
                case "\"":
                    inString = true
                case "{":
                    depth += 1
                case "}":
                    depth -= 1
                    if depth == 0 {
                        return String(text[start...index])
                    }
                default:
                    break
                }
            }
            index = text.index(after: index)
        }
        return nil
    }
}
