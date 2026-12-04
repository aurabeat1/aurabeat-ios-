import AetherEngine
import AuraBeatCore
import Foundation
import PlaybackPolicy

/// Coordinates FFmpeg-backed (`AetherEngine`: libavcodec, libavformat, libavutil, libavfilter,
/// libswresample, libavdevice) stream routing, decoder selection, lossless preservation, and
/// live diagnostics without replacing AuraBeat's primary `AVQueuePlayer` + `AudioDSP` engine.
public enum FFmpegAudioBridge {

    public struct DecoderPlan: Hashable, Sendable {
        public enum EngineBackend: String, Hashable, Sendable {
            case avPlayerNative = "AVPlayer / AudioToolbox"
            case aetherFFmpeg = "FFmpeg (AetherEngine)"
            case openJOC = "OpenJOC (E-AC-3 JOC)"
        }

        public let backend: EngineBackend
        public let decoderLabel: String
        public let rendererLabel: String
        public let preservesBitExactLossless: Bool
        public let fallbackOccurred: Bool
        public let note: String?
    }

    /// Supported FFmpeg/AVFoundation codecs recognized for stream inspection and routing.
    public static let supportedCodecs: Set<String> = [
        "flac", "alac", "wav", "aiff", "lpcm", "pcm",
        "aac", "mp3", "opus", "ac-3", "ac3", "ec-3", "eac3",
        "eac3-joc", "truehd", "mlp", "dts", "dtshd"
    ]

    /// Whether a MIME type or file extension represents a bit-exact lossless format that must
    /// never be unnecessarily transcoded or forced into Atmos processing.
    public static func isLosslessFormat(url: URL, mimeType: String?) -> Bool {
        let mime = mimeType?.split(separator: ";").first?.trimmingCharacters(in: .whitespaces).lowercased()
        if let mime, ["audio/flac", "audio/alac", "audio/raw", "audio/wav", "audio/x-wav", "audio/aiff", "audio/x-aiff"].contains(mime) {
            return true
        }
        let ext = url.pathExtension.lowercased()
        return ["flac", "alac", "wav", "aif", "aiff"].contains(ext)
    }

