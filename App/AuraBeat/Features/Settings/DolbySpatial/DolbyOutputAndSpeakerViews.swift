import AuraBeatCore
import Playback
import PlaybackPolicy
import SwiftUI

/// Screen 4: Headphone Spatial Audio — Binaural HRTF profile, head tracking, and stereo widening note.
struct HeadphoneSpatialAudioView: View {
    @Environment(AppSettings.self) private var settings

    var body: some View {
        @Bindable var settings = settings
        let output = AudioOutputStatus.shared.current
        let openJOCLinked = OpenJOCBridge.capabilities.isLinked

        List {
            Section {
                LiquidGlassCard(cornerRadius: 16) {
                    VStack(alignment: .leading, spacing: 8) {
                        HStack {
                            Text("Headphone Route")
                                .font(.caption.weight(.semibold))
                                .foregroundStyle(.secondary)
                            Spacer()
                            AudioStatusPill(
                                text: output.systemSpatialAudioEnabled ? "Spatial On" : output.routeKind.routeName,
                                tone: output.systemSpatialAudioEnabled ? .accent : .neutral
                            )
                        }
                        Text(output.deviceName)
                            .font(.headline)
                        Text(output.systemSpatialAudioEnabled
                             ? "System head-tracked Spatial Audio is active on this route."
                             : "Using selected binaural profile for Atmos/multichannel streams.")
                            .font(.caption)
                            .foregroundStyle(.secondary)
                    }
                }
                .listRowInsets(EdgeInsets(top: 8, leading: 16, bottom: 8, trailing: 16))
                .listRowBackground(Color.clear)
            }

            Section {
                ForEach(BinauralHeadphoneProfile.allCases) { profile in
                    let supported = profile != .openJOCSadieII || openJOCLinked
                    DolbyOptionRow(
                        title: profile.label,
                        subtitle: supported ? profile.detail : "Requires OpenJOC XCFramework (run scripts/build-openjoc-xcframework.sh)",
                        isSelected: settings.binauralHeadphoneProfile == profile,
                        isEnabled: supported,
                        badge: profile == .openJOCSadieII ? "HRTF" : nil
                    ) {
                        settings.binauralHeadphoneProfile = profile
                    }
                }
            } header: {
                Text("Binaural Rendering Profile")
            }

            Section {
                Toggle(isOn: $settings.headTrackingEnabled) {
                    VStack(alignment: .leading, spacing: 2) {
                        Text("Head Tracking")
                        Text("Follow head movement on AirPods & supported Spatial Audio headphones.")
                            .font(.caption)
                            .foregroundStyle(.secondary)
                    }
                }
                .disabled(!output.systemSpatialAudioEnabled && !openJOCLinked)
            } footer: {
                Text("Stereo tracks use AuraBeat's Stereo Expand DSP when enabled, and are never converted into fake Dolby Atmos.")
            }
        }
        .listStyle(.insetGrouped)
        .navigationTitle("Headphone Spatial Audio")
        .navigationBarTitleDisplayMode(.inline)
    }
}

/// Screen 5: Speaker Configuration — 2.0, 5.1, 7.1, 5.1.4, 7.1.4 gated by actual output hardware.
struct SpeakerConfigurationView: View {
    @Environment(AppSettings.self) private var settings

