import Foundation

/// Uso de una receta en el plan: sus ingredientes y el factor de escala (raciones planificadas / raciones de la receta).
struct RecipeUse: Equatable {
    var ingredients: [IngredientLine]
    var factor: Double
}

/// Línea propuesta para la lista de la compra. Cantidad y unidad siempre en unidad base (g, ml o la unidad propia).
struct ShoppingCandidate: Equatable, Identifiable {
    var name: String
    var quantity: Double
    var unit: String
    var category: PantryCategory
    var notes: String = ""

    /// Clave de agregación: nombre normalizado + unidad base.
    var key: String {
        NutritionPlanningMath.normalizedName(name) + "|" + unit
    }

    var id: String { key }
}

/// Cambio de cantidad de un artículo ya existente en la lista. `quantity` va en la unidad del artículo.
struct ShoppingQuantityUpdate: Equatable {
    var id: UUID
    var quantity: Double
}

/// Resultado de fusionar propuestas con la lista: actualizar existentes o insertar nuevas.
struct ShoppingMergePlan: Equatable {
    var updates: [ShoppingQuantityUpdate] = []
    var inserts: [ShoppingCandidate] = []
}

/// Acción sobre la despensa al pasar comprados a la despensa.
enum PantryTransfer: Equatable {
    /// Sumar `quantity` (en la unidad del artículo de despensa) al artículo `id`.
    case increase(id: UUID, quantity: Double)
    /// Crear un artículo nuevo de despensa.
    case create(name: String, quantity: Double, unit: String, category: PantryCategory)
}

/// Ingredientes que se pueden cubrir con la despensa.
struct Cookability: Equatable {
    var available: Int
    var total: Int
    var missing: [IngredientLine]

    var fraction: Double {
        total > 0 ? Double(available) / Double(total) : 0
    }

    var percent: Int {
        Int((fraction * 100).rounded())
    }
}

/// Cálculos de la lista de la compra: agregación de recetas, resta de despensa, fusión sin duplicados,
/// reposición, traspaso a la despensa y recetas cocinables.
enum ShoppingListMath {

    // MARK: Agregación desde recetas

    /// Suma los ingredientes de varios usos. Agrupa por nombre normalizado y unidad base.
    /// Sin cantidad estructurada cuenta 1 ud y guarda el texto original como nota.
    static func aggregate(_ uses: [RecipeUse]) -> [ShoppingCandidate] {
        var result: [ShoppingCandidate] = []
        for use in uses {
            for line in use.ingredients {
                let name = line.name.trimmingCharacters(in: .whitespacesAndNewlines)
                guard !name.isEmpty else { continue }

                let quantity: Double
                let unit: String
                var note = ""
                if let amount = line.amount {
                    quantity = amount * use.factor
                    unit = line.unit ?? "ud"
                } else {
                    quantity = 1
                    unit = "ud"
                    note = line.rawQuantity.trimmingCharacters(in: .whitespacesAndNewlines)
                }
                let base = NutritionPlanningMath.toBase(quantity, unit: unit)
                let candidate = ShoppingCandidate(
                    name: name,
                    quantity: base.amount,
                    unit: base.unit,
                    category: NutritionPlanningMath.inferCategory(for: name),
                    notes: note
                )

                if let index = result.firstIndex(where: { $0.key == candidate.key }) {
                    result[index].quantity += candidate.quantity
                    if !note.isEmpty, !result[index].notes.contains(note) {
                        result[index].notes = [result[index].notes, note].filter { !$0.isEmpty }.joined(separator: "; ")
                    }
                } else {
                    result.append(candidate)
                }
            }
        }
        return result
    }

    // MARK: Despensa

    /// Resta lo que ya hay en la despensa (mismo nombre normalizado y unidad compatible).
    /// Quita las líneas que quedan a cero.
    static func subtractingPantry(_ candidates: [ShoppingCandidate], pantry: [PantryStock]) -> [ShoppingCandidate] {
        candidates.compactMap { candidate in
            let have = pantry
                .filter { $0.quantity > 0 && NutritionPlanningMath.namesMatch($0.name, candidate.name) }
                .map { NutritionPlanningMath.toBase($0.quantity, unit: $0.unit) }
                .filter { $0.unit == candidate.unit }
                .reduce(0) { $0 + $1.amount }
            let remaining = candidate.quantity - have
            guard remaining > 0 else { return nil }
            var result = candidate
            result.quantity = remaining
            return result
        }
    }

