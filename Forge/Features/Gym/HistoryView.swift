import SwiftUI
import SwiftData

/// Historial de entrenos terminados, agrupados por mes.
struct HistoryView: View {
    @Environment(\.modelContext) private var context
    @Query(
        filter: #Predicate<WorkoutSession> { $0.endedAt != nil },
        sort: \WorkoutSession.endedAt,
        order: .reverse
    )
    private var sessions: [WorkoutSession]
    @State private var sessionToDelete: WorkoutSession?

    private var groups: [GymMath.MonthGroup] {
        GymMath.groupedByMonth(sessions)
    }

    var body: some View {
        List {
            if sessions.isEmpty {
                EmptyStateView(
                    title: "Sin entrenos",
                    symbol: "clock.arrow.circlepath",
                    message: "Los entrenamientos terminados aparecerán aquí."
                )
                .listRowBackground(Color.clear)
            }

            ForEach(groups) { group in
                Section(group.title) {
                    ForEach(group.sessions, id: \.id) { session in
                        NavigationLink {
                            SessionDetailView(session: session)
                        } label: {
                            SessionRow(session: session)
                        }
                        .swipeActions {
                            Button("Borrar", systemImage: "trash", role: .destructive) {
                                sessionToDelete = session
                            }
                        }
                    }
                }
            }
        }
        .listStyle(.insetGrouped)
        .navigationTitle("Historial")
        .confirmationDialog(
            "¿Borrar este entreno?",
            isPresented: isConfirming,
            presenting: sessionToDelete
        ) { session in
            Button("Borrar entreno", role: .destructive) {
                context.delete(session)
            }
        } message: { _ in
            Text("Se borrarán sus series. No se puede deshacer. Los récords ya guardados se conservan.")
        }
    }

    private var isConfirming: Binding<Bool> {
        Binding(
            get: { sessionToDelete != nil },
            set: { if !$0 { sessionToDelete = nil } }
        )
    }
}

/// Fila de un entreno terminado: nombre, fecha, duración, volumen y ejercicios.
struct SessionRow: View {
    let session: WorkoutSession

    var body: some View {
        VStack(alignment: .leading, spacing: Theme.Spacing.xs) {
            Text(session.name)
                .font(.headline)
            Text("\(session.startedAt.formatted(date: .abbreviated, time: .shortened)) · \(Fmt.duration(session.duration))")
                .font(.subheadline)
                .foregroundStyle(.secondary)
            HStack(spacing: Theme.Spacing.m) {
                Label(Fmt.weight(session.totalVolumeKg), systemImage: "scalemass")
                Label("\(session.exercises.count) ejercicios", systemImage: "dumbbell")
            }
            .font(.caption)
            .foregroundStyle(.secondary)
        }
    }
}

#Preview {
    NavigationStack {
        HistoryView()
    }
    .modelContainer(PreviewData.container)
}
