import SwiftUI

/// Cuarto paso: nivel de actividad y objetivo de peso.
struct OnboardingActivityStep: View {
    @Bindable var store: OnboardingStore

    var body: some View {
        VStack(alignment: .leading, spacing: Theme.Spacing.l) {
            OnboardingStepHeader(
                title: "Actividad y objetivo",
                subtitle: "Cuánto te mueves a diario y qué quieres conseguir."
            )

            Card {
                VStack(alignment: .leading, spacing: Theme.Spacing.s) {
                    Text("Nivel de actividad")
                        .font(.headline)
                        .padding(.bottom, Theme.Spacing.xs)
                    ForEach(ActivityLevel.allCases) { level in
                        activityRow(level)
                    }
                }
            }

            Card {
                VStack(alignment: .leading, spacing: Theme.Spacing.m) {
                    Text("Objetivo")
                        .font(.headline)
                    Picker("Objetivo", selection: $store.goal) {
                        ForEach(WeightGoalDirection.allCases) { option in
                            Text(option.title).tag(option)
                        }
                    }
                    .pickerStyle(.segmented)
                }
            }
        }
    }

    private func activityRow(_ level: ActivityLevel) -> some View {
        let isSelected = store.activity == level
        return Button {
            store.activity = level
        } label: {
            HStack {
                Text(level.title)
                    .font(.body)
                    .foregroundStyle(.primary)
                Spacer()
                if isSelected {
                    Image(systemName: "checkmark")
                        .foregroundStyle(Theme.accent)
                        .accessibilityHidden(true)
                }
            }
            .padding(.vertical, Theme.Spacing.xs)
            .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
        .accessibilityAddTraits(isSelected ? .isSelected : [])
    }
}

#Preview {
    ScrollView {
        OnboardingActivityStep(store: OnboardingStore(profile: nil, latestWeightKg: nil))
            .padding()
    }
}
