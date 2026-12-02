import XCTest
@testable import MicGainCore

final class AudioDevicesTests: XCTestCase {
    func testKeepsOnlyInputDevices() {
        let devices = [
            TestDevices.make(1, "Microphone", inputs: 2),
            TestDevices.make(2, "Speakers", inputs: 0),
            TestDevices.make(3, "Virtual Output", inputs: 0),
        ]
        XCTAssertEqual(AudioDevices.selectable(from: devices).map(\.uid), ["uid-1"])
    }

    func testExcludesBlackHoleSoOutputCannotLoop() {
        let devices = [
            TestDevices.make(1, "Fosi Audio K7", inputs: 2),
            TestDevices.make(2, "BlackHole 2ch", inputs: 2),
            TestDevices.make(3, "BlackHole 16ch", inputs: 16),
        ]
        XCTAssertEqual(AudioDevices.selectable(from: devices).map(\.uid), ["uid-1"])
    }

    func testExcludesAnyNameMentioningTheExcludedWord() {
        let devices = [TestDevices.make(1, "BlackHole Mixer In", inputs: 2)]
        XCTAssertTrue(AudioDevices.selectable(from: devices).isEmpty)
    }

    func testEmptyInput() {
        XCTAssertTrue(AudioDevices.selectable(from: []).isEmpty)
    }
}
