import SwiftData
import SwiftUI

/// Resultado de un análisis listo para revisar antes de guardar.
struct FoodReviewPayload {
    let draft: FoodDraft
    let confidence: Double
    let items: [FoodAnalysisItem]
    let notes: String
}

/// Pantalla de revisión editable: foto, confianza, ingredientes detectados y los campos de comida.
struct FoodReviewView: View {
    let payload: FoodReviewPayload

    @State private var draft: FoodDraft
    @State private var errorMessage: String?

    @Environment(\.modelContext) private var context
    @Environment(\.dismiss) private var dismiss
    @Environment(AppServices.self) private var services

    init(payload: FoodReviewPayload) {
        self.payload = payload
        _draft = State(initialValue: payload.draft)
    }

    private var confidence: Double {
        min(max(payload.confidence, 0), 1)
    }

    private var confidenceTint: Color {
        switch confidence {
        case 0.75...: Theme.nutrition
        case 0.5..<0.75: .orange
        default: .red
        }
    }

    var body: some View {
        Form {
            if let photo = draft.photoData {
                Section {
                    PhotoPreview(data: photo, height: 200)
                        .listRowInsets(EdgeInsets())
                }
            }

            Section {
                VStack(alignment: .leading, spacing: Theme.Spacing.s) {
                    HStack {
                        Text("Confianza")
                            .font(.subheadline)
                        Spacer()
                        Text(confidence.formatted(.percent.precision(.fractionLength(0))))
                            .font(.subheadline.weight(.semibold))
                            .monospacedDigit()
                            .foregroundStyle(confidenceTint)
                            .contentTransition(.numericText())
                    }
                    ProgressView(value: confidence, total: 1)
                        .tint(confidenceTint)
                    Text(confidence >= 0.75
                         ? "Buena estimación. Revisa las cantidades si no coinciden."
                         : "Estimación incierta: revisa nombre, ración y kcal antes de guardar.")
                        .font(.footnote)
                        .foregroundStyle(.secondary)
                }
                .padding(.vertical, Theme.Spacing.xs)
            } header: {
                Text("Análisis")
            }

            if !payload.items.isEmpty {
                Section("Ingredientes detectados") {
                    ForEach(Array(payload.items.enumerated()), id: \.offset) { _, item in
                        HStack {
                            Text(item.name)
                            Spacer()
                            Text("\(Int(item.estimatedGrams.rounded())) g · \(Int(item.kcal.rounded())) kcal")
                                .font(.subheadline)
                                .foregroundStyle(.secondary)
                                .monospacedDigit()
                        }
                    }
                }
            }

            if !payload.notes.isEmpty {
                Section("Notas del análisis") {
                    Text(payload.notes)
                        .font(.subheadline)
                        .foregroundStyle(.secondary)
                }
            }

            FoodDraftFields(draft: $draft)
        }
        .navigationTitle("Revisar comida")
        .navigationBarTitleDisplayMode(.inline)
        .toolbar {
            ToolbarItem(placement: .cancellationAction) {
                Button("Cancelar") { dismiss() }
            }
            ToolbarItem(placement: .confirmationAction) {
                Button("Guardar") { save() }
                    .disabled(!draft.isValid)
            }
        }
        .errorAlert($errorMessage)
    }

    private func save() {
        do {
            try FoodEntryWriter.save(draft, in: context, healthKit: services.healthKit)
            dismiss()
        } catch {
            errorMessage = error.localizedDescription
        }
    }
}