    var body: some View {
        @Bindable var settings = settings
        let output = AudioOutputStatus.shared.current

        List {
            Section {
                LiquidGlassCard(cornerRadius: 16) {
                    VStack(alignment: .leading, spacing: 8) {
                        HStack {
                            Text("Hardware Channel Capacity")
                                .font(.caption.weight(.semibold))
                                .foregroundStyle(.secondary)
                            Spacer()
                            AudioStatusPill(
                                text: "\(output.maximumOutputChannels ?? output.outputChannels ?? 2) ch Max",
                                tone: (output.maximumOutputChannels ?? 2) > 2 ? .green : .neutral
                            )
                        }
                        Text(output.deviceName)
                            .font(.headline)
                        Text("Only layouts supported by the active output route are enabled.")
                            .font(.caption)
                            .foregroundStyle(.secondary)
                    }
                }
                .listRowInsets(EdgeInsets(top: 8, leading: 16, bottom: 8, trailing: 16))
                .listRowBackground(Color.clear)
            }

            Section {
                ForEach(SpeakerLayout.allCases) { layout in
                    let supported = output.supports(layout)
                    DolbyOptionRow(
                        title: layout.label,
                        subtitle: supported
                            ? layout.detail
                            : "Requires \(layout.channelCount)-channel output (current route supports \(output.maximumOutputChannels ?? output.outputChannels ?? 2) ch)",
                        isSelected: settings.speakerLayout == layout,
                        isEnabled: supported,
                        badge: layout.hasHeightChannels ? "Atmos" : nil
                    ) {
                        settings.speakerLayout = layout
                    }
                }
            } header: {
                Text("Target Speaker Layout")
            } footer: {
                Text("Connect an HDMI receiver, DisplayPort interface, or multichannel AirPlay target to unlock 5.1, 7.1, 5.1.4, or 7.1.4 layouts.")
            }
        }
        .listStyle(.insetGrouped)
        .navigationTitle("Speaker Configuration")
        .navigationBarTitleDisplayMode(.inline)
    }
}

/// Screen 6: Audio Output — Active route picker, PCM output quality, hardware sample rate, passthrough.
struct DolbyAudioOutputView: View {
    @Environment(AppSettings.self) private var settings

    var body: some View {
        @Bindable var settings = settings
        let output = AudioOutputStatus.shared.current

        List {
            Section {
                LiquidGlassCard(cornerRadius: 16) {
                    VStack(alignment: .leading, spacing: 10) {
                        HStack {
                            VStack(alignment: .leading, spacing: 2) {
                                Text("Active Output Device")
                                    .font(.caption.weight(.semibold))
                                    .foregroundStyle(.secondary)
                                Text(output.deviceName)
                                    .font(.headline)
                            }
                            Spacer()
                            PlayerRoutePicker(invisible: false)
                                .frame(width: 36, height: 36)
                        }
                        Divider().overlay(Color.white.opacity(0.1))
                        DolbyMetricRow(title: "Route Type", value: output.routeKind.routeName)
                        DolbyMetricRow(
                            title: "Hardware Sample Rate",
                            value: output.hardwareSampleRateHz.map { "\(AudioOutputStatus.Snapshot.kilohertz($0)) kHz" } ?? "—"
                        )
                        DolbyMetricRow(title: "Hardware Bit Depth", value: output.hardwareBitDepthDescription)
                        DolbyMetricRow(
                            title: "Spatial / Atmos Passthrough",
                            value: output.passthroughAvailable ? "Available" : "Unavailable",
                            valueColor: output.passthroughAvailable ? .green : .secondary
                        )
                    }
                }
                .listRowInsets(EdgeInsets(top: 8, leading: 16, bottom: 8, trailing: 16))
                .listRowBackground(Color.clear)
            }

            Section {
                Toggle(isOn: $settings.atmosPassthroughEnabled) {
                    VStack(alignment: .leading, spacing: 2) {
                        Text("Hardware Spatial Passthrough")
                        Text("Pass E-AC-3 JOC directly to AirPods Spatial Audio, AirPlay, or HDMI receivers.")
                            .font(.caption)
                            .foregroundStyle(.secondary)
                    }
                }
            }

            Section("PCM Output Format") {
                ForEach(AudioOutputQuality.allCases) { quality in
                    let supported = output.supports(quality)
                    DolbyOptionRow(
                        title: quality.label,
                        subtitle: supported ? quality.detail : "Unsupported on \(output.deviceName)",
                        isSelected: settings.audioOutputQuality == quality,
                        isEnabled: supported
                    ) {
                        settings.audioOutputQuality = quality
                    }
                }
            }
        }
        .listStyle(.insetGrouped)
        .navigationTitle("Audio Output")
        .navigationBarTitleDisplayMode(.inline)
    }
}
