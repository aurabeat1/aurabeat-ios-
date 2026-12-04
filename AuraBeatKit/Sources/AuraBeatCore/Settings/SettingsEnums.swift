import Foundation

// Ports the enums and small value types declared in data/settings/AppSettings.kt.
// Raw values are the Android enum names: they are what is persisted and what a backup carries.

/// Streaming ceiling, one per kind of connection (see ``AppSettings/audioQualityWifi`` and
/// ``AppSettings/audioQualityCellular``).
///
/// On the YouTube path Medium, High and Lossless all mean "the best available format"; what tells
/// them apart is which other sources may answer *before* YouTube is asked (``permits(_:)``):
/// - Lossless: the user's addons and JioSaavn both asked.
/// - High: addons skipped, JioSaavn asked.
/// - Medium and Low: both skipped; YouTube alone, capped at ``maxKbps``.
public enum AudioQuality: String, Codable, Hashable, Sendable, CaseIterable, Identifiable {
    case low = "LOW"
    case medium = "MEDIUM"
    case high = "HIGH"
    case lossless = "LOSSLESS"

    public var id: String { rawValue }

    /// The bitrate ceiling on the YouTube path; nil means uncapped.
    public var maxKbps: Int? { self == .low ? 64 : nil }

    public var label: String {
        switch self {
        case .low: return "Low"
        case .medium: return "Medium"
        case .high: return "High"
        case .lossless: return "Lossless"
        }
    }

    public var detail: String {
        switch self {
        case .low: return "~64 kbps · smallest download"
        case .medium: return "Best available from YouTube"
        case .high: return "JioSaavn up to 320kbps, YouTube fallback"
        case .lossless: return "Your addons + JioSaavn, bit-exact where available"
        }
    }

    /// What the ceiling costs over an hour of listening: the only part a metered user cares about.
    public var hourly: String {
        switch self {
        case .low: return "29 MB/hr"
        case .medium: return "77 MB/hr"
        case .high: return "144 MB/hr"
        case .lossless: return "300+ MB/hr"
        }
    }

    /// Whether a stream started under this ceiling may be served by `kind`.
    ///
    /// Asked per stream rather than written into the Sources screen's switches: a ceiling is a
    /// property of the connection in force, the switches are the user's standing choice, and storing
    /// the first in the second loses the second (picking a mobile-data rung used to turn sources off
    /// while sitting on Wi-Fi). YouTube is permitted on every rung.
    public func permits(_ kind: SourceKind) -> Bool {
        switch self {
        case .lossless:
            return true
        case .high:
            // No lossless answer is wanted, and a source that can serve one is the slow half of the
            // list: an addon fronting several catalogues walks them all before answering.
            return !kind.canServeLossless
        case .medium, .low:
            return kind == .youtube
        }
    }
}

/// What to keep when a track is saved to the device.
///
/// Deliberately not ``AudioQuality``: that budgets a *stream*, priced per hour because the bytes are
/// spent on every replay. A download is paid for once and kept, so the figure that decides it is
/// per track, and the rung worth defaulting to is the top one.
public enum DownloadQuality: String, Codable, Hashable, Sendable, CaseIterable, Identifiable {
    case standard = "STANDARD"
    case high = "HIGH"
    case lossless = "LOSSLESS"

    public var id: String { rawValue }

    /// Ceiling for the YouTube ladder; nil means whichever rung is best.
    public var maxKbps: Int? { self == .standard ? 128 : nil }

    /// Whether a source's bit-exact file is worth keeping, or a transcode will do.
    public var keepsLossless: Bool { self == .lossless }

    public var label: String {
        switch self {
        case .standard: return "Standard"
        case .high: return "High"
        case .lossless: return "Lossless"
        }
    }

    public var detail: String {
        switch self {
        case .standard: return "~128 kbps AAC · fits more on the device"
        case .high: return "Best audio on offer; source quality first"
        case .lossless: return "Bit-exact if a source has it, best AAC if not"
        }
    }

    /// Roughly what one four-minute track costs at this rung.
    public var perTrack: String {
        switch self {
        case .standard: return "~4 MB"
        case .high: return "~8 MB"
        case .lossless: return "~35 MB"
        }
    }
}

