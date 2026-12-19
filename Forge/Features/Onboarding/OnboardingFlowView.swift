import SwiftData
import SwiftUI

/// Onboarding de primer arranque: progreso, contenido del paso y navegación Atrás / Continuar.
struct OnboardingFlowView: View {
    @State private var store: OnboardingStore
    @Environment(\.modelContext) private var modelContext
    @State private var saveError: String?

    init(profile: UserProfile?, latestWeightKg: Double?) {
        _store = State(initialValue: OnboardingStore(profile: profile, latestWeightKg: latestWeightKg))
    }

    var body: some View {
        VStack(spacing: 0) {
            progressHeader

            ScrollView {
                stepContent
                    .padding(Theme.Spacing.m)
                    .frame(maxWidth: .infinity, alignment: .leading)
            }
            .scrollDismissesKeyboard(.interactively)

            navigationBar
        }
        .background(Theme.background)
        .animation(.snappy, value: store.step)
        .errorAlert("No se pudo guardar", message: $saveError)
    }

    private var progressHeader: some View {
        let total = OnboardingStore.Step.allCases.count
        let current = store.step.rawValue + 1
        return VStack(spacing: Theme.Spacing.xs) {
            ProgressView(value: Double(current), total: Double(total))
                .tint(Theme.accent)
            Text("Paso \(current) de \(total)")
                .font(.footnote)
                .foregroundStyle(.secondary)
                .accessibilityLabel("Paso \(current) de \(total)")
        }
        .padding(.horizontal, Theme.Spacing.m)
        .padding(.top, Theme.Spacing.s)
    }

    @ViewBuilder
    private var stepContent: some View {
        switch store.step {
        case .welcome: OnboardingWelcomeStep()
        case .about: OnboardingAboutStep(store: store)
        case .body: OnboardingBodyStep(store: store)
        case .activity: OnboardingActivityStep(store: store)
        case .plan: OnboardingPlanStep(store: store)
        case .health: OnboardingHealthStep(onFinish: finish)
        }
    }

    private var navigationBar: some View {
        HStack(spacing: Theme.Spacing.m) {
            if store.canGoBack {
                Button("Atrás") { store.goBack() }
                    .buttonStyle(.bordered)
                    .controlSize(.large)
            }
            Button(store.step.isLast ? "Empezar" : "Continuar") {
                if store.step.isLast {
                    finish()
                } else {
                    store.goForward()
                }
            }
            .buttonStyle(PrimaryButton())
            .disabled(!store.canContinue)
        }
        .padding(Theme.Spacing.m)
        .background(.bar)
    }

    private func finish() {
        do {
            try store.finish(context: modelContext)
        } catch {
            saveError = error.localizedDescription
        }
    }
}

#Preview {
    OnboardingFlowView(profile: nil, latestWeightKg: 82.5)
        .environment(AppServices())
        .modelContainer(PreviewData.container)
}
