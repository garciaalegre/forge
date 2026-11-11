import SwiftUI
import SwiftData
import UIKit

/// Fila de una serie: tipo, serie anterior, peso, repeticiones, RPE opcional y check de completada.
struct ActiveSetRow: View {
    /// Anchos de columna compartidos con la cabecera de la tabla.
    enum Columns {
        /// Ancho mínimo de la columna "Anterior", la única con texto largo.
        static let previousMinWidth: CGFloat = 72
        /// La columna del check tiene ancho fijo; el resto reparte el espacio sobrante a partes iguales.
        static let check: CGFloat = 28
    }

    @Bindable var workoutSet: WorkoutSet
    let label: String
    let previous: WorkoutSet?
    let showRPE: Bool
    let rest: RestTimer
    let restSeconds: Double

    @State private var weightText = ""
    @State private var repsText = ""
    @State private var rpeText = ""

    var body: some View {
        HStack(spacing: Theme.Spacing.xs) {
            kindMenu
                .frame(maxWidth: .infinity)
            previousButton
                .frame(minWidth: Columns.previousMinWidth, maxWidth: .infinity)
            GymNumberField(
                text: $weightText,
                placeholder: previous.map { GymMath.formatNumber($0.weightKg) } ?? "kg"
            )
            GymNumberField(
                text: $repsText,
                placeholder: previous.map { "\($0.reps)" } ?? "–",
                keyboard: .numberPad
            )
            if showRPE {
                GymNumberField(text: $rpeText, placeholder: "–")
            }
            checkButton
                .frame(width: Columns.check)
        }
        .listRowBackground(
            workoutSet.isCompleted
                ? Theme.gym.opacity(0.18)
                : Color(uiColor: .secondarySystemGroupedBackground)
        )
        .onAppear(perform: syncFromModel)
        .onChange(of: weightText) { _, text in
            if text.trimmingCharacters(in: .whitespaces).isEmpty {
                workoutSet.weightKg = 0
            } else if let value = GymMath.parseNumber(text) {
                workoutSet.weightKg = value
            }
        }
        .onChange(of: repsText) { _, text in
            if text.trimmingCharacters(in: .whitespaces).isEmpty {
                workoutSet.reps = 0
            } else if let value = GymMath.parseReps(text) {
                workoutSet.reps = value
            }
        }
        .onChange(of: rpeText) { _, text in
            workoutSet.rpe = GymMath.parseNumber(text)
        }
        // Cambios del modelo hechos fuera del campo (copiar serie anterior, p. ej.).
        .onChange(of: workoutSet.weightKg) { _, value in
            if (GymMath.parseNumber(weightText) ?? 0) != value {
                weightText = value == 0 ? "" : GymMath.formatNumber(value)
            }
        }
        .onChange(of: workoutSet.reps) { _, value in
            if (GymMath.parseReps(repsText) ?? 0) != value {
                repsText = value == 0 ? "" : "\(value)"
            }
        }
    }

    // MARK: Subvistas

    private var kindMenu: some View {
        Menu {
            ForEach(SetKind.allCases) { kind in
                Button {
                    workoutSet.kind = kind
                } label: {
                    Label(kind.title, systemImage: kind.symbol)
                }
            }
        } label: {
            Text(label)
                .font(.subheadline.weight(.bold))
                .foregroundStyle(kindColor)
                .frame(maxWidth: .infinity)
        }
        .accessibilityLabel("Tipo de serie: \(workoutSet.kind.title)")
    }

    private var previousButton: some View {
        Button {
            guard let previous else { return }
            workoutSet.weightKg = previous.weightKg
            workoutSet.reps = previous.reps
        } label: {
            Text(previous.map { GymMath.setLabel(weightKg: $0.weightKg, reps: $0.reps) } ?? "—")
                .font(.caption)
                .foregroundStyle(.secondary)
                .lineLimit(1)
                .minimumScaleFactor(0.6)
        }
        .buttonStyle(.plain)
        .disabled(previous == nil)
        .accessibilityLabel("Copiar la serie anterior")
    }

    private var checkButton: some View {
        Button {
            workoutSet.isCompleted.toggle()
            if workoutSet.isCompleted {
                rest.start(seconds: restSeconds)
            }
        } label: {
            Image(systemName: workoutSet.isCompleted ? "checkmark.circle.fill" : "circle")
                .font(.title2)
                .foregroundStyle(workoutSet.isCompleted ? Theme.gym : Color.secondary)
        }
        .buttonStyle(.plain)
        .accessibilityLabel(workoutSet.isCompleted ? "Serie completada" : "Completar serie")
    }

    private var kindColor: Color {
        switch workoutSet.kind {
        case .warmup: .secondary
        case .normal: .primary
        case .drop: Theme.progress
        case .failure: .red
        }
    }

    private func syncFromModel() {
        weightText = workoutSet.weightKg == 0 ? "" : GymMath.formatNumber(workoutSet.weightKg)
        repsText = workoutSet.reps == 0 ? "" : "\(workoutSet.reps)"
        rpeText = workoutSet.rpe.map { GymMath.formatNumber($0) } ?? ""
    }
}

/// Campo numérico compacto de la tabla de series.
struct GymNumberField: View {
    @Binding var text: String
    let placeholder: String
    var keyboard: UIKeyboardType = .decimalPad

    var body: some View {
        TextField(placeholder, text: $text)
            .keyboardType(keyboard)
            .multilineTextAlignment(.center)
            .font(.body.monospacedDigit().weight(.semibold))
            .padding(.vertical, 6)
            .frame(maxWidth: .infinity)
            .background(
                Color(uiColor: .tertiarySystemFill),
                in: RoundedRectangle(cornerRadius: Theme.Radius.small, style: .continuous)
            )
    }
}
