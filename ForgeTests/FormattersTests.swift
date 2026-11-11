import Foundation
import Testing
@testable import Forge

struct FormattersTests {
    private let spanish = Locale(identifier: "es_ES")

    @Test func weightUsesDecimalComma() {
        #expect(Fmt.weight(82.5, locale: spanish) == "82,5 kg")
    }

    @Test func weightWithoutDecimalsOmitsThem() {
        #expect(Fmt.weight(80, locale: spanish) == "80 kg")
    }

    @Test func distanceInKilometers() {
        #expect(Fmt.distance(5230, locale: spanish) == "5,23 km")
    }

    @Test func distanceUnderOneKilometerInMeters() {
        #expect(Fmt.distance(850, locale: spanish) == "850 m")
    }

    @Test func durationUnderAnHour() {
        #expect(Fmt.duration(32 * 60 + 10) == "32:10")
    }

    @Test func durationOverAnHour() {
        #expect(Fmt.duration(3600 + 2 * 60 + 45) == "1:02:45")
    }

    @Test func paceFormatsMinutesAndSeconds() {
        #expect(Fmt.pace(312) == "5:12 /km")
    }

    @Test func paceWithoutValueShowsDash() {
        #expect(Fmt.pace(0) == "—")
    }

    @Test func gramsUseDecimalComma() {
        #expect(Fmt.grams(82.5, locale: spanish) == "82,5 g")
        #expect(Fmt.grams(150, locale: spanish) == "150 g")
    }
}
