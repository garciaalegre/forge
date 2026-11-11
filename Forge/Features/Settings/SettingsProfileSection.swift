import SwiftUI

/// Perfil: nombre, fecha de nacimiento, altura y sexo.
struct SettingsProfileSection: View {
    @Bindable var profile: UserProfile

    var body: some View {
        Section("Perfil") {
            TextField("Nombre", text: $profile.name)
                .textContentType(.name)

            Toggle("Fecha de nacimiento", isOn: Binding(
                get: { profile.birthDate != nil },
                set: { profile.birthDate = $0 ? (profile.birthDate ?? defaultBirthDate) : nil }
            ))
            if profile.birthDate != nil {
                DatePicker(
                    "Nacimiento",
                    selection: Binding(
                        get: { profile.birthDate ?? defaultBirthDate },
                        set: { profile.birthDate = $0 }
                    ),
                    in: ...Date.now,
                    displayedComponents: .date
                )
            }

            HStack {
                Text("Altura")
                Spacer()
                TextField("0", value: $profile.heightCm, format: .number.precision(.fractionLength(0...1)))
                    .keyboardType(.decimalPad)
                    .multilineTextAlignment(.trailing)
                    .monospacedDigit()
                    .frame(width: 90)
                Text("cm").foregroundStyle(.secondary)
            }

            Picker("Sexo", selection: $profile.sex) {
                ForEach(Sex.allCases) { sex in
                    Text(sex.title).tag(sex)
                }
            }
        }
    }

    private var defaultBirthDate: Date {
        Calendar.current.date(byAdding: .year, value: -30, to: .now) ?? .now
    }
}
