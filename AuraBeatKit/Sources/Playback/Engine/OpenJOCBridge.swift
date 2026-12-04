import AuraBeatCore
import Foundation
import PlaybackPolicy

#if canImport(OpenJOC)
import OpenJOC
#endif

/// Clean-room E-AC-3 JOC (Dolby Digital Plus with Dolby Atmos) capability, metadata inspection,
/// and spatial rendering bridge backed by `chyinan/OpenJOC` (`openjoc-capi`).
///
/// Built into `AuraBeatKit/Frameworks/OpenJOC.xcframework` via `scripts/build-openjoc-xcframework.sh`.
/// When the XCFramework is not linked in the current build, this bridge reports `isLinked == false`
/// honestly and lets the decoder policy fall back to Apple `AudioToolbox` / `AVPlayer` spatial
/// passthrough or `FFmpeg` E-AC-3 core decoding.
public enum OpenJOCBridge {

    public struct CapabilityReport: Hashable, Sendable {
        public let isLinked: Bool
        public let supportsJOCObjectDecoding: Bool
        public let supportsBinauralSadieII: Bool
        public let supportedSpeakerLayouts: [SpeakerLayout]
        public let statusLabel: String

        public init(
            isLinked: Bool,
            supportsJOCObjectDecoding: Bool,
            supportsBinauralSadieII: Bool,
            supportedSpeakerLayouts: [SpeakerLayout],
            statusLabel: String
        ) {
            self.isLinked = isLinked
            self.supportsJOCObjectDecoding = supportsJOCObjectDecoding
            self.supportsBinauralSadieII = supportsBinauralSadieII
            self.supportedSpeakerLayouts = supportedSpeakerLayouts
            self.statusLabel = statusLabel
        }
    }

    public struct AtmosMetadataInspection: Hashable, Sendable {
        public let isAtmosJOC: Bool
        public let bedChannels: Int?
        public let hasObjectMetadata: Bool
        public let summary: String
    }

    /// Runtime capability report for OpenJOC in this build.
    public static var capabilities: CapabilityReport {
        #if canImport(OpenJOC)
        return CapabilityReport(
            isLinked: true,
            supportsJOCObjectDecoding: true,
            supportsBinauralSadieII: true,
            supportedSpeakerLayouts: SpeakerLayout.allCases,
            statusLabel: "OpenJOC Linked (E-AC-3 JOC + SADIE II)"
        )
        #else
        return CapabilityReport(
            isLinked: false,
            supportsJOCObjectDecoding: false,
            supportsBinauralSadieII: false,
            supportedSpeakerLayouts: [],
            statusLabel: "OpenJOC XCFramework Not Bundled (Fallback Active)"
        )
        #endif
    }

    /// Inspects a `dec3` magic cookie or MIME type for genuine E-AC-3 JOC (Dolby Atmos) signalling.
    /// Never fabricates Atmos metadata for stereo, PCM, FLAC, ALAC, or plain E-AC-3 5.1 streams.
    public static func inspectStream(
        mimeType: String?,
        dec3MagicCookie: Data? = nil,
        channelCount: Int? = nil
    ) -> AtmosMetadataInspection {
        let normalizedMime = mimeType?.split(separator: ";").first?.trimmingCharacters(in: .whitespaces).lowercased()

        // Never treat lossless or standard stereo codecs as Atmos.
        if let normalizedMime, ["audio/flac", "audio/alac", "audio/raw", "audio/wav", "audio/aiff", "audio/mpeg", "audio/opus", "audio/mp4a-latm"].contains(normalizedMime) {
            return AtmosMetadataInspection(
                isAtmosJOC: false,
                bedChannels: channelCount,
                hasObjectMetadata: false,
                summary: "None (Standard \(normalizedMime.replacingOccurrences(of: "audio/", with: "").uppercased()) stream)"
            )
        }

        if let cookie = dec3MagicCookie, let jocFlag = AudioFormatMeasurement.dec3HasJOC(cookie) {
            if jocFlag {
                return AtmosMetadataInspection(
                    isAtmosJOC: true,
                    bedChannels: channelCount ?? 6,
                    hasObjectMetadata: true,
                    summary: "E-AC-3 JOC (dec3 complexity_index_type_a = 16)"
                )
            } else {
                return AtmosMetadataInspection(
                    isAtmosJOC: false,
                    bedChannels: channelCount ?? 6,
                    hasObjectMetadata: false,
                    summary: "Plain E-AC-3 (no JOC object metadata in dec3)"
                )
            }
        }

        if normalizedMime == "audio/eac3-joc" {
            return AtmosMetadataInspection(
                isAtmosJOC: true,
                bedChannels: channelCount ?? 6,
                hasObjectMetadata: true,
                summary: "E-AC-3 JOC (stream MIME)"
            )
        }

        if normalizedMime == "audio/eac3" || normalizedMime == "audio/ec3" {
            return AtmosMetadataInspection(
                isAtmosJOC: false,
                bedChannels: channelCount ?? 6,
                hasObjectMetadata: false,
                summary: "E-AC-3 (JOC unconfirmed without dec3)"
            )
        }

        return AtmosMetadataInspection(
            isAtmosJOC: false,
            bedChannels: channelCount,
            hasObjectMetadata: false,
            summary: "None"
        )
    }

    /// Maps AuraBeat's `SpeakerLayout` to an OpenJOC target channel count when OpenJOC is linked.
    public static func targetChannels(for layout: SpeakerLayout) -> Int {
        layout.channelCount
    }
}