public enum ThemeMode: String, Codable, Hashable, Sendable, CaseIterable, Identifiable {
    case system = "SYSTEM"
    case light = "LIGHT"
    case dark = "DARK"

    public var id: String { rawValue }

    public var label: String {
        switch self {
        case .system: return "System"
        case .light: return "Light"
        case .dark: return "Dark"
        }
    }
}

/// Which of the equaliser's two tabs drives the sound. One at a time: they are two descriptions of
/// the same curve, and summing them would let a centred tone pad still alter what the sliders said.
public enum EqualizerMode: String, Codable, Hashable, Sendable, CaseIterable {
    /// The tone pad: tilt, contour, and how wide each is.
    case dynamic = "DYNAMIC"
    /// Seven sliders and a preset list.
    case manual = "MANUAL"
}

/// When a track starts on a ranked source (an add-on) rather than on YouTube with the quality
/// upgrade following (the "Direct source stream" setting).
public enum DirectSourceStream: String, Codable, Hashable, Sendable, CaseIterable {
    /// YouTube starts every track at once; the upgrade swaps a better copy in.
    case off = "OFF"
    /// Read-ahead asks the ranked sources for the tracks ahead, and a track it found a copy for
    /// starts on that copy. Any other track (a search result, an album, a link) starts on YouTube.
    case queueOnly = "QUEUE_ONLY"
    /// Every track waits for the ranked sources, up to ``StreamRequest/waitsForSources``'s cap.
    case always = "ALWAYS"
}

/// CPU budget for Automix's background analysis (not its audible mix algorithm).
public enum AutomixPerformanceMode: String, Codable, Hashable, Sendable, CaseIterable {
    case efficient = "EFFICIENT"
    case balanced = "BALANCED"
    case performance = "PERFORMANCE"

    public var inferenceThreads: Int {
        switch self {
        case .efficient: return 1
        case .balanced: return 2
        case .performance: return 4
        }
    }
}

/// Ordering for the Downloads and imported-music libraries.
public enum LocalMusicSort: String, Codable, Hashable, Sendable, CaseIterable {
    case titleAsc = "TITLE_ASC"
    case titleDesc = "TITLE_DESC"
    case dateAdded = "DATE_ADDED"
    case dateModified = "DATE_MODIFIED"
}

/// Ordering for a Library "Show all" grid (playlists or albums). A card only carries a title, so
/// there is nothing date-based to offer.
public enum LibrarySort: String, Codable, Hashable, Sendable, CaseIterable {
    /// The order the shelf arrived in: YouTube Music's own.
    case `default` = "DEFAULT"
    case titleAsc = "TITLE_ASC"
    case titleDesc = "TITLE_DESC"
}

/// Ordering for the track list on an album or playlist page. A playlist's running order is the
/// order songs were added in (YouTube appends each addition), so read backwards it *is* a date
/// order, newest first.
public enum SongSort: String, Codable, Hashable, Sendable, CaseIterable {
    case `default` = "DEFAULT"
    case titleAsc = "TITLE_ASC"
    case titleDesc = "TITLE_DESC"
    case dateAddedAsc = "DATE_ADDED_ASC"
    case dateAddedDesc = "DATE_ADDED_DESC"
}

/// Display mode for music lists: compact rows or grid cards.
public enum LibraryViewType: String, Codable, Hashable, Sendable, CaseIterable {
    case list = "LIST"
    case grid = "GRID"
}

/// The surface that was last open inside the expanded player.
public enum LastPlayerScreen: String, Codable, Hashable, Sendable, CaseIterable {
    case main = "MAIN"
    case lyrics = "LYRICS"
    case queue = "QUEUE"
}

/// Off, all or one. Raw values are Media3's `REPEAT_MODE_*` ints, which is what Android persists
/// under `repeat_mode`.
public enum RepeatMode: Int, Codable, Hashable, Sendable, CaseIterable {
    case off = 0
    case one = 1
    case all = 2
}

