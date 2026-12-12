import Testing
@testable import KeepActive

@Suite("KeepActive Tests")
struct KeepActiveTests {
    @Test("ActivityInterval exposes expected raw values and labels")
    func activityIntervalLabelsAndRawValues() {
        #expect(ActivityInterval.allCases.count == 4)
        #expect(ActivityInterval.thirtySeconds.rawValue == 30)
        #expect(ActivityInterval.fortyFiveSeconds.rawValue == 45)
        #expect(ActivityInterval.oneMinute.rawValue == 60)
        #expect(ActivityInterval.twoMinutes.rawValue == 120)

        #expect(ActivityInterval.thirtySeconds.label == "30 seg")
        #expect(ActivityInterval.twoMinutes.label == "120 seg")
    }

    @Test("ActivityInterval initializes from raw values")
    func activityIntervalInitFromRawValue() {
        #expect(ActivityInterval(rawValue: 45) == .fortyFiveSeconds)
        #expect(ActivityInterval(rawValue: 999) == nil)
    }
}
