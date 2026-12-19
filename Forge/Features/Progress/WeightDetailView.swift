import SwiftData
import SwiftUI

/// Detalle de peso: gráfica por rango, variación, lista editable de pesajes e importación desde Salud.
struct WeightDetailView: View {
    @Environment(\.modelContext) private var context
    @Environment(AppServices.self) private var services
    @Query(sort: \BodyMeasurement.date) private var measurements: [BodyMeasurement]
    @Query private var profiles: [UserProfile]
    @Query private var achievements: [Achievement]

    @State private var range: WeightRange = .month3
    @State private var editTarget: WeightEditTarget?
    @State private var alertMessage: String?
    @State private var isImporting = false

    private var points: [WeightPoint] {
        ProgressMath.weightSeries(measurements: measurements, range: range)
    }

    private var targetKg: Double? {
        profiles.first?.targetWeightKg
    }

    private var newestFirst: [BodyMeasurement] {
        measurements.reversed()
    }

    var body: some View {
        Group {
            if measurements.isEmpty {
                EmptyStateView(
                    title: "Sin pesajes",
                    symbol: "scalemass.fill",
                    message: services.healthKit.isAvailable
                        ? "Añade tu primer pesaje o impórtalo desde Salud."
                        : "Añade tu primer pesaje.",
                    actionTitle: "Añadir pesaje"
                ) {
                    editTarget = .new(prefillKg: nil)
                }
            } else {
                content
            }
        }
        .navigationTitle("Peso corporal")
        .toolbar {
            ToolbarItem(placement: .primaryAction) {
                Button("Añadir pesaje", systemImage: "plus") {
                    editTarget = .new(prefillKg: nil)
                }
            }
        }
        .sheet(item: $editTarget) { target in
            WeightEntrySheet(target: target, writesToHealth: services.healthKit.isWeightWriteAuthorized) { input in
                save(input, for: target)
            }
            .presentationDetents([.medium, .large])
        }
        .alert(
            "Aviso",
            isPresented: Binding(
                get: { alertMessage != nil },
                set: { if !$0 { alertMessage = nil } }
            )
        ) {
            Button("Aceptar", role: .cancel) {}
        } message: {
            Text(alertMessage ?? "")
        }
    }

    private var content: some View {
        List {
            Section {
                summary
                Picker("Rango", selection: $range) {
                    ForEach(WeightRange.allCases) { option in
                        Text(option.title).tag(option)
                    }
                }
                .pickerStyle(.segmented)

                if points.isEmpty {
                    Text("Sin pesajes en este rango.")
                        .font(.subheadline)
                        .foregroundStyle(.secondary)
                        .frame(maxWidth: .infinity, minHeight: 120)
                } else {
                    WeightChartView(points: points, targetKg: targetKg)
                        .padding(.vertical, Theme.Spacing.s)
                }
            }

            if services.healthKit.isAvailable {
                Section {
                    Button {
                        importFromHealth()
                    } label: {
                        Label("Importar último peso de Salud", systemImage: "heart.fill")
                    }
                    .disabled(isImporting)
                }
            }

            Section("Pesajes") {
                ForEach(newestFirst) { measurement in
                    Button {
                        editTarget = .existing(measurement)
                    } label: {
                        measurementRow(measurement)
                    }
                    .buttonStyle(.plain)
                    .swipeActions {
                        Button("Borrar", systemImage: "trash", role: .destructive) {
                            delete(measurement)
                        }
                    }
                }
            }
        }
        .listStyle(.insetGrouped)
    }

    private var summary: some View {
        HStack(alignment: .top) {
            metric("Actual", measurements.last.map { Fmt.weight($0.weightKg) } ?? "—")
            metric("En el periodo", ProgressFormat.signedKg(ProgressMath.weightChange(points)))
            metric("Objetivo", targetKg.map { Fmt.weight($0) } ?? "—")
        }
        .padding(.vertical, Theme.Spacing.xs)
    }

    private func metric(_ title: String, _ value: String) -> some View {
        VStack(alignment: .leading, spacing: Theme.Spacing.xs) {
            Text(title)
                .font(.caption)
                .foregroundStyle(.secondary)
            Text(value)
                .font(Theme.figure(.headline))
                .lineLimit(1)
                .minimumScaleFactor(0.6)
        }
        .frame(maxWidth: .infinity, alignment: .leading)
    }

    private func measurementRow(_ measurement: BodyMeasurement) -> some View {
        HStack {
            VStack(alignment: .leading, spacing: 2) {
                Text(measurement.date.formatted(.dateTime.day().month(.abbreviated).year()))
                    .font(.subheadline)
                if !measurement.notes.isEmpty {
                    Text(measurement.notes)
                        .font(.caption)
                        .foregroundStyle(.secondary)
                        .lineLimit(1)
                }
            }
            Spacer()
            if let fat = measurement.bodyFatPercent {
                Text(ProgressFormat.percent(fat))
                    .font(.caption)
                    .foregroundStyle(.secondary)
            }
            Text(Fmt.weight(measurement.weightKg))
                .font(.headline)
                .monospacedDigit()
        }
        .contentShape(Rectangle())
    }

    private func save(_ input: WeightInput, for target: WeightEditTarget) {
        switch target {
        case .new:
            let measurement = BodyMeasurement(
                date: input.date,
                weightKg: input.weightKg,
                bodyFatPercent: input.bodyFatPercent,
                notes: input.notes
            )
            context.insert(measurement)
            WeightLogging.recordGoalAchievementIfReached(
                weightKg: input.weightKg,
                date: input.date,
                targetKg: targetKg,
                existingMeasurements: measurements,
                achievements: achievements,
                in: context
            )
            persist()
            syncToHealth(input)
        case .existing(let measurement):
            measurement.date = input.date
            measurement.weightKg = input.weightKg
            measurement.bodyFatPercent = input.bodyFatPercent
            measurement.notes = input.notes
            persist()
        }
    }

    private func delete(_ measurement: BodyMeasurement) {
        context.delete(measurement)
        persist()
    }

    private func persist() {
        do {
            try context.save()
        } catch {
            alertMessage = "No se pudo guardar: \(error.localizedDescription)"
        }
    }

    /// Escribe el pesaje en Salud. Un fallo aquí no revierte el dato guardado en Forge.
    private func syncToHealth(_ input: WeightInput) {
        Task {
            do {
                try await services.healthKit.saveWeight(kg: input.weightKg, date: input.date)
            } catch {
                alertMessage = "El pesaje se guardó en Forge, pero no en Salud: \(error.localizedDescription)"
            }
        }
    }

    private func importFromHealth() {
        isImporting = true
        Task {
            defer { isImporting = false }
            do {
                if let kg = try await services.healthKit.latestWeightKg() {
                    editTarget = .new(prefillKg: kg)
                } else {
                    alertMessage = "Salud no tiene pesos registrados o Forge no tiene acceso a ellos."
                }
            } catch {
                alertMessage = "No se pudo leer Salud: \(error.localizedDescription)"
            }
        }
    }
}

#Preview {
    NavigationStack {
        WeightDetailView()
    }
    .environment(AppServices())
    .modelContainer(PreviewData.container)
}
