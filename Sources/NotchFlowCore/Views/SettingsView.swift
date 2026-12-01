import AppKit
import Observation
import SwiftUI

@MainActor
@Observable
public final class SettingsDraftState {
    public var newShortcutName: String = ""
    public init() {}
}

public struct SettingsView: View {
    @Bindable public var settings: AppSettings
    @Bindable public var draft: SettingsDraftState
    public let performance: PerformanceMonitor
    public let notchWidth: CGFloat
    public let onSettingsChanged: () -> Void
    public let onRefreshPerformance: () -> Void
    public let onOpenWalkthrough: () -> Void
    public let onQuit: () -> Void

    public init(
        settings: AppSettings,
        draft: SettingsDraftState = SettingsDraftState(),
        performance: PerformanceMonitor,
        notchWidth: CGFloat = 180,
        onSettingsChanged: @escaping () -> Void,
        onRefreshPerformance: @escaping () -> Void,
        onOpenWalkthrough: @escaping () -> Void,
        onQuit: @escaping () -> Void
    ) {
        self.settings = settings
        self.draft = draft
        self.performance = performance
        self.notchWidth = notchWidth
        self.onSettingsChanged = onSettingsChanged
        self.onRefreshPerformance = onRefreshPerformance
        self.onOpenWalkthrough = onOpenWalkthrough
        self.onQuit = onQuit
    }

