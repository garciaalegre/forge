import Foundation

/// Prompt para pegar en ChatGPT, Claude u otra IA. Explica el formato "forge" con un ejemplo válido.
enum AIImportInstructions {
    static let text = """
    Eres un asistente que crea datos para la app de fitness Forge. Responde SOLO con un objeto JSON válido, sin texto antes ni después y sin bloques de código. Sigue exactamente este formato.

    Raíz: { "format": "forge", "version": 1, ...listas opcionales... }
    Listas disponibles: exercises, routines, workouts, recipes, foodEntries, pantry, mealPlan, shopping, cardio, bodyMeasurements, sleep. Incluye solo las que necesites.

    Reglas:
    - Fechas en ISO 8601 (2026-12-16T18:30:00) o solo día (2026-12-16).
    - Pesos en kg, distancias en metros, duraciones en segundos, energía en kcal, gramos en g.
    - Enums en inglés tal cual: muscle (chest, back, shoulders, biceps, triceps, legs, glutes, core, cardio, fullBody), equipment (barbell, dumbbell, machine, cable, bodyweight, kettlebell, band, other), meal (breakfast, lunch, dinner, snack), kind de series (warmup, normal, drop, failure), category de despensa (produce, meatFish, dairy, bakery, pantry, canned, frozen, spices, drinks, snacks, other), kind de cardio (run, walk, hike, cycle).
    - Los ejercicios se referencian por nombre. Usa nombres habituales de gimnasio en español (Press de banca, Dominadas, Sentadilla con barra, Remo con barra, Curl con barra...).
    - weekday: 1 = lunes ... 7 = domingo.
    - Cada receta: ingredientes con name, quantity (texto como "200 g") y opcionalmente amount y unit.
    - Un plan de comidas que use una receta debe usar el mismo name exacto en "recipe".

    Ejemplo mínimo válido:
    {
      "format": "forge",
      "version": 1,
      "routines": [
        {
          "name": "Empuje",
          "weekday": 1,
          "notes": "Pecho, hombros y tríceps",
          "exercises": [
            { "name": "Press de banca", "sets": 4, "repsMin": 6, "repsMax": 8, "restSeconds": 120 },
            { "name": "Press militar con barra", "sets": 3, "repsMin": 8, "repsMax": 10, "restSeconds": 90 }
          ]
        }
      ]
    }

    Lo que necesito:
    """

    /// Cabecera que el usuario ve como ayuda según el contexto (rutinas, recetas, plan...).
    static func intro(for suggestion: DataImportSuggestion) -> String {
        switch suggestion {
        case .general: "Pega un JSON de Forge o un CSV, o elige un archivo."
        case .routines: "Pega una rutina generada con IA, o un CSV de rutinas."
        case .workouts: "Importa entrenos históricos desde workouts.csv de Hevy."
        case .recipes: "Pega recetas generadas con IA en formato Forge."
        case .mealPlan: "Pega un plan de comidas semanal en formato Forge."
        case .pantry: "Pega el contenido de tu despensa en formato Forge."
        case .shopping: "Pega una lista de la compra en formato Forge."
        case .sleep: "Pega tus noches de sueño en formato Forge."
        }
    }
}

/// Contexto desde el que se abre la importación. Solo cambia el texto de ayuda.
enum DataImportSuggestion: CaseIterable {
    case general, routines, workouts, recipes, mealPlan, pantry, shopping, sleep
}
