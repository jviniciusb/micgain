import Foundation

/// Decides when the app stops retrying. A run that stayed up counts as healthy
/// and clears the budget; only fast deaths accumulate.
public enum FailurePolicy {
    public static let limit = 3
    public static let healthyRun: TimeInterval = 5

    public static func nextFailures(current: Int, elapsed: TimeInterval, exitedCleanly: Bool) -> Int {
        if elapsed >= healthyRun { return 0 }
        return exitedCleanly ? current : current + 1
    }

    public static func shouldGiveUp(_ failures: Int) -> Bool {
        failures >= limit
    }
}
