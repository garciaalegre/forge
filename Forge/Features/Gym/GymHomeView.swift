import SwiftUI
import SwiftData

/// Pestaña Gimnasio: rutina de hoy, rutinas, biblioteca, historial y entreno en curso.
struct GymHomeView: View {
    @Environment(\.modelContext) private var context
    @Query(sort: \Routine.order) private var routines: [Routine]
    @Query(
        filter: #Predicate<WorkoutSession> { $0.endedAt == nil },
        sort: \WorkoutSession.startedAt,
        order: .reverse
    )
    private var openSessions: [WorkoutSession]

    @State private var router = GymRouter()
    @State private var routineToDelete: Routine?
    @State private var isConfirmingDelete = false
    @State private var errorMessage: String?

    var body: some View {
        NavigationStack {
            List {
                if let routine = GymMath.routine(scheduledFor: .now, in: routines) {
                    Section {
                        TodayRoutineCard(routine: routine) { openWorkout(routine: routine) }
                            .listRowInsets(EdgeInsets(top: 8, leading: 16, bottom: 8, trailing: 16))
                            .listRowBackground(Color.clear)
                    }
                }

                Section {
                    Button {
                        openWorkout(routine: nil)
                    } label: {
                        Label("Entrenamiento vacío", systemImage: "plus.circle.fill")
                    }
                    NavigationLink {
                        ExerciseLibraryView()
                    } label: {
                        Label("Biblioteca de ejercicios", systemImage: "books.vertical.fill")
                    }
                    NavigationLink {
                        HistoryView()
                    } label: {
                        Label("Historial", systemImage: "clock.arrow.circlepath")
                    }
                }

                routinesSection
            }
            .listStyle(.insetGrouped)
            .navigationTitle("Gimnasio")
            .settingsToolbar()
            .toolbar {
                ToolbarItemGroup(placement: .topBarTrailing) {
                    EditButton()
                    NavigationLink {
                        RoutineEditorView(routine: nil)
                    } label: {
                        Label("Nueva rutina", systemImage: "plus")
                    }
                }
            }
            .safeAreaInset(edge: .top) {
                if let session = openSessions.first, router.activeSession == nil {
                    ActiveWorkoutBanner(session: session) {
                        router.open(session)
                    }
                }
            }
            .fullScreenCover(isPresented: isWorkoutPresented, onDismiss: removeDiscardedSession) {
                if let session = router.activeSession {
                    ActiveWorkoutView(session: session)
                }
            }
            .confirmationDialog(
                "¿Borrar esta rutina?",
                isPresented: $isConfirmingDelete,
                presenting: routineToDelete
            ) { routine in
                Button("Borrar rutina", role: .destructive) {
                    context.delete(routine)
                }
            } message: { _ in
                Text("Se borrarán sus ejercicios planificados. Los entrenos guardados se conservan.")
            }
            .gymErrorAlert($errorMessage)
        }
        .environment(router)
    }

    // MARK: Secciones

    private var routinesSection: some View {
        Section("Rutinas") {
            if routines.isEmpty {
                Text("Crea una rutina y asígnale un día para verla aquí cada semana.")
                    .font(.subheadline)
                    .foregroundStyle(.secondary)
            }
            ForEach(routines, id: \.id) { routine in
                NavigationLink {
                    RoutineEditorView(routine: routine)
                } label: {
                    RoutineRow(routine: routine)
                }
                .swipeActions(edge: .leading) {
                    Button("Duplicar", systemImage: "plus.square.on.square") {
                        duplicate(routine)
                    }
                    .tint(Theme.cardio)
                }
                .swipeActions {
                    Button("Borrar", systemImage: "trash", role: .destructive) {
                        routineToDelete = routine
                        isConfirmingDelete = true
                    }
                }
                .contextMenu {
                    Button("Duplicar", systemImage: "plus.square.on.square") {
                        duplicate(routine)
                    }
                    Button("Borrar", systemImage: "trash", role: .destructive) {
                        routineToDelete = routine
                        isConfirmingDelete = true
                    }
                }
            }
            .onMove { source, destination in
                GymMath.reorder(routines, from: source, to: destination) { routine, order in
                    routine.order = order
                }
            }
        }
    }

    // MARK: Acciones

    private var isWorkoutPresented: Binding<Bool> {
        Binding(
            get: { router.activeSession != nil },
            set: { if !$0 { router.activeSession = nil } }
        )
    }

    /// Abre el entreno en curso si lo hay; si no, crea uno nuevo (con rutina o vacío).
    private func openWorkout(routine: Routine?) {
        do {
            if let openSession = openSessions.first {
                router.open(openSession)
                return
            }
            let session = try GymSessions.startSession(from: routine, in: context)
            router.open(session)
        } catch {
            errorMessage = error.localizedDescription
        }
    }

    private func duplicate(_ routine: Routine) {
        do {
            try GymSessions.duplicateRoutine(routine, in: context)
        } catch {
            errorMessage = error.localizedDescription
        }
    }

    private func removeDiscardedSession() {
        guard let session = router.discardedSession else { return }
        context.delete(session)
        router.discardedSession = nil
    }
}

#Preview {
    GymHomeView()
        .environment(AppServices())
        .modelContainer(PreviewData.container)
}
