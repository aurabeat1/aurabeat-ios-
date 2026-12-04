import AuraBeatCore
import Playback
import PlaybackPolicy
import SwiftUI

/// Screen 1: Dolby Atmos Overview — live detection, codec, JOC availability, decoder, renderer,
/// active audio output, channel configuration, and quick navigation to sub-screens.
struct DolbyAtmosOverviewView: View {
    @Environment(AppSettings.self) private var settings
    @Environment(AppRouter.self) private var router
    @Environment(\.horizontalSizeClass) private var sizeClass

    var body: some View {
        let diag = AudioPipelineDiagnostics.shared.current
        let output = AudioOutputStatus.shared.current

        ScrollView {
            VStack(spacing: 16) {
                // Hero Status Card
                LiquidGlassCard {
                    VStack(alignment: .leading, spacing: 14) {
                        HStack(alignment: .center, spacing: 12) {
                            ZStack {
                                Circle()
                                    .fill(diag.eac3JOCAvailable ? Color.accentColor.opacity(0.22) : Color.white.opacity(0.08))
                                    .frame(width: 46, height: 46)
                                Image(systemName: diag.eac3JOCAvailable ? "hifispeaker.2.fill" : "waveform")
                                    .font(.title3.weight(.semibold))
                                    .foregroundStyle(diag.eac3JOCAvailable ? Color.accentColor : .primary)
                            }
                            VStack(alignment: .leading, spacing: 2) {
                                Text("Dolby Atmos & Spatial")
                                    .font(.headline)
                                Text(diag.atmosDetection.rawValue)
                                    .font(.subheadline)
                                    .foregroundStyle(diag.eac3JOCAvailable ? Color.accentColor : .secondary)
                            }
                            Spacer()
                            AudioStatusPill(
                                text: diag.eac3JOCAvailable ? "Atmos Active" : (diag.isLosslessInput ? "Lossless" : "Standard"),
                                tone: diag.eac3JOCAvailable ? .accent : (diag.isLosslessInput ? .green : .neutral)
                            )
                        }

                        Divider().overlay(Color.white.opacity(0.1))

                        DolbyMetricRow(title: "Current Codec", value: diag.inputCodec)
                        DolbyMetricRow(
                            title: "E-AC-3 JOC Availability",
                            value: diag.eac3JOCAvailable ? "Detected in Stream" : (OpenJOCBridge.capabilities.isLinked ? "Ready (OpenJOC)" : "AudioToolbox Ready")
                        )
                        DolbyMetricRow(title: "Decoder Status", value: "\(diag.activeDecoder) · \(diag.decoderStatus)")
                        DolbyMetricRow(title: "Renderer Status", value: "\(diag.activeRenderer) · \(diag.rendererStatus)")
                        DolbyMetricRow(title: "Active Audio Output", value: output.deviceName)
                        DolbyMetricRow(title: "Channel Configuration", value: diag.channelConfiguration)
                    }
                }
                .animation(.easeInOut(duration: 0.25), value: diag)

                // Responsive Sub-screen Navigation Grid
                let columns = sizeClass == .regular
                    ? [GridItem(.flexible(), spacing: 12), GridItem(.flexible(), spacing: 12)]
                    : [GridItem(.flexible())]

                LazyVGrid(columns: columns, spacing: 12) {
                    overviewTile(
                        page: .dolbyQuality,
                        symbol: "dial.high.fill",
                        title: "Dolby Quality",
                        detail: settings.dolbyQuality.shortLabel
                    )
                    overviewTile(
                        page: .decoder,
                        symbol: "cpu",
                        title: "Audio Decoder",
                        detail: settings.audioDecoderMode.label
                    )
                    overviewTile(
                        page: .spatialRenderer,
                        symbol: "dot.radiowaves.left.and.right",
                        title: "Spatial Renderer",
                        detail: settings.spatialRendererMode.label
                    )
                    overviewTile(
                        page: .headphones,
                        symbol: "airpodspro",
                        title: "Headphone Spatial Audio",
                        detail: settings.binauralHeadphoneProfile.label
                    )
                    overviewTile(
                        page: .speakers,
                        symbol: "hifispeaker.and.appletv.fill",
                        title: "Speaker Configuration",
                        detail: settings.speakerLayout.label
                    )
                    overviewTile(
                        page: .audioOutput,
                        symbol: "airplayaudio",
                        title: "Audio Output",
                        detail: output.summary
                    )
                    overviewTile(
                        page: .diagnostics,
                        symbol: "waveform.badge.magnifyingglass",
                        title: "Dolby Diagnostics",
                        detail: "Input, metadata, decoder & output"
                    )
                    overviewTile(
                        page: .advancedProcessing,
                        symbol: "slider.horizontal.2.square",
                        title: "Advanced Audio Processing",
                        detail: settings.avoidUnnecessaryTranscoding ? "Lossless Preserved" : "Custom"
                    )
                }
            }
            .padding(16)
        }
        .background(Color(uiColor: .systemGroupedBackground))
        .navigationTitle("Dolby Atmos Overview")
        .navigationBarTitleDisplayMode(.inline)
    }

    private func overviewTile(page: DolbySpatialPage, symbol: String, title: String, detail: String) -> some View {
        Button {
            router.open(.dolbySpatial(page))
        } label: {
            LiquidGlassCard(cornerRadius: 16) {
                HStack(spacing: 12) {
                    Image(systemName: symbol)
                        .font(.title3)
                        .foregroundStyle(Color.accentColor)
                        .frame(width: 28)
                    VStack(alignment: .leading, spacing: 2) {
                        Text(title)
                            .font(.subheadline.weight(.semibold))
                            .foregroundStyle(.primary)
                        Text(detail)
                            .font(.caption)
                            .foregroundStyle(.secondary)
                            .lineLimit(1)
                    }
                    Spacer()
                    Image(systemName: "chevron.right")
                        .font(.caption.weight(.semibold))
                        .foregroundStyle(.tertiary)
                }
            }
        }
        .buttonStyle(.plain)
    }
}
