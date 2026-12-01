<p align="center">
  <img src="docs/assets/icon.png" width="128" height="128" alt="NotchFlow App Icon" />
</p>

<h1 align="center">NotchFlow</h1>

<p align="center">
  <strong>A 100% native Swift, privacy-first Dynamic Island utility fused seamlessly with the MacBook hardware notch.</strong>
</p>

<p align="center">
  <a href="https://kubilayture.github.io/NotchFlow/"><strong>🌐 Live Website &amp; Interactive Demo</strong></a> ·
  <a href="https://github.com/kubilayture/NotchFlow/releases/latest"><strong>⬇ Download Latest Release</strong></a>
</p>

<p align="center">
  <img src="https://img.shields.io/badge/macOS-14.0%2B-black?style=flat-square&logo=apple" alt="macOS 14+" />
  <img src="https://img.shields.io/badge/Swift-6.0-F05138?style=flat-square&logo=swift&logoColor=white" alt="Swift 6" />
  <img src="https://img.shields.io/badge/License-MIT-38C7FF?style=flat-square" alt="MIT License" />
  <img src="https://img.shields.io/badge/Network-100%25%20Offline-22C55E?style=flat-square" alt="100% Offline" />
  <img src="https://img.shields.io/badge/Languages-EN%20%7C%20TR-8F7AFF?style=flat-square" alt="English and Turkish" />
</p>

---

**NotchFlow** turns the built-in MacBook hardware notch into a calm, ultra-lightweight, hover-activated control island inspired by iPhone Dynamic Island. Built with zero third-party dependencies, zero network telemetry, and **`0.0%` idle CPU usage**.

<p align="center">
  <img src="docs/assets/media-elastic.png" width="680" alt="NotchFlow Media Player with Liquid Elastic Curve" />
</p>

## Highlights

- **Feels Built Into macOS:** Invisible in the Dock and `Cmd+Tab` (`LSUIElement`), never steals window focus (`.nonactivatingPanel`), and automatically hides/sleeps when no notched built-in display is active.
- **Smart Hover & Corner-Reactive Rim Glow:**
  - When collapsed, the hardware-fused pill stays razor-sharp while lighting up the nearest corner with a luminous cyan-to-indigo border glow as your pointer approaches.
  - When expanded, C1-continuous liquid Bézier physics softly stretches the island toward the cursor while keeping inner UI controls completely stationary.
  - Full-screen video/game protection prevents accidental triggers.