    /// Resolves the decoder & spatial renderer plan for a stream without fabricating Atmos or
    /// claiming FFmpeg alone decodes Atmos objects.
    public static func resolveDecoderPlan(
        url: URL,
        mimeType: String?,
        isAtmosJOC: Bool,
        preferredDecoder: AudioDecoderMode,
        fallbackEnabled: Bool,
        spatialRenderer: SpatialRendererMode,
        speakerLayout: SpeakerLayout,
        binauralProfile: BinauralHeadphoneProfile,
        avoidUnnecessaryTranscoding: Bool,
        outputStatus: AudioOutputStatus.Snapshot
    ) -> DecoderPlan {
        let lossless = isLosslessFormat(url: url, mimeType: mimeType)
        let needsFFmpegContainer = AetherPlaybackAdapter.shouldUseAetherEngine(for: url, mimeType: mimeType)
        let openJOCCaps = OpenJOCBridge.capabilities

        // Never force Atmos spatial processing onto stereo or ordinary lossless files.
        if lossless && avoidUnnecessaryTranscoding {
            let backend: DecoderPlan.EngineBackend = (preferredDecoder == .ffmpeg && needsFFmpegContainer) ? .aetherFFmpeg : .avPlayerNative
            let decoderLabel = backend == .aetherFFmpeg ? "FFmpeg (libavcodec Lossless)" : "AudioToolbox (Bit-Exact Lossless)"
            return DecoderPlan(
                backend: backend,
                decoderLabel: decoderLabel,
                rendererLabel: "Bypassed (Lossless Preserved)",
                preservesBitExactLossless: true,
                fallbackOccurred: false,
                note: nil
            )
        }

        // E-AC-3 JOC (Dolby Atmos) handling: separate detection, JOC decoding, and spatial rendering.
        if isAtmosJOC {
            let rendererLabel = resolvedRendererLabel(
                mode: spatialRenderer,
                speakerLayout: speakerLayout,
                binauralProfile: binauralProfile,
                outputStatus: outputStatus
            )
            switch preferredDecoder {
            case .openJOC:
                if openJOCCaps.isLinked {
                    return DecoderPlan(
                        backend: .openJOC,
                        decoderLabel: "OpenJOC (E-AC-3 JOC Objects)",
                        rendererLabel: rendererLabel,
                        preservesBitExactLossless: false,
                        fallbackOccurred: false,
                        note: nil
                    )
                } else if fallbackEnabled {
                    return DecoderPlan(
                        backend: .avPlayerNative,
                        decoderLabel: "AudioToolbox (E-AC-3 JOC Fallback)",
                        rendererLabel: rendererLabel,
                        preservesBitExactLossless: false,
                        fallbackOccurred: true,
                        note: "OpenJOC XCFramework not bundled; fell back to AudioToolbox"
                    )
                }
            case .ffmpeg:
                // Ordinary FFmpeg decoding produces the E-AC-3 5.1 bed, NOT full Atmos object rendering.
                return DecoderPlan(
                    backend: .aetherFFmpeg,
                    decoderLabel: "FFmpeg (E-AC-3 5.1 Core Only)",
                    rendererLabel: "5.1 Bed (No Object Metadata)",
                    preservesBitExactLossless: false,
                    fallbackOccurred: false,
                    note: "FFmpeg decodes the E-AC-3 5.1 core; use Automatic or OpenJOC for Atmos objects"
                )
            case .automatic, .hardware:
                if openJOCCaps.isLinked && (spatialRenderer == .binauralHeadphones || spatialRenderer == .customLayout) {
                    return DecoderPlan(
                        backend: .openJOC,
                        decoderLabel: "OpenJOC (E-AC-3 JOC Objects)",
                        rendererLabel: rendererLabel,
                        preservesBitExactLossless: false,
                        fallbackOccurred: false,
                        note: nil
                    )
                }
                return DecoderPlan(
                    backend: .avPlayerNative,
                    decoderLabel: "AudioToolbox (E-AC-3 JOC)",
                    rendererLabel: rendererLabel,
                    preservesBitExactLossless: false,
                    fallbackOccurred: false,
                    note: nil
                )
            }
        }

        // Formats AVPlayer cannot natively demux/decode (TrueHD, MLP, DTS, MKV/MKA, WebM, raw AC-3/E-AC-3)
        if needsFFmpegContainer {
            if preferredDecoder == .hardware && !fallbackEnabled {
                return DecoderPlan(
                    backend: .avPlayerNative,
                    decoderLabel: "AudioToolbox (Unsupported Container)",
                    rendererLabel: "Bypassed",
                    preservesBitExactLossless: false,
                    fallbackOccurred: false,
                    note: "Hardware decoder does not support this container; enable Automatic Fallback"
                )
            }
            return DecoderPlan(
                backend: .aetherFFmpeg,
                decoderLabel: "FFmpeg (libavcodec + libavformat)",
                rendererLabel: outputStatus.maximumOutputChannels ?? 2 > 2 ? "Multichannel PCM" : "Stereo PCM",
                preservesBitExactLossless: lossless,
                fallbackOccurred: preferredDecoder == .hardware,
                note: nil
            )
        }

        // Standard AAC / Opus / MP3 / lossless streams
        if preferredDecoder == .ffmpeg {
            return DecoderPlan(
                backend: .aetherFFmpeg,
                decoderLabel: "FFmpeg (libavcodec)",
                rendererLabel: "Standard PCM",
                preservesBitExactLossless: lossless,
                fallbackOccurred: false,
                note: nil
            )
        }

        return DecoderPlan(
            backend: .avPlayerNative,
            decoderLabel: "AudioToolbox",
            rendererLabel: "Standard PCM",
            preservesBitExactLossless: lossless,
            fallbackOccurred: false,
            note: nil
        )
    }

    private static func resolvedRendererLabel(
        mode: SpatialRendererMode,
        speakerLayout: SpeakerLayout,
        binauralProfile: BinauralHeadphoneProfile,
        outputStatus: AudioOutputStatus.Snapshot
    ) -> String {
        switch mode {
        case .automatic:
            if outputStatus.systemSpatialAudioEnabled {
                return "Apple Spatial Audio (Head-Tracked / Native)"
            }
            if (outputStatus.maximumOutputChannels ?? 2) > 2 {
                return "Multichannel Spatial (\(outputStatus.maximumOutputChannels ?? 6) ch)"
            }
            return "Binaural / Stereo (\(binauralProfile.label))"
        case .nativeOutput:
            return "Native Supported Output"
        case .binauralHeadphones:
            return "Binaural (\(binauralProfile.label))"
        case .multichannelSpeakers:
            let supported = outputStatus.supports(speakerLayout) ? speakerLayout.label : "Stereo 2.0 (Hardware Fallback)"
            return "Multichannel (\(supported))"
        case .customLayout:
            let supported = outputStatus.supports(speakerLayout) ? speakerLayout.label : "Stereo 2.0 (Unsupported Layout)"
            return "Custom (\(supported))"
        }
    }

