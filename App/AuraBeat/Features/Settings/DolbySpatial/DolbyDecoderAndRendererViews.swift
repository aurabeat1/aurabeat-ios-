import AuraBeatCore
import Playback
import PlaybackPolicy
import Sources
import SwiftUI

/// Screen: Dolby Quality — Select from all available Dolby Audio & Atmos quality tiers.
struct DolbyQualitySettingsView: View {
    @Environment(AppSettings.self) private var settings

    var body: some View {
        @Bindable var settings = settings
        let output = AudioOutputStatus.shared.current
        let hardwareEAC3 = DeviceCodecs.shared.playsDolbyAtmos

        List {
            Section {
                LiquidGlassCard(cornerRadius: 16) {
                    VStack(alignment: .leading, spacing: 8) {
                        HStack {
                            Text("Selected Dolby Quality")
                                .font(.caption.weight(.semibold))
                                .foregroundStyle(.secondary)
                            Spacer()
                            AudioStatusPill(
                                text: settings.dolbyQuality.bitrateLabel,
                                tone: settings.dolbyQuality.requiresAtmos ? .accent : .neutral
                            )
                        }
                        Text(settings.dolbyQuality.label)
                            .font(.headline)
                        Text(settings.dolbyQuality.detail)
                            .font(.caption)
                            .foregroundStyle(.secondary)
                    }
                }
                .listRowInsets(EdgeInsets(top: 8, leading: 16, bottom: 8, trailing: 16))
                .listRowBackground(Color.clear)
            }

            Section {
                ForEach(DolbyQuality.allCases) { quality in
                    let isSupported: Bool = {
                        switch quality {
                        case .auto, .dolbyStereo, .dolbyDigitalAC3:
                            return true
                        case .dolbyDigitalPlusEAC3, .atmosEAC3JOC448, .atmosEAC3JOC768:
                            return hardwareEAC3 || settings.decoderFallbackEnabled
                        case .atmosTrueHD:
                            // Decodable via FFmpeg (AetherEngine), full multichannel output requires >2 ch or binaural
                            return true
                        }
                    }()
                    let badge: String? = {
                        switch quality {
                        case .atmosTrueHD: return "Lossless"
                        case .atmosEAC3JOC768, .atmosEAC3JOC448: return "Atmos"
                        case .dolbyDigitalPlusEAC3: return "E-AC-3"
                        case .dolbyDigitalAC3: return "AC-3"
                        case .dolbyStereo: return "2.0"
                        case .auto: return nil
                        }
                    }()
                    DolbyOptionRow(
                        title: quality.label,
                        subtitle: "\(quality.bitrateLabel) · \(quality.detail)",
                        isSelected: settings.dolbyQuality == quality,
                        isEnabled: isSupported,
                        badge: badge
                    ) {
                        settings.dolbyQuality = quality
                        if quality != .dolbyStereo {
                            settings.dolbyAtmos = true
                        }
                    }
                }
            } header: {
                Text("Available Dolby Qualities")
            } footer: {
                Text("Stream availability depends on the source track. Ordinary stereo or lossless tracks (FLAC/ALAC/WAV) are never converted into fake Dolby Atmos. Active output: \(output.deviceName).")
            }
        }
        .listStyle(.insetGrouped)
        .navigationTitle("Dolby Quality")
        .navigationBarTitleDisplayMode(.inline)
    }
}

/// Screen 2: Audio Decoder — Automatic, FFmpeg, OpenJOC, Hardware (AudioToolbox), and Automatic Fallback.
struct AudioDecoderSettingsView: View {
    @Environment(AppSettings.self) private var settings

