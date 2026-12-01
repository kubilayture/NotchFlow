import AppKit
@preconcurrency import AVFoundation
import CoreGraphics
import EventKit
import Observation
import SwiftUI

public enum PermissionGrantState: Equatable, Sendable {
    case notDetermined
    case granted
    case denied
}

@MainActor
@Observable
public final class OnboardingViewModel {
    public var step: Int = 0
    public var cameraStatus: PermissionGrantState = .notDetermined
    public var calendarStatus: PermissionGrantState = .notDetermined
    public var screenRecordingStatus: PermissionGrantState = .notDetermined
    public var automationTested: Bool = false

    public var onRestoreWindowFront: (() -> Void)?

    private let eventStore = EKEventStore()

    public init(initialStep: Int = 0) {
        self.step = initialStep
        refreshStatuses()
    }

    public func refreshStatuses() {
        switch AVCaptureDevice.authorizationStatus(for: .video) {
        case .authorized: cameraStatus = .granted
        case .denied, .restricted: cameraStatus = .denied
        case .notDetermined: cameraStatus = .notDetermined
        @unknown default: cameraStatus = .notDetermined
        }

        switch EKEventStore.authorizationStatus(for: .event) {
        case .fullAccess, .authorized: calendarStatus = .granted
        case .denied, .restricted, .writeOnly: calendarStatus = .denied
        case .notDetermined: calendarStatus = .notDetermined
        @unknown default: calendarStatus = .notDetermined
        }

        screenRecordingStatus = CGPreflightScreenCaptureAccess() ? .granted : .notDetermined
    }

    public func requestCameraPermission() {
        if cameraStatus == .denied {
            if let url = URL(string: "x-apple.systempreferences:com.apple.preference.security?Privacy_Camera") {
                NSWorkspace.shared.open(url)
            }
            return
        }
        AVCaptureDevice.requestAccess(for: .video) { [weak self] granted in
            Task { @MainActor [weak self] in
                guard let self else { return }
                self.cameraStatus = granted ? .granted : .denied
                self.onRestoreWindowFront?()
            }
        }
    }

    public func requestCalendarPermission() {
        if calendarStatus == .denied {
            if let url = URL(string: "x-apple.systempreferences:com.apple.preference.security?Privacy_Calendars") {
                NSWorkspace.shared.open(url)
            }
            return
        }
        eventStore.requestFullAccessToEvents { [weak self] granted, _ in
            Task { @MainActor [weak self] in
                guard let self else { return }
                self.calendarStatus = granted ? .granted : .denied
                self.onRestoreWindowFront?()
            }
        }
    }

    public func requestScreenRecordingPermission() {
        let granted = CGRequestScreenCaptureAccess()
        screenRecordingStatus = granted ? .granted : .denied
        if !granted,
           let url = URL(string: "x-apple.systempreferences:com.apple.preference.security?Privacy_ScreenCapture") {
            NSWorkspace.shared.open(url)
        }
        onRestoreWindowFront?()
    }

    /// Triggers Automation checks for both Appearance (System Events) and active Media players (Spotify / Apple Music).
    public func triggerAutomationChecks() {
        automationTested = true
        let running = Set(NSWorkspace.shared.runningApplications.compactMap(\.bundleIdentifier))
        var scripts: [String] = [
            "tell application \"System Events\" to return dark mode of appearance preferences"
        ]
        if running.contains("com.spotify.client") {
            scripts.append("tell application \"Spotify\" to return player state")
        }
        if running.contains("com.apple.Music") {
            scripts.append("tell application \"Music\" to return player state")
        }

        Task.detached(priority: .userInitiated) { [weak self] in
            for script in scripts {
                let p = Process()
                p.executableURL = URL(fileURLWithPath: "/usr/bin/osascript")
                p.arguments = ["-e", script]
                p.standardOutput = Pipe()
                p.standardError = Pipe()
                try? p.run()
                p.waitUntilExit()
            }
            await MainActor.run {
                self?.onRestoreWindowFront?()
            }
        }
    }

    /// Sequentially triggers all pending macOS permission requests upfront during setup.
    public func requestAllPendingPermissions() {
        if cameraStatus == .notDetermined {
            AVCaptureDevice.requestAccess(for: .video) { [weak self] granted in
                Task { @MainActor [weak self] in
                    guard let self else { return }
                    self.cameraStatus = granted ? .granted : .denied
                    self.onRestoreWindowFront?()
                    self.continueCalendarAndAutomation()
                }
            }
        } else {
            continueCalendarAndAutomation()
        }
    }

