import SwiftUI

/// Estado de análisis: la foto con un reflejo animado y el texto de progreso.
struct FoodAnalyzingView: View {
    let photo: Data
    let hint: String?

    var body: some View {
        VStack(spacing: Theme.Spacing.l) {
            PhotoPreview(data: photo, height: 320)
                .overlay {
                    ZStack {
                        Color.black.opacity(0.25)
                        ShimmerOverlay()
                    }
                    .clipShape(RoundedRectangle(cornerRadius: Theme.Radius.card, style: .continuous))
                }

            VStack(spacing: Theme.Spacing.s) {
                ProgressView()
                    .controlSize(.large)
                Text("Analizando tu plato…")
                    .font(.headline)
                if let hint, !hint.isEmpty {
                    Text("Pista: \(hint)")
                        .font(.subheadline)
                        .foregroundStyle(.secondary)
                        .multilineTextAlignment(.center)
                }
            }
            .padding(.top, Theme.Spacing.s)

            Spacer(minLength: 0)
        }
        .padding(Theme.Spacing.m)
    }
}

/// Banda de luz que recorre la imagen de lado a lado en bucle.
private struct ShimmerOverlay: View {
    @State private var moved = false

    var body: some View {
        GeometryReader { proxy in
            LinearGradient(
                colors: [.clear, .white.opacity(0.45), .clear],
                startPoint: .leading,
                endPoint: .trailing
            )
            .frame(width: proxy.size.width * 0.6)
            .offset(x: moved ? proxy.size.width * 1.2 : -proxy.size.width * 0.8)
        }
        .allowsHitTesting(false)
        .onAppear {
            withAnimation(.linear(duration: 1.6).repeatForever(autoreverses: false)) {
                moved = true
            }
        }
    }
}

#Preview {
    FoodAnalyzingView(photo: Data(), hint: "2 huevos y tostada")
        .background(Theme.background)
}
