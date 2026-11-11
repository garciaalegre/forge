import Foundation
import Testing
@testable import Forge

struct CardioFeatureMathTests {
    private let metersPerDegree = 2 * Double.pi * 6_371_000 / 360
    private let start = Date(timeIntervalSince1970: 1_700_000_000)

    /// Ruta recta hacia el norte, un punto cada `stepMeters`, separados `secondsPerStep`.
    private func straightRoute(meters: Double, stepMeters: Double = 100, secondsPerStep: Double = 30) -> [RoutePoint] {
        let steps = Int((meters / stepMeters).rounded())
        return (0...steps).map { index in
            RoutePoint(
                latitude: 40 + Double(index) * stepMeters / metersPerDegree,
                longitude: -3,
                altitude: 650,
                timestamp: start.addingTimeInterval(Double(index) * secondsPerStep)
            )
        }
    }

    private func utcCalendar() -> Calendar {
        var calendar = Calendar(identifier: .gregorian)
        calendar.timeZone = TimeZone(identifier: "UTC")!
        calendar.firstWeekday = 2
        return calendar
    }

    private func date(_ year: Int, _ month: Int, _ day: Int, _ hour: Int, calendar: Calendar) -> Date {
        calendar.date(from: DateComponents(year: year, month: month, day: day, hour: hour))!
    }

    // MARK: - Distancia y tramos

    @Test func haversineMatchesOneDegreeOfLatitude() {
        let a = RoutePoint(latitude: 40, longitude: -3, altitude: 0, timestamp: start)
        let b = RoutePoint(latitude: 41, longitude: -3, altitude: 0, timestamp: start)
        #expect(abs(CardioMath.distance(from: a, to: b) - metersPerDegree) < 1)
    }

    @Test func splitsAreKilometersPlusPartial() {
        let splits = CardioMath.splits(for: straightRoute(meters: 2500))

        #expect(splits.count == 3)
        #expect(splits.map(\.index) == [1, 2, 3])
        #expect(abs(splits[0].distanceMeters - 1000) < 1)
        #expect(abs(splits[0].durationSeconds - 300) < 0.5)
        #expect(abs(splits[0].paceSecondsPerKm - 300) < 0.5)
        #expect(abs(splits[2].distanceMeters - 500) < 1)
        #expect(abs(splits[2].durationSeconds - 150) < 0.5)
    }

    @Test func shortPartialSplitIsDropped() {
        // 1050 m: un kilómetro completo y 50 m, que no llegan al mínimo de 100 m.
        let splits = CardioMath.splits(for: straightRoute(meters: 1050, stepMeters: 50))
        #expect(splits.count == 1)
        #expect(splits[0].index == 1)
    }

    @Test func pauseGapsAreExcludedFromDistanceAndTime() {
        let a = RoutePoint(latitude: 40, longitude: -3, altitude: 650, timestamp: start)
        let b = RoutePoint(latitude: 40 + 100 / metersPerDegree, longitude: -3, altitude: 650, timestamp: start.addingTimeInterval(120))
        #expect(CardioMath.segments([a, b]).isEmpty)
        #expect(CardioMath.totalDistance([a, b]) == 0)
    }

    @Test func bestSegmentFindsContinuousBlock() throws {
        let route = straightRoute(meters: 2000)
        let best = try #require(CardioMath.bestSegmentSeconds(route, meters: 1000))
        #expect(abs(best - 300) < 0.5)
        #expect(CardioMath.bestSegmentSeconds(route, meters: 3000) == nil)
    }

    // MARK: - Series

    @Test func paceSeriesIsSmoothAndConstantOnSteadyRoute() {
        let series = CardioMath.paceSeries(straightRoute(meters: 2000))
        #expect(!series.isEmpty)
        #expect(series.allSatisfy { abs($0.paceSecondsPerKm - 300) < 0.5 })
    }

    @Test func elevationProfileRespectsMaximumPoints() {
        let profile = CardioMath.elevationProfile(straightRoute(meters: 10_000), maxPoints: 20)
        #expect(!profile.isEmpty)
        #expect(profile.count <= 20)
        #expect(profile.allSatisfy { abs($0.altitude - 650) < 0.001 })
    }

    @Test func simplifyKeepsEndsAndLimitsCount() throws {
        let route = straightRoute(meters: 49_900, stepMeters: 100)
        let simplified = CardioMath.simplify(route, maxCount: 100)
        #expect(simplified.count == 100)
        #expect(simplified.first == route.first)
        #expect(simplified.last == route.last)
    }