    /// Artículos de despensa "se acaba" convertidos en propuestas de compra.
    static func restockCandidates(pantry: [PantryStock]) -> [ShoppingCandidate] {
        pantry
            .filter { NutritionPlanningMath.isLow(quantity: $0.quantity, minimum: $0.minimumQuantity) }
            .map { item in
                restockCandidate(for: item)
            }
    }

    /// Propuesta de reposición: hasta el doble del mínimo; sin mínimo, un paso de la unidad del artículo.
    static func restockCandidate(for item: PantryStock) -> ShoppingCandidate {
        let amount = item.minimumQuantity.map {
            NutritionPlanningMath.restockAmount(quantity: item.quantity, minimum: $0)
        } ?? NutritionPlanningMath.step(for: item.unit)
        let base = NutritionPlanningMath.toBase(amount, unit: item.unit)
        return ShoppingCandidate(name: item.name, quantity: base.amount, unit: base.unit, category: item.category)
    }

    // MARK: Fusión con la lista

    /// Suma las propuestas a los artículos pendientes con mismo nombre y unidad compatible.
    /// Los comprados no se tocan. Las que no encajan se insertan como nuevas.
    static func mergePlan(_ candidates: [ShoppingCandidate], existing: [ShoppingStock]) -> ShoppingMergePlan {
        var pending = existing.filter { !$0.isChecked }
        let original = pending
        var inserts: [ShoppingCandidate] = []

        for candidate in candidates {
            if let index = pending.firstIndex(where: { item in
                NutritionPlanningMath.namesMatch(item.name, candidate.name)
                    && NutritionPlanningMath.compatible(item.unit, candidate.unit)
            }) {
                let item = pending[index]
                let currentBase = NutritionPlanningMath.toBase(item.quantity, unit: item.unit).amount
                let newBase = currentBase + candidate.quantity
                pending[index].quantity = NutritionPlanningMath.fromBase(newBase, to: item.unit)
            } else {
                inserts.append(candidate)
            }
        }

        let updates = zip(original, pending)
            .filter { $0.0.quantity != $0.1.quantity }
            .map { ShoppingQuantityUpdate(id: $0.1.id, quantity: $0.1.quantity) }
        return ShoppingMergePlan(updates: updates, inserts: inserts)
    }

    // MARK: Traspaso a la despensa

    /// Qué hacer en la despensa con los artículos comprados. Empareja por nombre y unidad compatible.
    static func pantryTransfers(checked: [ShoppingStock], pantry: [PantryStock]) -> [PantryTransfer] {
        checked.compactMap { purchase in
            if let match = pantry.first(where: { item in
                NutritionPlanningMath.namesMatch(item.name, purchase.name)
                    && NutritionPlanningMath.compatible(item.unit, purchase.unit)
            }), let amount = NutritionPlanningMath.convert(purchase.quantity, from: purchase.unit, to: match.unit) {
                return .increase(id: match.id, quantity: amount)
            }
            return .create(name: purchase.name, quantity: purchase.quantity, unit: purchase.unit, category: purchase.category)
        }
    }

    // MARK: Recetas cocinables

    /// Cuántos ingredientes hay en la despensa (con stock > 0) y cuáles faltan.
    static func cookability(of ingredients: [IngredientLine], pantry: [PantryStock]) -> Cookability {
        var available = 0
        var missing: [IngredientLine] = []
        for line in ingredients where !line.name.trimmingCharacters(in: .whitespaces).isEmpty {
            let inPantry = pantry.contains { item in
                item.quantity > 0 && NutritionPlanningMath.namesOverlap(item.name, line.name)
            }
            if inPantry {
                available += 1
            } else {
                missing.append(line)
            }
        }
        return Cookability(available: available, total: available + missing.count, missing: missing)
    }
}
