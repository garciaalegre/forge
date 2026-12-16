import Foundation
import Testing
@testable import Forge

struct SleepMathTests {
    /// Calendario fijo (UTC, lunes primero) para resultados deterministas.
    private static let calendar: Calendar = {
        var calendar = Calendar(identifier: .gregorian)
        calendar.timeZone = TimeZone(identifier: "UTC")!
        calendar.firstWeekday = 2
        return calendar
    }()

    /// Hora en diciembre de 2026.
    private func at(_ day: Int, _ hour: Int, _ minute: Int = 0) -> Date {
        Self.calendar.date(from: DateComponents(year: 2026, month: 12, day: day, hour: hour, minute: minute))!
    }

    /// Noche entre dos horas.
    private func night(_ bed: Date, _ wake: Date, quality: Int = 0) -> SleepSession {
        SleepSession(bedtime: bed, wakeTime: wake, quality: quality)
    }

    // MARK: Duración y noche

    @Test func durationCrossesMidnight() {
        let seconds = SleepMath.duration(bedtime: at(15, 23, 40), wakeTime: at(16, 7, 15))
        #expect(seconds == 7 * 3600 + 35 * 60)
    }

    @Test func negativeDurationIsZero() {
        #expect(SleepMath.duration(bedtime: at(16, 7), wakeTime: at(15, 23)) == 0)
    }

    @Test func nightBelongsToWakeDay() {
        let day = SleepMath.nightDay(wakeTime: at(16, 7, 15), calendar: Self.calendar)
        #expect(day == at(16, 0, 0))
    }

    @Test func minuteOfDayHandlesMidnightSides() {
        #expect(SleepMath.minuteOfDay(at(15, 23, 30), calendar: Self.calendar) == 1410)
        #expect(SleepMath.minuteOfDay(at(16, 0, 30), calendar: Self.calendar) == 30)
    }

    @Test func formatsDurationAndClock() {
        #expect(SleepFormat.duration(7 * 3600 + 35 * 60) == "7 h 35 min")
        #expect(SleepFormat.duration(12 * 60) == "0 h 12 min")
        #expect(SleepFormat.clock(minuteOfDay: 10) == "00:10")
        #expect(SleepFormat.stars(4) == "★★★★☆")
    }

    // MARK: Media circular y regularidad

    @Test func circularMeanAroundMidnightIsMidnight() {
        #expect(SleepMath.circularMeanMinute([1410, 30]) == 0)
        #expect(SleepMath.circularMeanMinute([1380, 60]) == 0)
    }

    @Test func circularMeanInsideTheDay() {
        #expect(SleepMath.circularMeanMinute([60, 120]) == 90)
    }

    @Test func circularMeanIsNilWhenUndefinedOrEmpty() {
        #expect(SleepMath.circularMeanMinute([]) == nil)
        #expect(SleepMath.circularMeanMinute([0, 720]) == nil)
    }

    @Test func spreadMeasuresBedtimeVariation() throws {
        #expect(try #require(SleepMath.circularSpreadMinutes([600, 600, 600])) == 0)
        let spread = try #require(SleepMath.circularSpreadMinutes([1410, 30]))
        #expect(abs(spread - 30) < 0.5)
    }

    @Test func averageBedtimeUsesCircularMean() throws {
        let nights = [
            night(at(15, 23, 30), at(16, 7)),
            night(at(16, 0, 30), at(16, 8)),
        ]
        #expect(try #require(SleepMath.averageBedtimeMinute(nights, calendar: Self.calendar)) == 0)
    }

    // MARK: Objetivo, deuda y racha

    @Test func goalAllowsTenMinutesOfMargin() {
        #expect(SleepMath.meetsGoal(duration: 7 * 3600 + 50 * 60, goalHours: 8))
        #expect(!SleepMath.meetsGoal(duration: 7 * 3600 + 40 * 60, goalHours: 8))
    }

    @Test func recentNightsKeepsOnlyTheWindow() {
        let sessions = [
            night(at(14, 23), at(15, 7)),
            night(at(15, 23), at(16, 7)),
            night(at(16, 23), at(17, 7)),
        ]
        let recent = SleepMath.recentNights(sessions, days: 2, endingOn: at(16, 12), calendar: Self.calendar)
        #expect(recent.count == 2)
    }

    @Test func debtCountsOnlyTheLastSevenDays() {
        let sessions = [
            night(at(14, 23), at(15, 7)), // 8 h
            night(at(15, 1), at(15, 7)),  // 6 h: deuda de 2 h
            night(at(1, 1), at(1, 9)),    // fuera de la ventana
        ]
        let debt = SleepMath.debtSeconds(sessions, goalHours: 8, today: at(16, 12), calendar: Self.calendar)
        #expect(debt == 2 * 3600)
    }

    @Test func surplusIsNegativeDebt() {
        let sessions = [night(at(15, 21), at(16, 7))] // 10 h
        let debt = SleepMath.debtSeconds(sessions, goalHours: 8, today: at(16, 12), calendar: Self.calendar)
        #expect(debt == -2 * 3600)
    }

