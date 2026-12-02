import XCTest
@testable import MicGainCore

final class FailurePolicyTests: XCTestCase {
    func testHealthyRunClearsTheBudget() {
        XCTAssertEqual(FailurePolicy.nextFailures(current: 2, elapsed: 6, exitedCleanly: false), 0)
        XCTAssertEqual(FailurePolicy.nextFailures(current: 2, elapsed: 5, exitedCleanly: false), 0)
    }

    func testFastCrashCounts() {
        XCTAssertEqual(FailurePolicy.nextFailures(current: 0, elapsed: 1, exitedCleanly: false), 1)
        XCTAssertEqual(FailurePolicy.nextFailures(current: 1, elapsed: 0.2, exitedCleanly: false), 2)
    }

    func testFastCleanExitDoesNotCount() {
        XCTAssertEqual(FailurePolicy.nextFailures(current: 1, elapsed: 1, exitedCleanly: true), 1)
    }

    func testGivesUpAtTheLimit() {
        XCTAssertFalse(FailurePolicy.shouldGiveUp(2))
        XCTAssertTrue(FailurePolicy.shouldGiveUp(3))
        XCTAssertTrue(FailurePolicy.shouldGiveUp(4))
    }

    func testLifetimeDropsNeverExhaustTheBudget() {
        // Three separate healthy sessions, each ending badly, must keep retrying.
        var failures = 0
        for _ in 0..<3 {
            failures = FailurePolicy.nextFailures(current: failures, elapsed: 60, exitedCleanly: false)
            XCTAssertFalse(FailurePolicy.shouldGiveUp(failures))
        }
    }
}
