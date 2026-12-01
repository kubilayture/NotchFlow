import AppKit
import SwiftUI
import UniformTypeIdentifiers

public struct NotchRootView: View {
    public let store: NotchStore
    public let settings: AppSettings
    public let geometry: NotchGeometry
    public let media: MediaController
    public let camera: CameraMirrorController
    public let shelf: FileShelfStore
    public let calendar: CalendarService
    public let focus: FocusTimerController
    public let tools: QuickToolsController
    public let clipboard: ClipboardController
    public let liveActivity: LiveActivityController
    public let onOpenSettings: () -> Void

    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @Namespace private var tabNamespace

    public init(
        store: NotchStore,
        settings: AppSettings,
        geometry: NotchGeometry,
        media: MediaController,
        camera: CameraMirrorController,
        shelf: FileShelfStore,
        calendar: CalendarService,
        focus: FocusTimerController,
        tools: QuickToolsController,
        clipboard: ClipboardController,
        liveActivity: LiveActivityController,
        onOpenSettings: @escaping () -> Void
    ) {
        self.store = store
        self.settings = settings
        self.geometry = geometry
        self.media = media
        self.camera = camera
        self.shelf = shelf
        self.calendar = calendar
        self.focus = focus
        self.tools = tools
        self.clipboard = clipboard
        self.liveActivity = liveActivity
        self.onOpenSettings = onOpenSettings
    }

    private var phase: NotchPhase { store.state.phase }

    private var effectiveDeformation: LiquidDeformation {
        (reduceMotion || settings.elasticityPreset == .off) ? .zero : store.liquidDeformation
    }

    private var rimDeformation: LiquidDeformation {
        reduceMotion ? .zero : store.liquidDeformation
    }

    private var wings: (left: [NotchTab], right: [NotchTab]) {
        settings.wingSplit
    }

    private var targetSize: CGSize {
        // Exact hardware-flush width: inner walls align 100% with physical notchWidth (0pt menu bar intrusion).
        let flushW = geometry.notchWidth + 16
        let baseH = max(geometry.notchHeight, 34)
        switch phase {
        case .hidden:
            return CGSize(width: flushW, height: 1)
        case .idle:
            return CGSize(width: flushW, height: baseH)
        case .ambient:
            if settings.ambientPillStyle == .belowNotch {
                return CGSize(width: flushW, height: baseH + 24)
            } else {
                let extra: CGFloat = (focus.isRunning || liveActivity.currentActivity != nil) ? 92 : 66
                return CGSize(width: flushW + extra, height: baseH)
            }
        case .peek:
            return CGSize(width: max(flushW + 132, NotchDimensions.peekSize.width), height: baseH + 46)
        case .dropZone:
            return CGSize(width: max(flushW + 144, NotchDimensions.dropZoneSize.width), height: baseH + 74)
        case .expanded:
            let split = wings
            return NotchDimensions.expandedSize(
                for: store.state.activeTab,
                headerHeight: baseH,
                notchWidth: geometry.notchWidth,
                leftTabs: split.left,
                rightTabs: split.right
            )
        }
    }

    private var topCornerRadius: CGFloat {
        switch phase {
        case .hidden, .idle: return 8
        case .ambient: return settings.ambientPillStyle == .belowNotch ? 8 : 10
        case .peek, .dropZone: return 12
        case .expanded: return NotchDimensions.expandedTopCornerRadius
        }
    }

    private var bottomCornerRadius: CGFloat {
        switch phase {
        case .hidden, .idle: return 10
        case .ambient: return settings.ambientPillStyle == .belowNotch ? 14 : 12
        case .peek, .dropZone: return 22
        case .expanded: return 30
        }
    }

    private var phaseAnimation: Animation {
        if reduceMotion { return .easeOut(duration: 0.16) }
        switch phase {
        case .expanded, .dropZone: return AnimationTokens.expandSpring
        case .peek: return AnimationTokens.peekSpring
        case .idle, .ambient, .hidden: return AnimationTokens.collapseSpring
        }
    }

    private var deformationAnimation: Animation {
        if reduceMotion { return .linear(duration: 0.01) }
        return store.isPointerPulling ? AnimationTokens.liquidTrack : AnimationTokens.liquidRelease
    }