    private func continueCalendarAndAutomation() {
        if calendarStatus == .notDetermined {
            eventStore.requestFullAccessToEvents { [weak self] granted, _ in
                Task { @MainActor [weak self] in
                    guard let self else { return }
                    self.calendarStatus = granted ? .granted : .denied
                    self.onRestoreWindowFront?()
                    if !self.automationTested {
                        self.triggerAutomationChecks()
                    }
                    if self.screenRecordingStatus != .granted {
                        _ = CGRequestScreenCaptureAccess()
                        self.refreshStatuses()
                    }
                }
            }
        } else {
            if !automationTested {
                triggerAutomationChecks()
            }
            if screenRecordingStatus != .granted {
                _ = CGRequestScreenCaptureAccess()
                refreshStatuses()
            }
        }
    }
}

/// First-launch interactive 3-step Walkthrough & Complete Permission Setup window (bilingual TR + EN).
public struct OnboardingView: View {
    @Bindable public var settings: AppSettings
    @Bindable public var model: OnboardingViewModel
    public let notchWidth: CGFloat
    public let onFinish: () -> Void

    public init(
        settings: AppSettings,
        model: OnboardingViewModel = OnboardingViewModel(),
        notchWidth: CGFloat = 180,
        onFinish: @escaping () -> Void
    ) {
        self.settings = settings
        self.model = model
        self.notchWidth = notchWidth
        self.onFinish = onFinish
    }

    public var body: some View {
        let lang = L10n.current
        return VStack(spacing: 0) {
            HStack(spacing: 8) {
                ForEach(0..<3, id: \.self) { idx in
                    Capsule()
                        .fill(idx <= model.step ? NotchTheme.Accent.cyan : Color.secondary.opacity(0.28))
                        .frame(width: idx == model.step ? 28 : 10, height: 5)
                        .animation(.spring(response: 0.30, dampingFraction: 0.78), value: model.step)
                }
                Spacer()
                Picker("", selection: $settings.language) {
                    ForEach(AppLanguage.allCases) { option in
                        Text(option.displayTitle(in: lang)).tag(option)
                    }
                }
                .labelsHidden()
                .pickerStyle(.segmented)
                .controlSize(.small)
                .frame(width: 196)

                Text(L10n.t("Adım \(model.step + 1) / 3", "Step \(model.step + 1) / 3"))
                    .font(.system(size: 11, weight: .medium))
                    .monospacedDigit()
                    .foregroundStyle(.secondary)
                    .padding(.leading, 4)
            }
            .padding(.horizontal, 26)
            .padding(.top, 20)
            .padding(.bottom, 12)

            Group {
                switch model.step {
                case 0: welcomeStep
                case 1: permissionsStep
                default: customizeStep
                }
            }
            .frame(maxWidth: .infinity, maxHeight: .infinity)
            .padding(.horizontal, 26)

            Divider()

            HStack(spacing: 10) {
                if model.step > 0 {
                    Button(L10n.t("Geri", "Back")) {
                        withAnimation(.snappy(duration: 0.22)) {
                            model.step -= 1
                        }
                    }
                    .buttonStyle(.bordered)
                    .controlSize(.regular)
                } else {
                    Button(L10n.t("Atla", "Skip")) {
                        completeOnboarding()
                    }
                    .buttonStyle(.bordered)
                    .controlSize(.regular)
                }

                Spacer()

                if model.step < 2 {
                    Button(L10n.t("Devam Et", "Continue")) {
                        model.refreshStatuses()
                        withAnimation(.snappy(duration: 0.22)) {
                            model.step += 1
                        }
                    }
                    .buttonStyle(.borderedProminent)
                    .controlSize(.regular)
                    .keyboardShortcut(.defaultAction)
                } else {
                    Button(L10n.t("NotchFlow'u Başlat", "Start NotchFlow")) {
                        completeOnboarding()
                    }
                    .buttonStyle(.borderedProminent)
                    .controlSize(.regular)
                    .keyboardShortcut(.defaultAction)
                }
            }
            .padding(.horizontal, 26)
            .padding(.vertical, 15)
        }
        .frame(width: 580, height: 500)
        .background(Color(NSColor.windowBackgroundColor))
        .onReceive(NotificationCenter.default.publisher(for: NSWindow.didBecomeKeyNotification)) { _ in
            model.refreshStatuses()
        }
    }

