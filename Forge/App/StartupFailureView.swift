import SwiftUI

/// Pantalla de error cuando los datos no se pueden abrir. No borra nada: solo ofrece reintentar.
struct StartupFailureView: View {
    let message: String
    let onRetry: () -> Void

    var body: some View {
        ScrollView {
            VStack(spacing: Theme.Spacing.l) {
                Image(systemName: "exclamationmark.triangle.fill")
                    .font(.system(size: 56))
                    .foregroundStyle(Theme.accent)
                    .accessibilityHidden(true)

                Text("No se han podido abrir tus datos")
                    .font(.title2.bold())
                    .multilineTextAlignment(.center)

                Text("Forge no ha podido abrir su base de datos. No se ha borrado nada: tus datos siguen guardados en este dispositivo. Vuelve a intentarlo; si el problema continúa, reinicia el iPhone.")
                    .font(.body)
                    .foregroundStyle(.secondary)
                    .multilineTextAlignment(.center)

                VStack(alignment: .leading, spacing: Theme.Spacing.xs) {
                    Text("Detalle técnico")
                        .font(.footnote.bold())
                        .foregroundStyle(.secondary)
                    Text(message)
                        .font(.footnote.monospaced())
                        .textSelection(.enabled)
                        .frame(maxWidth: .infinity, alignment: .leading)
                }
                .padding(Theme.Spacing.m)
                .background(Theme.surface, in: RoundedRectangle(cornerRadius: Theme.Radius.card, style: .continuous))

                Button("Reintentar", action: onRetry)
                    .buttonStyle(PrimaryButton())
            }
            .padding(Theme.Spacing.l)
            .frame(maxWidth: 520)
            .frame(maxWidth: .infinity)
        }
        .background(Theme.background)
    }
}

#Preview {
    StartupFailureView(message: "The operation couldn’t be completed. (SwiftData.SwiftDataError error 1.)") {}
}
