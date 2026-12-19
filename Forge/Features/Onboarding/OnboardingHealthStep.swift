import SwiftUI

/// Último paso opcional: conectar con Apple Salud. Los errores se muestran sin bloquear el onboarding.
struct OnboardingHealthStep: View {
    @Environment(AppServices.self) private var services
    let onFinish: () -> Void

    @State private var isConnecting = false
    @State private var isConnected = false
    @State private var healthError: String?

    var body: some View {
        VStack(alignment: .leading, spacing: Theme.Spacing.l) {
            OnboardingStepHeader(
                title: "Apple Salud",
                subtitle: "Opcional. Forge puede leer tu peso, actividad y sueño, y guardar tus entrenos y comidas en Salud."
            )

            Card {
                VStack(alignment: .leading, spacing: Theme.Spacing.m) {
                    Image(systemName: "heart.text.square.fill")
                        .font(.largeTitle)
                        .foregroundStyle(Theme.progress)
                        .accessibilityHidden(true)
                    Text("Puedes conectarlo ahora o más tarde desde Ajustes.")
                        .font(.subheadline)
                        .foregroundStyle(.secondary)
                    Button(isConnected ? "Conectado" : "Conectar con Salud") {
                        connect()
                    }
                    .buttonStyle(.bordered)
                    .disabled(isConnecting || isConnected)
                }
            }

            Button("Ahora no", action: onFinish)
                .frame(maxWidth: .infinity)
                .font(.body)
        }
        .errorAlert("Salud", message: $healthError)
    }

    private func connect() {
        guard services.healthKit.isAvailable else {
            healthError = "Salud no está disponible en este dispositivo."
            return
        }
        isConnecting = true
        Task {
            defer { isConnecting = false }
            do {
                try await services.healthKit.requestAuthorization()
                isConnected = true
            } catch {
                healthError = error.localizedDescription
            }
        }
    }
}

#Preview {
    ScrollView {
        OnboardingHealthStep(onFinish: {})
            .padding()
    }
    .environment(AppServices())
}
