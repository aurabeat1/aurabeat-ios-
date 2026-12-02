<div align="center">

<br/>

<img src=".github/assets/icon.png" alt="AuraBeat app icon" width="148" />

# AuraBeat for iOS

### Native SwiftUI YouTube Music & Lossless Audio Client for iPhone and iPad

<br/>

[![Platform](https://img.shields.io/badge/iOS-17%2B-0d1117?style=for-the-badge&logo=apple&logoColor=FEDBB3)](#requirements)
[![Swift](https://img.shields.io/badge/Swift-6-0d1117?style=for-the-badge&logo=swift&logoColor=FEDBB3)](#building-from-source)
[![License](https://img.shields.io/github/license/aurabeat1/aurabeat-ios-?style=for-the-badge&labelColor=0d1117&color=FEDBB3)](#license)

<br/>

[Features](#features) · [Requirements](#requirements) · [Building from Source](#building-from-source) · [Command Line & CI](#command-line) · [Project Layout](#project-layout) · [Credits](#credits) · [Disclaimer](#disclaimer-and-legal-notice)

</div>

> [!IMPORTANT]
> AuraBeat is an independent open-source audio client and is not affiliated with, endorsed by, or connected to YouTube, Google, or Apple in any way. Use it at your own discretion.

---

## Overview

**AuraBeat for iOS** is a native SwiftUI music player for iPhone and iPad, originally ported from [BitChord for Android](https://github.com/kushagrasinghx/BitChord) and extended with high-resolution PCM/Float32 output diagnostics, adjustable stereo widening, pre-configured lossless source support, and a custom visual identity.

Where iOS differs from Android, AuraBeat uses native Apple frameworks (`AVFoundation`, `CoreAudio`, `SwiftUI`, `WidgetKit`, `CarPlay`) and tracks porting decisions in [docs/PORTING.md](docs/PORTING.md).

---

## Features

### Playback & High-Resolution Audio

- **Direct Source Streaming & Lossless Add-on:** Direct source streaming enabled by default, pre-seeded with the **AuraBeat Lossless** add-on source and automatic YouTube Music fallback. Custom add-on and JioSaavn sources can be added, tested, and reordered.
- **Audio Output Quality & Diagnostics:** Choose between **Auto (Recommended)**, **PCM 16-bit**, **PCM 24-bit**, **PCM 32-bit Integer**, and **PCM 32-bit Float**. Inspect source codec, sample rate, bit depth, internal Float32 DSP processing, active Core Audio hardware rate/bit depth, and resampling status in the live **Audio Diagnostics** sheet.
- **Dolby Atmos Protection:** Multichannel and Dolby Atmos streams preserve spatial passthrough when supported by the active route instead of being forced through stereo DSP.
- **Spatial Audio (100%–500%):** Real-time stereo widening with adjustable **Stereo Expand** strength from `100%` to `500%`, plus cross-feed delay.
- **Automix & Crossfade:** Beat-grid and vocal-aware **Automix** transitions (enabled by default) powered by on-device ONNX models, plus manual crossfade (`0–12 s`).
- **DSP & Tools:** 7-band equalizer (Dynamic & Manual modes), loudness normalization, skip silence, playback speed (`0.5×–2×`), sleep timer, on-device audio cache, and **Stats for Nerds** on the Now Playing screen.

### Lyrics

- Synced line and syllable/word-level lyrics from 12+ providers: LRCLIB, Musixmatch, Genius, KuGou, PaxSenix, BetterLyrics, BiniLyrics, LyricsPlus, SimpMusic, Unison, Megalobiz, and YouTube Music.
- Reorder and toggle providers, adjust timing offset, translate lyrics, and share selected lines as styled image cards.

### Library, Offline & Network Shares

- Multi-account Google / YouTube Music sign-in (personal and brand profiles) for playlists, library, and listening history.
- Offline track downloads with embedded metadata and lyrics.
- Local audio imports from the Files app, plus **SMB** and **WebDAV** network share streaming.
- Export and import settings and listening history as JSON backups.

### Look, Feel & Integrations

- **5 App Icon Styles:** Primary Peach/Black, Glass Dark, Glass Clear, Glass Clear Dark, and Monochrome.
- Dynamic album-art theming, animated artwork (Apple Music, Tidal, Spotify, community canvas), landscape player, and iPad support across 16 languages.
- **Listen Together** live listening rooms via code, link, or QR code.
- **Replay** listening statistics with shareable posters.
- **Scrobbling & Presence:** Last.fm, ListenBrainz, and Discord Rich Presence.
- **System Integration:** Lock Screen / Control Center media controls, Home Screen widgets (`small` & `medium`), Share Extension, App Intents, and CarPlay (requires Apple's CarPlay audio entitlement).

---

## Requirements

- iPhone or iPad running **iOS 17.0+**
- A Mac with **Xcode** (Swift 6 toolchain) to build from source, or a sideloading tool such as AltStore / SideStore to install a built `.ipa`

---

## Building from Source

### 1. Clone & Open Workspace

```sh
git clone https://github.com/aurabeat1/aurabeat-ios-.git aurabeat-ios
cd aurabeat-ios
open AuraBeat.xcworkspace
```

Open `AuraBeat.xcworkspace` (not `App/AuraBeat.xcodeproj` directly) so Xcode loads both the app targets and the local `AuraBeatKit` Swift package, then select the **`AuraBeat`** scheme.

### 2. Signing for a Physical Device

The Simulator requires no signing configuration. To run on a physical iPhone or iPad:

1. Select your Development Team under **Signing & Capabilities** for `AuraBeat`, `AuraBeatWidgetExtension`, and `AuraBeatShareExtension`.
2. Update the bundle identifiers to a prefix you own (`com.music.aurabeat`, `com.music.aurabeat.widget`, `com.music.aurabeat.share`).
3. Update the App Group (`group.com.music.aurabeat`) in `App/Config/*.entitlements` and `App/Shared/SharedConstants.swift`.

### 3. Optional Build Keys

`LASTFM_API_KEY` and `LASTFM_API_SECRET` can be passed at build time for Last.fm sign-in, scrobbling, and Replay genre charts:

```sh
xcodebuild -workspace AuraBeat.xcworkspace -scheme AuraBeat \
  -destination 'generic/platform=iOS Simulator' \
  LASTFM_API_KEY=your_key LASTFM_API_SECRET=your_secret build
```

---

## Command Line

Helper scripts in `scripts/` wrap common build, test, and packaging tasks:

```sh
scripts/kit-test.sh                      # Run AuraBeatKit tests on macOS (no simulator)
scripts/kit-test.sh --filter LyricsTests # Run a specific test target
scripts/kit-build-ios.sh                 # Build AuraBeatKit for iOS Simulator
scripts/app-build.sh                     # Build app, extensions, and test bundles
scripts/sim-test.sh                      # Run AuraBeat.xctestplan on iOS Simulator
scripts/make-ipa.sh                      # Build an unsigned Release IPA in build/
scripts/verify-ipa.sh build/<file>.ipa   # Verify IPA signature and app-group entitlements
```

- Set `DEVELOPER_DIR` to target a specific Xcode installation (defaults to `/Applications/Xcode.app`).
- Set `JOBS=n` to control parallel compile jobs.
- Tests hitting live remote services are skipped unless `AURABEAT_LIVE_TESTS=1` is set.

---

## Project Layout

```text
AuraBeat.xcworkspace      Xcode workspace (open this)
App/
  AuraBeat.xcodeproj      App, widget, Share extension, and app test targets
  AuraBeat/               SwiftUI app, features, CarPlay, App Intents, and .icon assets
  AuraBeatWidget/         Home Screen widgets
  AuraBeatShare/          Share extension
  Shared/                 Code shared between the app and extensions
  AuraBeatTests/          App-hosted unit and view-model tests
  AuraBeatUITests/        UI and end-to-end tests
  Config/                 Info.plist files and entitlements
  AuraBeat.xctestplan     Main test plan
  AuraBeatE2E.xctestplan  UI/E2E test plan
AuraBeatKit/              Local Swift package containing all core/audio modules
  Sources/
    AuraBeatCore          Shared models, settings, HTTP, and logging
    InnerTube             YouTube Music API client, parser, and Google sign-in
    StreamResolution      Video ID to playable audio stream resolution
    Sources               Add-on & JioSaavn sources, matching, and YouTube fallback
    PlaybackQueue         Queue, shuffle, autoplay, history, and sleep timer
    PlaybackPolicy        Quality selection, audio output status, pipeline, and stats
    Playback              AVPlayer engine, crossfade, and system media controls
    AudioCache            On-disk audio stream cache
    AudioDSP              Equalizer, loudness, skip silence, and 100%–500% spatial audio
    Automix               Beat-grid and vocal-aware transition planning
    AutomixAnalyzer       C++ audio analyzer behind a C header
    Lyrics                Lyrics providers, parsing, storage, and translation
    Downloads             Offline downloads, tagging, and Files imports
    NetworkLibrary        SMB and WebDAV libraries
    ListenTogether        Listen Together client and invite links
    Integrations          Last.fm, ListenBrainz, and Discord Rich Presence
    Replay                Listening statistics and JSON backup
    Canvas                Animated cover art lookups
    Theming               Artwork-derived dynamic color themes
    AuraBeatTestSupport   Shared test helpers (not shipped)
  Tests/                  Unit tests per module
addon-server/             Optional add-on server implementation & fixtures
scripts/                  Build, test, and IPA packaging scripts
docs/PORTING.md           Feature checklist and Android-to-iOS porting notes
```

---

## Credits

- **Upstream Project:** Ported from [BitChord](https://github.com/kushagrasinghx/BitChord) by [Kushagra Singh](https://github.com/kushagrasinghx) (GPL-3.0) and its [contributors](https://github.com/kushagrasinghx/BitChord/graphs/contributors).
- **Lyrics Animation & Services:** [binimum/am-lyrics](https://github.com/binimum/am-lyrics) and the community-maintained lyrics & canvas services.
- **Third-Party Libraries & Models:** See [THIRD-PARTY-NOTICES.md](THIRD-PARTY-NOTICES.md) for full license details (including AMSMB2, ONNX Runtime, Orchard, Beat This!, and Open-Unmix).

---

## Disclaimer and Legal Notice

AuraBeat for iOS is an independent, community-driven third-party audio player and client. It is not associated with Google LLC, YouTube, YouTube Music, or Apple Inc.

- **No media hosting:** AuraBeat does not host, upload, or store copyrighted music. It plays local files, personal network shares, and streams from public or user-authenticated APIs.
- **Fair use & compliance:** Provided for personal research, education, and fair use. You are responsible for complying with local copyright laws and third-party Terms of Service.
- **No warranty:** No guarantee is made that third-party services or APIs will remain compatible.

## License

Free software licensed under the **GNU General Public License v3.0 (GPL-3.0)**. See [LICENSE](LICENSE) for details.
