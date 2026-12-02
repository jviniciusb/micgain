import XCTest
@testable import MicGainCore

final class InputSelectionTests: XCTestCase {
    func testExactUIDWins() {
        let devices = [
            TestDevices.make(1, "K7", uid: "uid-1"),
            TestDevices.make(2, "K7", uid: "uid-2"),
        ]
        XCTAssertEqual(InputSelection.resolve(savedUID: "uid-2", savedName: "K7", from: devices)?.uid, "uid-2")
    }

    func testExactUIDWinsEvenWhenTheNameChanged() {
        let devices = [TestDevices.make(1, "Renamed", uid: "uid-1")]
        XCTAssertEqual(InputSelection.resolve(savedUID: "uid-1", savedName: "Old Name", from: devices)?.uid, "uid-1")
    }

    func testFallsBackToAUniqueNameWhenTheUIDChanged() {
        let devices = [TestDevices.make(1, "Fosi Audio K7", uid: "AppleUSBAudioEngine:Fosi Audio K7:2121300:2,1")]
        let resolved = InputSelection.resolve(
            savedUID: "AppleUSBAudioEngine:Fosi Audio K7:100000:2,1",
            savedName: "Fosi Audio K7",
            from: devices)
        XCTAssertEqual(resolved?.uid, "AppleUSBAudioEngine:Fosi Audio K7:2121300:2,1")
    }

    func testAmbiguousNameDoesNotResolve() {
        let devices = [
            TestDevices.make(1, "USB Audio", uid: "a"),
            TestDevices.make(2, "USB Audio", uid: "b"),
        ]
        XCTAssertNil(InputSelection.resolve(savedUID: "gone", savedName: "USB Audio", from: devices))
    }

    func testEmptyNameDoesNotResolve() {
        let devices = [TestDevices.make(1, "K7", uid: "a")]
        XCTAssertNil(InputSelection.resolve(savedUID: "gone", savedName: "", from: devices))
    }

    func testEmptySavedUIDDoesNotMatchAnUnreadableDeviceUID() {
        let devices = [TestDevices.make(1, "Broken", uid: "")]
        XCTAssertNil(InputSelection.resolve(savedUID: "", savedName: "", from: devices))
    }

    func testNoMatchResolvesToNil() {
        let devices = [TestDevices.make(1, "K7", uid: "a")]
        XCTAssertNil(InputSelection.resolve(savedUID: "gone", savedName: "Other", from: devices))
    }

    func testEmptyDeviceListResolvesToNil() {
        XCTAssertNil(InputSelection.resolve(savedUID: "a", savedName: "K7", from: []))
    }
}