    private var welcomeStep: some View {
        VStack(spacing: 16) {
            ZStack(alignment: .top) {
                RoundedRectangle(cornerRadius: 16, style: .continuous)
                    .fill(
                        LinearGradient(
                            colors: [Color(red: 0.11, green: 0.15, blue: 0.24), Color(red: 0.06, green: 0.07, blue: 0.11)],
                            startPoint: .topLeading,
                            endPoint: .bottomTrailing
                        )
                    )
                    .frame(width: 292, height: 108)
                    .overlay(
                        RoundedRectangle(cornerRadius: 16, style: .continuous)
                            .stroke(Color.white.opacity(0.14), lineWidth: 1)
                    )

                NotchShape(topCornerRadius: 10, bottomCornerRadius: 18)
                    .fill(Color.black)
                    .overlay(
                        NotchBorderShape(topCornerRadius: 10, bottomCornerRadius: 18)
                            .stroke(
                                LinearGradient(
                                    colors: [NotchTheme.Accent.cyan.opacity(0.8), NotchTheme.Accent.indigo.opacity(0.8)],
                                    startPoint: .leading,
                                    endPoint: .trailing
                                ),
                                lineWidth: 1.2
                            )
                    )
                    .overlay(
                        HStack(spacing: 10) {
                            Image(systemName: "music.note").foregroundStyle(NotchTheme.Accent.cyan)
                            Image(systemName: "tray.and.arrow.down.fill").foregroundStyle(NotchTheme.Accent.blue)
                            Spacer().frame(width: 24)
                            Image(systemName: "camera.fill").foregroundStyle(NotchTheme.Accent.emerald)
                            Image(systemName: "calendar").foregroundStyle(NotchTheme.Accent.crimson)
                        }
                        .font(.system(size: 10.5, weight: .semibold))
                        .padding(.top, 12)
                    )
                    .frame(width: 196, height: 52)
            }
            .padding(.top, 4)

            VStack(spacing: 6) {
                Text(L10n.t("NotchFlow'a Hoş Geldin", "Welcome to NotchFlow"))
                    .font(.system(size: 22, weight: .bold))
                Text(L10n.t("MacBook çentiğinle kusursuz birleşen, pil dostu ve açık kaynak kontrol adası.", "An open-source, battery-friendly control island seamlessly fused with your MacBook notch."))
                    .font(.system(size: 13))
                    .foregroundStyle(.secondary)
                    .multilineTextAlignment(.center)
            }

            VStack(alignment: .leading, spacing: 10) {
                featureBullet(
                    icon: "cursorarrow.motionlines",
                    color: NotchTheme.Accent.cyan,
                    title: L10n.t("Sadece Hover & Sıfır Odak Kaybı", "Hover-Only & Zero Focus Stealing"),
                    desc: L10n.t("İmleci çentiğe götürdüğünde akışkan yay fiziğiyle açılır, yazdığın pencereden koparmaz.", "Expands smoothly with liquid spring physics on hover without ever stealing window focus.")
                )
                featureBullet(
                    icon: "bolt.batteryblock.fill",
                    color: NotchTheme.Accent.emerald,
                    title: L10n.t("%0 Boşta CPU & Anında Uyku", "0% Idle CPU & Instant Sleep"),
                    desc: L10n.t("Kapalıyken hiçbir timer veya kamera çalışmaz; pil ömrünü korur.", "Zero background timers or active camera when closed — built for all-day battery life.")
                )
                featureBullet(
                    icon: "lock.shield.fill",
                    color: NotchTheme.Accent.indigo,
                    title: L10n.t("%100 Yerel & Açık Kaynak", "100% Local & Open Source"),
                    desc: L10n.t("Sıfır ağ isteği, cihaz içi Vision arka plan silme ve RAM içi akıllı pano.", "Zero network telemetry, on-device Apple Vision background removal, and in-RAM smart clipboard.")
                )
            }
            .padding(.top, 2)
        }
    }

