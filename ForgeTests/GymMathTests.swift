import Foundation
import SwiftData
import Testing
@testable import Forge

struct GymMathTests {
    private let posix = Locale(identifier: "en_US_POSIX")

    private func makeContainer() throws -> ModelContainer {
        try AppContainer.makeModelContainer(inMemory: true)
    }

    private func daysAgo(_ days: Int) -> Date {
        Date.now.addingTimeInterval(-Double(days) * 86_400)
    }

    /// Crea una sesión terminada con un ejercicio y las series indicadas (peso, reps).
    private func finishedSession(
        _ context: ModelContext,
        daysAgo days: Int,
        exercise: Exercise,
        sets: [(Double, Int)]
    ) -> WorkoutSession {
        let start = daysAgo(days)
        let session = WorkoutSession(name: "Test", startedAt: start, endedAt: start.addingTimeInterval(3600))
        context.insert(session)
        let entry = WorkoutExercise(order: 0, exercise: exercise, session: session)
        context.insert(entry)
        for (index, values) in sets.enumerated() {
            context.insert(WorkoutSet(
                order: index,
                weightKg: values.0,
                reps: values.1,
                isCompleted: true,
                workoutExercise: entry
            ))
        }
        return session
    }

    @Test func parsesDecimalsWithCommaOrDot() {
        #expect(GymMath.parseNumber("82,5") == 82.5)
        #expect(GymMath.parseNumber("82.5") == 82.5)
        #expect(GymMath.parseNumber(" 80 ") == 80)
        #expect(GymMath.parseNumber("") == nil)
        #expect(GymMath.parseNumber("abc") == nil)
        #expect(GymMath.parseNumber("-1") == nil)
    }

    @Test func parsesReps() {
        #expect(GymMath.parseReps("10") == 10)
        #expect(GymMath.parseReps("x") == nil)
        #expect(GymMath.parseReps("-2") == nil)
    }

    @Test func formatsWithoutGrouping() {
        #expect(GymMath.formatNumber(82.5, locale: posix) == "82.5")
        #expect(GymMath.formatNumber(80, locale: posix) == "80")
        #expect(GymMath.formatNumber(1000, locale: posix) == "1000")
        #expect(GymMath.setLabel(weightKg: 100, reps: 5) == "100 kg × 5")
    }

    @Test func mapsWeekdaysWithMondayAsOne() throws {
        var calendar = Calendar(identifier: .gregorian)
        calendar.timeZone = TimeZone(identifier: "UTC") ?? .current
        // 9 de noviembre de 2026 es lunes; 15 de noviembre, domingo.
        let monday = try #require(DateComponents(calendar: calendar, year: 2026, month: 11, day: 9).date)
        let sunday = try #require(DateComponents(calendar: calendar, year: 2026, month: 11, day: 15).date)
        #expect(GymMath.weekday(of: monday, calendar: calendar) == 1)
        #expect(GymMath.weekday(of: sunday, calendar: calendar) == 7)
    }

    @Test func reordersAndReassignsOrder() {
        let items = ["a", "b", "c"]
        var assigned: [String: Int] = [:]
        GymMath.reorder(items, from: IndexSet(integer: 0), to: 3) { item, order in
            assigned[item] = order
        }
        #expect(assigned == ["b": 0, "c": 1, "a": 2])
    }

    @Test func previousSetUsesSameIndexFromLastFinishedSession() throws {
        let container = try makeContainer()
        let context = container.mainContext
        let exercise = Exercise(name: "Press de banca", muscle: .chest, equipment: .barbell)
        context.insert(exercise)

        let older = finishedSession(context, daysAgo: 3, exercise: exercise, sets: [(80, 8), (100, 5)])
        let recent = finishedSession(context, daysAgo: 1, exercise: exercise, sets: [(90, 6)])
        let current = WorkoutSession(name: "En curso", startedAt: .now)
        context.insert(current)
        let history = [older, recent, current]

        let first = GymMath.previousSet(for: exercise, index: 0, history: history, excluding: current)
        #expect(first?.weightKg == 90)
        #expect(first?.reps == 6)
        #expect(GymMath.previousSet(for: exercise, index: 1, history: history, excluding: current) == nil)
    }

