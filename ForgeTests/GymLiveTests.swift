import Foundation
import SwiftData
import Testing
@testable import Forge

/// Registra lo que el controlador pediría a iOS, sin tocar notificaciones reales.
@MainActor
private final class FakeNotifications: RestNotificationScheduling {
    private(set) var scheduledDate: Date?
    private(set) var scheduledBody: String?
    private(set) var cancelCount = 0

    func requestAuthorizationIfNeeded() async {}

    func scheduleRestEnd(at date: Date, body: String) {
        scheduledDate = date
        scheduledBody = body
    }

    func cancelRestEnd() {
        scheduledDate = nil
        scheduledBody = nil
        cancelCount += 1
    }
}

/// Guarda el último estado que se publicaría en la Live Activity.
@MainActor
private final class FakeActivity: WorkoutActivityManaging {
    private(set) var lastState: WorkoutActivityAttributes.ContentState?
    private(set) var endCount = 0

    func attach(startedAt: Date) -> WorkoutActivityAttributes.ContentState? { nil }

    func show(workoutName: String, startedAt: Date, state: WorkoutActivityAttributes.ContentState) throws {
        lastState = state
    }

    func end() { endCount += 1 }

    func endAll() { endCount += 1 }
    func waitForPendingUpdates() async {}
}

@MainActor
@Suite(.serialized)
struct GymLiveTests {
    private func makeContainer() throws -> ModelContainer {
        try AppContainer.makeModelContainer(inMemory: true)
    }

    /// Sesión abierta con ejercicios y series. Cada ejercicio: nombre y lista de series (completada, peso, reps).
    private func openSession(
        _ context: ModelContext,
        exercises: [(String, [(Bool, Double, Int)])]
    ) -> WorkoutSession {
        let session = WorkoutSession(name: "Empuje")
        context.insert(session)
        for (index, item) in exercises.enumerated() {
            let exercise = Exercise(name: item.0)
            context.insert(exercise)
            let entry = WorkoutExercise(order: index, exercise: exercise, session: session)
            context.insert(entry)
            for (setIndex, values) in item.1.enumerated() {
                context.insert(WorkoutSet(
                    order: setIndex,
                    weightKg: values.1,
                    reps: values.2,
                    isCompleted: values.0,
                    workoutExercise: entry
                ))
            }
        }
        return session
    }

    /// Sesión terminada de hace unos días con un único ejercicio, para usar como "vez anterior".
    private func finishedHistory(_ context: ModelContext, exercise: Exercise, sets: [(Double, Int)]) {
        let start = Date.now.addingTimeInterval(-3 * 86_400)
        let session = WorkoutSession(name: "Anterior", startedAt: start, endedAt: start.addingTimeInterval(3600))
        context.insert(session)
        let entry = WorkoutExercise(order: 0, exercise: exercise, session: session)
        context.insert(entry)
        for (index, values) in sets.enumerated() {
            context.insert(WorkoutSet(order: index, weightKg: values.0, reps: values.1, isCompleted: true, workoutExercise: entry))
        }
    }

    private func makeController(_ context: ModelContext) -> (WorkoutLiveController, FakeNotifications, FakeActivity) {
        let notifications = FakeNotifications()
        let activity = FakeActivity()
        let controller = WorkoutLiveController(notifications: notifications, activity: activity)
        controller.configure(context: context)
        return (controller, notifications, activity)
    }

    // MARK: Serie actual

    @Test func currentPlacementSkipsCompletedSets() throws {
        let context = ModelContext(try makeContainer())
        let session = openSession(context, exercises: [
            ("Press de banca", [(true, 80, 8), (true, 80, 8), (false, 0, 0), (false, 0, 0)]),
        ])
        let placement = try #require(WorkoutLiveMath.currentPlacement(in: session))
        #expect(placement.indexInExercise == 2)
        #expect(WorkoutLiveMath.setPositionText(number: placement.indexInExercise + 1, total: placement.setCount) == "Serie 3 de 4")
    }

    @Test func currentPlacementMovesToNextExercise() throws {
        let context = ModelContext(try makeContainer())
        let session = openSession(context, exercises: [
            ("Press de banca", [(true, 80, 8), (true, 80, 8)]),
            ("Aperturas", [(false, 12, 12)]),
        ])
        let placement = try #require(WorkoutLiveMath.currentPlacement(in: session))
        #expect(placement.entry.exercise?.name == "Aperturas")
        #expect(placement.indexInExercise == 0)
    }

    @Test func currentPlacementIsNilWhenEverythingIsDone() throws {
        let context = ModelContext(try makeContainer())
        let session = openSession(context, exercises: [("Sentadilla", [(true, 100, 5), (true, 100, 5)])])
        #expect(WorkoutLiveMath.currentPlacement(in: session) == nil)

        let state = WorkoutLiveMath.contentState(session: session, history: [], restEndsAt: nil, restTotalSeconds: 0)
        #expect(state.isFinishedAllSets)
        #expect(state.nextUpLabel == nil)
        #expect(state.completedSets == 2)
        #expect(state.totalSets == 2)
    }

    // MARK: Objetivo y textos

    @Test func targetUsesTheSetValuesWhenPresent() {
        let set = WorkoutSet(order: 0, weightKg: 100, reps: 5)
        let previous = WorkoutSet(order: 0, weightKg: 60, reps: 10)
        let target = WorkoutLiveMath.target(for: set, previous: previous)
        #expect(target == WorkoutLiveMath.Target(weightKg: 100, reps: 5))
        #expect(WorkoutLiveMath.targetLabel(target) == "100 kg × 5")
    }

