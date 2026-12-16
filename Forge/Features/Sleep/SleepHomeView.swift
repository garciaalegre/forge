import SwiftData
import SwiftUI

/// Pestaña Sueño: registro en vivo, última noche, gráfica, estadísticas e historial.
struct SleepHomeView: View {
    @Environment(AppServices.self) private var services
    @Environment(\.modelContext) private var context
    @Query(sort: \SleepSession.wakeTime, order: .reverse) private var sessions: [SleepSession]
    @Query private var profiles: [UserProfile]
    @Query(sort: \Achievement.date) private var achievements: [Achievement]
    /// Hora de acostarse pendiente, como timestamp. 0 = ninguna.
    @AppStorage("sleepPendingBedtime") private var pendingBedtime: Double = 0

    @State private var range: SleepRange = .week
    @State private var editor: SleepEditTarget?
    @State private var showAllHistory = false
    @State private var isImporting = false
    @State private var errorMessage: String?
    @State private var healthNotice: String?

    private let historyPreview = 7

    private var goalHours: Double { profiles.first?.sleepGoalHours ?? 8 }

    private var pendingDate: Date? {
        pendingBedtime > 0 ? Date(timeIntervalSince1970: pendingBedtime) : nil
    }

    private var visibleSessions: [SleepSession] {
        showAllHistory ? sessions : Array(sessions.prefix(historyPreview))
    }

    var body: some View {
        NavigationStack {
            List {
                Section {
                    SleepPendingCard(
                        bedtime: pendingDate,
                        onStart: startSleeping,
                        onWake: wakeUp,
                        onCancel: cancelPending
                    )
                    .cardRow()
                }

                if let last = sessions.first {
                    Section {
                        SleepLastNightCard(
                            night: last,
                            goalHours: goalHours,
                            isToday: Calendar.current.isDateInToday(last.nightOf)
                        )
                        .cardRow()
                        SleepChartCard(sessions: sessions, goalHours: goalHours, range: $range)
                            .cardRow()
                    }
                    Section {
                        SleepStatsGrid(sessions: sessions, goalHours: goalHours, range: range)
                            .cardRow()
                    } header: {
                        SectionHeader("Estadísticas")
                    }
                    historySection
                } else {
                    Section {
                        EmptyStateView(
                            title: "Sin noches registradas",
                            symbol: "moon.zzz.fill",
                            message: "Pulsa «Me voy a dormir» al acostarte y «Me he despertado» al levantarte. También puedes añadir una noche a mano con el botón +.",
                            actionTitle: "Añadir noche",
                            action: addManually
                        )
                        .listRowBackground(Color.clear)
                        .listRowSeparator(.hidden)
                    }
                }
            }
            .listStyle(.plain)
            .navigationTitle("Sueño")
            .toolbar {
                if services.healthKit.isAvailable {
                    ToolbarItem(placement: .topBarTrailing) {
                        Button("Importar de Salud", systemImage: "heart.text.square", action: importFromHealth)
                            .disabled(isImporting)
                    }
                }
                ToolbarItem(placement: .topBarTrailing) {
                    Button("Añadir noche", systemImage: "plus", action: addManually)
                }
            }
            .settingsToolbar()
            .sheet(item: $editor) { target in
                SleepEditorView(
                    target: target,
                    others: sessions.filter { session in
                        if case .existing(let edited) = target {
                            return session.id != edited.id
                        }
                        return true
                    },
                    writesToHealth: services.healthKit.isSleepWriteAuthorized
                ) { draft in
                    save(draft, for: target)
                }
            }
            .errorAlert("Sueño", message: $errorMessage)
            .errorAlert("Salud", message: $healthNotice)
        }
    }

    private var historySection: some View {
        Section {
            ForEach(visibleSessions) { session in
                Button {
                    editor = .existing(session)
                } label: {
                    SleepHistoryRow(session: session)
                }
                .buttonStyle(.plain)
                .swipeActions {
                    Button("Borrar", systemImage: "trash", role: .destructive) {
                        delete(session)
                    }
                }
            }
            if !showAllHistory, sessions.count > historyPreview {
                Button("Ver todo (\(sessions.count) noches)") {
                    showAllHistory = true
                }
            }
        } header: {
            SectionHeader("Historial")
        }
    }

