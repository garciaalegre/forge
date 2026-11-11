import SwiftUI

/// Estado de Apple Salud y solicitud de permisos.
struct SettingsHealthSection: View {
    @Environment(AppServices.self) private var services

    @State private var isRequesting = false
    @State private var errorMessage: String?

    var body: some View {
        Section {
            LabeledContent(
                "Disponibilidad",
                value: services.healthKit.isAvailable ? "Disponible" : "No disponible"
            )
            Button {
                connect()
            } label: {
                if isRequesting {
                    ProgressView()
                        .frame(maxWidth: .infinity)
                } else {
                    Text("Conectar con Salud")
                }
            }
            .disabled(!services.healthKit.isAvailable || isRequesting)
        } header: {
            Text("Apple Salud")
        } footer: {
            Text("Forge lee peso, actividad, frecuencia cardiaca y entrenos, y guarda pesajes, nutrición, entrenos y distancias. Puedes cambiar los permisos en la app Salud.")
        }
        .errorAlert("Salud", message: $errorMessage)
    }

    private func connect() {
        isRequesting = true
        Task {
            defer { isRequesting = false }
            do {
                try await services.healthKit.requestAuthorization()
            } catch {
                errorMessage = "No se pudo conectar con Salud: \(error.localizedDescription)"
            }
        }
    }
}
