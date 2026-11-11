import SwiftUI

/// Estado vacío con símbolo, texto y botón opcional. Envuelve ContentUnavailableView.
struct EmptyStateView: View {
    let title: String
    let symbol: String
    var message: String?
    var actionTitle: String?
    var action: (() -> Void)?

    var body: some View {
        ContentUnavailableView {
            Label(title, systemImage: symbol)
        } description: {
            if let message {
                Text(message)
            }
        } actions: {
            if let actionTitle, let action {
                Button(actionTitle, action: action)
                    .buttonStyle(.borderedProminent)
            }
        }
    }
}

#Preview {
    EmptyStateView(
        title: "Sin entrenos",
        symbol: "dumbbell.fill",
        message: "Crea una rutina o empieza un entreno libre.",
        actionTitle: "Empezar entreno"
    ) {}
}
