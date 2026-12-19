import SwiftUI

/// Segundo paso: nombre (opcional), sexo y fecha de nacimiento.
struct OnboardingAboutStep: View {
    @Bindable var store: OnboardingStore

    var body: some View {
        VStack(alignment: .leading, spacing: Theme.Spacing.l) {
            OnboardingStepHeader(
                title: "Sobre ti",
                subtitle: "Lo usamos para calcular tu metabolismo basal."
            )

            Card {
                VStack(alignment: .leading, spacing: Theme.Spacing.m) {
                    TextField("Nombre (opcional)", text: $store.name)
                        .textContentType(.givenName)
                        .submitLabel(.done)

                    Text("Sexo")
                        .font(.headline)
                    Picker("Sexo", selection: $store.sex) {
                        ForEach(Sex.allCases) { sex in
                            Text(sex.title).tag(sex)
                        }
                    }
                    .pickerStyle(.segmented)
                    Text("\"Otro\" usa la media de las fórmulas de hombre y mujer.")
                        .font(.footnote)
                        .foregroundStyle(.secondary)

                    DatePicker(
                        "Fecha de nacimiento",
                        selection: $store.birthDate,
                        in: store.birthDateRange,
                        displayedComponents: .date
                    )
                    if let age = store.age {
                        Text("\(age) años")
                            .font(.subheadline)
                            .foregroundStyle(.secondary)
                            .monospacedDigit()
                    }
                }
            }
        }
    }
}

#Preview {
    ScrollView {
        OnboardingAboutStep(store: OnboardingStore(profile: nil, latestWeightKg: nil))
            .padding()
    }
}
