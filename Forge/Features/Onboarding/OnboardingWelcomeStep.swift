import SwiftUI

/// Primer paso: presentación y aviso de privacidad.
struct OnboardingWelcomeStep: View {
    var body: some View {
        VStack(spacing: Theme.Spacing.l) {
            Image(systemName: "figure.strengthtraining.traditional")
                .font(.system(size: 72))
                .foregroundStyle(Theme.accent)
                .padding(.top, Theme.Spacing.xl)
                .accessibilityHidden(true)

            Text("Bienvenido a Forge")
                .font(.largeTitle.bold())
                .multilineTextAlignment(.center)
                .accessibilityAddTraits(.isHeader)

            Text("Gimnasio, cardio, nutrición, sueño y progreso en una sola app.")
                .font(.title3)
                .foregroundStyle(.secondary)
                .multilineTextAlignment(.center)

            Card {
                Label {
                    Text("Tus datos se guardan solo en este iPhone. No necesitas cuenta.")
                        .font(.callout)
                } icon: {
                    Image(systemName: "lock.fill")
                        .foregroundStyle(Theme.accent)
                }
            }
        }
        .frame(maxWidth: .infinity)
    }
}

#Preview {
    OnboardingWelcomeStep()
        .padding()
}
