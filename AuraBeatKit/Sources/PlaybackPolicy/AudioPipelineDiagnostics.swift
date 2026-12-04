import AuraBeatCore
import Foundation
import Observation

/// Live, thread-safe diagnostics for the FFmpeg + OpenJOC + Dolby Atmos audio pipeline.
///
/// Strictly separates the five stages requested for Dolby & Spatial Audio:
/// 1. Dolby Atmos stream detection (never fabricated for stereo or ordinary lossless)
/// 2. JOC decoding (`OpenJOC`, `AudioToolbox`, or `FFmpeg` E-AC-3 core)
/// 3. Spatial rendering (Native Spatial, Binaural Headphones, Multichannel Speakers, or Bypassed)
/// 4. PCM output (sample rate, bit depth, channel count)
/// 5. Hardware passthrough availability
@MainActor
@Observable
public final class AudioPipelineDiagnostics {
    public static let shared = AudioPipelineDiagnostics()

    public enum AtmosDetectionState: String, Hashable, Sendable {
        case none = "Not Detected"
        case plainEAC3 = "E-AC-3 (No JOC)"
        case eac3JOC = "Dolby Atmos (E-AC-3 JOC)"
        case trueHDAtmos = "Dolby TrueHD / MLP"
        case unknown = "Inspecting…"
    }

    public struct Snapshot: Hashable, Sendable {
        // 1. Input & Stream Inspection
        public var inputCodec: String = "—"
        public var inputSampleRateHz: Int?
        public var inputBitDepth: Int?
        public var inputChannels: Int?
        public var isLosslessInput: Bool = false

        // 2. Dolby Atmos Detection
        public var atmosDetection: AtmosDetectionState = .none
        public var eac3JOCAvailable: Bool = false
        public var detectedAtmosMetadata: String = "None"

        // 3. Decoder
        public var activeDecoder: String = "Idle"
        public var decoderStatus: String = "Standby"
        public var openJOCLinked: Bool = false
        public var openJOCCompatibility: String = "Not Linked"
        public var ffmpegLinked: Bool = true
        public var decoderFallbackOccurred: Bool = false

        // 4. Spatial Renderer
        public var activeRenderer: String = "Bypassed"
        public var rendererStatus: String = "Inactive"
        public var channelConfiguration: String = "Stereo 2.0"

        // 5. Output & Passthrough
        public var outputSampleRateHz: Int?
        public var outputBitDepthDescription: String = "Float32 (Core Audio)"
        public var outputChannels: Int?
        public var passthroughAvailable: Bool = false
        public var passthroughActive: Bool = false

        // 6. Errors
        public var processingErrors: [String] = []

        public init() {}
    }

    public private(set) var current = Snapshot()

    public init() {}

    public func update(_ mutate: (inout Snapshot) -> Void) {
        var next = current
        mutate(&next)
        current = next
    }

    public func recordError(_ message: String) {
        let trimmed = message.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !trimmed.isEmpty else { return }
        update { snap in
            if snap.processingErrors.last != trimmed {
                snap.processingErrors.append(trimmed)
                if snap.processingErrors.count > 10 {
                    snap.processingErrors.removeFirst(snap.processingErrors.count - 10)
                }
            }
        }
    }

    public func clearErrors() {
        update { $0.processingErrors.removeAll() }
    }

    public func resetForNewTrack() {
        update { snap in
            snap.inputCodec = "—"
            snap.inputSampleRateHz = nil
            snap.inputBitDepth = nil
            snap.inputChannels = nil
            snap.isLosslessInput = false
            snap.atmosDetection = .none
            snap.eac3JOCAvailable = false
            snap.detectedAtmosMetadata = "None"
            snap.decoderFallbackOccurred = false
        }
    }
}
