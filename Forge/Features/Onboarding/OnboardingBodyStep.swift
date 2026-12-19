import SwiftUI

/// Tercer paso: altura y peso actuales.
struct OnboardingBodyStep: View {
    @Bindable var store: OnboardingStore
    @FocusState private var focusedField: Field?

    private enum Field {
        case height, weight
    }

    var body: some View {
        VStack(alignment: .leading, spacing: Theme.Spacing.l) {
            OnboardingStepHeader(
                title: "Tu cuerpo",
                subtitle: "Con estos datos calculamos tus calorías. El peso queda como primer pesaje."
            )

            Card {
                VStack(alignment: .leading, spacing: Theme.Spacing.m) {
                    measurementRow(
                        title: "Altura",
                        field: .height,
                        unit: "cm",
                        text: $store.heightText,
                        hint: "Entre \(Int(OnboardingStore.heightRange.lowerBound)) y \(Int(OnboardingStore.heightRange.upperBound)) cm"
                    )
                    Divider()
                    measurementRow(
                        title: "Peso",
                        field: .weight,
                        unit: "kg",
                        text: $store.weightText,
                        hint: "Entre \(Int(OnboardingStore.weightRange.lowerBound)) y \(Int(OnboardingStore.weightRange.upperBound)) kg, con un decimal"
                    )
                }
            }
        }
        .toolbar {
            // The decimal pad has no return key.
            ToolbarItemGroup(placement: .keyboard) {
                Spacer()
                Button("OK") { focusedField = nil }
            }
        }
    }

    private func measurementRow(title: String, field: Field, unit: String, text: Binding<String>, hint: String) -> some View {
        VStack(alignment: .leading, spacing: Theme.Spacing.xs) {
            HStack {
                Text(title)
                    .font(.headline)
                Spacer()
                TextField("0", text: text)
                    .keyboardType(.decimalPad)
                    .multilineTextAlignment(.trailing)
                    .monospacedDigit()
                    .frame(width: 110)
                    .focused($focusedField, equals: field)
                    .accessibilityLabel(title)
                Text(unit)
                    .foregroundStyle(.secondary)
            }
            Text(hint)
                .font(.footnote)
                .foregroundStyle(.secondary)
        }
        // The whole row focuses its field, not only the few points of the text.
        .contentShape(Rectangle())
        .onTapGesture { focusedField = field }
    }
}

#Preview {
    ScrollView {
        OnboardingBodyStep(store: OnboardingStore(profile: nil, latestWeightKg: 82.5))
            .padding()
    }
}
