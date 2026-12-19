import SwiftUI

/// Funciones previstas que todavía no están disponibles. No son interactivas.
struct SettingsComingSoonSection: View {
    private let items: [ComingSoonItem] = [
        ComingSoonItem(
            title: "Análisis de comida con IA",
            detail: "Foto → calorías y macros",
            symbol: "camera.viewfinder"
        ),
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
