import SwiftUI

/// Barra horizontal de progreso hacia un objetivo de macronutriente (valores en gramos).
struct MacroBar: View {
    let title: String
    let current: Double
    let goal: Double
    var tint: Color = Theme.protein

    private var fraction: Double {
        guard goal > 0 else { return 0 }
        return min(max(current / goal, 0), 1)
    }

    var body: some View {
        VStack(alignment: .leading, spacing: Theme.Spacing.xs) {
            HStack {
                Text(title)
                    .font(.subheadline.weight(.medium))
                Spacer()
                Text("\(Fmt.grams(current)) / \(Fmt.grams(goal))")
                    .font(.caption)
                    .monospacedDigit()
                    .foregroundStyle(.secondary)
            }
            ProgressView(value: fraction, total: 1)
                .progressViewStyle(.linear)
                .tint(tint)
        }
        .accessibilityElement(children: .combine)
        .accessibilityValue("\(Int(fraction * 100)) %")
    }
}

#Preview {
    VStack(spacing: Theme.Spacing.m) {
        MacroBar(title: "Proteína", current: 112, goal: 150, tint: Theme.protein)
        MacroBar(title: "Hidratos", current: 240, goal: 230, tint: Theme.carbs)
        MacroBar(title: "Grasa", current: 40, goal: 70, tint: Theme.fat)
    }
    .padding()
}