    @Test func boundsCoverAllPoints() throws {
        let route = straightRoute(meters: 1000)
        let bounds = try #require(CardioMath.bounds(route))
        #expect(bounds.minLatitude == route.first?.latitude)
        #expect(bounds.maxLatitude == route.last?.latitude)
        #expect(CardioMath.bounds([]) == nil)
    }

    // MARK: - Calorías, nombres y formato

    @Test func kcalUsesMetTimesWeightTimesHours() {
        #expect(abs(CardioMath.estimateKcal(kind: .run, durationSeconds: 3600, weightKg: 70) - 686) < 0.001)
        #expect(abs(CardioMath.estimateKcal(kind: .walk, durationSeconds: 1800, weightKg: 80) - 152) < 0.001)
    }

    @Test func kcalFallsBackToDefaultWeight() {
        let expected = CardioMath.estimateKcal(kind: .run, durationSeconds: 3600, weightKg: 70)
        #expect(CardioMath.estimateKcal(kind: .run, durationSeconds: 3600, weightKg: nil) == expected)
        #expect(CardioMath.estimateKcal(kind: .run, durationSeconds: 3600, weightKg: 0) == expected)
    }

    @Test func defaultNameUsesKindAndTimeOfDay() {
        let calendar = utcCalendar()
        #expect(CardioMath.defaultName(kind: .run, date: date(2026, 11, 11, 8, calendar: calendar), calendar: calendar) == "Carrera matutina")
        #expect(CardioMath.defaultName(kind: .hike, date: date(2026, 11, 11, 9, calendar: calendar), calendar: calendar) == "Senderismo matutino")
        #expect(CardioMath.defaultName(kind: .walk, date: date(2026, 11, 11, 13, calendar: calendar), calendar: calendar) == "Caminata de mediodía")
        #expect(CardioMath.defaultName(kind: .walk, date: date(2026, 11, 11, 18, calendar: calendar), calendar: calendar) == "Caminata vespertina")
        #expect(CardioMath.defaultName(kind: .cycle, date: date(2026, 11, 11, 23, calendar: calendar), calendar: calendar) == "Salida en bici nocturna")
    }

    @Test func paceFormatsMinutesAndSeconds() {
        #expect(CardioFormat.paceValue(312) == "5:12")
        #expect(CardioFormat.paceValue(0) == "—")
        #expect(CardioFormat.parse("5,5") == 5.5)
        #expect(CardioFormat.parse("") == nil)
        #expect(CardioFormat.averageTitle(for: .cycle) == "Velocidad media")
    }

    // MARK: - Agregados

    @Test func bucketsGroupByWeekAndKeepEmptyWeeks() {
        let calendar = utcCalendar()
        let now = date(2026, 11, 11, 12, calendar: calendar)
        let entries = [
            CardioEntry(id: UUID(), startedAt: now, kind: .run, distanceMeters: 5000, durationSeconds: 1500, kcal: 300),
            CardioEntry(id: UUID(), startedAt: date(2026, 11, 8, 12, calendar: calendar), kind: .walk, distanceMeters: 3000, durationSeconds: 2000, kcal: 100),
        ]

        let weeks = CardioStats.buckets(entries, unit: .weekOfYear, count: 8, now: now, calendar: calendar)
        #expect(weeks.count == 8)
        #expect(weeks.last?.totals.distanceMeters == 5000)
        #expect(weeks[6].totals.distanceMeters == 3000)
        #expect(weeks[6].totals.count == 1)
        #expect(weeks[0].totals.count == 0)
    }

    @Test func dailyBucketsEndWithToday() {
        let calendar = utcCalendar()
        let now = date(2026, 11, 11, 12, calendar: calendar)
        let entries = [CardioEntry(id: UUID(), startedAt: now, kind: .run, distanceMeters: 4000, durationSeconds: 1200, kcal: 200)]
        let days = CardioStats.buckets(entries, unit: .day, count: 7, now: now, calendar: calendar)
        #expect(days.count == 7)
        #expect(days.last?.totals.distanceMeters == 4000)
    }

    @Test func totalsSumEntries() {
        let entries = [
            CardioEntry(id: UUID(), startedAt: start, kind: .run, distanceMeters: 1000, durationSeconds: 300, kcal: 100),
            CardioEntry(id: UUID(), startedAt: start, kind: .cycle, distanceMeters: 2000, durationSeconds: 400, kcal: 50),
        ]
        let totals = CardioStats.totals(entries)
        #expect(totals.count == 2)
        #expect(totals.distanceMeters == 3000)
        #expect(totals.durationSeconds == 700)
        #expect(totals.kcal == 150)
    }

