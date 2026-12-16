import Foundation
import SwiftData

/// Operaciones de la lista de la compra y su relación con la despensa sobre SwiftData.
/// El cálculo está en `ShoppingListMath`; aquí solo se aplica el resultado y se guarda.
@MainActor
enum ShoppingActions {

    /// Añade propuestas fusionando con los pendientes del mismo nombre y unidad. No duplica.
    static func add(_ candidates: [ShoppingCandidate], source: ShoppingSource, in context: ModelContext) throws {
        guard !candidates.isEmpty else { return }
        let items = try context.fetch(FetchDescriptor<ShoppingItem>())
        let plan = ShoppingListMath.mergePlan(candidates, existing: items.map { ShoppingStock($0) })

        let byID = Dictionary(uniqueKeysWithValues: items.map { ($0.id, $0) })
        for update in plan.updates {
            if let item = byID[update.id] {
                item.quantity = update.quantity
            }
        }
        for candidate in plan.inserts {
            context.insert(ShoppingItem(
                name: candidate.name,
                quantity: candidate.quantity,
                unit: candidate.unit,
                category: candidate.category,
                source: source,
                notes: candidate.notes
            ))
        }
        try context.save()
    }

    /// Pasa los artículos marcados a la despensa (suma o crea) y los quita de la lista.
    /// Devuelve cuántos se pasaron.
    static func transferChecked(in context: ModelContext) throws -> Int {
        let items = try context.fetch(FetchDescriptor<ShoppingItem>())
        let checked = items.filter(\.isChecked)
        guard !checked.isEmpty else { return 0 }

        let pantry = try context.fetch(FetchDescriptor<PantryItem>())
        let transfers = ShoppingListMath.pantryTransfers(
            checked: checked.map { ShoppingStock($0) },
            pantry: pantry.map { PantryStock($0) }
        )

        let byID = Dictionary(uniqueKeysWithValues: pantry.map { ($0.id, $0) })
        for transfer in transfers {
            switch transfer {
            case let .increase(id, quantity):
                if let item = byID[id] {
                    item.quantity += quantity
                    item.updatedAt = .now
                }
            case let .create(name, quantity, unit, category):
                context.insert(PantryItem(name: name, quantity: quantity, unit: unit, category: category))
            }
        }
        for item in checked {
            context.delete(item)
        }
        try context.save()
        return checked.count
    }

    /// Borra los artículos marcados sin pasarlos a la despensa.
    static func deleteChecked(in context: ModelContext) throws {
        let items = try context.fetch(FetchDescriptor<ShoppingItem>(predicate: #Predicate<ShoppingItem> { $0.isChecked }))
        for item in items {
            context.delete(item)
        }
        try context.save()
    }

    /// Añade a la lista las reposiciones de la despensa que están "se acaba".
    /// Devuelve cuántas propuestas había.
    static func addLowPantryItems(in context: ModelContext) throws -> Int {
        let pantry = try context.fetch(FetchDescriptor<PantryItem>())
        let candidates = ShoppingListMath.restockCandidates(pantry: pantry.map { PantryStock($0) })
        try add(candidates, source: .pantryLow, in: context)
        return candidates.count
    }
}
