import Foundation

public struct Settings: Equatable {
    public var inputUID: String
    public var inputName: String
    public var gain: Double
    public var enabled: Bool

    public init(inputUID: String, inputName: String, gain: Double, enabled: Bool) {
        self.inputUID = inputUID
        self.inputName = inputName
        self.gain = gain
        self.enabled = enabled
    }

    public init(defaults: UserDefaults) {
        self.init(
            inputUID: defaults.string(forKey: Key.inputUID) ?? "",
            inputName: defaults.string(forKey: Key.inputName) ?? "",
            gain: defaults.object(forKey: Key.gain) == nil ? 9 : defaults.double(forKey: Key.gain),
            enabled: defaults.object(forKey: Key.enabled) == nil ? true : defaults.bool(forKey: Key.enabled))
    }

    public func save(to defaults: UserDefaults) {
        defaults.set(inputUID, forKey: Key.inputUID)
        defaults.set(inputName, forKey: Key.inputName)
        defaults.set(gain, forKey: Key.gain)
        defaults.set(enabled, forKey: Key.enabled)
    }

    private enum Key {
        static let inputUID = "inputUID"
        static let inputName = "inputName"
        static let gain = "gain"
        static let enabled = "enabled"
    }
}
