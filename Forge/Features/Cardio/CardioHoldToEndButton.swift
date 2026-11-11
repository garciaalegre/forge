import SwiftUI

/// Botón para terminar que exige mantener pulsado, para evitar paradas accidentales.
struct CardioHoldToEndButton: View {
    let action: () -> Void
    var holdDuration: Double = 1.5

    @State private var progress: Double = 0

    var body: some View {
        Text("Mantén para terminar")
            .font(.headline)
            .foregroundStyle(.white)
            .frame(maxWidth: .infinity, minHeight: 56)
            .background {
                ZStack {
                    Capsule().fill(Color.red.opacity(0.45))
                    Capsule()
                        .fill(Color.red)
                        .scaleEffect(x: progress, y: 1, anchor: .leading)
                }
                .clipShape(Capsule())
            }
            .contentShape(Capsule())
            .onLongPressGesture(minimumDuration: holdDuration, maximumDistance: 50) {
                action()
            } onPressingChanged: { pressing in
                withAnimation(.linear(duration: pressing ? holdDuration : 0.25)) {
                    progress = pressing ? 1 : 0
                }
            }
            .accessibilityElement(children: .ignore)
            .accessibilityLabel("Terminar actividad")
            .accessibilityHint("Mantén pulsado para terminar")
            .accessibilityAction(named: "Terminar", action)
    }
}

#Preview {
    CardioHoldToEndButton {}
        .padding()
}
