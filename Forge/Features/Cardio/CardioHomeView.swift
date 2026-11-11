import SwiftData
import SwiftUI

/// Pestaña Cardio: resumen semanal, acciones de grabación y feed de actividades con filtro por tipo.
struct CardioHomeView: View {
    @Query(sort: \CardioActivity.startedAt, order: .reverse) private var activities: [CardioActivity]

    @State private var filter: CardioKind?
    @State private var isRecording = false
    @State private var isAddingManual = false

    private var entries: [CardioEntry] {
        activities.map(CardioEntry.init)
    }

    private var filteredActivities: [CardioActivity] {
        guard let filter else { return activities }
        return activities.filter { $0.kind == filter }
    }

    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(alignment: .leading, spacing: Theme.Spacing.l) {
                    CardioWeeklySummary(entries: entries)
                    actionButtons
                    feed
                }
                .padding(Theme.Spacing.m)
            }
            .navigationTitle("Cardio")
            .navigationDestination(for: CardioActivity.self) { activity in
                CardioDetailView(activity: activity)
            }
            .toolbar {
                ToolbarItem(placement: .topBarTrailing) {
                    NavigationLink {
                        CardioRecordsView()
                    } label: {
                        Label("Récords", systemImage: "trophy.fill")
                    }
                }
            }
            .settingsToolbar()
            .fullScreenCover(isPresented: $isRecording) {
                CardioRecorderView()
            }
            .sheet(isPresented: $isAddingManual) {
                CardioManualEntryView()
            }
        }
    }

    private var actionButtons: some View {
        VStack(spacing: Theme.Spacing.s) {
            Button {
                isRecording = true
            } label: {
                Label("Iniciar actividad", systemImage: "play.fill")
            }
            .buttonStyle(PrimaryButton(tint: Theme.cardio))

            Button {
                isAddingManual = true
            } label: {
                Label("Añadir actividad manualmente", systemImage: "square.and.pencil")
                    .frame(maxWidth: .infinity)
            }
            .buttonStyle(.bordered)
            .tint(Theme.cardio)
            .controlSize(.large)
        }
    }

    private var feed: some View {
        VStack(alignment: .leading, spacing: Theme.Spacing.m) {
            SectionHeader("Actividades")

            CardioKindFilter(selection: $filter)

            if activities.isEmpty {
                EmptyStateView(
                    title: "Sin actividades",
                    symbol: "figure.run",
                    message: "Graba una carrera, caminata, senderismo o ruta en bici con GPS.",
                    actionTitle: "Iniciar actividad"
                ) {
                    isRecording = true
                }
                .frame(minHeight: 260)
            } else if filteredActivities.isEmpty {
                EmptyStateView(
                    title: "Nada de este tipo",
                    symbol: "line.3.horizontal.decrease.circle",
                    message: "No tienes actividades de este tipo todavía."
                )
                .frame(minHeight: 200)
            } else {
                LazyVStack(spacing: Theme.Spacing.m) {
                    ForEach(filteredActivities) { activity in
                        NavigationLink(value: activity) {
                            CardioActivityCard(activity: activity)
                        }
                        .buttonStyle(.plain)
                    }
                }
            }
        }
    }
}

#Preview {
    CardioHomeView()
        .environment(AppServices())
        .modelContainer(PreviewData.container)
}
