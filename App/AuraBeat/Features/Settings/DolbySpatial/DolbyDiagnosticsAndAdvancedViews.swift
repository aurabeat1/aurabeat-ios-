import AuraBeatCore
import Playback
import PlaybackPolicy
import SwiftUI

/// Screen 7: Dolby Diagnostics — Full input, metadata, decoder, renderer, output, passthrough, and errors.
struct DolbyDiagnosticsView: View {
    var body: some View {
        let diag = AudioPipelineDiagnostics.shared.current

        List {
            Section("Input Stream") {
                DolbyMetricRow(title: "Input Codec", value: diag.inputCodec)
                DolbyMetricRow(title: "Input Sample Rate", value: hzText(diag.inputSampleRateHz))
                DolbyMetricRow(title: "Input Bit Depth", value: diag.inputBitDepth.map { "\($0)-bit" } ?? "—")
                DolbyMetricRow(title: "Input Channel Count", value: diag.inputChannels.map { "\($0) ch" } ?? "—")
                DolbyMetricRow(
                    title: "Detected Atmos Metadata",
                    value: diag.detectedAtmosMetadata,
                    valueColor: diag.eac3JOCAvailable ? Color.accentColor : .secondary
                )
            }

            Section("Decoder & Renderer") {
                DolbyMetricRow(title: "Active Decoder", value: diag.activeDecoder)
                DolbyMetricRow(title: "Active Renderer", value: diag.activeRenderer)
                DolbyMetricRow(title: "OpenJOC Integration", value: diag.openJOCCompatibility)
                DolbyMetricRow(title: "FFmpeg Engine", value: diag.ffmpegLinked ? "Available (AetherEngine)" : "Unavailable")
            }

            Section("Output & Passthrough") {
                DolbyMetricRow(title: "Output Sample Rate", value: hzText(diag.outputSampleRateHz))
                DolbyMetricRow(title: "Output Bit Depth", value: diag.outputBitDepthDescription)
                DolbyMetricRow(title: "Output Channels", value: diag.outputChannels.map { "\($0) ch" } ?? "—")
                DolbyMetricRow(
                    title: "Passthrough Availability",
                    value: diag.passthroughAvailable ? (diag.passthroughActive ? "Available (Active)" : "Available") : "Unavailable",
                    valueColor: diag.passthroughAvailable ? .green : .secondary
                )
            }

            Section {
                if diag.processingErrors.isEmpty {
                    Text("No processing errors")
                        .font(.subheadline)
                        .foregroundStyle(.secondary)
                } else {
                    ForEach(Array(diag.processingErrors.enumerated()), id: \.offset) { _, error in
                        Text(error)
                            .font(.caption)
                            .foregroundStyle(.orange)
                    }
                    Button("Clear Errors", role: .destructive) {
                        AudioPipelineDiagnostics.shared.clearErrors()
                    }
                }
            } header: {
                Text("Processing Errors")
            }
        }
        .listStyle(.insetGrouped)
        .navigationTitle("Dolby Diagnostics")
        .navigationBarTitleDisplayMode(.inline)
    }

    private func hzText(_ hz: Int?) -> String {
        guard let hz, hz > 0 else { return "—" }
        return "\(AudioOutputStatus.Snapshot.kilohertz(hz)) kHz (\(hz) Hz)"
    }
}

/// Screen 8: Advanced Audio Processing — Lossless preservation, FFmpeg resampling, channel mapping, filtering, and licenses.
struct AdvancedAudioProcessingView: View {
    @Environment(AppSettings.self) private var settings

    var body: some View {
        @Bindable var settings = settings

        List {
            Section {
                Toggle(isOn: $settings.avoidUnnecessaryTranscoding) {
                    VStack(alignment: .leading, spacing: 2) {
                        Text("Avoid Unnecessary Transcoding")
                        Text("Play FLAC, ALAC, WAV, and AIFF bit-exact without re-encoding or spatial alteration.")
                            .font(.caption)
                            .foregroundStyle(.secondary)
                    }
                }
                Toggle(isOn: $settings.preserveOriginalBitDepth) {
                    VStack(alignment: .leading, spacing: 2) {
                        Text("Preserve Original Bit Depth")
                        Text("Keep 16-bit, 24-bit, and 32-bit float precision end-to-end when hardware supports it.")
                            .font(.caption)
                            .foregroundStyle(.secondary)
                    }
                }
            } header: {
                Text("Lossless Integrity")
            }

            Section("FFmpeg Resampling (libswresample)") {
                ForEach(AudioResamplingQuality.allCases) { quality in
                    DolbyOptionRow(
                        title: quality.label,
                        subtitle: quality.detail,
                        isSelected: settings.ffmpegResamplingQuality == quality
                    ) {
                        settings.ffmpegResamplingQuality = quality
                    }
                }
            }

            Section("Channel Mapping & Filtering (libavfilter)") {
                Toggle(isOn: $settings.ffmpegChannelMapping) {
                    VStack(alignment: .leading, spacing: 2) {
                        Text("Channel Mapping")
                        Text("Map surround beds and height channels to match the active speaker layout.")
                            .font(.caption)
                            .foregroundStyle(.secondary)
                    }
                }
                Toggle(isOn: $settings.ffmpegAudioFiltering) {
                    VStack(alignment: .leading, spacing: 2) {
                        Text("Audio Filtering")
                        Text("Enable libavfilter / AudioDSP normalization and EQ stages when active.")
                            .font(.caption)
                            .foregroundStyle(.secondary)
                    }
                }
            }

            Section {
                VStack(alignment: .leading, spacing: 6) {
                    Text("FFmpeg (libavcodec, libavformat, libavutil, libavfilter, libswresample, libavdevice) is integrated via AetherEngine under LGPL-3.0.")
                    Text("OpenJOC (chyinan/OpenJOC) provides clean-room E-AC-3 JOC object decoding & SADIE II binaural rendering when built via scripts/build-openjoc-xcframework.sh.")
                }
                .font(.caption)
                .foregroundStyle(.secondary)
            } header: {
                Text("Third-Party Audio Engines & Licenses")
            }
        }
        .listStyle(.insetGrouped)
        .navigationTitle("Advanced Audio Processing")
        .navigationBarTitleDisplayMode(.inline)
    }
}