    private var permissionsStep: some View {
        VStack(alignment: .leading, spacing: 10) {
            HStack {
                VStack(alignment: .leading, spacing: 3) {
                    Text(L10n.t("İzinler ve Gizlilik", "Permissions & Privacy"))
                        .font(.system(size: 20, weight: .bold))
                    Text(L10n.t("Tüm izinleri baştan tek tek veya topluca onaylayabilirsin.", "Grant the permissions you need upfront — individually or all at once."))
                        .font(.system(size: 12))
                        .foregroundStyle(.secondary)
                }
                Spacer()
                HStack(spacing: 6) {
                    Button(L10n.t("Tümünü İste", "Request All")) {
                        model.requestAllPendingPermissions()
                    }
                    .buttonStyle(.borderedProminent)
                    .controlSize(.small)

                    Button(L10n.t("Yenile", "Refresh")) {
                        model.refreshStatuses()
                    }
                    .buttonStyle(.bordered)
                    .controlSize(.small)
                }
            }

            permissionRow(
                icon: "camera.fill",
                color: NotchTheme.Accent.emerald,
                title: L10n.t("Kamera (Hızlı Ayna)", "Camera (Quick Mirror)"),
                subtitle: L10n.t("Yalnızca Ayna sekmesi açıkken çalışır; çentik kapanınca LED anında söner.", "Runs only while the Mirror tab is open; hardware LED stops immediately on close."),
                status: model.cameraStatus
            ) {
                model.requestCameraPermission()
            }

            permissionRow(
                icon: "calendar",
                color: NotchTheme.Accent.crimson,
                title: L10n.t("Takvim (Sıradaki Toplantı)", "Calendar (Up Next)"),
                subtitle: L10n.t("Bugünün etkinliklerini gösterir ve Zoom/Meet/Teams için tek tıkla Katıl sunar.", "Shows upcoming events with 1-tap Join for Zoom, Google Meet, and Teams."),
                status: model.calendarStatus
            ) {
                model.requestCalendarPermission()
            }

            permissionRow(
                icon: "camera.viewfinder",
                color: NotchTheme.Accent.amber,
                title: L10n.t("Ekran Kaydı (Ekran Görüntüsü)", "Screen Recording (Screenshot)"),
                subtitle: L10n.t("Araçlar'daki alan seçerek panoya kopyalama için gerekir (izin sonrası yeniden başlat).", "Required for area screenshot to clipboard in Tools (relaunch after enabling)."),
                status: model.screenRecordingStatus
            ) {
                model.requestScreenRecordingPermission()
            }

            HStack(spacing: 12) {
                Image(systemName: "music.note")
                    .font(.system(size: 15, weight: .semibold))
                    .foregroundStyle(NotchTheme.Accent.blue)
                    .frame(width: 34, height: 34)
                    .background(NotchTheme.Accent.blue.opacity(0.15), in: RoundedRectangle(cornerRadius: 9, style: .continuous))

                VStack(alignment: .leading, spacing: 2) {
                    Text(L10n.t("Otomasyon (Medya & Koyu/Açık Tema)", "Automation (Media & Dark/Light Mode)"))
                        .font(.system(size: 13, weight: .semibold))
                    Text(L10n.t("Spotify/Apple Music kontrolü ve Koyu Tema geçişi için macOS izin isteyebilir.", "macOS may ask to allow Spotify/Apple Music playback and System Events theme toggle."))
                        .font(.system(size: 11))
                        .foregroundStyle(.secondary)
                        .fixedSize(horizontal: false, vertical: true)
                }

                Spacer(minLength: 10)

                if model.automationTested {
                    Label(L10n.t("Tamam", "Done"), systemImage: "checkmark.circle.fill")
                        .font(.system(size: 12, weight: .semibold))
                        .foregroundStyle(NotchTheme.Accent.emerald)
                        .fixedSize()
                } else {
                    Button(L10n.t("Doğrula", "Verify")) {
                        model.triggerAutomationChecks()
                    }
                    .buttonStyle(.bordered)
                    .controlSize(.regular)
                    .fixedSize()
                }
            }
            .padding(10)
            .background(Color.primary.opacity(0.05), in: RoundedRectangle(cornerRadius: 11, style: .continuous))
        }
    }

