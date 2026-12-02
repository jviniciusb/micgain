import Foundation

/// Matches the saved microphone against the current device list.
///
/// USB audio devices re-enumerate with a different CoreAudio UID when they move
/// ports (`AppleUSBAudioEngine:…:<location>:…` changes), so a UID-only match
/// would report a connected microphone as missing. Falling back to the saved
/// name is safe as long as exactly one device carries it.
public enum InputSelection {
    public static func resolve(savedUID: String, savedName: String, from devices: [AudioDevice]) -> AudioDevice? {
        if !savedUID.isEmpty, let exact = devices.first(where: { $0.uid == savedUID }) {
            return exact
        }
        guard !savedName.isEmpty else { return nil }
        let byName = devices.filter { $0.name == savedName }
        return byName.count == 1 ? byName[0] : nil
    }
}
