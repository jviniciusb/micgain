import XCTest
@testable import MicGainCore

/// Exercises the real CoreAudio enumeration. Structural assertions only, so it
/// holds on any Mac regardless of which devices are plugged in.
final class AudioDevicesIntegrationTests: XCTestCase {
    func testEnumeratesAtLeastOneDeviceWithIdentity() throws {
        let devices = AudioDevices.all()
        try XCTSkipIf(devices.isEmpty, "no audio devices on this machine")
        XCTAssertTrue(devices.allSatisfy { !$0.name.isEmpty })
        XCTAssertTrue(devices.allSatisfy { !$0.uid.isEmpty })
    }

    func testSelectableIsASubsetOfTheRealDeviceList() throws {
        let devices = AudioDevices.all()
        try XCTSkipIf(devices.isEmpty, "no audio devices on this machine")
        let selectable = AudioDevices.selectable(from: devices)
        XCTAssertTrue(selectable.allSatisfy { devices.contains($0) })
        XCTAssertTrue(selectable.allSatisfy { $0.inputs > 0 })
        XCTAssertTrue(selectable.allSatisfy { !$0.name.contains("BlackHole") })
    }
}
