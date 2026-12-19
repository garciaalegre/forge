import SwiftData
import SwiftUI

/// Ajustes de la app. Se presenta como sheet desde `settingsToolbar()` y trae su propio NavigationStack.
struct SettingsView: View {
    @Environment(\.dismiss) private var dismiss
    @Query private var profiles: [UserProfile]

    var body: some View {
        NavigationStack {
            Group {
                if let profile = profiles.first {
                    SettingsForm(profile: profile)
                } else {
                    EmptyStateView(
                        title: "Sin perfil",
                        symbol: "person.crop.circle.badge.exclamationmark",
                        message: "No se encontró el perfil de Forge. Reinicia la app para recrearlo."
                    )
                }
            }
            .navigationTitle("Ajustes")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .confirmationAction) {
                    Button("Hecho") { dismiss() }
                }
            }
        }
    }
}

private struct SettingsForm: View {
    let profile: UserProfile
    @Environment(AppServices.self) private var services

    var body: some View {
        Form {
            SettingsProfileSection(profile: profile)
            SettingsGoalsSection(profile: profile)
            // Apple Health is listed under "Próximamente" while it is behind its feature flag.
            if services.healthKit.isEnabled {
                SettingsHealthSection()
            }
            SettingsDataSection()
            // Without a real provider the feature is only listed under "Próximamente".
            if services.foodAnalyzers.isAvailable {
                SettingsFoodAnalysisSection()
            }
            SettingsComingSoonSection()
            SettingsAboutSection()
        }
    }
}

extension View {
    /// Alert de error ligado a un mensaje opcional. Se cierra al pulsar Aceptar.
    func errorAlert(_ title: String, message: Binding<String?>) -> some View {
        alert(
            title,
            isPresented: Binding(
                get: { message.wrappedValue != nil },
                set: { if !$0 { message.wrappedValue = nil } }
            )
        ) {
            Button("Aceptar", role: .cancel) {}
        } message: {
            Text(message.wrappedValue ?? "")
        }
    }
}

#Preview {
    SettingsView()
        .environment(AppServices())
        .modelContainer(PreviewData.container)
}
