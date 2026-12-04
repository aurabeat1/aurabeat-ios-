import AuraBeatCore
import PlaybackPolicy
import XCTest
@testable import Playback

final class DolbyFFmpegEngineTests: XCTestCase {

    func testLosslessFormatsPreserveBitExactAndNeverForceAtmos() {
        let flacURL = URL(string: "https://cdn.example.com/album/track.flac")!
        let alacURL = URL(string: "https://cdn.example.com/album/track.m4a")!
        let wavURL = URL(string: "https://cdn.example.com/album/track.wav")!

        XCTAssertTrue(FFmpegAudioBridge.isLosslessFormat(url: flacURL, mimeType: "audio/flac"))
        XCTAssertTrue(FFmpegAudioBridge.isLosslessFormat(url: alacURL, mimeType: "audio/alac"))
        XCTAssertTrue(FFmpegAudioBridge.isLosslessFormat(url: wavURL, mimeType: "audio/wav"))

        let flacInspection = OpenJOCBridge.inspectStream(mimeType: "audio/flac", channelCount: 2)
        XCTAssertFalse(flacInspection.isAtmosJOC)
        XCTAssertFalse(flacInspection.hasObjectMetadata)

        let plan = FFmpegAudioBridge.resolveDecoderPlan(
            url: flacURL,
            mimeType: "audio/flac",
            isAtmosJOC: false,
            preferredDecoder: .automatic,
            fallbackEnabled: true,
            spatialRenderer: .binauralHeadphones,
            speakerLayout: .atmos7_1_4,
            binauralProfile: .appleSpatial,
            avoidUnnecessaryTranscoding: true,
            outputStatus: AudioOutputStatus.Snapshot()
        )
        XCTAssertTrue(plan.preservesBitExactLossless)
        XCTAssertEqual(plan.rendererLabel, "Bypassed (Lossless Preserved)")
    }

    func testEAC3JOCDetectionAndPlainEAC3Distinction() {
        let plainEAC3 = OpenJOCBridge.inspectStream(mimeType: "audio/eac3", dec3MagicCookie: nil, channelCount: 6)
        XCTAssertFalse(plainEAC3.isAtmosJOC)

        let jocStream = OpenJOCBridge.inspectStream(mimeType: "audio/eac3-joc", dec3MagicCookie: nil, channelCount: 6)
        XCTAssertTrue(jocStream.isAtmosJOC)
        XCTAssertTrue(jocStream.hasObjectMetadata)
    }

    func testFFmpegDecoderDoesNotClaimFullAtmosObjectRendering() {
        let plan = FFmpegAudioBridge.resolveDecoderPlan(
            url: URL(string: "https://cdn.example.com/atmos.ec3")!,
            mimeType: "audio/eac3-joc",
            isAtmosJOC: true,
            preferredDecoder: .ffmpeg,
            fallbackEnabled: true,
            spatialRenderer: .automatic,
            speakerLayout: .stereo2_0,
            binauralProfile: .appleSpatial,
            avoidUnnecessaryTranscoding: true,
            outputStatus: AudioOutputStatus.Snapshot()
        )
        XCTAssertEqual(plan.backend, .aetherFFmpeg)
        XCTAssertTrue(plan.decoderLabel.contains("5.1 Core Only"))
        XCTAssertNotNil(plan.note)
    }

    func testSpeakerLayoutGatedByActualOutputHardware() {
        var stereoPhone = AudioOutputStatus.Snapshot()
        stereoPhone.routeKind = .phone
        stereoPhone.outputChannels = 2
        stereoPhone.maximumOutputChannels = 2

        XCTAssertTrue(stereoPhone.supports(.stereo2_0))
        XCTAssertFalse(stereoPhone.supports(.surround5_1))
        XCTAssertFalse(stereoPhone.supports(.surround7_1))
        XCTAssertFalse(stereoPhone.supports(.atmos5_1_4))
        XCTAssertFalse(stereoPhone.supports(.atmos7_1_4))

        var hdmi714 = AudioOutputStatus.Snapshot()
        hdmi714.routeKind = .hdmi
        hdmi714.outputChannels = 8
        hdmi714.maximumOutputChannels = 12

        XCTAssertTrue(hdmi714.supports(.stereo2_0))
        XCTAssertTrue(hdmi714.supports(.surround5_1))
        XCTAssertTrue(hdmi714.supports(.surround7_1))
        XCTAssertTrue(hdmi714.supports(.atmos5_1_4))
        XCTAssertTrue(hdmi714.supports(.atmos7_1_4))
        XCTAssertTrue(hdmi714.passthroughAvailable)
    }

    func testDolbySettingsPersistence() {
        let suiteName = "DolbyFFmpegEngineTests.\(UUID().uuidString)"
        let defaults = UserDefaults(suiteName: suiteName)!
        defer { defaults.removePersistentDomain(forName: suiteName) }

        let settings = AppSettings(defaults: defaults)
        settings.dolbyQuality = .atmosEAC3JOC768
        settings.audioDecoderMode = .openJOC
        settings.decoderFallbackEnabled = false
        settings.spatialRendererMode = .binauralHeadphones
        settings.speakerLayout = .atmos5_1_4
        settings.binauralHeadphoneProfile = .studioNearfield
        settings.avoidUnnecessaryTranscoding = true
        settings.ffmpegResamplingQuality = .sincBest

        let reloaded = AppSettings(defaults: defaults)
        XCTAssertEqual(reloaded.dolbyQuality, .atmosEAC3JOC768)
        XCTAssertEqual(DolbyQuality.allCases.count, 7)
        XCTAssertEqual(reloaded.audioDecoderMode, .openJOC)
        XCTAssertFalse(reloaded.decoderFallbackEnabled)
        XCTAssertEqual(reloaded.spatialRendererMode, .binauralHeadphones)
        XCTAssertEqual(reloaded.speakerLayout, .atmos5_1_4)
        XCTAssertEqual(reloaded.binauralHeadphoneProfile, .studioNearfield)
        XCTAssertTrue(reloaded.avoidUnnecessaryTranscoding)
        XCTAssertEqual(reloaded.ffmpegResamplingQuality, .sincBest)
    }
}
