import XCTest
@testable import MicGainCore

final class LineBufferTests: XCTestCase {
    private func take(_ buffer: LineBuffer, _ string: String) -> [String] {
        buffer.take(Data(string.utf8))
    }

    func testEmitsOnlyCompleteLines() {
        let buffer = LineBuffer()
        XCTAssertEqual(take(buffer, "frame:0"), [])
        XCTAssertEqual(take(buffer, "\nframe:1\n"), ["frame:0", "frame:1"])
    }

    func testReassemblesNumberSplitAcrossChunks() {
        let buffer = LineBuffer()
        XCTAssertEqual(take(buffer, "Peak_level=-1"), [])
        XCTAssertEqual(take(buffer, "2.3\n"), ["Peak_level=-12.3"])
    }

    func testPreservesEmptyLinesAndTrimsCarriageReturns() {
        let buffer = LineBuffer()
        XCTAssertEqual(take(buffer, "a\r\n\nb\n"), ["a", "", "b"])
    }

    func testDropsUndecodableData() {
        let buffer = LineBuffer()
        XCTAssertEqual(buffer.take(Data([0xFF, 0xFE])), [])
    }
}
