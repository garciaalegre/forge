import Foundation

/// Cálculos de planificación (despensa, plan de comidas y compra) sin UI. Funciones puras y valores
/// sin SwiftData, para poder testearlas. Las unidades de la lista y la despensa se comparan en unidad base.
enum NutritionPlanningMath {

    // MARK: Nombres

    /// Minúsculas, sin tildes y con espacios colapsados: " Pechuga  de Polló " -> "pechuga de pollo".
    static func normalizedName(_ raw: String) -> String {
        raw.folding(options: [.caseInsensitive, .diacriticInsensitive], locale: Locale(identifier: "es_ES"))
            .components(separatedBy: .whitespacesAndNewlines)
            .filter { !$0.isEmpty }
            .joined(separator: " ")
    }

    /// Igualdad de nombre normalizado. Es el criterio para sumar y restar stock.
    static func namesMatch(_ a: String, _ b: String) -> Bool {
        let x = normalizedName(a)
        return !x.isEmpty && x == normalizedName(b)
    }

    /// Coincidencia laxa para la despensa: igual, o uno contiene al otro ("pollo" ~ "pechuga de pollo").
    static func namesOverlap(_ a: String, _ b: String) -> Bool {
        let x = normalizedName(a)
        let y = normalizedName(b)
        guard !x.isEmpty, !y.isEmpty else { return false }
        return x == y || x.contains(y) || y.contains(x)
    }

    // MARK: Unidades

    /// Unidades ofrecidas en los formularios de la despensa. Se admite texto libre además.
    static let unitChoices = ["ud", "g", "kg", "ml", "l"]

    /// Unidad en minúsculas con alias comunes. Vacía o "unidades" equivale a "ud".
    static func canonicalUnit(_ raw: String) -> String {
        let key = normalizedName(raw)
        switch key {
        case "", "ud", "ud.", "uds", "unidad", "unidades", "u": return "ud"
        case "g", "gr", "gramo", "gramos": return "g"
        case "kg", "kilo", "kilos", "kilogramo", "kilogramos": return "kg"
        case "ml", "mililitro", "mililitros": return "ml"
        case "l", "litro", "litros": return "l"
        default: return key
        }
    }

    /// Unidad base para sumar: g para masa, ml para volumen. El resto se queda como está.
    static func baseUnit(_ unit: String) -> String {
        switch canonicalUnit(unit) {
        case "kg": "g"
        case "l": "ml"
        case let other: other
        }
    }

    /// Cuántas unidades base contiene una unidad (1 kg = 1000 g). Vale 1 para las unidades base.
    private static func scale(of unit: String) -> Double {
        switch canonicalUnit(unit) {
        case "kg", "l": 1000
        default: 1
        }
    }

    /// Pasa una cantidad a su unidad base. Devuelve la cantidad base y la unidad base.
    static func toBase(_ amount: Double, unit: String) -> (amount: Double, unit: String) {
        (amount * scale(of: unit), baseUnit(unit))
    }

    /// Pasa una cantidad en unidad base a la unidad indicada (p. ej. 1500 g -> 1,5 kg).
    static func fromBase(_ amount: Double, to unit: String) -> Double {
        amount / scale(of: unit)
    }

    /// Dos unidades son compatibles si comparten unidad base (g y kg sí; g y ml no).
    static func compatible(_ a: String, _ b: String) -> Bool {
        baseUnit(a) == baseUnit(b)
    }

    /// Convierte entre unidades compatibles. Nil si no lo son.
    static func convert(_ amount: Double, from source: String, to target: String) -> Double? {
        guard compatible(source, target) else { return nil }
        return fromBase(toBase(amount, unit: source).amount, to: target)
    }

    /// Paso de los botones −/+ de la despensa: 1 ud, 100 g/ml, 0,1 kg/l.
    static func step(for unit: String) -> Double {
        switch canonicalUnit(unit) {
        case "g", "ml": 100
        case "kg", "l": 0.1
        default: 1
        }
    }

    // MARK: Categorías

    /// Palabras clave por categoría, en orden de prioridad. Sin tildes y en minúsculas.
    private static let categoryKeywords: [(PantryCategory, [String])] = [
        (.dairy, ["leche", "yogur", "queso", "mantequilla", "nata", "huevo", "requeson", "skyr", "kefir"]),
        (.meatFish, ["pollo", "pavo", "ternera", "cerdo", "carne", "pescado", "salmon", "atun", "merluza",
                     "gamba", "langostino", "jamon", "bacon", "lomo", "chorizo", "lubina", "dorada"]),
        (.produce, ["manzana", "pera", "platano", "tomate", "cebolla", "ajo", "lechuga", "zanahoria", "patata",
                    "pepino", "pimiento", "fruta", "verdura", "espinaca", "brocoli", "limon", "naranja", "fresa",
                    "aguacate", "calabacin", "berenjena", "champinon", "seta", "kiwi", "uva", "arandano"]),
        (.bakery, ["pan", "tortita", "bizcocho", "cereal", "avena", "copos", "galleta", "harina", "bollo"]),
        (.pantry, ["arroz", "pasta", "espagueti", "macarron", "quinoa", "lenteja", "garbanzo", "alubia",
                   "azucar", "cuscus", "legumbre", "miel", "cacao"]),
        (.canned, ["lata", "conserva", "triturado", "encurtido", "aceituna"]),
        (.frozen, ["congelad", "helado"]),
        (.spices, ["sal", "pimienta", "especia", "oregano", "comino", "pimenton", "aceite", "vinagre", "salsa",
                   "soja", "curry", "canela", "mostaza", "ketchup", "laurel", "tomillo", "albahaca"]),
        (.drinks, ["agua", "zumo", "refresco", "cerveza", "vino", "cafe", "te", "infusion", "bebida", "tonica"]),
        (.snacks, ["chocolate", "chips", "nuez", "almendra", "palomita"]),
    ]

