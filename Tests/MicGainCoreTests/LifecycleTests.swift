import XCTest
@testable import MicGainCore

final class LifecycleTests: XCTestCase {
    func testStoppingGoesIdleAndKeepsTheBudget() {
        let outcome = Lifecycle.afterExit(currentFailures: 2, elapsed: 1, exitedCleanly: false, stopping: true)
        XCTAssertEqual(outcome, Lifecycle.Outcome(failures: 2, step: .idle))
    }

    func testHealthyRunRetriesWithoutCountingAFailure() {
        let outcome = Lifecycle.afterExit(currentFailures: 2, elapsed: 30, exitedCleanly: false, stopping: false)
        XCTAssertEqual(outcome.failures, 0)
        XCTAssertEqual(outcome.step, .retry(after: Lifecycle.retryDelay))
    }

    func testFastCrashCountsAndRetries() {
        let outcome = Lifecycle.afterExit(currentFailures: 0, elapsed: 1, exitedCleanly: false, stopping: false)
        XCTAssertEqual(outcome.failures, 1)
        XCTAssertEqual(outcome.step, .retry(after: Lifecycle.retryDelay))
    }

    func testThirdFastCrashGivesUp() {
        let outcome = Lifecycle.afterExit(currentFailures: 2, elapsed: 1, exitedCleanly: false, stopping: false)
        XCTAssertEqual(outcome.failures, 3)
        XCTAssertEqual(outcome.step, .giveUp)
    }

    func testFastCleanExitKeepsTheBudgetAndRetries() {
        let outcome = Lifecycle.afterExit(currentFailures: 1, elapsed: 1, exitedCleanly: true, stopping: false)
        XCTAssertEqual(outcome.failures, 1)
        XCTAssertEqual(outcome.step, .retry(after: Lifecycle.retryDelay))
    }
}
