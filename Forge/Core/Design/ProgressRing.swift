import SwiftUI

/// Anillo de progreso animado. Valores por encima de 1 dan una segunda vuelta más tenue (tope en 2).
struct ProgressRing<Content: View>: View {
    let progress: Double
    var tint: Color = Theme.accent
    var lineWidth: CGFloat = 14
    var diameter: CGFloat = 120
    @ViewBuilder var content: Content

    var body: some View {
        ZStack {
            Circle()
                .stroke(tint.opacity(0.2), lineWidth: lineWidth)

            Circle()
                .trim(from: 0, to: min(max(progress, 0), 1))
                .stroke(tint, style: StrokeStyle(lineWidth: lineWidth, lineCap: .round))
                .rotationEffect(.degrees(-90))

            if progress > 1 {
                Circle()
                    .trim(from: 0, to: min(progress - 1, 1))
                    .stroke(tint.opacity(0.5), style: StrokeStyle(lineWidth: lineWidth, lineCap: .round))
                    .rotationEffect(.degrees(-90))
            }

            content
        }
        .frame(width: diameter, height: diameter)
        .animation(.smooth(duration: 0.6), value: progress)
    }
}

#Preview {
    HStack(spacing: Theme.Spacing.l) {
        ProgressRing(progress: 0.72, tint: Theme.nutrition) {
            Text("72 %")
                .font(Theme.figure(.title3))
        }
        ProgressRing(progress: 1.4, tint: Theme.gym, lineWidth: 10, diameter: 80) {
            Image(systemName: "dumbbell.fill")
                .font(.title2)
                .foregroundStyle(Theme.gym)
        }
    }
    .padding()
}
