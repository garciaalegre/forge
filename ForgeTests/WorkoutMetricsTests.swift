import Foundation
import Testing
@testable import Forge

struct WorkoutMetricsTests {
    @Test func epleyEstimatedOneRepMax() {
        let set = WorkoutSet(weightKg: 100, reps: 5)
        #expect(abs(set.estimatedOneRepMax - 100 * (1 + 5.0 / 30)) < 0.0001)
    }

    @Test func estimatedOneRepMaxWithoutRepsIsZero() {
        let set = WorkoutSet(weightKg: 100, reps: 0)
        #expect(set.estimatedOneRepMax == 0)
    }

    @Test func totalVolumeCountsOnlyCompletedSets() {
        let session = WorkoutSession(name: "Empuje")

        let bench = WorkoutExercise(order: 0, session: session)
        bench.sets = [
            WorkoutSet(order: 0, weightKg: 100, reps: 5, isCompleted: true, workoutExercise: bench),
            WorkoutSet(order: 1, weightKg: 80, reps: 8, isCompleted: true, workoutExercise: bench),
            WorkoutSet(order: 2, weightKg: 50, reps: 10, isCompleted: false, workoutExercise: bench),
        ]

        let rows = WorkoutExercise(order: 1, session: session)
        rows.sets = [
            WorkoutSet(order: 0, weightKg: 40, reps: 10, isCompleted: true, workoutExercise: rows),
        ]

        session.exercises = [bench, rows]

        // 100×5 + 80×8 + 40×10 = 500 + 640 + 400
        #expect(session.totalVolumeKg == 1540)
    }

    @Test func totalVolumeOfEmptySessionIsZero() {
        let session = WorkoutSession(name: "Vacío")
        #expect(session.totalVolumeKg == 0)
    }

    @Test func sessionFinishedState() {
        let start = Date(timeIntervalSince1970: 1_000_000)
        let open = WorkoutSession(name: "Abierta", startedAt: start)
        #expect(open.isFinished == false)

        let closed = WorkoutSession(name: "Cerrada", startedAt: start, endedAt: start.addingTimeInterval(3300))
        #expect(closed.isFinished)
        #expect(closed.duration == 3300)
    }
}
