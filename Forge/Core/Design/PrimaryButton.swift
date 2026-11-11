import SwiftUI

/// Botón principal a ancho completo. Uso: `Button("Guardar") {}.buttonStyle(PrimaryButton())`.
struct PrimaryButton: ButtonStyle {
    var tint: Color = Theme.accent

    @Environment(\.isEnabled) private var isEnabled

    func makeBody(configuration: Configuration) -> some View {
        configuration.label
            .font(.headline)
            .foregroundStyle(.white)
            .frame(maxWidth: .infinity, minHeight: 50)
            .background(tint, in: RoundedRectangle(cornerRadius: Theme.Radius.button, style: .continuous))
            .opacity(isEnabled ? (configuration.isPressed ? 0.8 : 1) : 0.4)
            .scaleEffect(configuration.isPressed ? 0.98 : 1)
            .animation(.snappy(duration: 0.15), value: configuration.isPressed)
    }
}

#Preview {
    VStack(spacing: Theme.Spacing.m) {
        Button("Guardar entreno") {}
            .buttonStyle(PrimaryButton())
        Button("Desactivado") {}
            .buttonStyle(PrimaryButton(tint: Theme.gym))
            .disabled(true)
    }
    .padding()
}
