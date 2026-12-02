import Foundation

/// The ffmpeg invocation: what to capture, how much gain, where to send it,
/// and the 100 ms peak meter printed on stdout.
public enum Pipeline {
    public static let outputName = "BlackHole 2ch"
    public static let sampleRate = 48_000

    public static func filter(gain: Double) -> String {
        let window = sampleRate / 10
        return "volume=\(String(format: "%.1f", gain))dB,"
            + "asetnsamples=n=\(window),astats=metadata=1:reset=1,"
            + "ametadata=print:key=lavfi.astats.Overall.Peak_level:file=-"
    }

    public static func arguments(inputUID: String, gain: Double, outputIndex: Int) -> [String] {
        [
            "-hide_banner", "-loglevel", "warning",
            "-f", "avfoundation", "-audio_device_id", "uid:\(inputUID)", "-i", "",
            "-af", filter(gain: gain),
            "-ar", "\(sampleRate)", "-ac", "2",
            "-f", "audiotoolbox", "-audio_device_index", "\(outputIndex)", "-",
        ]
    }

    /// Parses ffmpeg's audiotoolbox listing, e.g.
    /// `[AudioToolbox @ 0x…] [4]   BlackHole 2ch, BlackHole2ch_UID`
    public static func parseOutputIndex(fromListing text: String, name: String) -> Int? {
        let pattern = "\\[(\\d+)\\]\\s+" + NSRegularExpression.escapedPattern(for: name) + ","
        guard let regex = try? NSRegularExpression(pattern: pattern),
              let match = regex.firstMatch(in: text, range: NSRange(text.startIndex..., in: text)),
              let range = Range(match.range(at: 1), in: text) else { return nil }
        return Int(text[range])
    }
}