    private var specularTint: Color {
        switch settings.rimGlowStyle {
        case .off:
            return .clear
        case .pureWhite:
            return .white
        case .dynamic:
            switch phase {
            case .dropZone:
                return NotchTheme.Accent.blue
            case .expanded:
                switch store.state.activeTab {
                case .home where media.currentTrack != nil:
                    return media.accentColor
                case .mirror:
                    return NotchTheme.Accent.emerald
                case .focus:
                    return NotchTheme.Accent.amber
                case .tools:
                    return tools.isKeepAwakeActive ? NotchTheme.Accent.amber : .white
                case .clipboard:
                    return NotchTheme.Accent.blue
                case .calendar where liveActivity.currentActivity != nil:
                    return NotchTheme.Accent.cyan
                default:
                    return .white
                }
            default:
                return .white
            }
        }
    }

    public var body: some View {
        let notchShape = NotchShape(
            topCornerRadius: topCornerRadius,
            bottomCornerRadius: bottomCornerRadius,
            deformation: effectiveDeformation
        )
        let borderShape = NotchBorderShape(
            topCornerRadius: topCornerRadius,
            bottomCornerRadius: bottomCornerRadius,
            deformation: effectiveDeformation
        )

        ZStack(alignment: .top) {
            Color.clear

            if phase != .hidden {
                ZStack(alignment: .top) {
                    notchShape
                        .fill(Color.black)
                        .overlay(ambientChromaticOverlay(shape: notchShape))
                        .overlay(rimHighlightOverlay(fillShape: notchShape, borderShape: borderShape))
                        .shadow(
                            color: Color.black.opacity(phase == .expanded || phase == .dropZone ? 0.48 : 0),
                            radius: 7,
                            y: 2
                        )
                        .shadow(
                            color: Color.black.opacity(phase == .expanded || phase == .dropZone ? 0.52 : 0),
                            radius: phase == .expanded ? 26 : 10,
                            y: phase == .expanded ? 14 : 4
                        )

                    // Wall-safe stationary content layer
                    notchBody
                        .padding(.horizontal, topCornerRadius)
                        .clipShape(notchShape)
                }
                .frame(width: targetSize.width, height: targetSize.height, alignment: .top)
                .animation(phaseAnimation, value: phase)
                .animation(AnimationTokens.tabMorph, value: store.state.activeTab)
                .animation(deformationAnimation, value: effectiveDeformation)
                .animation(deformationAnimation, value: rimDeformation)
            }
        }
        .frame(width: NotchDimensions.hostMaxSize.width, height: NotchDimensions.hostMaxSize.height, alignment: .top)
        .onDrop(of: [.fileURL], isTargeted: nil) { providers in
            handleGlobalDrop(providers: providers)
        }
    }

    @ViewBuilder
    private func ambientChromaticOverlay(shape: NotchShape) -> some View {
        if phase == .expanded && store.state.activeTab == .home && media.currentTrack != nil {
            shape.fill(
                RadialGradient(
                    colors: [
                        media.accentColor.opacity(0.20),
                        media.accentColor.opacity(0.06),
                        Color.clear
                    ],
                    center: UnitPoint(
                        x: 0.14 + effectiveDeformation.focusX * 0.03,
                        y: 0.54
                    ),
                    startRadius: 8,
                    endRadius: 200
                )
            )
            .allowsHitTesting(false)
        }
    }

    private var isCompactClosedPhase: Bool {
        switch phase {
        case .idle, .ambient, .peek: return true
        case .expanded, .dropZone, .hidden: return false
        }
    }

    /// Corner-reactive hover color: smoothly shifts by which corner/edge the pointer approaches.
    private var cornerReactiveBorderColor: Color {
        switch settings.rimGlowStyle {
        case .off:
            return .clear
        case .pureWhite:
            return .white
        case .dynamic:
            let x = rimDeformation.cursorUnitX
            if isCompactClosedPhase {
                if focus.isRunning {
                    return x < 0.5 ? NotchTheme.Accent.amber : NotchTheme.Accent.crimson
                }
                if x < 0.36 {
                    return NotchTheme.Accent.cyan
                } else if x > 0.64 {
                    return NotchTheme.Accent.indigo
                } else {
                    return NotchTheme.Accent.ice
                }
            }
            return specularTint
        }
    }