    /// Publishes live diagnostics from the active playback state, output route, and user settings.
    @MainActor
    public static func publishDiagnostics(
        url: URL?,
        mimeType: String?,
        sampleRateHz: Int?,
        bitDepth: Int?,
        channels: Int?,
        isAtmosJOC: Bool?,
        decoderMode: AudioDecoderMode,
        fallbackEnabled: Bool,
        spatialRenderer: SpatialRendererMode,
        speakerLayout: SpeakerLayout,
        binauralProfile: BinauralHeadphoneProfile,
        avoidUnnecessaryTranscoding: Bool,
        outputStatus: AudioOutputStatus.Snapshot
    ) {
        let inspection = OpenJOCBridge.inspectStream(
            mimeType: mimeType,
            dec3MagicCookie: nil,
            channelCount: channels
        )
        let confirmedAtmos = isAtmosJOC ?? inspection.isAtmosJOC
        let dummyURL = url ?? URL(string: "https://aurabeat.local/stream")!
        let plan = resolveDecoderPlan(
            url: dummyURL,
            mimeType: mimeType,
            isAtmosJOC: confirmedAtmos,
            preferredDecoder: decoderMode,
            fallbackEnabled: fallbackEnabled,
            spatialRenderer: spatialRenderer,
            speakerLayout: speakerLayout,
            binauralProfile: binauralProfile,
            avoidUnnecessaryTranscoding: avoidUnnecessaryTranscoding,
            outputStatus: outputStatus
        )
        let openJOCCaps = OpenJOCBridge.capabilities

        AudioPipelineDiagnostics.shared.update { snap in
            snap.inputCodec = NerdStats.codecLabel(mimeType) ?? mimeType ?? "—"
            snap.inputSampleRateHz = sampleRateHz
            snap.inputBitDepth = bitDepth
            snap.inputChannels = channels
            snap.isLosslessInput = isLosslessFormat(url: dummyURL, mimeType: mimeType)

            if confirmedAtmos {
                snap.atmosDetection = .eac3JOC
                snap.eac3JOCAvailable = true
                snap.detectedAtmosMetadata = inspection.isAtmosJOC ? inspection.summary : "E-AC-3 JOC (Dolby Atmos)"
            } else if mimeType?.lowercased().contains("truehd") == true {
                snap.atmosDetection = .trueHDAtmos
                snap.eac3JOCAvailable = false
                snap.detectedAtmosMetadata = "Dolby TrueHD / MLP"
            } else if mimeType?.lowercased().contains("eac3") == true || mimeType?.lowercased().contains("ec3") == true {
                snap.atmosDetection = .plainEAC3
                snap.eac3JOCAvailable = false
                snap.detectedAtmosMetadata = inspection.summary
            } else {
                snap.atmosDetection = .none
                snap.eac3JOCAvailable = false
                snap.detectedAtmosMetadata = "None"
            }

            snap.activeDecoder = plan.decoderLabel
            snap.decoderStatus = plan.fallbackOccurred ? "Active (Fallback)" : "Active"
            snap.openJOCLinked = openJOCCaps.isLinked
            snap.openJOCCompatibility = openJOCCaps.statusLabel
            snap.ffmpegLinked = true
            snap.decoderFallbackOccurred = plan.fallbackOccurred

            snap.activeRenderer = plan.rendererLabel
            snap.rendererStatus = confirmedAtmos ? "Spatial Active" : (snap.isLosslessInput ? "Bit-Transparent / DSP" : "Standard Stereo")
            if let channels, channels > 2 {
                snap.channelConfiguration = confirmedAtmos ? "\(channels) ch (Atmos)" : "\(channels) ch"
            } else if let channels, channels == 1 {
                snap.channelConfiguration = "Mono 1.0"
            } else {
                snap.channelConfiguration = "Stereo 2.0"
            }

            snap.outputSampleRateHz = outputStatus.outputSampleRateHz
            snap.outputBitDepthDescription = outputStatus.hardwareBitDepthDescription
            snap.outputChannels = outputStatus.outputChannels
            snap.passthroughAvailable = outputStatus.passthroughAvailable
            snap.passthroughActive = confirmedAtmos && outputStatus.passthroughAvailable

            if let note = plan.note {
                if snap.processingErrors.last != note {
                    snap.processingErrors.append(note)
                }
            }
        }
    }
}