    @Test func goalStreakCountsConsecutiveNights() {
        var sessions: [SleepSession] = []
        for day in 10...16 {
            sessions.append(night(at(day - 1, 23), at(day, 7))) // 8 h
        }
        #expect(SleepMath.goalStreak(sessions, goalHours: 8, calendar: Self.calendar) == 7)
    }

    @Test func goalStreakBreaksOnShortNightOrMissingDay() {
        var sessions: [SleepSession] = []
        for day in 10...16 where day != 13 {
            sessions.append(night(at(day - 1, 23), at(day, 7)))
        }
        // La noche del 13 falta: la racha desde el 16 cuenta 14, 15 y 16.
        #expect(SleepMath.goalStreak(sessions, goalHours: 8, calendar: Self.calendar) == 3)
        let short = night(at(16, 2), at(16, 7))
        #expect(SleepMath.goalStreak([short], goalHours: 8, calendar: Self.calendar) == 0)
    }

    @Test func weekAverageUsesTheWeekOfTheDate() throws {
        // 14 dic 2026 es lunes.
        let sessions = [
            night(at(14, 23), at(15, 7)),  // 8 h
            night(at(15, 23), at(16, 6)),  // 7 h
            night(at(21, 23), at(22, 7)),  // semana siguiente
        ]
        let average = try #require(SleepMath.weekAverageDuration(sessions, around: at(16, 12), calendar: Self.calendar))
        #expect(average == 7.5 * 3600)
    }

    // MARK: Solapes

    @Test func overlapDetectsSharedTime() {
        let sessions = [night(at(15, 23), at(16, 7))]
        #expect(SleepMath.conflicts(bedtime: at(16, 1), wakeTime: at(16, 9), in: sessions))
        #expect(!SleepMath.conflicts(bedtime: at(16, 7), wakeTime: at(16, 9), in: sessions))
    }

    @Test func editingTheSameNightIsNotAConflict() {
        let existing = night(at(15, 23), at(16, 7))
        #expect(!SleepMath.conflicts(bedtime: at(15, 23), wakeTime: at(16, 7), in: [existing], excluding: existing.id))
    }

    // MARK: Agrupación de muestras de Salud

    private func sample(_ id: String, _ start: Date, _ end: Date, _ stage: HealthSleepSample.Stage = .asleep) -> HealthSleepSample {
        HealthSleepSample(id: id, start: start, end: end, stage: stage)
    }

    @Test func samplesWithSmallGapsFormOneNightAcrossMidnight() throws {
        let nights = SleepHealthGrouping.nights(from: [
            sample("a", at(15, 23), at(16, 1)),
            sample("b", at(16, 1, 20), at(16, 7)),
        ])
        let night = try #require(nights.first)
        #expect(nights.count == 1)
        #expect(night.id == "a")
        #expect(night.bedtime == at(15, 23))
        #expect(night.wakeTime == at(16, 7))
        #expect(night.awakenings == 1)
    }

    @Test func shortGapIsNotAnAwakening() throws {
        let nights = SleepHealthGrouping.nights(from: [
            sample("a", at(15, 23), at(16, 2)),
            sample("b", at(16, 2, 3), at(16, 7)),
        ])
        #expect(try #require(nights.first).awakenings == 0)
    }

    @Test func gapOfAnHourOrMoreSplitsNights() {
        let nights = SleepHealthGrouping.nights(from: [
            sample("a", at(15, 23), at(16, 1)),
            sample("b", at(16, 2, 30), at(16, 7)),
        ])
        #expect(nights.count == 2)
    }

    @Test func inBedIsUsedOnlyWhenThereIsNoSleep() {
        let inBedOnly = SleepHealthGrouping.nights(from: [
            sample("bed", at(15, 23), at(16, 7), .inBed),
        ])
        #expect(inBedOnly.count == 1)

        let overlapped = SleepHealthGrouping.nights(from: [
            sample("sleep", at(15, 23, 30), at(16, 7), .asleep),
            sample("bed", at(15, 23), at(16, 7, 30), .inBed),
        ])
        #expect(overlapped.count == 1)
        #expect(overlapped.first?.id == "sleep")
    }

    @Test func importSkipsKnownAndOverlappingNights() {
        let nights = [
            HealthSleepNight(id: "known", bedtime: at(10, 23), wakeTime: at(11, 7), awakenings: 0),
            HealthSleepNight(id: "manual", bedtime: at(15, 23), wakeTime: at(16, 7), awakenings: 0),
            HealthSleepNight(id: "new", bedtime: at(17, 23), wakeTime: at(18, 7), awakenings: 0),
        ]
        let importable = SleepHealthGrouping.importable(
            nights,
            existingHealthIDs: ["known"],
            existing: [(bedtime: at(15, 22), wakeTime: at(16, 6))]
        )
        #expect(importable.map(\.id) == ["new"])
    }
}