    // MARK: - Logros y récords

    @Test func newRecordsComparesAgainstHistory() {
        let history = [CardioEntry(id: UUID(), startedAt: start, kind: .run, distanceMeters: 3000, durationSeconds: 990, kcal: 0)]
        let candidate = CardioEntry(id: UUID(), startedAt: start, kind: .run, distanceMeters: 5000, durationSeconds: 1500, kcal: 0)

        let events = CardioStats.newRecords(candidate, history: history)
        #expect(events.contains(.longestRun(meters: 5000)))
        #expect(events.contains(.fastestPace(secondsPerKm: 300)))
    }

    @Test func newRecordsNeedsHistoryAndMinimumDistance() {
        let short = CardioEntry(id: UUID(), startedAt: start, kind: .run, distanceMeters: 800, durationSeconds: 200, kcal: 0)
        let longer = CardioEntry(id: UUID(), startedAt: start, kind: .run, distanceMeters: 10_000, durationSeconds: 3000, kcal: 0)

        #expect(CardioStats.newRecords(longer, history: []).isEmpty)
        #expect(CardioStats.newRecords(short, history: [longer]).isEmpty)
    }

    @Test func blockSecondsUseConsecutiveFullKilometers() {
        let splits = [
            CardioSplit(index: 1, distanceMeters: 1000, durationSeconds: 300, elevationGainMeters: 0),
            CardioSplit(index: 2, distanceMeters: 1000, durationSeconds: 280, elevationGainMeters: 0),
            CardioSplit(index: 3, distanceMeters: 1000, durationSeconds: 320, elevationGainMeters: 0),
            CardioSplit(index: 4, distanceMeters: 500, durationSeconds: 140, elevationGainMeters: 0),
        ]
        #expect(CardioStats.bestBlockSeconds(splits, kilometers: 1) == 280)
        #expect(CardioStats.bestBlockSeconds(splits, kilometers: 2) == 580)
        #expect(CardioStats.bestBlockSeconds(splits, kilometers: 5) == nil)
    }

    @Test func personalBestsPicksLongestFastestAndTimes() throws {
        let fast = CardioEntry(id: UUID(), startedAt: start, kind: .run, distanceMeters: 2500, durationSeconds: 750, kcal: 0)
        let slow = CardioEntry(id: UUID(), startedAt: start, kind: .walk, distanceMeters: 4000, durationSeconds: 2800, kcal: 0)
        let splits = CardioMath.splits(for: straightRoute(meters: 2500))

        let bests = CardioStats.personalBests([
            CardioRecordInput(entry: fast, splits: splits),
            CardioRecordInput(entry: slow, splits: []),
        ])

        #expect(bests.longest?.id == slow.id)
        #expect(bests.fastest?.id == fast.id)
        let oneKilometer = try #require(bests.bestTimes[1])
        #expect(abs(oneKilometer.seconds - 300) < 0.5)
        #expect(oneKilometer.activityID == fast.id)
        #expect(bests.bestTimes[5] == nil)
    }

    // MARK: - Borrador

    @Test func draftWarnsWhenShortOrWithoutDistance() {
        let short = CardioDraft(kind: .run, name: "Prueba", startedAt: start, durationSeconds: 5, distanceMeters: 0, elevationGainMeters: 0, kcal: 0)
        #expect(short.warnings.count == 2)

        let normal = CardioDraft(kind: .run, name: "Rodaje", startedAt: start, durationSeconds: 1500, distanceMeters: 4000, elevationGainMeters: 0, kcal: 300)
        #expect(normal.warnings.isEmpty)
    }

    @Test func routeSplitsAtGapsLongerThanThirtySeconds() {
        var points = straightRoute(meters: 300, secondsPerStep: 10)
        // Pausa: el siguiente punto llega 120 s después del anterior.
        for index in points.indices where index >= 2 {
            points[index].timestamp = points[index].timestamp.addingTimeInterval(110)
        }
        let segments = CardioMath.routeSegments(points)
        #expect(segments.count == 2)
        #expect(segments[0].count == 2)
        #expect(segments[1].count == points.count - 2)
    }

    @Test func routeWithoutPausesIsOneSegment() {
        let points = straightRoute(meters: 500, secondsPerStep: 30)
        // 30 s es el umbral: no se considera pausa.
        #expect(CardioMath.routeSegments(points).count == 1)
        #expect(CardioMath.routeSegments([]).isEmpty)
    }
}
