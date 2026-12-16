import SwiftData
import SwiftUI

/// Objetivos diarios y semanales, con el reparto de macros y la calculadora sugerida.
struct SettingsGoalsSection: View {
    @Bindable var profile: UserProfile

    @Query(sort: \BodyMeasurement.date, order: .reverse) private var measurements: [BodyMeasurement]
    @State private var showCalculator = false

    var body: some View {
        Section {
            numberRow("Calorías", value: $profile.calorieGoal, unit: "kcal", format: .number.precision(.fractionLength(0)))
            numberRow("Proteína", value: $profile.proteinGoal, unit: "g", format: .number.precision(.fractionLength(0)))
            numberRow("Hidratos", value: $profile.carbsGoal, unit: "g", format: .number.precision(.fractionLength(0)))
            numberRow("Grasa", value: $profile.fatGoal, unit: "g", format: .number.precision(.fractionLength(0)))
            macroBreakdown
            numberRow("Agua", value: $profile.waterGoalMl, unit: "ml", format: .number.precision(.fractionLength(0)))
            Stepper("Entrenos por semana: \(profile.weeklyWorkoutGoal)", value: $profile.weeklyWorkoutGoal, in: 1...14)
            Stepper(value: $profile.sleepGoalHours, in: 5...11, step: 0.5) {
                LabeledContent("Sueño", value: SleepFormat.hours(profile.sleepGoalHours))
            }
            Toggle("Peso objetivo", isOn: Binding(
                get: { profile.targetWeightKg != nil },
                set: { profile.targetWeightKg = $0 ? (profile.targetWeightKg ?? 75) : nil }
            ))
            if profile.targetWeightKg != nil {
                numberRow(
                    "Objetivo de peso",
                    value: Binding(
                        get: { profile.targetWeightKg ?? 75 },
                        set: { profile.targetWeightKg = $0 }
                    ),
                    unit: "kg",
                    format: .number.precision(.fractionLength(0...1))
                )
            }
            Button("Calcular calorías sugeridas", systemImage: "function") {
                showCalculator = true
            }
        } header: {
            Text("Objetivos")
        } footer: {
            Text("Los macros aportan kcal: proteína y hidratos 4 kcal/g, grasa 9 kcal/g.")
        }
        .sheet(isPresented: $showCalculator) {
            CalorieCalculatorSheet(profile: profile, latestWeightKg: measurements.first?.weightKg)
        }
    }

    private func numberRow(
        _ title: String,
        value: Binding<Double>,
        unit: String,
        format: FloatingPointFormatStyle<Double>
    ) -> some View {
        HStack {
            Text(title)
            Spacer()
            TextField("0", value: value, format: format)
                .keyboardType(.decimalPad)
                .multilineTextAlignment(.trailing)
                .monospacedDigit()
                .frame(width: 90)
            Text(unit)
                .foregroundStyle(.secondary)
                .frame(width: 36, alignment: .leading)
        }
    }

    /// Reparto de los macros en % de kcal, y aviso si no cuadran con el objetivo calórico.
    private var macroBreakdown: some View {
        let protein = profile.proteinGoal * 4
        let carbs = profile.carbsGoal * 4
        let fat = profile.fatGoal * 9
        let total = ProgressMath.macroKcal(proteinG: profile.proteinGoal, carbsG: profile.carbsGoal, fatG: profile.fatGoal)
        let difference = total - profile.calorieGoal
        let mismatch = profile.calorieGoal > 0 && abs(difference) > profile.calorieGoal * 0.05

        return VStack(alignment: .leading, spacing: Theme.Spacing.s) {
            if total > 0 {
                GeometryReader { proxy in
                    HStack(spacing: 0) {
                        Rectangle().fill(Theme.protein).frame(width: proxy.size.width * protein / total)
                        Rectangle().fill(Theme.carbs).frame(width: proxy.size.width * carbs / total)
                        Rectangle().fill(Theme.fat).frame(width: proxy.size.width * fat / total)
                    }
                    .clipShape(Capsule())
                }
                .frame(height: 10)
                .accessibilityHidden(true)

                HStack {
                    shareLabel("Proteína", protein / total, Theme.protein)
                    Spacer()
                    shareLabel("Hidratos", carbs / total, Theme.carbs)
                    Spacer()
                    shareLabel("Grasa", fat / total, Theme.fat)
                }
            }
            Text("Macros: \(Fmt.kcal(total)) de \(Fmt.kcal(profile.calorieGoal))")
                .font(.caption)
                .foregroundStyle(.secondary)
            if mismatch {
                Label(
                    "Los macros \(difference > 0 ? "superan" : "no alcanzan") el objetivo calórico en \(Fmt.kcal(abs(difference))). Ajusta gramos o kcal.",
                    systemImage: "exclamationmark.triangle.fill"
                )
                .font(.caption)
                .foregroundStyle(.orange)
            }
        }
        .padding(.vertical, Theme.Spacing.xs)
    }

    private func shareLabel(_ title: String, _ share: Double, _ tint: Color) -> some View {
        VStack(alignment: .leading, spacing: 2) {
            Text(title)
                .font(.caption)
                .foregroundStyle(.secondary)
            Text(share.formatted(.percent.precision(.fractionLength(0))))
                .font(.subheadline.weight(.semibold))
                .foregroundStyle(tint)
        }
    }
}