/// Where one track stands in Automix's analysis.
///
/// The no-result states are kept apart because they call for different reactions: `waiting`
/// resolves once bytes arrive, `analysing` in a few seconds, `failed` never.
public enum TrackAnalysisState: String, Codable, Hashable, Sendable, CaseIterable {
    /// Nothing in flight and no result, usually waiting on bytes.
    case waiting = "WAITING"
    /// Decode and inference running now.
    case analysing = "ANALYSING"
    /// Measured, with a tempo the planner can use.
    case analysed = "ANALYSED"
    /// Measured off the track's opening, with the whole-track pass running to replace the numbers.
    case refining = "REFINING"
    /// Tried and came back with nothing usable; nothing further will happen on its own.
    case failed = "FAILED"
}

/// Both sides of the next transition, for stats for nerds. A transition needs *both* tracks
/// measured before it can beat-match, so reporting them separately explains a plain crossfade.
public struct SmartAnalysis: Codable, Hashable, Sendable {
    public var current: TrackAnalysisState
    public var next: TrackAnalysisState

    public init(current: TrackAnalysisState = .waiting, next: TrackAnalysisState = .waiting) {
        self.current = current
        self.next = next
    }
}

/// A span of the playing track, in fractions of its duration, that the next transition is planned
/// to occupy.
public struct TransitionWindow: Codable, Hashable, Sendable {
    public var start: Double
    public var end: Double

    public init(start: Double, end: Double) {
        self.start = start
        self.end = end
    }
}

/// Requested PCM / Float32 output quality mode for Core Audio playback.
///
/// iOS Core Audio's system mixer always runs internally in 32-bit Float; hardware DAC output
/// bit depth is determined by the active route (e.g., 24-bit on USB/wired DACs, 16-bit on AirPlay).
public enum AudioOutputQuality: String, Codable, Hashable, Sendable, CaseIterable, Identifiable {
    case auto = "AUTO"
    case pcm16 = "PCM_16"
    case pcm24 = "PCM_24"
    case pcm32Int = "PCM_32_INT"
    case pcm32Float = "PCM_32_FLOAT"

    public var id: String { rawValue }

    public var label: String {
        switch self {
        case .auto: return "Auto (Recommended)"
        case .pcm16: return "PCM 16-bit"
        case .pcm24: return "PCM 24-bit"
        case .pcm32Int: return "PCM 32-bit Integer"
        case .pcm32Float: return "PCM 32-bit Float"
        }
    }

    public var detail: String {
        switch self {
        case .auto: return "Preserves source format and hardware route capabilities"
        case .pcm16: return "Signed 16-bit integer PCM"
        case .pcm24: return "24-bit packed/native PCM (USB & wired DACs)"
        case .pcm32Int: return "Signed 32-bit integer PCM"
        case .pcm32Float: return "IEEE 754 32-bit floating-point processing"
        }
    }

    public var bitDepth: Int? {
        switch self {
        case .auto: return nil
        case .pcm16: return 16
        case .pcm24: return 24
        case .pcm32Int, .pcm32Float: return 32
        }
    }

    public var isFloat: Bool { self == .pcm32Float }

    /// Standard high-resolution PCM sample rates supported by Core Audio / USB DACs.
    public static let supportedSampleRatesHz: [Int] = [
        44_100, 48_000, 88_200, 96_000, 176_400, 192_000, 352_800, 384_000,
    ]
}

// MARK: - Dolby & Spatial Audio / FFmpeg Engine Enums

/// Preferred audio decoder selection for playback.
public enum AudioDecoderMode: String, Codable, Hashable, Sendable, CaseIterable, Identifiable {
    case automatic = "AUTOMATIC"
    case ffmpeg = "FFMPEG"
    case openJOC = "OPENJOC"
    case hardware = "HARDWARE"

    public var id: String { rawValue }

    public var label: String {
        switch self {
        case .automatic: return "Automatic (Recommended)"
        case .ffmpeg: return "FFmpeg (libavcodec)"
        case .openJOC: return "OpenJOC (E-AC-3 JOC)"
        case .hardware: return "Hardware (AudioToolbox)"
        }
    }

    public var detail: String {
        switch self {
        case .automatic: return "Selects hardware AudioToolbox, OpenJOC for E-AC-3 JOC, or FFmpeg as needed"
        case .ffmpeg: return "Uses FFmpeg libavcodec/libavformat for broad codec & lossless support"
        case .openJOC: return "Clean-room E-AC-3 JOC object decoder & spatial renderer when compatible"
        case .hardware: return "Uses Apple AudioToolbox hardware-accelerated decoders where available"
        }
    }
}

