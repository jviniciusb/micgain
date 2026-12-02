import XCTest
@testable import MicGainCore

final class PipelineTests: XCTestCase {
    private func value(after flag: String, in args: [String]) -> String? {
        guard let index = args.firstIndex(of: flag), args.indices.contains(index + 1) else { return nil }
        return args[index + 1]
    }

    func testFilterCarriesGainAndMeter() {
        let filter = Pipeline.filter(gain: 9)
        XCTAssertTrue(filter.hasPrefix("volume=9.0dB,"))
        XCTAssertTrue(filter.contains("asetnsamples=n=4800"))
        XCTAssertTrue(filter.contains("astats=metadata=1:reset=1"))
        XCTAssertTrue(filter.contains("ametadata=print:key=lavfi.astats.Overall.Peak_level:file=-"))
    }

    func testFilterFormatsFractionalGain() {
        XCTAssertTrue(Pipeline.filter(gain: 12.5).hasPrefix("volume=12.5dB,"))
        XCTAssertTrue(Pipeline.filter(gain: 0).hasPrefix("volume=0.0dB,"))
    }

    func testArgumentsBindEveryDeviceAndTheGain() {
        let args = Pipeline.arguments(inputUID: "MIC-UID", gain: 12.5, outputIndex: 4)

        XCTAssertEqual(args.first, "-hide_banner")
        XCTAssertEqual(value(after: "-audio_device_id", in: args), "uid:MIC-UID")
        XCTAssertEqual(value(after: "-ar", in: args), "48000")
        XCTAssertEqual(value(after: "-ac", in: args), "2")
        XCTAssertEqual(value(after: "-audio_device_index", in: args), "4")
        XCTAssertEqual(value(after: "-f", in: args), "avfoundation")
        XCTAssertEqual(args.last, "-")
        XCTAssertTrue(args.contains(Pipeline.filter(gain: 12.5)))
    }

    func testParsesIndexFromRealListingShape() {
        let listing = """
        [AudioToolbox @ 0x7b0ec04840] CoreAudio devices:
        [AudioToolbox @ 0x7b0ec04840] [0]                   LG ULTRAWIDE, 1E6DF976
        [AudioToolbox @ 0x7b0ec04840] [3]                  Fosi Audio K7, AppleUSBAudioEngine:K7
        [AudioToolbox @ 0x7b0ec04840] [4]                  BlackHole 2ch, BlackHole2ch_UID
        """
        XCTAssertEqual(Pipeline.parseOutputIndex(fromListing: listing, name: "BlackHole 2ch"), 4)
    }

    func testParsesIndexWithoutPrefix() {
        XCTAssertEqual(Pipeline.parseOutputIndex(fromListing: "[7]  BlackHole 2ch, UID", name: "BlackHole 2ch"), 7)
    }

    func testEscapesRegexCharactersInName() {
        let listing = "[AudioToolbox @ 0x1] [2]  Mic (Beta) 2ch, UID"
        XCTAssertEqual(Pipeline.parseOutputIndex(fromListing: listing, name: "Mic (Beta) 2ch"), 2)
    }

    func testReturnsNilWhenDeviceIsMissing() {
        let listing = "[AudioToolbox @ 0x1] [0]  Speakers, UID"
        XCTAssertNil(Pipeline.parseOutputIndex(fromListing: listing, name: "BlackHole 2ch"))
    }

    func testDoesNotMatchPrefixOfAnotherDevice() {
        let listing = "[AudioToolbox @ 0x1] [2]  BlackHole 16ch, UID"
        XCTAssertNil(Pipeline.parseOutputIndex(fromListing: listing, name: "BlackHole 2ch"))
    }
}
