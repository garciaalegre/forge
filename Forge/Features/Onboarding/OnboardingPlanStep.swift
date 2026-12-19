import SwiftUI

/// Quinto paso: metabolismo, objetivo diario ajustable y macros.
struct OnboardingPlanStep: View {
    @Bindable var store: OnboardingStore

    var body: some View {
        VStack(alignment: .leading, spacing: Theme.Spacing.l) {
            OnboardingStepHeader(
                title: "Tu plan",
                subtitle: "Una estimación para empezar. Puedes cambiarla después en Ajustes."
            )

            if let suggestion = store.suggestion, let target = store.targetKcal, let macros = store.macros {
                Card {
                    VStack(alignment: .leading, spacing: Theme.Spacing.s) {
                        LabeledContent("Metabolismo basal", value: Fmt.kcal(suggestion.basalKcal))
                        LabeledContent("Mantenimiento", value: Fmt.kcal(suggestion.maintenanceKcal))
                    }
                    .font(.subheadline)
                }

                Card {
                    VStack(alignment: .leading, spacing: Theme.Spacing.m) {
                        Text("Objetivo diario")
                            .font(.headline)
                        Text(Fmt.kcal(target))
                            .font(Theme.figure(.largeTitle))
                            .contentTransition(.numericText())
                            .accessibilityLabel("Objetivo diario, \(Fmt.kcal(target))")
                        Stepper(
                            value: $store.kcalAdjustment,
                            in: OnboardingStore.adjustmentRange,
                            step: OnboardingStore.adjustmentStep
                        ) {
                            Text("Ajuste: \(adjustmentText)")
                                .monospacedDigit()
                        }
                    }
                }

                Card {
                    VStack(alignment: .leading, spacing: Theme.Spacing.s) {
                        Text("Macros")
                            .font(.headline)
                            .padding(.bottom, Theme.Spacing.xs)
                        LabeledContent("Proteína", value: Fmt.grams(macros.proteinG))
                        LabeledContent("Hidratos", value: Fmt.grams(macros.carbsG))
                        LabeledContent("Grasa", value: Fmt.grams(macros.fatG))
                    }
                    .font(.subheadline)
                }

                Text("Es una estimación orientativa, no un consejo médico. Si tienes una condición de salud, consulta a un profesional.")
                    .font(.footnote)
                    .foregroundStyle(.secondary)
            } else {
                Text("Completa los datos de los pasos anteriores para ver tu plan.")
                    .foregroundStyle(.secondary)
            }
        }
    }

    private var adjustmentText: String {
        let adjustment = Int(store.kcalAdjustment)
        if adjustment == 0 { return "sin ajuste" }
        return adjustment > 0 ? "+\(adjustment) kcal" : "\(adjustment) kcal"
    }
}

#Preview {
    ScrollView {
        OnboardingPlanStep(store: OnboardingStore(profile: nil, latestWeightKg: 80))
            .padding()
    }
}
