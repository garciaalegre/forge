import SwiftUI

/// Alta o edición de un pesaje.
enum WeightEditTarget: Identifiable {
    case new(prefillKg: Double?)
    case existing(BodyMeasurement)

    var id: String {
        switch self {
        case .new: "new"
        case .existing(let measurement): measurement.id.uuidString
        }
    }
}

/// Datos validados de un pesaje, listos para guardar.
struct WeightInput {
    let weightKg: Double
    let bodyFatPercent: Double?
    let date: Date
    let notes: String
}

struct WeightEntrySheet: View {
    let target: WeightEditTarget
    /// Shows the "also saved to Health" note on new entries.
    let writesToHealth: Bool
    let onSave: (WeightInput) -> Void

    @Environment(\.dismiss) private var dismiss
    @State private var weightText: String
    @State private var fatText: String
    @State private var date: Date
    @State private var notes: String

    init(target: WeightEditTarget, writesToHealth: Bool = false, onSave: @escaping (WeightInput) -> Void) {
        self.target = target
        self.writesToHealth = writesToHealth
        self.onSave = onSave
        switch target {
        case .new(let prefill):
            _weightText = State(initialValue: prefill.map { Self.text($0) } ?? "")
            _fatText = State(initialValue: "")
            _date = State(initialValue: .now)
            _notes = State(initialValue: "")
        case .existing(let measurement):
            _weightText = State(initialValue: Self.text(measurement.weightKg))
            _fatText = State(initialValue: measurement.bodyFatPercent.map { Self.text($0) } ?? "")
            _date = State(initialValue: measurement.date)
            _notes = State(initialValue: measurement.notes)
        }
    }

    private var isNew: Bool {
        if case .new = target { return true }
        return false
    }

    private var parsedWeight: Double? {
        guard let value = ProgressMath.parseDecimal(weightText), (20...400).contains(value) else { return nil }
        return value
    }

    /// Grasa opcional: vacío = sin dato. Nil con texto inválido se marca como error.
    private var parsedFat: Double?? {
        let trimmed = fatText.trimmingCharacters(in: .whitespaces)
        if trimmed.isEmpty { return .some(nil) }
        guard let value = ProgressMath.parseDecimal(trimmed), (1...70).contains(value) else { return nil }
        return .some(value)
    }

    var body: some View {
        NavigationStack {
            Form {
                Section {
                    HStack {
                        Text("Peso")
                        Spacer()
                        TextField("0,0", text: $weightText)
                            .keyboardType(.decimalPad)
                            .multilineTextAlignment(.trailing)
                            .monospacedDigit()
                        Text("kg").foregroundStyle(.secondary)
                    }
                    HStack {
                        Text("Grasa corporal")
                        Spacer()
                        TextField("Opcional", text: $fatText)
                            .keyboardType(.decimalPad)
                            .multilineTextAlignment(.trailing)
                            .monospacedDigit()
                        Text("%").foregroundStyle(.secondary)
                    }
                    DatePicker("Fecha", selection: $date, displayedComponents: [.date, .hourAndMinute])
                }
                Section("Notas") {
                    TextField("Opcional", text: $notes, axis: .vertical)
                        .lineLimit(1...4)
                }
                if weightText.isEmpty == false, parsedWeight == nil {
                    Section {
                        Text("Introduce un peso entre 20 y 400 kg.")
                            .foregroundStyle(.red)
                    }
                }
                if parsedFat == nil {
                    Section {
                        Text("La grasa corporal debe estar entre 1 y 70 %.")
                            .foregroundStyle(.red)
                    }
                }
                if isNew, writesToHealth {
                    Section {
                        Text("El pesaje se guardará también en Salud.")
                            .font(.footnote)
                            .foregroundStyle(.secondary)
                    }
                }
            }
            .navigationTitle(isNew ? "Nuevo pesaje" : "Editar pesaje")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("Cancelar") { dismiss() }
                }
                ToolbarItem(placement: .confirmationAction) {
                    Button("Guardar") {
                        guard let weight = parsedWeight, let fat = parsedFat else { return }
                        onSave(WeightInput(
                            weightKg: weight,
                            bodyFatPercent: fat,
                            date: date,
                            notes: notes.trimmingCharacters(in: .whitespacesAndNewlines)
                        ))
                        dismiss()
                    }
                    .disabled(parsedWeight == nil || parsedFat == nil)
                }
            }
        }
    }

    private static func text(_ value: Double) -> String {
        value.formatted(.number.precision(.fractionLength(0...1)))
    }
}

#Preview {
    WeightEntrySheet(target: .new(prefillKg: 82.4)) { _ in }
}
