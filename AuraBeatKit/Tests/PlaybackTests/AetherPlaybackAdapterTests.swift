import XCTest
@testable import Playback

final class AetherPlaybackAdapterTests: XCTestCase {

    func testRoutingPrefersAetherForFormatsAVPlayerCannotDecode() {
        XCTAssertTrue(AetherPlaybackAdapter.shouldUseAetherEngine(
            for: URL(string: "https://cdn.example.com/track.thd")!, mimeType: nil
        ))
        XCTAssertTrue(AetherPlaybackAdapter.shouldUseAetherEngine(
            for: URL(string: "https://cdn.example.com/stream")!, mimeType: "audio/truehd"
        ))
        XCTAssertTrue(AetherPlaybackAdapter.shouldUseAetherEngine(
            for: URL(string: "https://cdn.example.com/stream")!, mimeType: "audio/vnd.dts.hd"
        ))
        XCTAssertTrue(AetherPlaybackAdapter.shouldUseAetherEngine(
            for: URL(string: "https://cdn.example.com/audio.mka")!, mimeType: "audio/x-matroska"
        ))
        XCTAssertTrue(AetherPlaybackAdapter.shouldUseAetherEngine(
            for: URL(string: "https://cdn.example.com/atmos.m4a")!, mimeType: "audio/eac3-joc"
        ))
        XCTAssertTrue(AetherPlaybackAdapter.shouldUseAetherEngine(
            for: URL(string: "https://cdn.example.com/surround.ec3")!, mimeType: nil
        ))
    }

    func testRoutingKeepsPrimaryEngineForNativeFormats() {
        XCTAssertFalse(AetherPlaybackAdapter.shouldUseAetherEngine(
            for: URL(string: "https://cdn.example.com/track.flac")!, mimeType: "audio/flac"
        ))
        XCTAssertFalse(AetherPlaybackAdapter.shouldUseAetherEngine(
            for: URL(string: "https://cdn.example.com/track.m4a")!, mimeType: "audio/alac"
        ))
        XCTAssertFalse(AetherPlaybackAdapter.shouldUseAetherEngine(
            for: URL(string: "aurabeat-hls://playlist/stream.m3u8")!, mimeType: "application/x-mpegURL"
        ))
    }

    @MainActor
    func testAdapterInitialStateAndCleanStop() {
        let adapter = AetherPlaybackAdapter()
        XCTAssertFalse(adapter.isLoaded)
        XCTAssertFalse(adapter.isPlaying)
        XCTAssertFalse(adapter.isBuffering)
        XCTAssertEqual(adapter.position, 0)
        XCTAssertEqual(adapter.duration, 0)
        XCTAssertNil(adapter.lastErrorMessage)

        adapter.stop()
        XCTAssertFalse(adapter.isLoaded)
        XCTAssertFalse(adapter.isPlaying)
    }
}