    @ViewBuilder
    private func rimHighlightOverlay(fillShape: NotchShape, borderShape: NotchBorderShape) -> some View {
        let glow = rimDeformation.glowIntensity
        let isCompactClosed = isCompactClosedPhase

        if phase != .hidden {
            ZStack {
                if settings.rimGlowStyle != .off && glow > 0.02 {
                    fillShape.fill(
                        RadialGradient(
                            colors: [
                                cornerReactiveBorderColor.opacity((isCompactClosed ? 0.14 : 0.055) * glow),
                                Color.clear
                            ],
                            center: UnitPoint(
                                x: rimDeformation.cursorUnitX,
                                y: rimDeformation.cursorUnitY
                            ),
                            startRadius: 4,
                            endRadius: isCompactClosed ? 95 : 150
                        )
                    )
                }

                // Base perimeter hairline (hidden on resting idle so hardware notch stays invisible until hovered)
                if phase != .idle || glow > 0.04 {
                    let baseOpacity = (phase == .idle) ? (0.26 * glow) : (0.16 + 0.14 * glow)
                    let baseWidth: CGFloat = isCompactClosed ? (0.9 + 0.55 * glow) : 0.9
                    borderShape.stroke(
                        LinearGradient(
                            stops: [
                                .init(color: Color.white.opacity(0.0), location: 0.0),
                                .init(color: Color.white.opacity(baseOpacity), location: 0.14),
                                .init(color: Color.white.opacity(baseOpacity), location: 1.0)
                            ],
                            startPoint: .top,
                            endPoint: .bottom
                        ),
                        style: StrokeStyle(lineWidth: baseWidth, lineCap: .round, lineJoin: .round)
                    )
                }

                // Cursor-following reactive corner thickness & color glow
                if settings.rimGlowStyle != .off && glow > 0.02 {
                    let reactiveColor = cornerReactiveBorderColor
                    let focusRadius: CGFloat = isCompactClosed ? 105 : 185
                    let reactiveLineWidth: CGFloat = isCompactClosed
                        ? (1.2 + 1.45 * glow)
                        : (1.4 + 0.65 * glow)

                    // Soft outer bloom localized to the closest corner
                    if isCompactClosed {
                        borderShape.stroke(
                            RadialGradient(
                                colors: [
                                    reactiveColor.opacity(0.55 * glow),
                                    reactiveColor.opacity(0.16 * glow),
                                    .clear
                                ],
                                center: UnitPoint(
                                    x: rimDeformation.cursorUnitX,
                                    y: rimDeformation.cursorUnitY
                                ),
                                startRadius: 4,
                                endRadius: focusRadius
                            ),
                            style: StrokeStyle(lineWidth: reactiveLineWidth + 2.4, lineCap: .round, lineJoin: .round)
                        )
                        .blur(radius: 2.2)
                    }

                    // Crisp luminous reactive rim directly hugging the closest corner
                    borderShape.stroke(
                        RadialGradient(
                            colors: [
                                reactiveColor.opacity((isCompactClosed ? 0.95 : 0.68) * glow),
                                reactiveColor.opacity((isCompactClosed ? 0.42 : 0.24) * glow),
                                .clear
                            ],
                            center: UnitPoint(
                                x: rimDeformation.cursorUnitX,
                                y: rimDeformation.cursorUnitY
                            ),
                            startRadius: 4,
                            endRadius: focusRadius
                        ),
                        style: StrokeStyle(lineWidth: reactiveLineWidth, lineCap: .round, lineJoin: .round)
                    )
                }
            }
            .allowsHitTesting(false)
        }
    }

    @ViewBuilder
    private var notchBody: some View {
        let headerHeight = max(geometry.notchHeight, 34)
        VStack(spacing: 0) {
            switch phase {
            case .hidden, .idle:
                Color.clear.frame(height: headerHeight)

            case .ambient:
                if settings.ambientPillStyle == .belowNotch {
                    Color.clear.frame(height: headerHeight)
                    ambientBelowNotchStrip
                        .frame(height: 24)
                } else {
                    ambientStrip
                        .frame(height: headerHeight)
                }

            case .peek(let payload):
                Color.clear.frame(height: headerHeight)
                PeekHUDView(payload: payload, notchWidth: geometry.notchWidth)
                    .transition(.opacity.combined(with: .scale(scale: 0.95, anchor: .top)))

            case .dropZone:
                Color.clear.frame(height: headerHeight)
                dropZoneBody

            case .expanded:
                expandedHeader(height: headerHeight)
                expandedBody
                    .id(store.state.activeTab)
                    .frame(maxWidth: .infinity, maxHeight: .infinity)
                    .transition(.opacity)
            }
        }
    }

