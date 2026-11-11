import SwiftUI

/// Tarjeta con una métrica: título con símbolo, cifra grande y unidad opcional.
struct StatTile: View {
    let title: String
    let value: String
    var unit: String?
    let symbol: String
    var tint: Color = Theme.accent

    var body: some View {
        Card {
            VStack(alignment: .leading, spacing: Theme.Spacing.s) {
                Label {
                    Text(title)
                } icon: {
                    Image(systemName: symbol)
                        .foregroundStyle(tint)
                }
                .font(.subheadline)
                .foregroundStyle(.secondary)

                HStack(alignment: .firstTextBaseline, spacing: Theme.Spacing.xs) {
                    Text(value)
                        .font(Theme.figure(.title2))
                        .contentTransition(.numericText())
                    if let unit {
                        Text(unit)
                            .font(.subheadline)
                            .foregroundStyle(.secondary)
                    }
                }
            }
        }
        .accessibilityElement(children: .combine)
    }
}

#Preview {
    HStack {
        StatTile(title: "Peso", value: "82,5", unit: "kg", symbol: "scalemass.fill", tint: Theme.progress)
        StatTile(title: "Pasos", value: "8.420", symbol: "figure.walk", tint: Theme.cardio)
    }
    .padding()
}