/// Spatial rendering strategy for Dolby Atmos and multichannel streams.
public enum SpatialRendererMode: String, Codable, Hashable, Sendable, CaseIterable, Identifiable {
    case automatic = "AUTOMATIC"
    case nativeOutput = "NATIVE_OUTPUT"
    case binauralHeadphones = "BINAURAL_HEADPHONES"
    case multichannelSpeakers = "MULTICHANNEL_SPEAKERS"
    case customLayout = "CUSTOM_LAYOUT"

    public var id: String { rawValue }

    public var label: String {
        switch self {
        case .automatic: return "Automatic"
        case .nativeOutput: return "Native Supported Output"
        case .binauralHeadphones: return "Binaural Headphones"
        case .multichannelSpeakers: return "Multichannel Speakers"
        case .customLayout: return "Custom Speaker Layout"
        }
    }

    public var detail: String {
        switch self {
        case .automatic: return "Matches active route (AirPods Spatial, HDMI multichannel, or stereo)"
        case .nativeOutput: return "Passes supported Atmos/multichannel directly to Apple Spatial Audio"
        case .binauralHeadphones: return "Renders object/surround audio to binaural 2.0 for headphones"
        case .multichannelSpeakers: return "Renders discrete surround channels to connected multichannel hardware"
        case .customLayout: return "Targets your selected speaker layout when supported by hardware"
        }
    }
}

/// Supported speaker channel configurations.
public enum SpeakerLayout: String, Codable, Hashable, Sendable, CaseIterable, Identifiable {
    case stereo2_0 = "STEREO_2_0"
    case surround5_1 = "SURROUND_5_1"
    case surround7_1 = "SURROUND_7_1"
    case atmos5_1_4 = "ATMOS_5_1_4"
    case atmos7_1_4 = "ATMOS_7_1_4"

    public var id: String { rawValue }

    public var label: String {
        switch self {
        case .stereo2_0: return "Stereo 2.0"
        case .surround5_1: return "5.1 Surround"
        case .surround7_1: return "7.1 Surround"
        case .atmos5_1_4: return "5.1.4 Atmos"
        case .atmos7_1_4: return "7.1.4 Atmos"
        }
    }

    public var channelCount: Int {
        switch self {
        case .stereo2_0: return 2
        case .surround5_1: return 6
        case .surround7_1: return 8
        case .atmos5_1_4: return 10
        case .atmos7_1_4: return 12
        }
    }

    public var hasHeightChannels: Bool {
        switch self {
        case .atmos5_1_4, .atmos7_1_4: return true
        default: return false
        }
    }

    public var detail: String {
        switch self {
        case .stereo2_0: return "2 channels (Left, Right)"
        case .surround5_1: return "6 channels (L, R, C, LFE, Ls, Rs)"
        case .surround7_1: return "8 channels (L, R, C, LFE, Ls, Rs, Lrs, Rrs)"
        case .atmos5_1_4: return "10 channels (5.1 bed + 4 height channels)"
        case .atmos7_1_4: return "12 channels (7.1 bed + 4 height channels)"
        }
    }
}

/// Binaural HRTF rendering profile for headphone spatial playback.
public enum BinauralHeadphoneProfile: String, Codable, Hashable, Sendable, CaseIterable, Identifiable {
    case appleSpatial = "APPLE_SPATIAL"
    case openJOCSadieII = "OPENJOC_SADIE_II"
    case studioNearfield = "STUDIO_NEARFIELD"
    case off = "OFF"

    public var id: String { rawValue }

    public var label: String {
        switch self {
        case .appleSpatial: return "Apple Spatial Audio"
        case .openJOCSadieII: return "OpenJOC (SADIE II HRTF)"
        case .studioNearfield: return "Studio Nearfield"
        case .off: return "Stereo Downmix (Off)"
        }
    }

    public var detail: String {
        switch self {
        case .appleSpatial: return "System spatializer for AirPods & compatible headphones"
        case .openJOCSadieII: return "OpenJOC built-in SADIE II binaural HRTF rendering"
        case .studioNearfield: return "Low-coloration nearfield virtual speaker rendering"
        case .off: return "Standard ITU-R BS.775 stereo fold-down"
        }
    }
}