    /// Zero-menu-bar-overlap compact chin directly underneath the physical camera cutout.
    @ViewBuilder
    private var ambientBelowNotchStrip: some View {
        HStack(spacing: 6) {
            if let activity = liveActivity.currentActivity {
                Image(systemName: activity.iconName)
                    .font(.system(size: 10, weight: .semibold))
                    .foregroundStyle(NotchTheme.Accent.cyan)
                Text(activity.title)
                    .font(.system(size: 10, weight: .medium))
                    .foregroundStyle(NotchTheme.Ink.primary.opacity(0.90))
                    .lineLimit(1)
                Spacer(minLength: 2)
                Text(activity.progress.map { "\(Int(($0 * 100).rounded()))%" } ?? "•••")
                    .font(.system(size: 9.5, weight: .bold))
                    .monospacedDigit()
                    .foregroundStyle(NotchTheme.Accent.cyan)
            } else if focus.isRunning {
                Image(systemName: "timer")
                    .font(.system(size: 10, weight: .semibold))
                    .foregroundStyle(NotchTheme.Accent.amber)
                Text(focus.selectedPreset.sessionTitle)
                    .font(.system(size: 10, weight: .medium))
                    .foregroundStyle(NotchTheme.Ink.primary.opacity(0.88))
                    .lineLimit(1)
                Spacer(minLength: 2)
                TimelineView(.periodic(from: .now, by: 1.0)) { ctx in
                    Text(focus.formattedRemaining(at: ctx.date))
                        .font(.system(size: 10, weight: .bold))
                        .monospacedDigit()
                        .foregroundStyle(NotchTheme.Accent.amber)
                }
            } else {
                if let data = media.currentTrack?.artworkData, let img = NSImage(data: data) {
                    Image(nsImage: img)
                        .resizable()
                        .aspectRatio(contentMode: .fill)
                        .frame(width: 15, height: 15)
                        .clipShape(RoundedRectangle(cornerRadius: 4, style: .continuous))
                } else {
                    Image(systemName: "music.note")
                        .font(.system(size: 9.5, weight: .semibold))
                        .foregroundStyle(media.accentColor)
                }

                Text(media.currentTrack?.title ?? L10n.t("Çalıyor", "Playing"))
                    .font(.system(size: 10, weight: .medium))
                    .foregroundStyle(NotchTheme.Ink.primary.opacity(0.88))
                    .lineLimit(1)

                Spacer(minLength: 2)

                HStack(spacing: 2) {
                    Capsule().fill(media.accentColor).frame(width: 2, height: 6)
                    Capsule().fill(media.accentColor.opacity(0.88)).frame(width: 2, height: 10)
                    Capsule().fill(media.accentColor).frame(width: 2, height: 5)
                }
            }
        }
        .padding(.horizontal, 10)
        .padding(.bottom, 3)
    }

    @ViewBuilder
    private var ambientStrip: some View {
        HStack(spacing: 0) {
            if let activity = liveActivity.currentActivity {
                Image(systemName: activity.iconName)
                    .font(.system(size: 11, weight: .semibold))
                    .foregroundStyle(.cyan)
                    .padding(.leading, 8)
            } else if focus.isRunning {
                Image(systemName: "timer")
                    .font(.system(size: 11, weight: .semibold))
                    .foregroundStyle(Color(red: 1.0, green: 0.62, blue: 0.22))
                    .padding(.leading, 8)
            } else {
                Group {
                    if let data = media.currentTrack?.artworkData, let img = NSImage(data: data) {
                        Image(nsImage: img)
                            .resizable()
                            .aspectRatio(contentMode: .fill)
                            .frame(width: 20, height: 20)
                            .clipShape(RoundedRectangle(cornerRadius: 5, style: .continuous))
                    } else {
                        ZStack {
                            RoundedRectangle(cornerRadius: 5, style: .continuous)
                                .fill(media.accentColor.opacity(0.24))
                                .overlay(
                                    RoundedRectangle(cornerRadius: 5, style: .continuous)
                                        .stroke(media.accentColor.opacity(0.42), lineWidth: 0.6)
                                )
                            Image(systemName: "music.note")
                                .font(.system(size: 10, weight: .semibold))
                                .foregroundStyle(media.accentColor)
                        }
                        .frame(width: 20, height: 20)
                    }
                }
                .padding(.leading, 8)
            }

            Spacer()

            if let activity = liveActivity.currentActivity {
                Text(activity.progress.map { "\(Int(($0 * 100).rounded()))%" } ?? "•••")
                    .font(.system(size: 10, weight: .bold))
                    .monospacedDigit()
                    .foregroundStyle(.cyan)
                    .padding(.trailing, 8)
            } else if focus.isRunning {
                TimelineView(.periodic(from: .now, by: 1.0)) { ctx in
                    Text(focus.formattedRemaining(at: ctx.date))
                        .font(.system(size: 10, weight: .bold))
                        .monospacedDigit()
                        .foregroundStyle(Color(red: 1.0, green: 0.62, blue: 0.22))
                }
                .padding(.trailing, 8)
            } else {
                HStack(spacing: 2.2) {
                    Capsule().fill(media.accentColor).frame(width: 2.4, height: 8)
                    Capsule().fill(media.accentColor.opacity(0.88)).frame(width: 2.4, height: 13)
                    Capsule().fill(media.accentColor).frame(width: 2.4, height: 6)
                }
                .padding(.trailing, 8)
            }
        }
    }