    @Test func firstSessionDoesNotCreateRecords() throws {
        let container = try makeContainer()
        let context = container.mainContext
        let exercise = Exercise(name: "Sentadilla", muscle: .legs, equipment: .barbell)
        context.insert(exercise)
        let session = finishedSession(context, daysAgo: 0, exercise: exercise, sets: [(120, 5)])
        #expect(GymMath.records(in: session, history: [session]).isEmpty)
    }

    @Test func heavierSetCreatesWeightAndOneRepMaxRecords() throws {
        let container = try makeContainer()
        let context = container.mainContext
        let exercise = Exercise(name: "Press de banca", muscle: .chest, equipment: .barbell)
        context.insert(exercise)

        let previous = finishedSession(context, daysAgo: 2, exercise: exercise, sets: [(100, 5)])
        let current = finishedSession(context, daysAgo: 0, exercise: exercise, sets: [(110, 3), (60, 12)])
        let history = [previous, current]

        let records = GymMath.records(in: current, history: history)
        let weight = records.first { $0.kind == .weight }
        #expect(weight?.performance.weightKg == 110)
        #expect(weight?.title == "Press de banca: récord de peso")
        #expect(records.contains { $0.kind == .oneRepMax })
    }

    @Test func boundsAndSessionPointsAggregateWorkingSetsOnly() throws {
        let container = try makeContainer()
        let context = container.mainContext
        let exercise = Exercise(name: "Remo con barra", muscle: .back, equipment: .barbell)
        context.insert(exercise)

        let session = finishedSession(context, daysAgo: 1, exercise: exercise, sets: [(70, 8), (90, 6)])
        let warmup = WorkoutSet(order: 9, weightKg: 200, reps: 1, kind: .warmup, isCompleted: true)
        context.insert(warmup)
        warmup.workoutExercise = session.exercises.first

        let bests = GymMath.bests(for: exercise, history: [session])
        #expect(bests.heaviest?.weightKg == 90)
        #expect(bests.maxSessionVolumeKg == 70 * 8 + 90 * 6)

        let points = GymMath.points(for: exercise, history: [session])
        #expect(points.count == 1)
        #expect(points.first?.maxWeightKg == 90)
    }

    @Test func groupsSessionsByMonthNewestFirst() throws {
        let container = try makeContainer()
        let context = container.mainContext
        let exercise = Exercise(name: "Curl", muscle: .biceps, equipment: .dumbbell)
        context.insert(exercise)
        let recent = finishedSession(context, daysAgo: 1, exercise: exercise, sets: [(10, 10)])
        let older = finishedSession(context, daysAgo: 60, exercise: exercise, sets: [(10, 10)])
        let groups = GymMath.groupedByMonth([older, recent])
        #expect(groups.count == 2)
        #expect(groups.first?.sessions.first === recent)
    }

    @Test func filtersByTextMuscleAndEquipment() {
        let press = Exercise(name: "Press de banca", muscle: .chest, equipment: .barbell)
        let curl = Exercise(name: "Curl de bíceps", muscle: .biceps, equipment: .dumbbell)
        let all = [press, curl]
        #expect(GymMath.filterExercises(all, search: "press", muscle: nil, equipment: nil).count == 1)
        #expect(GymMath.filterExercises(all, search: "", muscle: .biceps, equipment: nil).first === curl)
        #expect(GymMath.filterExercises(all, search: "", muscle: nil, equipment: .barbell).first === press)
    }

    @Test func restTimerAdjustsAndSkips() {
        let timer = RestTimer()
        let now = Date.now
        timer.start(seconds: 90, now: now)
        #expect(timer.isRunning)
        #expect(abs(timer.remaining(at: now) - 90) < 0.001)
        timer.adjust(by: 15, now: now)
        #expect(abs(timer.remaining(at: now) - 105) < 0.001)
        timer.skip()
        #expect(!timer.isRunning)
    }
}