/// FFmpeg libswresample quality preset when sample-rate conversion is unavoidable.
public enum AudioResamplingQuality: String, Codable, Hashable, Sendable, CaseIterable, Identifiable {
    case automatic = "AUTOMATIC"
    case sincHigh = "SINC_HIGH"
    case sincBest = "SINC_BEST"

    public var id: String { rawValue }

    public var label: String {
        switch self {
        case .automatic: return "Automatic"
        case .sincHigh: return "High Precision (Sinc)"
        case .sincBest: return "Mastering (Linear Phase)"
        }
    }

    public var detail: String {
        switch self {
        case .automatic: return "Matches source rate natively; resamples only when hardware requires"
        case .sincHigh: return "Balanced libswresample Kaiser-windowed sinc filter"
        case .sincBest: return "Maximum stopband attenuation for audiophile playback"
        }
    }
}

/// Selectable Dolby audio quality & format tier.
public enum DolbyQuality: String, Codable, Hashable, Sendable, CaseIterable, Identifiable {
    case auto = "AUTO"
    case atmosTrueHD = "ATMOS_TRUEHD"
    case atmosEAC3JOC768 = "ATMOS_EAC3_JOC_768"
    case atmosEAC3JOC448 = "ATMOS_EAC3_JOC_448"
    case dolbyDigitalPlusEAC3 = "EAC3_SURROUND"
    case dolbyDigitalAC3 = "AC3_SURROUND"
    case dolbyStereo = "DOLBY_STEREO"

    public var id: String { rawValue }

    public var label: String {
        switch self {
        case .auto: return "Auto (Best Available)"
        case .atmosTrueHD: return "Dolby TrueHD + Atmos"
        case .atmosEAC3JOC768: return "Dolby Atmos (E-AC-3 JOC · 768 kbps)"
        case .atmosEAC3JOC448: return "Dolby Atmos (E-AC-3 JOC · 448 kbps)"
        case .dolbyDigitalPlusEAC3: return "Dolby Digital Plus (E-AC-3)"
        case .dolbyDigitalAC3: return "Dolby Digital (AC-3)"
        case .dolbyStereo: return "Dolby Stereo (2.0 Downmix)"
        }
    }

    public var shortLabel: String {
        switch self {
        case .auto: return "Auto"
        case .atmosTrueHD: return "TrueHD Atmos"
        case .atmosEAC3JOC768: return "Atmos 768 kbps"
        case .atmosEAC3JOC448: return "Atmos 448 kbps"
        case .dolbyDigitalPlusEAC3: return "E-AC-3 5.1/7.1"
        case .dolbyDigitalAC3: return "AC-3 5.1"
        case .dolbyStereo: return "Stereo 2.0"
        }
    }

    public var bitrateLabel: String {
        switch self {
        case .auto: return "Adaptive"
        case .atmosTrueHD: return "Lossless (up to 18 Mbps)"
        case .atmosEAC3JOC768: return "768 kbps"
        case .atmosEAC3JOC448: return "448 kbps"
        case .dolbyDigitalPlusEAC3: return "Up to 1024 kbps"
        case .dolbyDigitalAC3: return "Up to 640 kbps"
        case .dolbyStereo: return "2.0 Fold-down"
        }
    }

    public var detail: String {
        switch self {
        case .auto: return "Selects the highest Dolby tier supported by the stream and output route"
        case .atmosTrueHD: return "Lossless Dolby TrueHD with Atmos objects via FFmpeg / AetherEngine"
        case .atmosEAC3JOC768: return "High-bitrate E-AC-3 JOC spatial Atmos for streaming & headphones"
        case .atmosEAC3JOC448: return "Standard E-AC-3 JOC spatial Atmos with lower bandwidth usage"
        case .dolbyDigitalPlusEAC3: return "5.1 / 7.1 surround bed without height object metadata"
        case .dolbyDigitalAC3: return "Legacy 5.1 Dolby Digital for universal optical/HDMI compatibility"
        case .dolbyStereo: return "Clean 2-channel stereo downmix from Dolby surround streams"
        }
    }

    public var requiresAtmos: Bool {
        switch self {
        case .atmosTrueHD, .atmosEAC3JOC768, .atmosEAC3JOC448:
            return true
        default:
            return false
        }
    }
}