    private var dropZoneBody: some View {
        HStack(spacing: 12) {
            ZStack {
                Circle()
                    .fill(NotchTheme.Accent.blue.opacity(0.22))
                    .frame(width: 34, height: 34)
                Image(systemName: "tray.and.arrow.down.fill")
                    .font(.system(size: 15, weight: .semibold))
                    .foregroundStyle(NotchTheme.Accent.blue)
            }

            VStack(alignment: .leading, spacing: 2) {
                Text(L10n.t("Dosyayı Akıllı Rafa Bırak", "Drop File into Smart Shelf"))
                    .font(NotchTheme.Typography.cardTitle)
                    .foregroundStyle(NotchTheme.Ink.primary)
                Text(L10n.t("Arka plan silme, AirDrop veya hızlı taşıma", "Background removal, AirDrop, or quick move"))
                    .font(NotchTheme.Typography.caption)
                    .foregroundStyle(NotchTheme.Ink.secondary)
            }
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity)
        .background(
            ZStack {
                RoundedRectangle(cornerRadius: NotchTheme.Radius.card, style: .continuous)
                    .fill(NotchTheme.Accent.blue.opacity(0.11))
                RoundedRectangle(cornerRadius: NotchTheme.Radius.card, style: .continuous)
                    .fill(
                        RadialGradient(
                            colors: [NotchTheme.Accent.blue.opacity(0.22), .clear],
                            center: .center,
                            startRadius: 4,
                            endRadius: 120
                        )
                    )
                RoundedRectangle(cornerRadius: NotchTheme.Radius.card, style: .continuous)
                    .strokeBorder(
                        NotchTheme.Accent.blue.opacity(0.65),
                        style: StrokeStyle(lineWidth: 1.2, dash: [5, 4])
                    )
            }
        )
        .padding(.horizontal, NotchTheme.Padding.horizontal)
        .padding(.top, 2)
        .padding(.bottom, 12)
    }

    /// Balanced Left + Right wing header: splits active tabs cleanly across BOTH sides of the physical notch!
    private func expandedHeader(height: CGFloat) -> some View {
        let split = wings
        let wingWidth = NotchDimensions.headerWingWidth(
            notchWidth: geometry.notchWidth,
            leftTabs: split.left,
            rightTabs: split.right
        )
        return HStack(spacing: 0) {
            HStack(spacing: 3) {
                ForEach(split.left) { tab in
                    iconTabButton(tab)
                }
            }
            .padding(.leading, 8)
            .frame(width: wingWidth, height: height, alignment: .leading)

            Spacer(minLength: max(geometry.notchWidth, 180) + 16)

            HStack(spacing: 3) {
                ForEach(split.right) { tab in
                    iconTabButton(tab)
                }

                Button(action: onOpenSettings) {
                    Image(systemName: "gearshape.fill")
                        .font(.system(size: 11))
                        .foregroundStyle(.white.opacity(0.66))
                        .frame(width: 24, height: 24)
                        .background(
                            Circle()
                                .fill(Color.white.opacity(0.08))
                                .overlay(Circle().stroke(Color.white.opacity(0.08), lineWidth: 0.5))
                        )
                }
                .buttonStyle(NotchInteractiveButtonStyle())
                .help(L10n.t("NotchFlow Ayarları", "NotchFlow Settings"))
            }
            .padding(.trailing, 8)
            .frame(width: wingWidth, height: height, alignment: .trailing)
        }
        .padding(.top, 2)
        .frame(height: height)
    }