    /// Categoría por palabras clave del nombre. Si nada encaja, "Otros".
    static func inferCategory(for name: String) -> PantryCategory {
        let tokens = Set(normalizedName(name).split(separator: " ").map(String.init))
        for (category, keywords) in categoryKeywords {
            let hit = keywords.contains { keyword in tokens.contains { matchesKeyword($0, keyword) } }
            if hit { return category }
        }
        return .other
    }

    /// Acepta igualdad, plurales simples y prefijos largos ("congelados" ~ "congelad").
    private static func matchesKeyword(_ token: String, _ keyword: String) -> Bool {
        if token == keyword || token == keyword + "s" || token == keyword + "es" { return true }
        return keyword.count >= 5 && token.hasPrefix(keyword) && token.count - keyword.count <= 2
    }

    // MARK: Rangos de fechas

    /// Rango elegible al generar la compra desde el plan.
    enum PlanRange: String, CaseIterable, Identifiable {
        case thisWeek, next7Days, nextWeek

        var id: String { rawValue }

        var title: String {
            switch self {
            case .thisWeek: "Esta semana"
            case .next7Days: "Próximos 7 días"
            case .nextWeek: "Semana que viene"
            }
        }

        /// Intervalo [inicio, fin) en inicio de día.
        func interval(now: Date, calendar: Calendar = .current) -> Range<Date> {
            let today = calendar.startOfDay(for: now)
            let thisWeekStart = NutritionMath.weekStart(of: now, calendar: calendar)
            let nextWeekStart = calendar.date(byAdding: .day, value: 7, to: thisWeekStart) ?? thisWeekStart
            switch self {
            case .thisWeek:
                return thisWeekStart..<nextWeekStart
            case .next7Days:
                let end = calendar.date(byAdding: .day, value: 7, to: today) ?? today
                return today..<end
            case .nextWeek:
                let end = calendar.date(byAdding: .day, value: 7, to: nextWeekStart) ?? nextWeekStart
                return nextWeekStart..<end
            }
        }
    }

    /// Los 7 días de la semana que empieza en `weekStart`, a inicio de día.
    static func weekDays(startingAt weekStart: Date, calendar: Calendar = .current) -> [Date] {
        let start = calendar.startOfDay(for: weekStart)
        return (0..<7).compactMap { calendar.date(byAdding: .day, value: $0, to: start) }
    }

    /// Intervalo [inicio, inicio + 7 días) de la semana que empieza en `weekStart`.
    static func weekInterval(startingAt weekStart: Date, calendar: Calendar = .current) -> Range<Date> {
        let start = calendar.startOfDay(for: weekStart)
        let end = calendar.date(byAdding: .day, value: 7, to: start) ?? start
        return start..<end
    }

    /// Agrupa por categoría de despensa en el orden de `PantryCategory`, omitiendo las vacías.
    static func groupedByCategory<Item>(_ items: [Item], category: (Item) -> PantryCategory) -> [CategoryGroup<Item>] {
        PantryCategory.allCases.compactMap { value in
            let matching = items.filter { category($0) == value }
            return matching.isEmpty ? nil : CategoryGroup(category: value, items: matching)
        }
    }

    /// Ordena por tipo de comida (desayuno, comida, merienda, cena) y, dentro de cada tipo, por nombre.
    static func sortedByMeal<Item>(_ items: [Item], meal: (Item) -> MealType, name: (Item) -> String) -> [Item] {
        let order = MealType.allCases
        return items.sorted { lhs, rhs in
            let left = order.firstIndex(of: meal(lhs)) ?? 0
            let right = order.firstIndex(of: meal(rhs)) ?? 0
            if left != right { return left < right }
            return name(lhs).localizedStandardCompare(name(rhs)) == .orderedAscending
        }
    }

    // MARK: Totales del plan

    /// Macros de una comida planificada: los de una ración de receta por raciones. Texto libre no aporta.
    static func plannedTotals(perServing: MacroTotals?, servings: Double) -> MacroTotals {
        guard let perServing else { return .zero }
        return perServing.scaled(by: servings)
    }

    static func dayTotals(_ items: [MacroTotals]) -> MacroTotals {
        items.reduce(into: MacroTotals.zero) { $0 = $0 + $1 }
    }

    // MARK: Despensa

    /// Filtro rápido de la despensa.
    enum PantryFilter: String, CaseIterable, Identifiable {
        case all, running, expiring

        var id: String { rawValue }

        var title: String {
            switch self {
            case .all: "Todo"
            case .running: "Se acaba"
            case .expiring: "Caduca pronto"
            }
        }

        func matches(_ item: PantryItem) -> Bool {
            switch self {
            case .all: true
            case .running: item.isLow
            case .expiring: item.isExpiringSoon || item.isExpired
            }
        }
    }

    /// Por debajo del objetivo mínimo: el "se acaba" de la despensa.
    static func isLow(quantity: Double, minimum: Double?) -> Bool {
        guard let minimum else { return false }
        return quantity <= minimum
    }

    /// Cantidad a reponer para volver al doble del mínimo. Mínimo 1 en la unidad del artículo.
    static func restockAmount(quantity: Double, minimum: Double) -> Double {
        max(1, minimum * 2 - quantity)
    }

    /// Cantidad nueva tras sumar o restar un paso, sin bajar de cero.
    static func adjusted(_ quantity: Double, by delta: Double) -> Double {
        max(0, (quantity + delta) * 10).rounded() / 10
    }
}
