import Foundation
import Testing
@testable import Forge

struct CardioMetricsTests {
    @Test func paceIsSecondsPerKilometer() {
        let activity = CardioActivity(kind: .run, durationSeconds: 1560, distanceMeters: 5000)
        #expect(abs(activity.paceSecondsPerKm - 312) < 0.0001)
    }

    @Test func paceWithoutDistanceIsZero() {
        let activity = CardioActivity(kind: .walk, durationSeconds: 600, distanceMeters: 0)
        #expect(activity.paceSecondsPerKm == 0)
    }

    @Test func speedInKilometersPerHour() {
        let activity = CardioActivity(kind: .cycle, durationSeconds: 1800, distanceMeters: 5000)
        #expect(abs(activity.speedKmh - 10) < 0.0001)
    }

    @Test func routeRoundTripsThroughStorage() throws {
        let start = Date(timeIntervalSince1970: 1_700_000_000)
        let points = [
            RoutePoint(latitude: 40.4153, longitude: -3.6844, altitude: 650, timestamp: start),
            RoutePoint(latitude: 40.4160, longitude: -3.6850, altitude: 652.5, timestamp: start.addingTimeInterval(10)),
        ]

        let activity = CardioActivity(kind: .run, startedAt: start)
        try activity.setRoute(points)

        #expect(activity.routeData != nil)
        #expect(activity.route == points)
    }

    @Test func emptyRouteClearsStorage() throws {
        let activity = CardioActivity(kind: .hike)
        try activity.setRoute([])

        #expect(activity.routeData == nil)
        #expect(activity.route.isEmpty)
    }
}
