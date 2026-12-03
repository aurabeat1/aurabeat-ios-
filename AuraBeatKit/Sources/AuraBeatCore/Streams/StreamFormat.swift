import Foundation

// Ports StreamFormat from data/sources/MusicSource.kt. Shared by Sources, StreamResolution,
// Playback (stats for nerds), Downloads and Integrations.

/// What a source is about to hand the decoder, as far as the source will say.
///
/// Every field is optional because most are genuinely unknown until the bytes arrive: a server that
/// reports "flac" rarely reports the bit depth, and one that reports a bitrate is usually describing
/// a transcode it hasn't made yet. Nothing here is inferred — nil means "not stated", and the player
/// reports the decoder's own numbers once it has them. Compare the two rather than merging them: a
/// source claiming 24/192 and an output running at 16/48 is exactly what stats for nerds must show.
public struct StreamFormat: Codable, Hashable, Sendable {
    /// Container/codec as the source names it, lowercased: `flac`, `aac`, `opus`, `mp3`, `eac3-joc`.
    public var codec: String?
    public var kbps: Int?
    public var sampleRateHz: Int?
    public var bitDepth: Int?
    public var channels: Int?

    public init(codec: String? = nil, kbps: Int? = nil, sampleRateHz: Int? = nil, bitDepth: Int? = nil, channels: Int? = nil) {
        self.codec = codec?.lowercased()
        self.kbps = kbps
        self.sampleRateHz = sampleRateHz
        self.bitDepth = bitDepth
        self.channels = channels
    }

    /// The codec's short name, whether it arrived bare or inside a MIME type.
    private var codecName: String? {
        guard let codec else { return nil }
        let afterSlash = codec.split(separator: "/").last.map(String.init) ?? codec
        let beforeSemi = afterSlash.split(separator: ";", maxSplits: 1).first.map(String.init) ?? afterSlash
        let trimmed = beforeSemi.trimmingCharacters(in: .whitespacesAndNewlines).lowercased()
        return trimmed.isEmpty ? nil : trimmed
    }

    /// Whether this is a bit-exact copy of the master, decided on the codec alone. A lossless codec
    /// at any bitrate is lossless; a lossy one never is, whatever its sample rate. Unknown codec is
    /// nil, not false, so callers that care must say what they want done about it.
    public var isLossless: Bool? {
        guard let name = codecName else { return nil }
        return Self.losslessCodecs.contains(name) || name.hasPrefix("pcm_") || name == "raw"
    }

    /// Dolby Atmos decoded as E-AC-3 (JOC); deliberately distinct from lossless.
    public var isDolbyAtmos: Bool {
        guard let name = codecName else { return false }
        return Self.dolbyAtmosCodecs.contains(name)
    }

    /// Hi-Res: lossless above CD resolution (more than 16 bits or more than 48 kHz).
    public var isHiRes: Bool {
        guard isLossless == true else { return false }
        return (bitDepth ?? 0) > 16 || (sampleRateHz ?? 0) > 48_000
    }

    /// The codec under its usual name rather than its container's or FFmpeg's.
    public var codecLabel: String? {
        guard let name = codecName else { return nil }
        switch name {
        case "opus": return "Opus"
        case "aac", "mp4a-latm", "mp4a", "mp4", "m4a": return "AAC"
        case "vorbis": return "Vorbis"
        case "mp3", "mpeg", "mpeg-4": return "MP3"
        case "flac": return "FLAC"
        case "alac": return "ALAC"
        case "eac3", "ec-3", "eac3-joc", "ec3-joc", "dolby-atmos": return "E-AC-3"
        case "ac3": return "AC-3"
        default: return name.hasPrefix("pcm_") ? "PCM" : name.uppercased()
        }
    }

    /// "FLAC · 24-bit · 192 kHz", "MP3 · 44.1 kHz · 320 kbps", "E-AC-3 · 48 kHz · 768 kbps · 6 channels"
    /// — whichever parts are known; bitrate is dropped for lossless streams. "Unknown format" when nothing is.
    public var summary: String {
        var parts: [String] = []
        if let label = codecLabel { parts.append(label) }
        if let bitDepth { parts.append("\(bitDepth)-bit") }
        if let sampleRateHz { parts.append("\(Self.kilohertz(sampleRateHz)) kHz") }
        if let kbps, isLossless != true { parts.append("\(kbps) kbps") }
        if let channels {
            switch channels {
            case 1: parts.append("Mono")
            case 2: parts.append("Stereo")
            default: parts.append("\(channels) channels")
            }
        }
        return parts.isEmpty ? "Unknown format" : parts.joined(separator: " · ")
    }

    static func kilohertz(_ hz: Int) -> String {
        let text = String(format: "%.1f", Double(hz) / 1_000)
        return text.hasSuffix(".0") ? String(text.dropLast(2)) : text
    }

    public static let losslessCodecs: Set<String> = ["flac", "alac", "wav", "aiff", "ape", "wv", "wavpack", "dsf", "dff", "tta"]
    public static let dolbyAtmosCodecs: Set<String> = ["eac3", "ec-3", "eac3-joc", "ec3-joc", "dolby-atmos"]
}
