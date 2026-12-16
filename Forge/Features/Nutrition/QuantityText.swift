import Foundation

/// Formato de cantidades con unidad para la despensa, la compra y el plan.
/// Los valores se guardan en unidad base; aquí solo se presentan (1500 g -> "1,5 kg").
enum QuantityText {
    /// "3 ud", "250 g", "1,5 kg", "750 ml", "0,5 l". Las unidades de texto libre se muestran tal cual.
    static func format(_ amount: Double, unit: String) -> String {
        let canonical = NutritionPlanningMath.canonicalUnit(unit)
        var value = amount
        var label: String

        switch canonical {
        case "g" where abs(amount) >= 1000:
            value = amount / 1000
            label = "kg"
        case "ml" where abs(amount) >= 1000:
            value = amount / 1000
            label = "l"
        case "g", "kg", "ml", "l", "ud":
            label = canonical
        default:
            let trimmed = unit.trimmingCharacters(in: .whitespacesAndNewlines)
            label = trimmed.isEmpty ? "ud" : trimmed
        }

        let number = value.formatted(.number.precision(.fractionLength(0...2)))
        return "\(number) \(label)"
    }
}