    public var body: some View {
        let lang = L10n.current
        let split = settings.wingSplit
        let computedW = Int(NotchDimensions.expandedWidth(
            notchWidth: notchWidth,
            leftTabs: split.left,
            rightTabs: split.right
        ))

        return Form {
            Section(L10n.t("Performans & Pil Sağlığı (Sıfır Arka Plan Yükü • %100 Yerel)", "Performance & Battery Health (Zero Idle Load • 100% Local)")) {
                let snap = performance.snapshot
                HStack(spacing: 12) {
                    metricCard(
                        title: "CPU",
                        value: snap.formattedCPU,
                        tint: snap.cpuPercent < 1.0 ? NotchTheme.Accent.emerald : NotchTheme.Accent.amber
                    )
                    metricCard(
                        title: L10n.t("Bellek", "Memory"),
                        value: snap.formattedMemory,
                        tint: NotchTheme.Accent.blue
                    )
                    metricCard(
                        title: L10n.t("Aktif Modül", "Active Modules"),
                        value: "\(snap.activeModuleCount)",
                        tint: NotchTheme.Accent.indigo
                    )
                }
                .padding(.vertical, 4)

                HStack {
                    Label(snap.batteryHealthLabel, systemImage: "bolt.shield.fill")
                        .font(.caption)
                        .foregroundStyle(NotchTheme.Accent.emerald)
                    Spacer()
                    Button(L10n.t("Ölçümü Yenile", "Refresh"), action: onRefreshPerformance)
                        .buttonStyle(.bordered)
                        .controlSize(.small)
                }

                HStack(spacing: 16) {
                    Label(
                        snap.isCameraAsleep
                            ? L10n.t("Kamera: Uykuda (0 mW)", "Camera: Asleep (0 mW)")
                            : L10n.t("Kamera: Aktif", "Camera: Active"),
                        systemImage: "camera.fill"
                    )
                    .font(.caption2)
                    .foregroundStyle(.secondary)

                    Label(
                        snap.isPointerSamplerAsleep
                            ? L10n.t("Takipçi: Uykuda", "Pointer Tracker: Asleep")
                            : L10n.t("Takipçi: 60Hz Aktif", "Pointer Tracker: 60Hz Active"),
                        systemImage: "cursorarrow.motionlines"
                    )
                    .font(.caption2)
                    .foregroundStyle(.secondary)
                }
            }

            Section(L10n.t("Modüller & Dengeli Kanat Dağılımı (Genişlik: \(computedW) pt)", "Modules & Balanced Wings (Width: \(computedW) pt)")) {
                ForEach(NotchTab.allCases) { tab in
                    let isActive = settings.pinnedTabs.contains(tab)
                    let idx = settings.pinnedTabs.firstIndex(of: tab)
                    let wingLabel: String = {
                        if split.left.contains(tab) { return L10n.t("Sol", "Left") }
                        if split.right.contains(tab) { return L10n.t("Sağ", "Right") }
                        return ""
                    }()

                    HStack(spacing: 10) {
                        Button {
                            settings.toggleTab(tab)
                            onSettingsChanged()
                        } label: {
                            Image(systemName: isActive ? "checkmark.circle.fill" : "circle")
                                .foregroundStyle(isActive ? NotchTheme.Accent.blue : Color.secondary)
                        }
                        .buttonStyle(.plain)

                        Label(tab.title, systemImage: tab.systemImage)
                            .foregroundStyle(isActive ? .primary : .secondary)

                        Spacer()

                        if let idx {
                            Text(wingLabel)
                                .font(.caption2.weight(.medium))
                                .foregroundStyle(.secondary)
                                .padding(.horizontal, 6)
                                .padding(.vertical, 2)
                                .background(Color.secondary.opacity(0.14), in: Capsule())

                            Button {
                                settings.moveTab(tab, direction: -1)
                                onSettingsChanged()
                            } label: {
                                Image(systemName: "chevron.up")
                            }
                            .buttonStyle(.borderless)
                            .disabled(idx == 0)

                            Button {
                                settings.moveTab(tab, direction: 1)
                                onSettingsChanged()
                            } label: {
                                Image(systemName: "chevron.down")
                            }
                            .buttonStyle(.borderless)
                            .disabled(idx == settings.pinnedTabs.count - 1)
                        }
                    }
                }
                Text(L10n.t(
                    "Seçtiğin modüller fiziksel çentiğin soluna ve sağına dengeli dağıtılır; kapalı olanlar %0 kaynak tüketir.",
                    "Selected modules are distributed evenly across left and right wings; disabled modules use 0% resources."
                ))
                .font(.caption)
                .foregroundStyle(.secondary)
            }

            Section(L10n.t("Dil, Hareket & Başlangıç", "Language, Motion & Startup")) {
                Picker(L10n.t("Dil", "Language"), selection: $settings.language) {
                    ForEach(AppLanguage.allCases) { option in
                        Text(option.displayTitle(in: lang)).tag(option)
                    }
                }
                .pickerStyle(.segmented)

                Picker(L10n.t("Elastiklik Şiddeti", "Elasticity Strength"), selection: $settings.elasticityPreset) {
                    ForEach(ElasticityPreset.allCases) { preset in
                        Text(preset.title).tag(preset)
                    }
                }
                .pickerStyle(.segmented)

                Picker(L10n.t("Kenar Parıltısı", "Rim Glow Style"), selection: $settings.rimGlowStyle) {
                    ForEach(RimGlowStyle.allCases) { style in
                        Text(style.title).tag(style)
                    }
                }
                .pickerStyle(.segmented)

                Toggle(L10n.t("Kapalıyken mini gösterge (Ambient Pill)", "Show mini ambient pill when closed"), isOn: $settings.showAmbientMediaPill)
                    .onChange(of: settings.showAmbientMediaPill) { _, _ in onSettingsChanged() }

                if settings.showAmbientMediaPill {
                    Picker(L10n.t("Mini Gösterge Konumu", "Ambient Pill Position"), selection: $settings.ambientPillStyle) {
                        ForEach(AmbientPillStyle.allCases) { style in
                            Text(style.compactTitle).tag(style)
                        }
                    }
                    .pickerStyle(.segmented)
                }

                Toggle(L10n.t("Canlı İşlem / Build & AI Ajan Takibi", "Live Activity (Build & AI Agent IPC)"), isOn: $settings.enableLiveActivity)
                    .onChange(of: settings.enableLiveActivity) { _, _ in onSettingsChanged() }

                Toggle(L10n.t("Pil & Durum Bildirimleri (Peek HUD)", "Battery & Status Banners (Peek HUD)"), isOn: $settings.enableSystemHUD)
                    .onChange(of: settings.enableSystemHUD) { _, _ in onSettingsChanged() }

                Toggle(L10n.t("Tam ekran video/oyun koruması", "Full-screen video/game protection"), isOn: $settings.enableFullScreenProtection)

                Toggle(L10n.t("Mac açılışında otomatik başlat", "Launch automatically at login"), isOn: $settings.launchAtLogin)

                Stepper(
                    L10n.t("Açılma gecikmesi: \(settings.hoverOpenDelayMs) ms", "Open delay: \(settings.hoverOpenDelayMs) ms"),
                    value: $settings.hoverOpenDelayMs,
                    in: 80...400,
                    step: 20
                )
                Stepper(
                    L10n.t("Kapanma toleransı: \(settings.hoverCloseDelayMs) ms", "Close grace period: \(settings.hoverCloseDelayMs) ms"),
                    value: $settings.hoverCloseDelayMs,
                    in: 100...500,
                    step: 20
                )
            }

            Section(L10n.t("Sabitlenen macOS Kestirmeleri (Takvim sekmesinde görünür)", "Pinned macOS Shortcuts (Shown in Calendar tab)")) {
                HStack {
                    TextField(L10n.t("Kestirme adı (ör. Odak Modu)", "Shortcut name (e.g. Focus Mode)"), text: $draft.newShortcutName)
                    Button(L10n.t("Ekle", "Add")) {
                        let trimmed = draft.newShortcutName.trimmingCharacters(in: .whitespacesAndNewlines)
                        guard !trimmed.isEmpty, !settings.pinnedShortcuts.contains(trimmed) else { return }
                        settings.pinnedShortcuts.append(trimmed)
                        draft.newShortcutName = ""
                    }
                    .buttonStyle(.bordered)
                    .disabled(draft.newShortcutName.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty)
                }

                if !settings.pinnedShortcuts.isEmpty {
                    ForEach(settings.pinnedShortcuts, id: \.self) { name in
                        HStack {
                            Label(name, systemImage: "bolt.fill")
                            Spacer()
                            Button(role: .destructive) {
                                settings.pinnedShortcuts.removeAll { $0 == name }
                            } label: {
                                Image(systemName: "trash")
                            }
                            .buttonStyle(.plain)
                        }
                    }
                }
            }

            Section {
                HStack {
                    Button(L10n.t("Kurulum Rehberini Aç", "Open Setup Walkthrough"), action: onOpenWalkthrough)
                        .buttonStyle(.bordered)
                    Spacer()
                    Button(L10n.t("NotchFlow'dan Çık", "Quit NotchFlow"), role: .destructive, action: onQuit)
                        .buttonStyle(.bordered)
                }
            }
        }
        .formStyle(.grouped)
        .frame(width: 520, height: 660)
        .onAppear {
            onRefreshPerformance()
        }
    }

    private func metricCard(title: String, value: String, tint: Color) -> some View {
        VStack(alignment: .leading, spacing: 3) {
            Text(title)
                .font(.caption2)
                .foregroundStyle(.secondary)
            Text(value)
                .font(.system(size: 15, weight: .bold, design: .rounded))
                .monospacedDigit()
                .foregroundStyle(tint)
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .padding(10)
        .background(tint.opacity(0.11), in: RoundedRectangle(cornerRadius: 10, style: .continuous))
    }
}
