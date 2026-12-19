import SwiftUI

/// Versión, privacidad de los datos, enlaces y copyright.
struct SettingsAboutSection: View {
    private static let privacyPolicyURL = URL(string: "https://github.com/garciaalegre/forge/blob/master/PRIVACY.md")
    private static let sourceURL = URL(string: "https://github.com/garciaalegre/forge")

    var body: some View {
        Section {
            LabeledContent("Versión", value: versionText)

            VStack(alignment: .leading, spacing: Theme.Spacing.xs) {
                Text("Tus datos")
                    .font(.headline)
                Text("Todo se guarda solo en este iPhone. No hay cuenta, no hay seguimiento y tus datos de Salud nunca salen del dispositivo.")
                    .font(.footnote)
                    .foregroundStyle(.secondary)
            }
            .padding(.vertical, Theme.Spacing.xs)

            if let privacyPolicyURL = Self.privacyPolicyURL {
                Link(destination: privacyPolicyURL) {
                    Label("Política de privacidad", systemImage: "hand.raised")
                }
            }
            if let sourceURL = Self.sourceURL {
                Link(destination: sourceURL) {
                    Label("Código fuente", systemImage: "chevron.left.forwardslash.chevron.right")
                }
            }
        } header: {
            Text("Acerca de")
        } footer: {
            Text("© 2026 Alex Garcia Alegre. Todos los derechos reservados.")
        }
    }

    private var versionText: String {
        let version = Bundle.main.object(forInfoDictionaryKey: "CFBundleShortVersionString") as? String ?? "—"
        let build = Bundle.main.object(forInfoDictionaryKey: "CFBundleVersion") as? String ?? "—"
        return "\(version) (\(build))"
    }
}

#Preview {
    Form {
        SettingsAboutSection()
    }
}
