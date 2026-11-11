import SwiftUI
import UIKit

/// Miniatura cuadrada: la foto si la hay; si no, un símbolo sobre fondo tintado.
struct NutritionThumbnail: View {
    let photoData: Data?
    let symbol: String
    var size: CGFloat = 52

    var body: some View {
        Group {
            if let photoData, let image = UIImage(data: photoData) {
                Image(uiImage: image)
                    .resizable()
                    .scaledToFill()
            } else {
                ZStack {
                    Theme.nutrition.opacity(0.15)
                    Image(systemName: symbol)
                        .font(.system(size: size * 0.4, weight: .semibold))
                        .foregroundStyle(Theme.nutrition)
                }
            }
        }
        .frame(width: size, height: size)
        .clipShape(RoundedRectangle(cornerRadius: Theme.Radius.small, style: .continuous))
        .accessibilityHidden(true)
    }
}

/// Foto a ancho completo con altura fija y esquinas redondeadas.
struct PhotoPreview: View {
    let data: Data
    var height: CGFloat = 240

    var body: some View {
        Group {
            if let image = UIImage(data: data) {
                // Color.clear acota el tamaño: una foto grande no puede ensanchar el contenedor.
                Color.clear.overlay {
                    Image(uiImage: image)
                        .resizable()
                        .scaledToFill()
                }
            } else {
                Theme.surface.overlay {
                    Image(systemName: "photo")
                        .font(.largeTitle)
                        .foregroundStyle(.secondary)
                }
            }
        }
        .frame(maxWidth: .infinity)
        .frame(height: height)
        .clipShape(RoundedRectangle(cornerRadius: Theme.Radius.card, style: .continuous))
        .accessibilityLabel("Foto de la comida")
    }
}

/// Fila "título ... valor" con campo numérico. Acepta decimales con coma o punto según el locale.
struct NumberRow: View {
    let title: String
    var unit: String = "g"
    @Binding var value: Double

    var body: some View {
        LabeledContent {
            HStack(spacing: Theme.Spacing.xs) {
                TextField("0", value: $value, format: .number.precision(.fractionLength(0...1)))
                    .keyboardType(.decimalPad)
                    .multilineTextAlignment(.trailing)
                    .monospacedDigit()
                    .frame(maxWidth: 120)
                Text(unit)
                    .foregroundStyle(.secondary)
            }
        } label: {
            Text(title)
        }
    }
}

extension View {
    /// Alerta de error con un único botón. Se muestra mientras `message` no sea nil.
    func errorAlert(_ message: Binding<String?>) -> some View {
        alert(
            "No se pudo completar",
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
