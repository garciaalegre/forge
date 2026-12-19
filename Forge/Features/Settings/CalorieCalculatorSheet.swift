import SwiftUI

/// Calculadora sugerida: Mifflin-St Jeor con el último peso, altura, edad, sexo, actividad y objetivo.
struct CalorieCalculatorSheet: View {
    let profile: UserProfile
    let latestWeightKg: Double?

    @Environment(\.dismiss) private var dismiss
    @State private var activity: ActivityLevel
    @State private var direction: WeightGoalDirection

    init(profile: UserProfile, latestWeightKg: Double?) {
        self.profile = profile
        self.latestWeightKg = latestWeightKg
        _activity = State(initialValue: profile.activityLevel)
        _direction = State(initialValue: profile.goalDirection)
    }

    private var age: Int? {
        profile.birthDate.flatMap { EnergyMath.age(from: $0) }
    }

    private var suggestion: CalorieSuggestion? {
        guard let weight = latestWeightKg, let age, weight > 0, profile.heightCm > 0 else { return nil }
        return EnergyMath.suggestCalories(
            weightKg: weight,
            heightCm: profile.heightCm,
            ageYears: age,
            sex: profile.sex,
            activity: activity,
            direction: direction
        )
    }

    var body: some View {
        NavigationStack {
            Form {
                Section {
                    LabeledContent("Peso", value: latestWeightKg.map { Fmt.weight($0) } ?? "Sin pesajes")
                    LabeledContent("Altura", value: "\(profile.heightCm.formatted(.number.precision(.fractionLength(0...1)))) cm")
                    LabeledContent("Edad", value: age.map { "\($0) años" } ?? "Sin fecha de nacimiento")
                    LabeledContent("Sexo", value: profile.sex.title)
                } header: {
                    Text("Datos usados")
                } footer: {
                    Text("Se toman del último pesaje y del perfil. Cambia esos datos en Progreso y en Perfil.")
                }

                Section("Actividad") {
                    Picker("Nivel", selection: $activity) {
                        ForEach(ActivityLevel.allCases) { level in
                            Text(level.title).tag(level)
                        }
                    }
                }

                Section("Objetivo") {
                    Picker("Objetivo", selection: $direction) {
                        ForEach(WeightGoalDirection.allCases) { option in
                            Text(option.title).tag(option)
                        }
                    }
                    .pickerStyle(.segmented)
                }

                if let suggestion {
                    Section("Resultado") {
                        LabeledContent("Metabolismo basal", value: Fmt.kcal(suggestion.basalKcal))
                        LabeledContent("Mantenimiento", value: Fmt.kcal(suggestion.maintenanceKcal))
                        LabeledContent("Objetivo diario", value: Fmt.kcal(suggestion.targetKcal))
                            .fontWeight(.semibold)
                        LabeledContent("Proteína", value: Fmt.grams(suggestion.proteinG))
                        LabeledContent("Hidratos", value: Fmt.grams(suggestion.carbsG))
                        LabeledContent("Grasa", value: Fmt.grams(suggestion.fatG))
                    }
                    Section {
                        Button("Usar estos objetivos") {
                            apply(suggestion)
                        }
                    } footer: {
                        Text("Sustituye calorías y macros actuales. Es una estimación: ajústala según tu evolución.")
                    }
                } else {
                    Section {
                        Text(missingDataMessage)
                            .foregroundStyle(.secondary)
                    }
                }
            }
            .navigationTitle("Calorías sugeridas")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("Cerrar") { dismiss() }
                }
            }
        }
    }

    private var missingDataMessage: String {
        if latestWeightKg == nil { return "Registra un pesaje en Progreso para calcular las calorías." }
        if age == nil { return "Añade tu fecha de nacimiento en Perfil para calcular las calorías." }
        return "Revisa la altura en Perfil."
    }

    private func apply(_ suggestion: CalorieSuggestion) {
        profile.calorieGoal = suggestion.targetKcal
        profile.proteinGoal = suggestion.proteinG
        profile.carbsGoal = suggestion.carbsG
        profile.fatGoal = suggestion.fatG
        profile.activityLevel = activity
        profile.goalDirection = direction
        dismiss()
    }
}
