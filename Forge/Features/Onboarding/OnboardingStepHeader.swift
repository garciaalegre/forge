import SwiftUI

/// Título y subtítulo de cada paso del onboarding.
struct OnboardingStepHeader: View {
    let title: String
    let subtitle: String

    var body: some View {
        VStack(alignment: .leading, spacing: Theme.Spacing.xs) {
            Text(title)
                .font(.title.bold())
                .frame(maxWidth: .infinity, alignment: .leading)
                .accessibilityAddTraits(.isHeader)
            Text(subtitle)
                .font(.body)
                .foregroundStyle(.secondary)
        }
    }
}

#Preview {
    OnboardingStepHeader(title: "Sobre ti", subtitle: "Lo usamos para calcular tu metabolismo basal.")
        .padding()
}
