import AetherEngine
import Combine
import Foundation
import Observation

/// Auxiliary audio playback adapter backed by `AetherEngine` (LGPL-3.0, FFmpeg + AVFoundation)
/// for formats that `AVPlayer` cannot natively decode (e.g., TrueHD, MLP, DTS, Matroska/WebM).
///
/// Kept separate from ``AudioPlayerEngine`` so AuraBeat's dual-deck `AVQueuePlayer` +
/// `MTAudioProcessingTap` (`AudioDSP`) + `Automix` pipeline remains the primary engine and is
/// never replaced or duplicated for standard streams.
@MainActor
@Observable
public final class AetherPlaybackAdapter {

    /// Stream routing decision for whether a source should be handed to `AetherEngine` instead of
    /// `AudioPlayerEngine`.
    public static func shouldUseAetherEngine(for url: URL, mimeType: String?) -> Bool {
        if let mime = mimeType?.split(separator: ";").first?.trimmingCharacters(in: .whitespaces).lowercased() {
            switch mime {
            case "audio/eac3", "audio/ec3", "audio/eac3-joc", "audio/ac3",
                 "audio/truehd", "audio/mlp", "audio/vnd.dts", "audio/vnd.dts.hd", "audio/x-dts",
                 "audio/webm", "video/webm", "audio/x-matroska", "video/x-matroska":
                return true
            default:
                break
            }
        }
        switch url.pathExtension.lowercased() {
        case "eac3", "ec3", "ac3", "thd", "truehd", "mlp", "dts", "dtshd", "mkv", "mka", "webm":
            return true
        default:
            return false
        }
    }

    public private(set) var isLoaded = false
    public private(set) var isPlaying = false
    public private(set) var isBuffering = false
    public private(set) var hasEnded = false
    public private(set) var position: TimeInterval = 0
    public private(set) var duration: TimeInterval = 0
    public private(set) var lastErrorMessage: String?
    public private(set) var audioTrackCount: Int = 0
    public private(set) var activeAudioTrackIndex: Int?

    private var engine: AetherEngine.AetherEngine?
    private var cancellables: Set<AnyCancellable> = []

    public init() {}

    /// Lazily creates the underlying `AetherEngine` instance on first use.
    public func ensureEngine() throws -> AetherEngine.AetherEngine {
        if let engine { return engine }
        let created = try AetherEngine.AetherEngine()
        bind(created)
        self.engine = created
        return created
    }

    /// Loads `url` into `AetherEngine` with optional HTTP headers and starts at `startPosition`.
    public func load(
        url: URL,
        httpHeaders: [String: String] = [:],
        startPosition: TimeInterval? = nil
    ) async throws {
        let engine = try ensureEngine()
        lastErrorMessage = nil
        hasEnded = false
        var options = AetherEngine.LoadOptions()
        options.httpHeaders = httpHeaders
        options.suppressDisplayCriteria = true
        _ = try await engine.load(url: url, startPosition: startPosition, options: options)
        isLoaded = true
    }

    public func play() {
        engine?.play()
    }

    public func pause() {
        engine?.pause()
    }

    public func seek(to seconds: TimeInterval) async {
        await engine?.seek(to: max(0, seconds))
    }

    public func setRate(_ rate: Float) {
        engine?.setRate(rate)
    }

    public func setVolume(_ volume: Float) {
        engine?.volume = max(0, min(1, volume))
    }

    public func selectAudioTrack(index: Int) {
        engine?.selectAudioTrack(index: index)
    }

    /// Stops playback and tears down the `AetherEngine` session cleanly.
    public func stop() {
        engine?.stop(resetDisplayCriteria: true, finalTeardown: true)
        cancellables.removeAll()
        engine = nil
        isLoaded = false
        isPlaying = false
        isBuffering = false
        hasEnded = false
        position = 0
        duration = 0
        audioTrackCount = 0
        activeAudioTrackIndex = nil
    }

    private func bind(_ engine: AetherEngine.AetherEngine) {
        cancellables.removeAll()

        engine.$state
            .sink { [weak self] state in
                guard let self else { return }
                switch state {
                case .idle:
                    self.isPlaying = false
                    self.hasEnded = false
                case .loading, .seeking:
                    self.isPlaying = false
                case .playing:
                    self.isPlaying = true
                    self.hasEnded = false
                    self.lastErrorMessage = nil
                case .paused:
                    self.isPlaying = false
                case .ended:
                    self.isPlaying = false
                    self.hasEnded = true
                case .error(let message):
                    self.isPlaying = false
                    self.lastErrorMessage = message
                }
            }
            .store(in: &cancellables)

        engine.$isBuffering
            .sink { [weak self] buffering in
                self?.isBuffering = buffering
            }
            .store(in: &cancellables)

        engine.$duration
            .sink { [weak self] duration in
                self?.duration = duration.isFinite && duration > 0 ? duration : 0
            }
            .store(in: &cancellables)

        engine.$audioTracks
            .sink { [weak self] tracks in
                self?.audioTrackCount = tracks.count
            }
            .store(in: &cancellables)

        engine.$activeAudioTrackIndex
            .sink { [weak self] index in
                self?.activeAudioTrackIndex = index
            }
            .store(in: &cancellables)

        engine.clock.$currentTime
            .sink { [weak self] time in
                self?.position = time.isFinite && time >= 0 ? time : 0
            }
            .store(in: &cancellables)
    }
}