    var body: some View {
        @Bindable var settings = settings
        let diag = AudioPipelineDiagnostics.shared.current
        let openJOCCaps = OpenJOCBridge.capabilities
        let hardwareEAC3 = DeviceCodecs.shared.playsDolbyAtmos

        List {
            Section {
                LiquidGlassCard(cornerRadius: 16) {
                    VStack(alignment: .leading, spacing: 8) {
                        HStack {
                            Text("Active Decoder")
                                .font(.caption.weight(.semibold))
                                .foregroundStyle(.secondary)
                            Spacer()
                            AudioStatusPill(
                                text: diag.decoderFallbackOccurred ? "Fallback" : diag.decoderStatus,
                                tone: diag.decoderFallbackOccurred ? .amber : .green
                            )
                        }
                        Text(diag.activeDecoder)
                            .font(.headline)
                        Text(openJOCCaps.statusLabel)
                            .font(.caption)
                            .foregroundStyle(.secondary)
                    }
                }
                .listRowInsets(EdgeInsets(top: 8, leading: 16, bottom: 8, trailing: 16))
                .listRowBackground(Color.clear)
            }

            Section {
                ForEach(AudioDecoderMode.allCases) { mode in
                    let isCompatible: Bool = {
                        switch mode {
                        case .automatic, .ffmpeg: return true
                        case .openJOC: return openJOCCaps.isLinked
                        case .hardware: return hardwareEAC3
                        }
                    }()
                    let badge: String? = {
                        switch mode {
                        case .openJOC: return openJOCCaps.isLinked ? "JOC" : "Not Bundled"
                        case .ffmpeg: return "libavcodec"
                        case .hardware: return hardwareEAC3 ? "AudioToolbox" : "Unavailable"
                        case .automatic: return nil
                        }
                    }()
                    DolbyOptionRow(
                        title: mode.label,
                        subtitle: mode.detail,
                        isSelected: settings.audioDecoderMode == mode,
                        isEnabled: isCompatible || settings.decoderFallbackEnabled,
                        badge: badge
                    ) {
                        settings.audioDecoderMode = mode
                    }
                }
            } header: {
                Text("Decoder Selection")
            } footer: {
                Text("Ordinary FFmpeg decoding extracts the E-AC-3 5.1 bed and does not produce full Dolby Atmos object rendering. Use Automatic or OpenJOC for JOC object streams.")
            }

            Section {
                Toggle(isOn: $settings.decoderFallbackEnabled) {
                    VStack(alignment: .leading, spacing: 2) {
                        Text("Automatic Fallback")
                        Text("Fall back to AudioToolbox or FFmpeg if the preferred decoder is unavailable for a stream.")
                            .font(.caption)
                            .foregroundStyle(.secondary)
                    }
                }
            }
        }
        .listStyle(.insetGrouped)
        .navigationTitle("Audio Decoder")
        .navigationBarTitleDisplayMode(.inline)
    }
}

/// Screen 3: Spatial Renderer — Automatic, Native, Binaural Headphones, Multichannel Speakers, Custom Layout.
struct SpatialRendererSettingsView: View {
    @Environment(AppSettings.self) private var settings

    var body: some View {
        @Bindable var settings = settings
        let diag = AudioPipelineDiagnostics.shared.current
        let output = AudioOutputStatus.shared.current

        List {
            Section {
                LiquidGlassCard(cornerRadius: 16) {
                    VStack(alignment: .leading, spacing: 8) {
                        HStack {
                            Text("Active Spatial Renderer")
                                .font(.caption.weight(.semibold))
                                .foregroundStyle(.secondary)
                            Spacer()
                            AudioStatusPill(
                                text: diag.rendererStatus,
                                tone: diag.eac3JOCAvailable ? .accent : .neutral
                            )
                        }
                        Text(diag.activeRenderer)
                            .font(.headline)
                        Text("Stereo and ordinary lossless files bypass spatialization automatically.")
                            .font(.caption)
                            .foregroundStyle(.secondary)
                    }
                }
                .listRowInsets(EdgeInsets(top: 8, leading: 16, bottom: 8, trailing: 16))
                .listRowBackground(Color.clear)
            }

            Section {
                ForEach(SpatialRendererMode.allCases) { mode in
                    let isSupported: Bool = {
                        switch mode {
                        case .automatic, .nativeOutput, .binauralHeadphones:
                            return true
                        case .multichannelSpeakers:
                            return (output.maximumOutputChannels ?? 2) > 2 || output.routeKind == .hdmi || output.routeKind == .airPlay
                        case .customLayout:
                            return output.supports(settings.speakerLayout)
                        }
                    }()
                    DolbyOptionRow(
                        title: mode.label,
                        subtitle: isSupported ? mode.detail : "Requires multichannel hardware route (currently \(output.deviceName))",
                        isSelected: settings.spatialRendererMode == mode,
                        isEnabled: isSupported
                    ) {
                        settings.spatialRendererMode = mode
                    }
                }
            } header: {
                Text("Renderer Mode")
            }
        }
        .listStyle(.insetGrouped)
        .navigationTitle("Spatial Renderer")
        .navigationBarTitleDisplayMode(.inline)
    }
}
