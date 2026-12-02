import Foundation
import Darwin

private(set) nonisolated(unsafe) var childPID: pid_t = 0

func trackChild(_ pid: pid_t) { childPID = pid }

func killChild() {
    if childPID > 0 { kill(childPID, SIGTERM); childPID = 0 }
}

/// A killed or crashed app must not leave ffmpeg holding the microphone.
func installCleanup() {
    atexit { killChild() }
    for sig in [SIGTERM, SIGINT, SIGHUP] {
        signal(sig) { _ in killChild(); _exit(0) }
    }
}