    // MARK: Acciones

    /// Guarda la hora de acostarse; sobrevive a cerrar la app.
    private func startSleeping() {
        pendingBedtime = Date.now.timeIntervalSince1970
    }

    private func cancelPending() {
        pendingBedtime = 0
    }

    /// Abre la hoja con la hora de acostarse pendiente y la hora actual como despertar.
    private func wakeUp() {
        guard let bedtime = pendingDate else { return }
        editor = .new(bedtime: bedtime, wakeTime: .now, fromPending: true)
    }

    /// Anoche por defecto: 23:00 de ayer a 07:00 de hoy.
    private func addManually() {
        let calendar = Calendar.current
        let wake = calendar.date(bySettingHour: 7, minute: 0, second: 0, of: .now) ?? .now
        let yesterday = calendar.date(byAdding: .day, value: -1, to: .now) ?? .now
        let bed = calendar.date(bySettingHour: 23, minute: 0, second: 0, of: yesterday) ?? yesterday
        editor = .new(bedtime: bed, wakeTime: wake, fromPending: false)
    }

    private func save(_ draft: SleepDraft, for target: SleepEditTarget) {
        do {
            switch target {
            case .new(_, _, let fromPending):
                let session = try SleepPersistence.insertManual(draft, in: context)
                if fromPending {
                    pendingBedtime = 0
                }
                syncToHealth(draft)
                try SleepPersistence.recordStreakIfReached(
                    sessions: sessions + [session],
                    goalHours: goalHours,
                    achievements: achievements,
                    in: context
                )
            case .existing(let session):
                try SleepPersistence.update(session, with: draft, in: context)
            }
        } catch {
            errorMessage = "No se pudo guardar la noche: \(error.localizedDescription)"
        }
    }

    /// Escribe la noche en Salud sin bloquear el guardado. Si falla, la noche ya está en Forge.
    private func syncToHealth(_ draft: SleepDraft) {
        Task {
            do {
                try await services.healthKit.saveSleep(bedtime: draft.bedtime, wakeTime: draft.wakeTime)
            } catch {
                errorMessage = "La noche está guardada en Forge, pero no se pudo escribir en Salud: \(error.localizedDescription)"
            }
        }
    }

    private func importFromHealth() {
        isImporting = true
        Task {
            defer { isImporting = false }
            do {
                let since = Calendar.current.date(byAdding: .day, value: -30, to: .now) ?? .now
                let nights = try await services.healthKit.fetchSleepNights(since: since)
                let added = try SleepPersistence.importNights(nights, existing: sessions, in: context)
                healthNotice = added == 0
                    ? "No hay noches nuevas en Salud de los últimos 30 días. Si esperabas datos, revisa los permisos de Forge en la app Salud."
                    : "Se importaron \(added) noches desde Salud."
            } catch {
                errorMessage = "No se pudo leer Salud: \(error.localizedDescription)"
            }
        }
    }

    private func delete(_ session: SleepSession) {
        context.delete(session)
        do {
            try context.save()
        } catch {
            errorMessage = "No se pudo borrar la noche: \(error.localizedDescription)"
        }
    }
}

private extension View {
    /// Fila de lista transparente con margen, para que las tarjetas del design system se vean como en un ScrollView.
    func cardRow() -> some View {
        listRowBackground(Color.clear)
            .listRowSeparator(.hidden)
            .listRowInsets(EdgeInsets(
                top: Theme.Spacing.xs,
                leading: Theme.Spacing.m,
                bottom: Theme.Spacing.xs,
                trailing: Theme.Spacing.m
            ))
    }
}

#Preview {
    SleepHomeView()
        .environment(AppServices())
        .modelContainer(PreviewData.container)
}
