import SwiftUI

/// Funciones previstas que todavía no están disponibles. No son interactivas.
struct SettingsComingSoonSection: View {
    private var items: [ComingSoonItem] {
        var items: [ComingSoonItem] = []
        if !FeatureFlags.appleHealth {
            items.append(ComingSoonItem(
                title: "Integración con Apple Salud",
                detail: "Guardar entrenos, comidas, peso y sueño en Salud, e importar tu peso y tus noches.",
                symbol: "heart.text.square"
            ))
        }
        if !FeatureFlags.foodPhotoAnalysis {
            items.append(ComingSoonItem(
                title: "Análisis de comida con IA",
                detail: "Foto → calorías y macros",
                symbol: "camera.viewfinder"
            ))
        }
        return items + Self.alwaysPlanned
    }

    private static let alwaysPlanned: [ComingSoonItem] = [
        ComingSoonItem(
            title: "Sincronización con iCloud",
            detail: "Tus datos entre tus dispositivos. Hoy todo se guarda solo en este iPhone.",
            symbol: "icloud"
        ),
        ComingSoonItem(
            title: "Copias de seguridad automáticas",
            detail: "Hoy las copias las haces tú desde Datos.",
            symbol: "clock.arrow.circlepath"
        ),
    ]

    var body: some View {
        Section {
            ForEach(items) { item in
                Label {
                    VStack(alignment: .leading, spacing: Theme.Spacing.xs) {
                        Text(item.title)
                            .font(.body)
                        Text(item.detail)
                            .font(.footnote)
                            .foregroundStyle(.secondary)
                    }
                } icon: {
                    Image(systemName: item.symbol)
                        .foregroundStyle(Theme.accent)
                }
            }
        } header: {
            Text("Próximamente")
        }
    }
}

private struct ComingSoonItem: Identifiable {
    let title: String
    let detail: String
    let symbol: String

    var id: String { title }
}

#Preview {
    Form {
        SettingsComingSoonSection()
    }
}
