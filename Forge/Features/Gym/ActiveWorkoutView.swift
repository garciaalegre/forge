import SwiftUI
import SwiftData
import UIKit

/// Entrenamiento activo a pantalla completa. Cada cambio se guarda en SwiftData al instante,
/// así que si la app se cierra la sesión sigue abierta y se puede reanudar desde el banner.
struct ActiveWorkoutView: View {
    @Environment(\.modelContext) private var context
    @Environment(GymRouter.self) private var router
    @Environment(AppServices.self) private var services
    @Bindable var session: WorkoutSession
    @Query(
        filter: #Predicate<WorkoutSession> { $0.endedAt != nil },
        sort: \WorkoutSession.endedAt,
        order: .reverse
    )
    private var history: [WorkoutSession]

    @State private var isPickingExercises = false
    @State private var isConfirmingFinish = false
    @State private var isConfirmingDiscard = false
    @State private var summary: GymSessions.FinishResult?
    @State private var isShowingSummary = false
    @State private var errorMessage: String?
    /// Con el teclado abierto la barra de descanso se oculta: tapaba las series y el botón "Listo".
    @State private var isKeyboardVisible = false
    @AppStorage("gym.showRPE") private var showRPE = false

    /// Controlador compartido del entreno en curso (descanso, notificaciones y Live Activity).
    private var live: WorkoutLiveController {
        services.workoutLive
    }

    /// Cambia cada vez que una serie, un peso o unas reps cambian, para resincronizar la Live Activity.
    private var liveSnapshot: [String] {
        session.sortedExercises.flatMap { entry in
            entry.sortedSets.map { "\($0.isCompleted)|\($0.weightKg)|\($0.reps)|\($0.kindRaw)" }
        }
    }

    private var allSets: [WorkoutSet] {
        session.sortedExercises.flatMap(\.sets)
    }

    private var completedCount: Int {
        allSets.filter(\.isCompleted).count
    }

    private var incompleteCount: Int {
        allSets.count - completedCount
    }

    var body: some View {
        NavigationStack {
            List {
                Section {
                    ActiveWorkoutHeader(session: session, completedSets: completedCount)
                }

                Section("Notas") {
                    TextField("Notas del entrenamiento", text: $session.notes, axis: .vertical)
                }

                ForEach(session.sortedExercises, id: \.id) { entry in
                    ActiveExerciseSection(
                        entry: entry,
                        history: history,
                        showRPE: showRPE,
                        planned: plannedExercise(for: entry)
                    )
                }
                .onMove(perform: moveExercises)
                .onDelete(perform: deleteExercises)

                Section {
                    Button("Añadir ejercicio", systemImage: "plus") {
                        isPickingExercises = true
                    }
                    Toggle("Mostrar RPE", isOn: $showRPE)
                    Button("Descartar entrenamiento", systemImage: "trash", role: .destructive) {
                        isConfirmingDiscard = true
                    }
                }
            }
            .listStyle(.insetGrouped)
            .scrollDismissesKeyboard(.interactively)
            .navigationTitle(session.name)
            .navigationBarTitleDisplayMode(.inline)
            .safeAreaInset(edge: .bottom) {
                if live.rest.isRunning && !isKeyboardVisible {
                    RestTimerBar(live: live)
                }
            }
            .toolbar {
                ToolbarItem(placement: .topBarLeading) {
                    Button("Minimizar", systemImage: "chevron.down") {
                        router.activeSession = nil
                    }
                }
                ToolbarItem(placement: .topBarTrailing) {
                    EditButton()
                }
                ToolbarItem(placement: .topBarTrailing) {
                    Button("Terminar") {
                        isConfirmingFinish = true
                    }
                    .buttonStyle(.borderedProminent)
                    .tint(Theme.gym)
                }
                ToolbarItemGroup(placement: .keyboard) {
                    Spacer()
                    Button("Listo") {
                        UIApplication.shared.sendAction(
                            #selector(UIResponder.resignFirstResponder),
                            to: nil, from: nil, for: nil
                        )
                    }
                }
            }
            .sensoryFeedback(.impact(weight: .medium), trigger: completedCount)
            .sensoryFeedback(.success, trigger: live.rest.finishCount)
            .confirmationDialog("Terminar entrenamiento", isPresented: $isConfirmingFinish) {
                Button("Terminar entrenamiento") { finish() }
            } message: {
                Text(incompleteCount > 0
                     ? "Hay \(incompleteCount) series sin completar. Se descartarán."
                     : "Se guardará el entreno y se comprobarán tus récords.")
            }
            .confirmationDialog("¿Descartar el entrenamiento?", isPresented: $isConfirmingDiscard) {
                Button("Descartar entrenamiento", role: .destructive) { discard() }
            } message: {
                Text("Se borrarán todas las series de este entreno. No se puede deshacer.")
            }
            .sheet(isPresented: $isPickingExercises) {
                ExercisePickerView { exercises in
                    GymSessions.addExercises(exercises, to: session, history: history, in: context)
                }
            }
            .fullScreenCover(isPresented: $isShowingSummary) {
                if let summary {
                    WorkoutSummaryView(session: session, result: summary) {
                        router.activeSession = nil
                    }
                }
            }
            .gymErrorAlert($errorMessage)
            .onAppear { live.begin(session) }
            .onChange(of: liveSnapshot) { _, _ in live.refresh() }
            .onChange(of: live.lastError) { _, message in
                if let message { errorMessage = message }
            }
            .onReceive(NotificationCenter.default.publisher(for: UIResponder.keyboardWillShowNotification)) { _ in
                isKeyboardVisible = true
            }
            .onReceive(NotificationCenter.default.publisher(for: UIResponder.keyboardWillHideNotification)) { _ in
                isKeyboardVisible = false
            }
        }
        .interactiveDismissDisabled()
    }

    // MARK: Acciones

    private func plannedExercise(for entry: WorkoutExercise) -> RoutineExercise? {
        session.routine?.exercises.first { $0.exercise === entry.exercise }
    }

    private func moveExercises(from source: IndexSet, to destination: Int) {
        GymMath.reorder(session.sortedExercises, from: source, to: destination) { entry, order in
            entry.order = order
        }
    }

    private func deleteExercises(at offsets: IndexSet) {
        let entries = session.sortedExercises
        for index in offsets {
            context.delete(entries[index])
        }
    }

    private func finish() {
        do {
            let result = try GymSessions.finish(session, services: services, in: context)
            live.endWorkout()
            summary = result
            isShowingSummary = true
            guard result.health == .saving else { return }
            // Salud va en una tarea aparte, después de presentar el resumen. Actualiza su estado al terminar.
            Task {
                let outcome = await GymSessions.saveToHealth(session, services: services)
                summary?.health = outcome
            }
        } catch {
            errorMessage = error.localizedDescription
        }
    }

    private func discard() {
        live.endWorkout()
        router.discardedSession = session
        router.activeSession = nil
    }
}

#Preview {
    let context = PreviewData.container.mainContext
    let routine = (try? context.fetch(FetchDescriptor<Routine>(sortBy: [SortDescriptor(\.order)])))?.first
    let session = (try? GymSessions.startSession(from: routine, in: context)) ?? WorkoutSession(name: "Entrenamiento")
    return ActiveWorkoutView(session: session)
        .environment(GymRouter())
        .environment(AppServices())
        .modelContainer(PreviewData.container)
}
