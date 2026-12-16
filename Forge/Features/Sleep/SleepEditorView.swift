import SwiftUI

/// Qué se edita en la hoja de sueño: una noche nueva (con horas prellenadas) o una existente.
enum SleepEditTarget: Identifiable {
    /// `fromPending` indica que la noche cierra un "me voy a dormir" pendiente.
    case new(bedtime: Date, wakeTime: Date, fromPending: Bool)
    case existing(SleepSession)

    var id: String {
        switch self {
        case .new: "new"
        case .existing(let session): session.id.uuidString
        }
    }
}

/// Formulario de una noche de sueño. Valida y devuelve un `SleepDraft`; el guardado lo hace la pantalla padre.
struct SleepEditorView: View {
    let target: SleepEditTarget
    /// Noches ya guardadas (sin la que se edita), para avisar de solapes.
    let others: [SleepSession]
    let writesToHealth: Bool
    let onSave: (SleepDraft) -> Void

    @Environment(\.dismiss) private var dismiss
    @State private var bedtime: Date
    @State private var wakeTime: Date
    @State private var quality: Int
    @State private var awakenings: Int
    @State private var notes: String

    init(
        target: SleepEditTarget,
        others: [SleepSession],
        writesToHealth: Bool,
        onSave: @escaping (SleepDraft) -> Void
    ) {
        self.target = target
        self.others = others
        self.writesToHealth = writesToHealth
        self.onSave = onSave
        switch target {
        case .new(let bedtime, let wakeTime, _):
            _bedtime = State(initialValue: bedtime)
            _wakeTime = State(initialValue: wakeTime)
            _quality = State(initialValue: 0)
            _awakenings = State(initialValue: 0)
            _notes = State(initialValue: "")
        case .existing(let session):
            _bedtime = State(initialValue: session.bedtime)
            _wakeTime = State(initialValue: session.wakeTime)
            _quality = State(initialValue: session.quality)
            _awakenings = State(initialValue: session.awakenings)
            _notes = State(initialValue: session.notes)
        }
    }

    private var isNew: Bool {
        if case .new = target { return true }
        return false
    }

    private var duration: TimeInterval {
        SleepMath.duration(bedtime: bedtime, wakeTime: wakeTime)
    }

    /// Error que impide guardar, o nil si la noche es válida.
    private var validationMessage: String? {
        if wakeTime <= bedtime {
            return "La hora de despertar debe ser posterior a la de acostarse."
        }
        if duration > SleepMath.maxDuration {
            return "Una noche no puede durar más de 16 horas. Revisa las fechas."
        }
        return nil
    }

    private var overlapsOther: Bool {
        validationMessage == nil && SleepMath.conflicts(bedtime: bedtime, wakeTime: wakeTime, in: others)
    }

    var body: some View {
        NavigationStack {
            Form {
                Section {
                    DatePicker("Acostarse", selection: $bedtime, displayedComponents: [.date, .hourAndMinute])
                    DatePicker("Despertar", selection: $wakeTime, displayedComponents: [.date, .hourAndMinute])
                    LabeledContent("Duración", value: SleepFormat.duration(duration))
                }

                Section("Calidad") {
                    SleepQualityPicker(quality: $quality)
                }

                Section {
                    Stepper("Despertares: \(awakenings)", value: $awakenings, in: 0...20)
                }

                Section("Notas") {
                    TextField("Opcional", text: $notes, axis: .vertical)
                        .lineLimit(1...4)
                }

                if let validationMessage {
                    Section {
                        Label(validationMessage, systemImage: "xmark.octagon.fill")
                            .foregroundStyle(.red)
                    }
                } else if overlapsOther {
                    Section {
                        Label("Este horario se solapa con otra noche guardada.", systemImage: "exclamationmark.triangle.fill")
                            .foregroundStyle(.orange)
                    }
                }

                if isNew, writesToHealth {
                    Section {
                        Text("La noche se guardará también en Salud.")
                            .font(.footnote)
                            .foregroundStyle(.secondary)
                    }
                }
            }
            .navigationTitle(isNew ? "Nueva noche" : "Editar noche")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("Cancelar") { dismiss() }
                }
                ToolbarItem(placement: .confirmationAction) {
                    Button("Guardar") {
                        onSave(SleepDraft(
                            bedtime: bedtime,
                            wakeTime: wakeTime,
                            quality: quality,
                            awakenings: awakenings,
                            notes: notes.trimmingCharacters(in: .whitespacesAndNewlines)
                        ))
                        dismiss()
                    }
                    .disabled(validationMessage != nil)
                }
            }
        }
    }
}

#Preview {
    SleepEditorView(
        target: .new(bedtime: .now.addingTimeInterval(-8 * 3600), wakeTime: .now, fromPending: false),
        others: [],
        writesToHealth: true
    ) { _ in }
}
