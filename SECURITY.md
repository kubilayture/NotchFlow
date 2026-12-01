# Security & Privacy Policy

## Privacy Architecture

NotchFlow is designed from the ground up to operate **100% locally** on your Mac:

- **Zero Network Requests:** No external APIs, analytics, crash trackers, or background sockets.
- **Strict Camera Lifecycle:** `AVCaptureSession` starts strictly when the Mirror tab is explicitly opened and tears down immediately upon tab switch or collapse.
- **In-RAM Clipboard History:** Smart Clipboard entries live strictly in volatile memory (capped at 5 items) and are never written to disk.
- **On-Device Processing:** Vision background removal and CoreImage QR generation execute entirely locally.

## Reporting a Vulnerability

If you discover a security or privacy issue, please do **not** open a public issue. Instead, report it privately via GitHub Security Advisories on this repository so it can be investigated and patched responsibly.