    private func iconTabButton(_ tab: NotchTab) -> some View {
        let isSelected = store.state.activeTab == tab
        let badgeCount = (tab == .shelf) ? shelf.items.count : 0
        let hasLiveDot: Color? = {
            if tab == .focus && focus.isRunning { return NotchTheme.Accent.amber }
            if tab == .calendar && liveActivity.currentActivity != nil { return NotchTheme.Accent.cyan }
            if tab == .calendar && calendar.nextEvent != nil { return NotchTheme.Accent.crimson }
            if tab == .tools && tools.isKeepAwakeActive { return NotchTheme.Accent.amber }
            return nil
        }()

        return Button {
            store.send(.selectTab(tab))
        } label: {
            ZStack(alignment: .topTrailing) {
                HStack(spacing: 3) {
                    Image(systemName: tab.systemImage)
                        .font(.system(size: 11, weight: .semibold))
                    if badgeCount > 0 {
                        Text("\(badgeCount)")
                            .font(.system(size: 8.5, weight: .bold))
                            .monospacedDigit()
                            .foregroundStyle(.white)
                            .padding(.horizontal, 3.5)
                            .padding(.vertical, 0.5)
                            .background(Color.blue.opacity(0.9), in: Capsule())
                    }
                }
                .foregroundStyle(isSelected ? .white : .white.opacity(0.60))
                .frame(minWidth: 25, minHeight: 24)
                .padding(.horizontal, badgeCount > 0 ? 4.5 : 2.5)
                .background {
                    if isSelected {
                        Capsule()
                            .fill(Color.white.opacity(0.18))
                            .overlay(Capsule().stroke(Color.white.opacity(0.16), lineWidth: 0.5))
                            .matchedGeometryEffect(id: "activeTabPill", in: tabNamespace)
                    }
                }

                if let dotColor = hasLiveDot, badgeCount == 0 {
                    Circle()
                        .fill(dotColor)
                        .frame(width: 5, height: 5)
                        .offset(x: -1, y: 2)
                }
            }
            .fixedSize(horizontal: true, vertical: false)
            .contentShape(Capsule())
        }
        .buttonStyle(NotchInteractiveButtonStyle())
        .help(tab.title)
    }

    @ViewBuilder
    private var expandedBody: some View {
        switch store.state.activeTab {
        case .home:
            MediaView(media: media, isExpanded: phase == .expanded)
        case .shelf:
            ShelfView(shelf: shelf)
        case .mirror:
            MirrorView(camera: camera)
        case .focus:
            FocusView(focus: focus, isExpanded: phase == .expanded)
        case .tools:
            QuickToolsView(tools: tools, isExpanded: phase == .expanded)
        case .clipboard:
            ClipboardView(clipboard: clipboard) { pngData in
                let outURL = FileManager.default.temporaryDirectory
                    .appendingPathComponent("NotchFlow-EkranGoruntusu-\(Int(Date().timeIntervalSince1970)).png")
                if (try? pngData.write(to: outURL)) != nil {
                    shelf.add(urls: [outURL])
                    store.send(.selectTab(.shelf))
                }
            }
        case .calendar:
            CalendarView(calendar: calendar, liveActivity: liveActivity, settings: settings)
        }
    }

    private func handleGlobalDrop(providers: [NSItemProvider]) -> Bool {
        guard settings.isTabEnabled(.shelf) else { return false }
        var handled = false
        for provider in providers where provider.hasItemConformingToTypeIdentifier(UTType.fileURL.identifier) {
            handled = true
            provider.loadItem(forTypeIdentifier: UTType.fileURL.identifier, options: nil) { data, _ in
                var resolved: URL?
                if let d = data as? Data {
                    resolved = URL(dataRepresentation: d, relativeTo: nil)
                } else if let u = data as? URL {
                    resolved = u
                }
                if let url = resolved {
                    Task { @MainActor in
                        shelf.add(urls: [url])
                        store.send(.fileDropped)
                    }
                }
            }
        }
        return handled
    }
}
