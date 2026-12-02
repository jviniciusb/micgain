import XCTest
@testable import MicGainCore

final class SettingsTests: XCTestCase {
    /// One fixed suite: a per-test UUID leaves a plist behind in
    /// ~/Library/Preferences on every run.
    private let suiteName = "MicGainTests.Settings"
    private var defaults: UserDefaults!

    override func setUp() {
        super.setUp()
        defaults = UserDefaults(suiteName: suiteName)
        defaults.removePersistentDomain(forName: suiteName)
    }

    override func tearDown() {
        defaults.removePersistentDomain(forName: suiteName)
        defaults = nil
        super.tearDown()
    }

    func testFreshStoreUsesDefaults() {
        let settings = Settings(defaults: defaults)
        XCTAssertEqual(settings.inputUID, "")
        XCTAssertEqual(settings.inputName, "")
        XCTAssertEqual(settings.gain, 9)
        XCTAssertTrue(settings.enabled)
    }

    func testRoundTrip() {
        let saved = Settings(inputUID: "uid", inputName: "Fosi Audio K7", gain: 12.5, enabled: false)
        saved.save(to: defaults)
        XCTAssertEqual(Settings(defaults: defaults), saved)
    }

    func testExplicitZeroGainIsNotTreatedAsMissing() {
        Settings(inputUID: "", inputName: "", gain: 0, enabled: true).save(to: defaults)
        XCTAssertEqual(Settings(defaults: defaults).gain, 0)
    }

    func testDisabledSurvivesRestart() {
        Settings(inputUID: "", inputName: "", gain: 9, enabled: false).save(to: defaults)
        XCTAssertFalse(Settings(defaults: defaults).enabled)
    }

    func testSavingOverwritesEveryKey() {
        Settings(inputUID: "a", inputName: "mic", gain: 3, enabled: true).save(to: defaults)
        Settings(inputUID: "b", inputName: "other", gain: 6, enabled: false).save(to: defaults)
        XCTAssertEqual(Settings(defaults: defaults),
                       Settings(inputUID: "b", inputName: "other", gain: 6, enabled: false))
    }
}
