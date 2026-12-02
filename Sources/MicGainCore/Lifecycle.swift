import Foundation

/// Decides what to do when the ffmpeg child exits. Kept pure so the retry
/// policy is testable without a process.
public enum Lifecycle {
    public enum Step: Equatable {
        case idle
        case retry(after: TimeInterval)
        case giveUp
    }

    public struct Outcome: Equatable {
        public let failures: Int
        public let step: Step
    }

    public static let retryDelay: TimeInterval = 1.5

    public static func afterExit(currentFailures: Int,
                                 elapsed: TimeInterval,
                                 exitedCleanly: Bool,
                                 stopping: Bool) -> Outcome {
        if stopping {
            return Outcome(failures: currentFailures, step: .idle)
        }
        let failures = FailurePolicy.nextFailures(
            current: currentFailures,
            elapsed: elapsed,
            exitedCleanly: exitedCleanly)
        if FailurePolicy.shouldGiveUp(failures) {
            return Outcome(failures: failures, step: .giveUp)
        }
        return Outcome(failures: failures, step: .retry(after: retryDelay))
    }
}
