import SwiftUI

/// Calidad de 1 a 5 con estrellas. Pulsar la estrella ya elegida la quita (0 = sin valorar).
struct SleepQualityPicker: View {
    @Binding var quality: Int

    var body: some View {
        VStack(alignment: .leading, spacing: Theme.Spacing.s) {
            HStack(spacing: Theme.Spacing.xs) {
                ForEach(1...5, id: \.self) { star in
                    Button {
                        quality = quality == star ? 0 : star
                    } label: {
                        Image(systemName: star <= quality ? "star.fill" : "star")
                            .font(.title2)
                            .foregroundStyle(Theme.sleep)
                            .frame(minWidth: 40, minHeight: 40)
                            .contentShape(Rectangle())
                    }
                    .buttonStyle(.plain)
                    .accessibilityLabel("Calidad \(star) de 5")
                    .accessibilityAddTraits(star == quality ? .isSelected : [])
                }
            }
            Text(quality == 0 ? "Sin valorar. Toca una estrella para valorar la noche." : "Toca la misma estrella para quitar la valoración.")
                .font(.caption)
                .foregroundStyle(.secondary)
        }
    }
}

#Preview {
    @Previewable @State var quality = 4
    Form {
        SleepQualityPicker(quality: $quality)
    }
}
