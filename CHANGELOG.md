# Changelog

All notable changes to **NotchFlow** will be documented in this file.

## [1.1.1] - 2026-12-02

### Changed & Fixed
- **Smart Shelf AirDrop Polish:** Aligned the AirDrop launchpad card height (`maxHeight: .infinity`, `112 pt` width) flush with the drop-zone card, balanced internal padding, and refined empty-state copy (`Bırak & paylaş` / `Drop to share`) to eliminate text truncation.
- **Keep Awake 4-Hour Option & 4×2 Symmetrical Grid:** Added `4 hours` (`4 saat`) duration to IOKit Keep Awake and expanded hour labels (`1 saat`, `2 saat`, `4 saat` / `1 hour`, `2 hours`, `4 hours`) across two balanced 4-button rows (`5m / 10m / 15m / 30m` and `1h / 2h / 4h / Indefinite`).
- **Interactive Product Website:** Launched bilingual (`EN | TR`) GitHub Pages landing site with a responsive MacBook notch simulator synced to `v1.1.1`.

## [1.1.0] - 2026-12-02

### Changed & Improved
- **Studio Media Player Redesign:** Large `118×118` squircle album artwork with circular source badge (Spotify / Apple Music / Media) on the left, paired with title, artist, living 5-bar waveform, interactive scrubber, and hover-halo transport controls on the right.
- **Dual-Column Studio Focus / Pomodoro:** Bold `36 pt` tabular `numericText` countdown, mode capsule, glowing linear progress bar, and circular controls separated by a vertical hairline from a 4-preset rail.
- **Dual-Zone Smart Shelf & AirDrop Dock:** Dedicated 1-tap AirDrop launchpad column alongside the drag-and-drop file stage with top-lit dark glass cards.
- **Editorial Calendar & Live Activity Stage:** Left date pillar (`EEE | MMM` + large day + 3-day strip) paired with Live Activity progress bar and vertical-accent meeting rows with 1-tap Join.
- **Smart Clipboard Card Gallery:** Horizontally scrollable elevated cards for `#Hex` color swatches, URLs (1-tap QR), captured screenshots (1-tap send to Shelf), and text snippets.
- **Refined Motion & Micro-Interactions:** Top-lit smoked glass cards, hover-bloom circular icon controls (`NotchCircleControlButton`), symbol-replace transitions, Settings gear hover rotation, and harmonized expanded heights across tabs.

## [1.0.0] - 2026-12-02

### Added
- **Hardware-Fused Dynamic Island UI:** Non-activating floating panel (`LSUIElement`) anchored flush to built-in notched MacBook displays, automatically sleeping on external/non-notched monitors.
- **Balanced Left & Right Wings:** Unlimited enabled modules automatically distributed symmetrically across both sides of the physical notch with guaranteed camera clearance on MacBook Air and MacBook Pro.
- **Corner-Reactive Hover & C1-Continuous Liquid Elasticity:** Closed-state luminous corner border glow without shape warping, plus C1-smooth cursor-reactive liquid stretch when expanded.
- **Universal Media Module:** Spotify, Apple Music, and macOS Now Playing controls with album artwork chromatic glow, living 5-bar waveform, scrubber, and centered transport controls.
- **Magic File Shelf:** Drag-and-drop staging shelf with 1-tap AirDrop, Finder reveal, and on-device Apple Vision background removal.
- **Quick Front-Camera Mirror:** Centered live preview with Soft Ring Light and strict instant capture-session teardown (`0 mW` when closed).
- **Zero-Polling Focus Timer:** Pomodoro & focus presets (`5 / 15 / 25 / 45 min`, `+5m`) with ambient mini countdown.
- **Quick System Tools:** Native IOKit Keep Awake with duration picker (`5m`, `10m`, `15m`, `30m`, `1h`, `2h`, `Indefinite`), Dark/Light Mode toggle, area Screenshot to Clipboard, and instant Lock Screen.
- **Smart Clipboard (RAM):** Zero-polling pasteboard history for text, screenshots (with 1-tap send to Shelf), `#Hex` colors (with RGB copy), and on-device QR code generation for URLs.
- **Calendar, Live Activity IPC & Shortcuts:** EventKit upcoming events with 1-tap Join, `DistributedNotificationCenter` Live Activity script (`Scripts/notchflow-live.sh`), and pinned macOS Shortcuts.
- **First-Launch Setup Walkthrough & On-Demand Performance Monitor:** 3-step onboarding requesting all permissions upfront and zero-polling CPU/RAM telemetry in Settings.
- **Unified Design System (`NotchTheme`) & Bilingual Support:** Full **English** and **Turkish** localization with live switching, plus multi-resolution vector-rendered macOS `AppIcon.icns`.