    private var customizeStep: some View {
        let split = settings.wingSplit
        let liveWidth = Int(NotchDimensions.expandedWidth(
            notchWidth: notchWidth,
            leftTabs: split.left,
            rightTabs: split.right
        ))

        return VStack(alignment: .leading, spacing: 14) {
            VStack(alignment: .leading, spacing: 4) {
                Text(L10n.t("Çentiğini Kişiselleştir", "Customize Your Notch"))
                    .font(.system(size: 20, weight: .bold))
                Text(L10n.t("Seçtiğin özellikler çentiğin soluna ve sağına dengeli yerleştirilir.", "Selected modules are balanced symmetrically across the left and right wings."))
                    .font(.system(size: 12.5))
                    .foregroundStyle(.secondary)
            }

            LazyVGrid(columns: [GridItem(.flexible()), GridItem(.flexible())], spacing: 10) {
                ForEach(NotchTab.allCases) { tab in
                    let isSelected = settings.pinnedTabs.contains(tab)
                    Button {
                        settings.toggleTab(tab)
                    } label: {
                        HStack(spacing: 8) {
                            Image(systemName: tab.systemImage)
                                .font(.system(size: 13, weight: .semibold))
                                .foregroundStyle(isSelected ? NotchTheme.Accent.blue : Color.secondary)
                                .frame(width: 24)
                            Text(tab.title)
                                .font(.system(size: 12.5, weight: .semibold))
                                .foregroundStyle(.primary)
                            Spacer()
                            Image(systemName: isSelected ? "checkmark.circle.fill" : "circle")
                                .foregroundStyle(isSelected ? NotchTheme.Accent.blue : Color.secondary.opacity(0.5))
                        }
                        .padding(.horizontal, 12)
                        .padding(.vertical, 9)
                        .background(
                            RoundedRectangle(cornerRadius: 10, style: .continuous)
                                .fill(isSelected ? NotchTheme.Accent.blue.opacity(0.14) : Color.primary.opacity(0.05))
                                .overlay(
                                    RoundedRectangle(cornerRadius: 10, style: .continuous)
                                        .stroke(isSelected ? NotchTheme.Accent.blue.opacity(0.45) : Color.clear, lineWidth: 1)
                                )
                        )
                    }
                    .buttonStyle(.plain)
                }
            }

            HStack {
                Label(
                    L10n.t(
                        "Sol: \(split.left.count) • Sağ: \(split.right.count) + ⚙ • Genişlik: \(liveWidth) pt",
                        "Left: \(split.left.count) • Right: \(split.right.count) + ⚙ • Width: \(liveWidth) pt"
                    ),
                    systemImage: "arrow.left.and.right"
                )
                .font(.system(size: 11.5, weight: .medium))
                .foregroundStyle(.secondary)
                Spacer()
            }

            Toggle(L10n.t("Mac açılışında NotchFlow'u otomatik başlat", "Launch NotchFlow automatically at login"), isOn: $settings.launchAtLogin)
                .font(.system(size: 12.5, weight: .medium))
        }
    }

    private func featureBullet(icon: String, color: Color, title: String, desc: String) -> some View {
        HStack(alignment: .top, spacing: 12) {
            Image(systemName: icon)
                .font(.system(size: 14, weight: .semibold))
                .foregroundStyle(color)
                .frame(width: 30, height: 30)
                .background(color.opacity(0.15), in: RoundedRectangle(cornerRadius: 8, style: .continuous))

            VStack(alignment: .leading, spacing: 2) {
                Text(title)
                    .font(.system(size: 12.5, weight: .semibold))
                Text(desc)
                    .font(.system(size: 11))
                    .foregroundStyle(.secondary)
            }
        }
    }

    private func permissionRow(
        icon: String,
        color: Color,
        title: String,
        subtitle: String,
        status: PermissionGrantState,
        action: @escaping () -> Void
    ) -> some View {
        HStack(spacing: 12) {
            Image(systemName: icon)
                .font(.system(size: 15, weight: .semibold))
                .foregroundStyle(color)
                .frame(width: 34, height: 34)
                .background(color.opacity(0.15), in: RoundedRectangle(cornerRadius: 9, style: .continuous))

            VStack(alignment: .leading, spacing: 2) {
                Text(title)
                    .font(.system(size: 13, weight: .semibold))
                Text(subtitle)
                    .font(.system(size: 11))
                    .foregroundStyle(.secondary)
                    .fixedSize(horizontal: false, vertical: true)
            }

            Spacer(minLength: 10)

            switch status {
            case .granted:
                Label(L10n.t("Verildi", "Granted"), systemImage: "checkmark.circle.fill")
                    .font(.system(size: 12, weight: .semibold))
                    .foregroundStyle(NotchTheme.Accent.emerald)
                    .fixedSize()
            case .notDetermined:
                Button(L10n.t("İzin Ver", "Allow"), action: action)
                    .buttonStyle(.borderedProminent)
                    .controlSize(.regular)
                    .fixedSize()
            case .denied:
                Button(L10n.t("Ayarları Aç", "Open Settings"), action: action)
                    .buttonStyle(.bordered)
                    .controlSize(.regular)
                    .fixedSize()
            }
        }
        .padding(10)
        .background(Color.primary.opacity(0.05), in: RoundedRectangle(cornerRadius: 11, style: .continuous))
    }

    private func completeOnboarding() {
        settings.hasCompletedOnboarding = true
        onFinish()
    }
}
