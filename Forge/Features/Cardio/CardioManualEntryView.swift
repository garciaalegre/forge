import SwiftData
import SwiftUI

/// Alta de una actividad sin GPS. Las kcal se estiman según tipo, duración y peso, pero el usuario puede cambiarlas.
struct CardioManualEntryView: View {
    @Environment(\.modelContext) private var modelContext
    @Environment(\.dismiss) private var dismiss
    @Environment(AppServices.self) private var services
    @Query(sort: \BodyMeasurement.date, order: .reverse) private var measurements: [BodyMeasurement]
    @Query(sort: \CardioActivity.startedAt, order: .reverse) private var activities: [CardioActivity]

    @State private var kind: CardioKind = .run
    @State private var date: Date = .now
    @State private var name = ""
    @State private var hoursText = ""
    @State private var minutesText = ""
    @State private var secondsText = ""
    @State private var distanceText = ""
    @State private var elevationText = ""
    @State private var kcalText = ""
    @State private var kcalIsManual = false
    @State private var notes = ""
    @State private var errorMessage: String?

    private var durationSeconds: Double {
        let hours = CardioFormat.parse(hoursText) ?? 0
        let minutes = CardioFormat.parse(minutesText) ?? 0
        let seconds = CardioFormat.parse(secondsText) ?? 0
        return hours * 3600 + minutes * 60 + seconds
    }

    private var distanceMeters: Double {
        (CardioFormat.parse(distanceText) ?? 0) * 1000
    }

    private var weightKg: Double? {
        measurements.first { $0.weightKg > 0 }?.weightKg
    }

    private var estimatedKcal: Double {
        CardioMath.estimateKcal(kind: kind, durationSeconds: durationSeconds, weightKg: weightKg)
    }

    private var defaultName: String {
        CardioMath.defaultName(kind: kind, date: date)
    }

    private var canSave: Bool {
        durationSeconds > 0
    }

    var body: some View {
        NavigationStack {
            Form {
                Section {
                    Picker("Tipo", selection: $kind) {
                        ForEach(CardioKind.allCases) { option in
                            Label(option.title, systemImage: option.symbol).tag(option)
                        }
                    }
                    DatePicker("Fecha y hora", selection: $date, in: ...Date.now, displayedComponents: [.date, .hourAndMinute])
                    TextField(defaultName, text: $name)
                }

                Section("Duración") {
                    HStack(spacing: Theme.Spacing.m) {
                        durationField("Horas", text: $hoursText)
                        durationField("Minutos", text: $minutesText)
                        durationField("Segundos", text: $secondsText)
                    }
                }

                Section("Recorrido") {
                    LabeledContent("Distancia") {
                        HStack(spacing: Theme.Spacing.xs) {
                            TextField("0", text: $distanceText)
                                .keyboardType(.decimalPad)
                                .multilineTextAlignment(.trailing)
                            Text("km").foregroundStyle(.secondary)
                        }
                    }
                    LabeledContent("Desnivel positivo") {
                        HStack(spacing: Theme.Spacing.xs) {
                            TextField("0", text: $elevationText)
                                .keyboardType(.decimalPad)
                                .multilineTextAlignment(.trailing)
                            Text("m").foregroundStyle(.secondary)
                        }
                    }
                }

                Section {
                    LabeledContent("Calorías") {
                        HStack(spacing: Theme.Spacing.xs) {
                            TextField("0", text: kcalBinding)
                                .keyboardType(.numberPad)
                                .multilineTextAlignment(.trailing)
                            Text("kcal").foregroundStyle(.secondary)
                        }
                    }
                } footer: {
                    Text(kcalIsManual
                        ? "Valor introducido por ti."
                        : "Estimadas según tipo, duración y tu último peso (\(Fmt.weight(weightKg ?? CardioMath.defaultWeightKg))).")
                }

                Section("Notas") {
                    TextField("Notas", text: $notes, axis: .vertical)
                        .lineLimit(2...6)
                }
            }
            .navigationTitle("Actividad manual")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("Cancelar") { dismiss() }
                }
                ToolbarItem(placement: .confirmationAction) {
                    Button("Guardar", action: save)
                        .fontWeight(.semibold)
                        .disabled(!canSave)
                }
            }
            .onAppear(perform: refreshEstimatedKcal)
            .onChange(of: kind) { refreshEstimatedKcal() }
            .onChange(of: durationSeconds) { refreshEstimatedKcal() }
            .alert("No se pudo guardar", isPresented: Binding(
                get: { errorMessage != nil },
                set: { if !$0 { errorMessage = nil } }
            )) {
                Button("Aceptar", role: .cancel) {}
            } message: {
                Text(errorMessage ?? "")
            }
        }
    }

    private var kcalBinding: Binding<String> {
        Binding(
            get: { kcalText },
            set: { newValue in
                kcalText = newValue
                kcalIsManual = true
            }
        )
    }

    private func durationField(_ title: String, text: Binding<String>) -> some View {
        VStack(spacing: Theme.Spacing.xs) {
            TextField("0", text: text)
                .keyboardType(.numberPad)
                .multilineTextAlignment(.center)
                .font(Theme.figure(.title3))
                .monospacedDigit()
            Text(title)
                .font(.caption)
                .foregroundStyle(.secondary)
        }
        .frame(maxWidth: .infinity)
    }

    private func refreshEstimatedKcal() {
        guard !kcalIsManual else { return }
        kcalText = durationSeconds > 0 ? "\(Int(estimatedKcal.rounded()))" : ""
    }

    private func save() {
        let kcal = CardioFormat.parse(kcalText) ?? estimatedKcal
        let trimmedName = name.trimmingCharacters(in: .whitespacesAndNewlines)
        let draft = CardioDraft(
            kind: kind,
            name: trimmedName.isEmpty ? defaultName : trimmedName,
            notes: notes,
            startedAt: date,
            durationSeconds: durationSeconds,
            distanceMeters: distanceMeters,
            elevationGainMeters: CardioFormat.parse(elevationText) ?? 0,
            kcal: kcal
        )
        do {
            let activity = try CardioPersistence.save(draft, in: modelContext, history: activities)
            let healthKit = services.healthKit
            Task {
                await CardioPersistence.syncHealth(of: activity, healthKit: healthKit)
            }
            dismiss()
        } catch {
            errorMessage = error.localizedDescription
        }
    }
}

#Preview {
    CardioManualEntryView()
        .environment(AppServices())
        .modelContainer(PreviewData.container)
}
