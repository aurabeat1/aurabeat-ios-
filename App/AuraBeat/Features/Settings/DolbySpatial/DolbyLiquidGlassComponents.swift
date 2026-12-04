import AuraBeatCore
import PlaybackPolicy
import SwiftUI

/// Routes `AppRoute.dolbySpatial(DolbySpatialPage)` to the corresponding settings screen.
struct DolbySpatialDestinationView: View {
    let page: DolbySpatialPage

    var body: some View {
        switch page {
        case .overview:
            DolbyAtmosOverviewView()
        case .dolbyQuality:
            DolbyQualitySettingsView()
        case .decoder:
            AudioDecoderSettingsView()
        case .spatialRenderer:
            SpatialRendererSettingsView()
        case .headphones:
            HeadphoneSpatialAudioView()
        case .speakers:
            SpeakerConfigurationView()
        case .audioOutput:
            DolbyAudioOutputView()
        case .diagnostics:
            DolbyDiagnosticsView()
        case .advancedProcessing:
            AdvancedAudioProcessingView()
        }
    }
}

/// Dark Apple-inspired Liquid Glass surface used across Dolby & Spatial Audio cards.
struct LiquidGlassCard<Content: View>: View {
    var cornerRadius: CGFloat = 20
    @ViewBuilder var content: () -> Content

    var body: some View {
        content()
            .padding(16)
            .background {
                RoundedRectangle(cornerRadius: cornerRadius, style: .continuous)
                    .fill(.ultraThinMaterial)
                    .overlay {
                        RoundedRectangle(cornerRadius: cornerRadius, style: .continuous)
                            .fill(
                                LinearGradient(
                                    colors: [
                                        Color.white.opacity(0.08),
                                        Color.white.opacity(0.02),
                                        Color.clear
                                    ],
                                    startPoint: .topLeading,
                                    endPoint: .bottomTrailing
                                )
                            )
                    }
                    .overlay {
                        RoundedRectangle(cornerRadius: cornerRadius, style: .continuous)
                            .strokeBorder(
                                LinearGradient(
                                    colors: [
                                        Color.white.opacity(0.22),
                                        Color.white.opacity(0.06)
                                    ],
                                    startPoint: .topLeading,
                                    endPoint: .bottomTrailing
                                ),
                                lineWidth: 0.75
                            )
                    }
            }
    }
}

/// Compact status pill for decoder, Atmos, lossless, or fallback states.
struct AudioStatusPill: View {
    enum Tone {
        case accent, green, amber, neutral, red

        var color: Color {
            switch self {
            case .accent: return .accentColor
            case .green: return .green
            case .amber: return .orange
            case .neutral: return .secondary
            case .red: return .red
            }
        }
    }

    let text: String
    var tone: Tone = .accent

    var body: some View {
        Text(text.uppercased())
            .font(.caption2.weight(.semibold))
            .tracking(0.4)
            .foregroundStyle(tone.color)
            .padding(.horizontal, 8)
            .padding(.vertical, 3)
            .background(tone.color.opacity(0.16), in: Capsule())
    }
}

/// Key/value metric row with monospaced digits for audio telemetry.
struct DolbyMetricRow: View {
    let title: String
    let value: String
    var valueColor: Color = .secondary

    var body: some View {
        HStack(alignment: .firstTextBaseline, spacing: 12) {
            Text(title)
                .font(.subheadline)
                .foregroundStyle(.primary)
            Spacer()
            Text(value)
                .font(.subheadline.monospacedDigit())
                .foregroundStyle(valueColor)
                .multilineTextAlignment(.trailing)
        }
        .padding(.vertical, 3)
    }
}

/// Selectable Liquid Glass option row with smooth selection animation and optional hardware gating.
struct DolbyOptionRow: View {
    let title: String
    let subtitle: String
    let isSelected: Bool
    var isEnabled: Bool = true
    var badge: String?
    let action: () -> Void

    var body: some View {
        Button {
            guard isEnabled else { return }
            withAnimation(.snappy(duration: 0.22)) {
                action()
            }
        } label: {
            HStack(spacing: 12) {
                VStack(alignment: .leading, spacing: 3) {
                    HStack(spacing: 8) {
                        Text(title)
                            .font(.body.weight(isSelected ? .semibold : .regular))
                            .foregroundStyle(isEnabled ? .primary : .secondary)
                        if let badge {
                            AudioStatusPill(text: badge, tone: isEnabled ? .accent : .neutral)
                        }
                    }
                    Text(subtitle)
                        .font(.caption)
                        .foregroundStyle(.secondary)
                        .fixedSize(horizontal: false, vertical: true)
                }
                Spacer(minLength: 8)
                Image(systemName: isSelected ? "checkmark.circle.fill" : "circle")
                    .font(.title3)
                    .foregroundStyle(isSelected ? Color.accentColor : Color.secondary.opacity(0.45))
                    .contentTransition(.symbolEffect(.replace))
            }
            .padding(.vertical, 4)
            .contentShape(Rectangle())
            .opacity(isEnabled ? 1 : 0.45)
        }
        .buttonStyle(.plain)
        .disabled(!isEnabled)
    }
}