    @Test func targetFallsBackToPreviousWhenEmpty() {
        let set = WorkoutSet(order: 0, weightKg: 0, reps: 0)
        let previous = WorkoutSet(order: 0, weightKg: 80, reps: 8)
        let target = WorkoutLiveMath.target(for: set, previous: previous)
        #expect(WorkoutLiveMath.targetLabel(target) == "80 kg × 8")
    }

    @Test func targetLabelHandlesMissingValues() {
        #expect(WorkoutLiveMath.targetLabel(.init(weightKg: 0, reps: 0)) == "Sin objetivo")
        #expect(WorkoutLiveMath.targetLabel(.init(weightKg: 0, reps: 12)) == "12 reps")
    }

    @Test func nextUpLabelJoinsExercisePositionAndTarget() {
        let text = WorkoutLiveMath.nextUpLabel(
            exerciseName: "Press de banca",
            positionText: WorkoutLiveMath.setPositionText(number: 3, total: 4),
            targetLabel: "80 kg × 8"
        )
        #expect(text == "Press de banca · Serie 3 de 4 · 80 kg × 8")
    }

    @Test func contentStateDescribesTheCurrentSet() throws {
        let context = ModelContext(try makeContainer())
        let session = openSession(context, exercises: [
            ("Press de banca", [(true, 80, 8), (false, 80, 8), (false, 80, 8), (false, 80, 8)]),
        ])
        let state = WorkoutLiveMath.contentState(session: session, history: [], restEndsAt: nil, restTotalSeconds: 0)
        #expect(state.exerciseName == "Press de banca")
        #expect(state.setLabel == "Serie 2 de 4")
        #expect(state.targetLabel == "80 kg × 8")
        #expect(state.nextUpLabel == "Press de banca · Serie 2 de 4 · 80 kg × 8")
        #expect(state.completedSets == 1)
        #expect(state.totalSets == 4)
        #expect(!state.isFinishedAllSets)
    }

    // MARK: Controlador

    @Test func completeCurrentSetFillsFromPreviousAndStartsRest() throws {
        let context = ModelContext(try makeContainer())
        let bench = Exercise(name: "Press de banca")
        context.insert(bench)
        finishedHistory(context, exercise: bench, sets: [(60, 10), (60, 10)])

        let session = openSession(context, exercises: [])
        let entry = WorkoutExercise(order: 0, exercise: bench, session: session)
        context.insert(entry)
        context.insert(WorkoutSet(order: 0, weightKg: 0, reps: 0, workoutExercise: entry))
        context.insert(WorkoutSet(order: 1, weightKg: 0, reps: 0, workoutExercise: entry))

        let (controller, notifications, activity) = makeController(context)
        controller.begin(session)
        controller.completeCurrentSet()

        let first = try #require(entry.sortedSets.first)
        #expect(first.isCompleted)
        #expect(first.weightKg == 60)
        #expect(first.reps == 10)
        #expect(!entry.sortedSets[1].isCompleted)

        #expect(controller.rest.isRunning)
        #expect(controller.rest.totalSeconds == WorkoutLiveMath.defaultRestSeconds)
        #expect(notifications.scheduledBody == "Press de banca · Serie 2 de 2 · 60 kg × 10")
        #expect(activity.lastState?.completedSets == 1)
        #expect(activity.lastState?.setLabel == "Serie 2 de 2")

        controller.skipRest()
        #expect(!controller.rest.isRunning)
        #expect(notifications.scheduledDate == nil)
    }

    @Test func bridgeFromLiveActivityCompletesTheCurrentSet() async throws {
        let context = ModelContext(try makeContainer())
        let session = openSession(context, exercises: [
            ("Remo", [(true, 50, 10), (false, 50, 10)]),
        ])
        let (controller, _, _) = makeController(context)
        controller.begin(session)

        await LiveActivityActions.send(.completeCurrentSet)

        let sets = session.sortedExercises.flatMap(\.sets).sorted { $0.order < $1.order }
        let allDone = sets.allSatisfy { $0.isCompleted }
        #expect(allDone)
        #expect(controller.rest.isRunning)
        controller.endWorkout()
    }

    @Test func toggleCompletionStartsRestOnlyWhenCompleting() throws {
        let context = ModelContext(try makeContainer())
        let session = openSession(context, exercises: [("Curl", [(false, 12, 10)])])
        let (controller, _, _) = makeController(context)
        controller.begin(session)

        let set = try #require(session.sortedExercises.first?.sortedSets.first)
        controller.toggleCompletion(of: set, restSeconds: 60)
        #expect(set.isCompleted)
        #expect(controller.rest.totalSeconds == 60)

        controller.skipRest()
        controller.toggleCompletion(of: set, restSeconds: 60)
        #expect(!set.isCompleted)
        #expect(!controller.rest.isRunning)
        controller.endWorkout()
    }

    @Test func endWorkoutClearsSessionRestAndActivity() throws {
        let context = ModelContext(try makeContainer())
        let session = openSession(context, exercises: [("Curl", [(false, 12, 10)])])
        let (controller, notifications, activity) = makeController(context)
        controller.begin(session)
        controller.completeCurrentSet()

        controller.endWorkout()
        #expect(controller.session == nil)
        #expect(!controller.rest.isRunning)
        #expect(notifications.scheduledDate == nil)
        #expect(activity.endCount == 1)
    }
}
