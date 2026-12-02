import Foundation

/// Splits a byte stream into complete lines. Pipe chunks can land mid-line,
/// which would otherwise turn "-12.3" into "-1".
///
/// Splits on the newline per how `\n`-terminated text actually behaves: Swift
/// treats "\r\n" as one Character, so a Character-based split would swallow the
/// empty line after a CRLF.
public final class LineBuffer {
    private var buffer = ""

    public init() {}

    public func take(_ data: Data) -> [String] {
        guard let chunk = String(data: data, encoding: .utf8) else { return [] }
        buffer += chunk

        let parts = buffer.utf8.split(separator: 0x0A, omittingEmptySubsequences: false)
        guard parts.count > 1 else { return [] }

        let lines = parts.dropLast().map {
            String(decoding: $0, as: UTF8.self).trimmingCharacters(in: .whitespacesAndNewlines)
        }
        buffer = String(decoding: parts[parts.count - 1], as: UTF8.self)
        if buffer.count > 16_384 { buffer = "" }
        return lines
    }
}
