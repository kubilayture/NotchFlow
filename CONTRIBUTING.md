# Contributing to NotchFlow

Thank you for your interest in contributing to **NotchFlow**!

## Workflow

1. Fork the repository and create a feature or bugfix branch from `main`.
2. Keep changes focused, clean, and aligned with NotchFlow's core principles:
   - **Zero idle CPU** (avoid background polling timers; prefer event-driven APIs).
   - **100% local & privacy-first** (no analytics, no external telemetry).
   - **Unified design system** (use `NotchTheme` tokens and shared components in `DesignTokens.swift`).
   - **Bilingual support** (provide both English and Turkish strings via `L10n`).
3. Verify your changes locally before opening a pull request:
   ```bash
   ./Scripts/test.sh
   ./Scripts/bundle-app.sh release
   ```
4. Open a pull request against `main` using the PR template.

> **Review & Merge Policy:** NotchFlow is a public open-source repository under the MIT License, and all pull requests require review and merge approval by the repository maintainer.

## Reporting Issues

- For bugs, include your macOS version, MacBook model, and clear steps to reproduce.
- For feature requests, explain the use case and how it fits NotchFlow's lightweight, battery-friendly philosophy.
