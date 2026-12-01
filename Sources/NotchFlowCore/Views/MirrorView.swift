import AppKit
import Observation
import SwiftUI

@MainActor
@Observable
private final class MirrorLightState {
    var ringLightEnabled: Bool = false
}

/// Centered front-camera mirror positioned directly beneath the physical MacBook lens with 1-tap Soft Ring Light.
public struct MirrorView: View {
    public let camera: CameraMirrorController
    private let lightState = MirrorLightState()

    public init(camera: CameraMirrorController) {
        self.camera = camera
    }

    public var body: some View {
        ZStack {
            ZStack {
                RoundedRectangle(cornerRadius: NotchTheme.Radius.preview, style: .continuous)
                    .fill(NotchTheme.Surface.subtleFill)

                switch camera.status {
                case .running:
                    if let session = camera.activeCaptureSession {
                        CameraPreviewView(session: session)
                            .clipShape(RoundedRectangle(cornerRadius: NotchTheme.Radius.preview, style: .continuous))
                    } else {
                        placeholderView(icon: "camera.viewfinder", text: L10n.t("Ön Kamera Hazır", "Front Camera Ready"))
                    }
                case .requestingPermission:
                    VStack(spacing: 8) {
                        ProgressView()
                            .controlSize(.small)
                            .tint(.white)
                        Text(L10n.t("Kamera izni bekleniyor...", "Waiting for camera permission..."))
                            .font(NotchTheme.Typography.caption)
                            .foregroundStyle(NotchTheme.Ink.secondary)
                    }
                case .denied:
                    VStack(spacing: 8) {
                        Image(systemName: "camera.metering.none")
                            .font(.system(size: 22))
                            .foregroundStyle(NotchTheme.Accent.amber)
                        Text(L10n.t("Kamera erişimi kapalı", "Camera access is disabled"))
                            .font(NotchTheme.Typography.cardTitle)
                            .foregroundStyle(NotchTheme.Ink.primary)
                        NotchPillButton(L10n.t("Sistem Ayarlarını Aç", "Open System Settings"), tone: .neutral) {
                            if let url = URL(string: "x-apple.systempreferences:com.apple.preference.security?Privacy_Camera") {
                                NSWorkspace.shared.open(url)
                            }
                        }
                    }
                case .unavailable:
                    placeholderView(icon: "video.slash.fill", text: L10n.t("Yerleşik kamera bulunamadı", "Built-in camera unavailable"))
                case .error(let msg):
                    placeholderView(icon: "exclamationmark.triangle.fill", text: msg)
                case .idle:
                    placeholderView(icon: "camera.fill", text: L10n.t("Kamera başlatılıyor...", "Starting camera..."))
                }

                // Minimal overlays: live pill, Soft Ring Light toggle, hardware privacy hint
                VStack {
                    HStack {
                        HStack(spacing: 5) {
                            Circle()
                                .fill(camera.status == .running ? NotchTheme.Accent.emerald : NotchTheme.Accent.amber)
                                .frame(width: 6, height: 6)
                            Text(camera.status == .running ? L10n.t("CANLI", "LIVE") : L10n.t("BEKLİYOR", "WAITING"))
                                .font(.system(size: 9, weight: .bold))
                                .tracking(0.5)
                                .foregroundStyle(NotchTheme.Ink.primary.opacity(0.92))
                        }
                        .padding(.horizontal, 8)
                        .padding(.vertical, 3.5)
                        .background(
                            Capsule()
                                .fill(Color.black.opacity(0.56))
                                .overlay(Capsule().stroke(NotchTheme.Surface.elevatedStroke, lineWidth: NotchTheme.Surface.strokeWidth))
                        )

                        Spacer()

                        Button {
                            withAnimation(.spring(response: 0.30, dampingFraction: 0.72)) {
                                lightState.ringLightEnabled.toggle()
                            }
                        } label: {
                            Image(systemName: lightState.ringLightEnabled ? "sun.max.fill" : "sun.max")
                                .font(.system(size: 11, weight: .semibold))
                                .foregroundStyle(lightState.ringLightEnabled ? NotchTheme.Accent.ringLight : NotchTheme.Ink.secondary)
                                .frame(width: 26, height: 26)
                                .background(
                                    Circle()
                                        .fill(lightState.ringLightEnabled ? Color.white.opacity(0.26) : Color.black.opacity(0.52))
                                        .overlay(
                                            Circle().stroke(
                                                lightState.ringLightEnabled ? NotchTheme.Accent.ringLight.opacity(0.70) : NotchTheme.Surface.elevatedStroke,
                                                lineWidth: NotchTheme.Surface.strokeWidth
                                            )
                                        )
                                )
                        }
                        .buttonStyle(NotchInteractiveButtonStyle())
                        .help(L10n.t("Yumuşak Yüz Işığı (Ring Light)", "Soft Ring Light"))
                    }
                    .padding(9)

                    Spacer()

                    HStack(spacing: 4) {
                        Image(systemName: "bolt.shield.fill")
                            .font(.system(size: 9))
                            .foregroundStyle(NotchTheme.Accent.emerald)
                        Text(L10n.t("Kapanınca kamera ve LED anında durur", "Camera & LED stop immediately on close"))
                            .font(NotchTheme.Typography.micro)
                            .foregroundStyle(NotchTheme.Ink.secondary)
                    }
                    .padding(.horizontal, 9)
                    .padding(.vertical, 3.5)
                    .background(Capsule().fill(Color.black.opacity(0.52)))
                    .padding(.bottom, 8)
                }
            }
            .frame(width: 324, height: 166)
            .overlay(
                RoundedRectangle(cornerRadius: NotchTheme.Radius.preview, style: .continuous)
                    .stroke(
                        lightState.ringLightEnabled ? NotchTheme.Accent.ringLight : NotchTheme.Surface.elevatedStroke,
                        lineWidth: lightState.ringLightEnabled ? 5.5 : NotchTheme.Surface.strokeWidth
                    )
            )
            .shadow(
                color: lightState.ringLightEnabled ? NotchTheme.Accent.ringLight.opacity(0.55) : .clear,
                radius: lightState.ringLightEnabled ? 14 : 0
            )
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .center)
        .notchModulePadding()
    }

    private func placeholderView(icon: String, text: String) -> some View {
        VStack(spacing: 6) {
            Image(systemName: icon)
                .font(.system(size: 20, weight: .semibold))
                .foregroundStyle(NotchTheme.Ink.secondary)
            Text(text)
                .font(NotchTheme.Typography.caption)
                .foregroundStyle(NotchTheme.Ink.secondary)
                .multilineTextAlignment(.center)
                .padding(.horizontal, 12)
        }
    }
}
