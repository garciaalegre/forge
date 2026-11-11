import SwiftUI

extension View {
    /// Muestra un alert con el mensaje cuando el binding no es nil.
    func gymErrorAlert(_ message: Binding<String?>) -> some View {
        alert(
            "No se pudo completar la acción",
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
