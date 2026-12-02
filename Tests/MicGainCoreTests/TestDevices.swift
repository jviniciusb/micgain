@testable import MicGainCore

enum TestDevices {
    static func make(_ id: UInt32, _ name: String, uid: String? = nil, inputs: Int = 2) -> AudioDevice {
        AudioDevice(id: id, name: name, uid: uid ?? "uid-\(id)", inputs: inputs)
    }
}
