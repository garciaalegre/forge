import SwiftUI

/// Cápsula pequeña "Próximamente" para marcar funciones que todavía no funcionan.
struct ComingSoonBadge: View {
    var body: some View {
        Text("Próximamente")
            .font(.caption.weight(.semibold))
            .foregroundStyle(Theme.accent)
            .padding(.horizontal, Theme.Spacing.s)
            .padding(.vertical, Theme.Spacing.xs)
            .background(Theme.surface, in: Capsule())
            .accessibilityLabel("Próximamente")
    }
}

/// Pantalla de una función futura: símbolo, título, explicación y, opcionalmente, qué hará.
/// Si recibe `onClose`, muestra el botón "Cerrar" (uso en sheets).
struct ComingSoonView: View {
    let title: String
    let symbol: String
    let message: String
    var bullets: [String] = []
    var onClose: (() -> Void)?

    var body: some View {
        ScrollView {
            VStack(spacing: Theme.Spacing.m) {
                Image(systemName: symbol)
                    .font(.largeTitle)
                    .foregroundStyle(Theme.accent)
                    .padding(.top, Theme.Spacing.l)
                    .accessibilityHidden(true)

                ComingSoonBadge()

                Text(title)
                    .font(.title2.weight(.bold))
                    .multilineTextAlignment(.center)

                Text(message)
                    .font(.body)
                    .foregroundStyle(.secondary)
                    .multilineTextAlignment(.center)

                if !bullets.isEmpty {
                    Card {
                        VStack(alignment: .leading, spacing: Theme.Spacing.s) {
                            ForEach(bullets, id: \.self) { bullet in
                                Label(bullet, systemImage: "checkmark.circle")
                                    .font(.body)
                            }
                        }
                    }
                }
            }
            .padding(Theme.Spacing.m)
        }
        .background(Theme.background)
        .navigationTitle("Próximamente")
        .navigationBarTitleDisplayMode(.inline)
        .toolbar {
            if let onClose {
                ToolbarItem(placement: .confirmationAction) {
                    Button("Cerrar", action: onClose)
                }
            }
        }
    }
}

#Preview("Badge") {
    ComingSoonBadge()
        .padding()
}

#Preview("Pantalla") {
    NavigationStack {
        ComingSoonView(
            title: "Análisis de comida con IA",
            symbol: "camera.viewfinder",
            message: "Haz una foto de tu comida y la IA estimará el plato, sus calorías y sus macros.",
            bullets: [
                "Hazla con la cámara o elígela de tu galería",
                "Revisas y corriges el resultado antes de guardarlo",
            ],
            onClose: {}
        )
    }
}