- **Smart Menu Bar Auto-Retract:** When your pointer enters the macOS menu bar left or right of the notch (e.g. Chrome's Tab/Window menus), the sleek horizontal ambient pill instantaneously retracts flush into the hardware notch (`0 pt` overlap) so every menu item stays readable and clickable.
- **Balanced Left & Right Wings:** Enable as many modules as you want; icons distribute symmetrically on both sides of the physical camera cutout so nothing ever hides behind the notch.
- **Zero-Overhead Battery Engineering:** No background polling timers. Event-driven Distributed Notifications, IOKit power callbacks, on-demand pasteboard reads, and instant camera teardown (`0 mW` when closed).
- **100% Local & Bilingual (EN / TR):** Zero external network requests, zero analytics, and instant live switching between **English**, **Türkçe**, or **System Default**.

## Modules

| Module | What It Does |
| :--- | :--- |
| **Media** | Universal media controls for Spotify, Apple Music, and macOS Now Playing with album art chromatic glow, living 5-bar waveform, interactive scrubber, and centered transport controls. |
| **Smart Shelf** | Drag-and-drop temporary file shelf right onto the notch with 1-tap **AirDrop**, Finder reveal, and on-device **Apple Vision** background removal (`VNGenerateForegroundInstanceMaskRequest`). |
| **Quick Mirror** | Centered front-camera mirror directly beneath the FaceTime lens with a 1-tap **Soft Ring Light**. Camera session and green hardware LED stop the instant you close or switch tabs. |
| **Focus Timer** | Zero-polling Pomodoro & deep-focus timer (`5 / 15 / 25 / 45 min`, `+5m`) with ambient mini countdown and completion chime. |
| **Quick Tools** | Native IOKit **Keep Awake** with selectable durations (`5m`, `10m`, `15m`, `30m`, `1h`, `2h`, `Indefinite`), Dark/Light Mode toggle, interactive area **Screenshot to Clipboard**, and instant **Lock Screen**. |
| **Smart Clipboard** | In-RAM history (max 5 items, read only on expand) supporting text, **captured screenshots** (with 1-tap send to Shelf), `#Hex` color swatches with RGB copy, and on-device **QR Code** generation for URLs. |
| **Calendar & Live Activity** | EventKit upcoming events with 1-tap **Join** for Zoom, Google Meet, Microsoft Teams, Webex, and Slack Huddles — plus **Live Activity IPC** (`DistributedNotificationCenter`) and pinned macOS Shortcuts. |

<p align="center">
  <img src="docs/assets/focus.png" width="48%" alt="Focus & Pomodoro Timer" />
  <img src="docs/assets/tools.png" width="48%" alt="Quick Tools" />
</p>
<p align="center">
  <img src="docs/assets/clipboard.png" width="48%" alt="Smart Clipboard" />
  <img src="docs/assets/calendar.png" width="48%" alt="Calendar and Live Activity" />
</p>

## Requirements

- **macOS 14.0 (Sonoma) or later**
- **MacBook with a built-in notched display** (MacBook Air M2/M3/M4 or MacBook Pro 14"/16")
- Building from source requires only **Apple Command Line Tools** (Swift 6.0+) — **no Xcode required**.

## Installation

### Option 1: Download Prebuilt Release
1. Download the latest `NotchFlow.zip` from the [Releases](../../releases) page.
2. Unzip and move `NotchFlow.app` to `/Applications`.
3. Launch `NotchFlow` and follow the 3-step setup walkthrough to grant optional permissions.

### Option 2: Build From Source
```bash
git clone https://github.com/kubilayture/NotchFlow.git
cd NotchFlow

# Run the unit test suite (29 tests across 6 suites)
./Scripts/test.sh

# Build and assemble dist/NotchFlow.app (includes AppIcon.icns and EN/TR localizations)
./Scripts/bundle-app.sh release

# Launch NotchFlow
open dist/NotchFlow.app
```

## Live Activity IPC (Build Scripts & AI Agents)

Push live progress updates to the notch from any terminal command, CI script, or local AI workflow with zero open TCP ports:

```bash
# Show running progress bar in the notch
./Scripts/notchflow-live.sh "Swift Build" "Compiling..." 0.65 running

# Show completion banner
./Scripts/notchflow-live.sh "Swift Build" "Done" 1.0 success

# Clear active item
./Scripts/notchflow-live.sh "" "" 0 clear
```

## Permissions & Privacy

NotchFlow runs **100% locally** and requests only the macOS permissions needed for features you choose to enable:

- **Camera** *(optional)* — Used exclusively when you open the **Mirror** tab; stops immediately on tab switch or collapse.
- **Calendar** *(optional)* — Reads upcoming events locally via EventKit to surface 1-tap meeting Join buttons.
- **Screen Recording** *(optional)* — Required by macOS for interactive area screenshots to clipboard in **Quick Tools**.
- **Automation** *(optional)* — Allows controlling Spotify / Apple Music playback and toggling Dark/Light Mode via System Events.

> **Note for local source builds:** Because local builds use ad-hoc code signing (`codesign --sign -`), macOS TCC binds Screen Recording to each build's hash. If you rebuild from source, remove (`−`) and re-add `NotchFlow.app` in **System Settings → Privacy & Security → Screen & System Audio Recording**, then relaunch.

## Architecture

```text
Sources/
├── NotchFlow/                   # Executable entry point
└── NotchFlowCore/
    ├── App/                     # Coordinator & window lifecycle
    ├── Core/                    # State machine, hover physics, notch detector, L10n, perf monitor
    ├── DesignSystem/            # Obsidian + Luminous Glass tokens & C1-continuous NotchShape
    ├── Modules/                 # Media, Shelf (+ Vision), Mirror, Focus, Tools, Clipboard, Calendar, LiveActivity
    └── Views/                   # SwiftUI module views, Onboarding walkthrough, Settings
```

## Contributing

Contributions, bug reports, and feature ideas are welcome! Please read [CONTRIBUTING.md](CONTRIBUTING.md) before opening a pull request. All pull requests are reviewed and merged by the repository maintainer.

## License

NotchFlow is open-source software licensed under the [MIT License](LICENSE).
