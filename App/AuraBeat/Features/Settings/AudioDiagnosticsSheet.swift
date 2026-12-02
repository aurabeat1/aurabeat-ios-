import AuraBeatCore
import Playback
import PlaybackPolicy
import Sources
import SwiftUI

/// Picker + live status for **Audio Output Quality** (Auto, PCM 16/24/32-bit Int, 32-bit Float).
/// Only options genuinely supported by the active hardware route are selectable.
struct AudioOutputQualitySheet: View {
    @Environment(AppSettings.self) private var settings
    @Environment(PlayerController.self) private var player
    @Environment(\.dismiss) private var dismiss

    var body: some View {
        let output = AudioOutputStatus.shared.current
        let stats = PlayerQuality.snapshot(player: player)
        NavigationStack {
            List {
                Section {
                    ForEach(AudioOutputQuality.allCases) { option in
                        let supported = output.supports(option)
                        Button {
                            guard supported else { return }
                            settings.audioOutputQuality = option
                        } label: {
                            HStack(spacing: 12) {
                                VStack(alignment: .leading, spacing: 3) {
                                    Text(option.label)
                                        .font(.body)
                                        .foregroundStyle(supported ? .primary : .secondary)
                                    Text(supported ? option.detail : "Unsupported on \(output.deviceName)")
                                        .font(.caption)
                                        .foregroundStyle(.secondary)
                                }
                                Spacer()
                                if settings.audioOutputQuality == option {
                                    Image(systemName: "checkmark")
                                        .font(.body.weight(.semibold))
                                        .foregroundStyle(Color.accentColor)
                                }
                            }
                            .contentShape(Rectangle())
                        }
                        .buttonStyle(.plain)
                        .disabled(!supported)
                    }
                } header: {
                    Text("Audio Output Quality")
                } footer: {
                    Text("iOS Core Audio mixes internally in 32-bit Float. Hardware DAC bit depth depends on the connected route and is never upsampled or faked.")
                }

                Section("Live Output Status") {
                    DiagnosticRow("Sample Rate", value: rateText(output.outputSampleRateHz))
                    DiagnosticRow("Output Format", value: settings.audioOutputQuality.label)
                    DiagnosticRow("Source Bit Depth", value: stats?.bitDepth.map { "\($0)-bit" } ?? "—")
                    DiagnosticRow("Processing Bit Depth", value: output.dspFormat ?? "Float32 (Core Audio)")
                    DiagnosticRow("Actual Hardware Output", value: output.hardwareBitDepthDescription)
                    DiagnosticRow("Resampling Status", value: output.resamplingStatus(sourceRateHz: stats?.sampleRateHz))
                    DiagnosticRow("Audio Engine Status", value: engineStatus(output: output))
                }
            }
            .navigationTitle("Audio Output Quality")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .confirmationAction) {
                    Button(L10n.done) { dismiss() }
                }
            }
        }
    }

    private func rateText(_ hz: Int?) -> String {
        guard let hz, hz > 0 else { return "—" }
        return "\(AudioOutputStatus.Snapshot.kilohertz(hz)) kHz (\(hz) Hz)"
    }

    private func engineStatus(output: AudioOutputStatus.Snapshot) -> String {
        if player.signalPath == .spatialPassthrough {
            return "\(output.sink) · Dolby Atmos Spatial"
        }
        return output.sink
    }
}

/// Detailed audio diagnostics distinguishing **Source**, **Internal Processing**, and **Hardware Output**.
struct AudioDiagnosticsSheet: View {
    @Environment(AppSettings.self) private var settings
    @Environment(PlayerController.self) private var player
    @Environment(\.dismiss) private var dismiss

    var body: some View {
        let output = AudioOutputStatus.shared.current
        let stats = PlayerQuality.snapshot(player: player)
        NavigationStack {
            List {
                Section("Source") {
                    DiagnosticRow("Source Codec", value: NerdStats.codecLabel(stats?.mimeType) ?? "—")
                    DiagnosticRow("Source Sample Rate", value: hzText(stats?.sampleRateHz))
                    DiagnosticRow("Source Bit Depth", value: stats?.bitDepth.map { "\($0)-bit" } ?? "—")
                }

                Section("Internal Processing") {
                    DiagnosticRow("Internal Processing Format", value: output.dspFormat ?? "Float32 non-interleaved")
                    DiagnosticRow("Output PCM Format", value: settings.audioOutputQuality.label)
                    DiagnosticRow("Resampling Status", value: output.resamplingStatus(sourceRateHz: stats?.sampleRateHz))
                }

                Section("Hardware Output") {
                    DiagnosticRow("Output Device", value: output.deviceName)
                    DiagnosticRow("Actual Hardware Sample Rate", value: hzText(output.hardwareSampleRateHz))
                    DiagnosticRow("Actual Hardware Bit Depth", value: output.hardwareBitDepthDescription)
                    DiagnosticRow("Channel Count", value: output.outputChannels.map { "\($0) ch" } ?? "—")
                    DiagnosticRow("Audio Engine", value: player.signalPath == .spatialPassthrough ? "\(output.sink) (Atmos)" : output.sink)
                    DiagnosticRow("Dolby Atmos (E-AC-3 JOC)", value: DeviceCodecs.shared.playsDolbyAtmos ? "Supported" : "Unavailable")
                }
            }
            .navigationTitle("Audio Diagnostics")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .confirmationAction) {
                    Button(L10n.done) { dismiss() }
                }
            }
        }
    }

    private func hzText(_ hz: Int?) -> String {
        guard let hz, hz > 0 else { return "—" }
        return "\(AudioOutputStatus.Snapshot.kilohertz(hz)) kHz (\(hz) Hz)"
    }
}

private struct DiagnosticRow: View {
    let title: String
    let value: String

    init(_ title: String, value: String) {
        self.title = title
        self.value = value
    }

    var body: some View {
        HStack {
            Text(title)
                .foregroundStyle(.primary)
            Spacer()
            Text(value)
                .foregroundStyle(.secondary)
                .multilineTextAlignment(.trailing)
        }
        .font(.subheadline)
    }
}
