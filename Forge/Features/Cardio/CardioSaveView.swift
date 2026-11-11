import SwiftData
import SwiftUI

/// Revisión de una grabación antes de guardarla: nombre, notas, resumen y descarte.
struct CardioSaveView: View {
    let recording: LocationRecording
    let kind: CardioKind
    let history: [CardioActivity]
    var weightKg: Double?
    var onSaved: () -> Void
    var onDiscard: () -> Void

    @Environment(\.modelContext) private var modelContext
    @Environment(AppServices.self) private var services

    @State private var name = ""
    @State private var notes = ""
    @State private var showWarnings = false
    @State private var showDiscardConfirmation = false
    @State private var errorMessage: String?

    private var resolvedName: String {
        let trimmed = name.trimmingCharacters(in: .whitespacesAndNewlines)
        return trimmed.isEmpty ? defaultName : trimmed
    }

    private var defaultName: String {
        CardioMath.defaultName(kind: kind, date: recording.startedAt)
    }

    private var draft: CardioDraft {
        CardioDraft.recorded(recording, kind: kind, name: resolvedName, notes: notes, weightKg: weightKg)
    }

    var body: some View {
        ScrollView {
            VStack(spacing: Theme.Spacing.l) {
                CardioRouteMap(points: recording.points)
                    .frame(height: 240)
                    .clipShape(RoundedRectangle(cornerRadius: Theme.Radius.card, style: .continuous))

                CardioStatTiles(
                    kind: kind,
                    distanceMeters: recording.distanceMeters,
                    durationSeconds: recording.durationSeconds,
                    elevationGainMeters: recording.elevationGainMeters,
                    kcal: draft.kcal
                )

                Card {
                    VStack(alignment: .leading, spacing: Theme.Spacing.m) {
                        TextField(defaultName, text: $name)
                            .font(.title3.weight(.semibold))
                            .submitLabel(.done)
                        Divider()
                        TextField("Notas (cómo te has sentido, calzado, terreno…)", text: $notes, axis: .vertical)
                            .lineLimit(2...6)
                    }
                }

                Button("Descartar actividad", role: .destructive) {
                    showDiscardConfirmation = true
                }
                .font(.subheadline)
                .padding(.top, Theme.Spacing.s)
            }
            .padding(Theme.Spacing.m)
        }
        .safeAreaInset(edge: .bottom) {
            Button {
                requestSave()
            } label: {
                Label("Guardar actividad", systemImage: "checkmark")
            }
            .buttonStyle(PrimaryButton(tint: Theme.cardio))
            .padding(Theme.Spacing.m)
            .background(.bar)
        }
        .navigationTitle("Resumen")
        .navigationBarTitleDisplayMode(.inline)
        .onAppear {
            if name.isEmpty { name = defaultName }
        }
        .confirmationDialog("¿Descartar esta actividad?", isPresented: $showDiscardConfirmation, titleVisibility: .visible) {
            Button("Descartar actividad", role: .destructive, action: onDiscard)
        } message: {
            Text("Se perderán la ruta y las estadísticas. No se puede deshacer.")
        }
        .alert("Revisa la actividad", isPresented: $showWarnings) {
            Button("Guardar igualmente") { save() }
            Button("Volver", role: .cancel) {}
        } message: {
            Text(draft.warnings.joined(separator: " "))
        }
        .alert("No se pudo guardar", isPresented: Binding(
            get: { errorMessage != nil },
            set: { if !$0 { errorMessage = nil } }
        )) {
            Button("Aceptar", role: .cancel) {}
        } message: {
            Text(errorMessage ?? "")
        }
    }

    private func requestSave() {
        if draft.warnings.isEmpty {
            save()
        } else {
            showWarnings = true
        }
    }

    private func save() {
        do {
            let activity = try CardioPersistence.save(draft, in: modelContext, history: history)
            let healthKit = services.healthKit
            Task {
                await CardioPersistence.syncHealth(of: activity, healthKit: healthKit)
            }
            onSaved()
        } catch {
            errorMessage = error.localizedDescription
        }
    }
}

#Preview {
    NavigationStack {
        CardioSaveView(
            recording: LocationRecording(
                startedAt: .now.addingTimeInterval(-1800),
                endedAt: .now,
                points: CardioSampleRoute.points,
                distanceMeters: 5230,
                elevationGainMeters: 40,
                durationSeconds: 1800
            ),
            kind: .run,
            history: [],
            weightKg: 78,
            onSaved: {},
            onDiscard: {}
        )
    }
    .environment(AppServices())
    .modelContainer(PreviewData.container)
}
