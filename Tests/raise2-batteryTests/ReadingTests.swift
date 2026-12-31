import Testing

@testable import raise2_battery

struct HalfReportTests {
    @Test(arguments: [
        ("82", "0", Half(percent: 82, state: .discharging)),
        ("46", "1", Half(percent: 46, state: .charging)),
        ("0", "1", Half(percent: 0, state: .charging)),
        ("100", "2", Half(percent: 100, state: .full)),
        ("60", "3", Half(percent: 60, state: .error)),
    ])
    func readsABattery(level: String, status: String, half: Half) {
        #expect(HalfReport(level: level, status: status) == .battery(half))
    }

    @Test func ignoresTheLevelOfADisconnectedHalf() {
        #expect(HalfReport(level: "100", status: "4") == .disconnected)
    }

    @Test(arguments: [("", "0"), ("0", "0"), ("101", "0"), ("-1", "1"), ("82", ""), ("82", "255"), ("82", "0x1")])
    func rejectsImpossibleValues(level: String, status: String) {
        #expect(HalfReport(level: level, status: status) == .unknown)
    }

    @Test func doubtsASuddenFullBattery() {
        let full = HalfReport(level: "100", status: "0")
        #expect(full.isDoubtful(after: Half(percent: 80, state: .discharging)))
        #expect(full.isDoubtful(after: nil))
        #expect(!full.isDoubtful(after: Half(percent: 100, state: .full)))
        #expect(HalfReport(level: "100", status: "1").isDoubtful(after: Half(percent: 46, state: .charging)))
        #expect(!HalfReport(level: "99", status: "0").isDoubtful(after: nil))
    }

    @Test func keepsTheLastValueOnlyWhenTheReportSaysNothing() {
        let last = Half(percent: 80, state: .discharging)
        #expect(HalfReport.unknown.half(after: last) == last)
        #expect(HalfReport.disconnected.half(after: last) == nil)
    }
}

struct ReadingTests {
    @Test func isLowWhenEitherHalfRunsLow() {
        let good = Half(percent: 34, state: .discharging)
        #expect(Reading.halves(left: good, right: Half(percent: 15, state: .discharging)).isLow)
        #expect(!Reading.halves(left: good, right: Half(percent: 15, state: .charging)).isLow)
        #expect(!Reading.halves(left: good, right: nil).isLow)
        #expect(Reading.lowest(15).isLow)
        #expect(!Reading.lowest(16).isLow)
    }
}
