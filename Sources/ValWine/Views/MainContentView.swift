import AppKit
import SwiftUI

struct MainContentView: View {
    @ObservedObject var manager: WineContainerManager
    @State private var pulseDot = false
    @State private var isCtaHovered = false

    private var isRunning: Bool {
        manager.phase == .running || manager.phase == .stopping
    }

    private var isBusy: Bool {
        manager.phase == .launching || manager.phase == .stopping
    }

    var body: some View {
        ZStack {
            // 1. Background Window Configuration (native traffic lights top-left, empty top-right)
            WindowConfigurator()
                .frame(width: 0, height: 0)

            // 2. Full-bleed poster background + Style C diagonal dark mask
            PosterBackgroundView()

            // 3. Ready / Running Content (Style C right hero + bottom bar)
            if !manager.phase.isOnboardingVisible {
                readyAndRunningLayer
                    .transition(.opacity.combined(with: .move(edge: .bottom)))
            }

            // 4. First-launch Onboarding Overlay
            if manager.phase.isOnboardingVisible {
                OnboardingCardView(manager: manager)
                    .transition(.opacity.combined(with: .scale(scale: 0.98)))
            }
        }
        .frame(minWidth: 900, idealWidth: 960, minHeight: 540, idealHeight: 580)
        .animation(.easeInOut(duration: 0.28), value: manager.phase.isOnboardingVisible)
        .sheet(isPresented: $manager.showUpdateSheet) {
            RuntimeUpdateSheetView(manager: manager)
                .interactiveDismissDisabled(manager.isUpdatingRuntime || manager.isUpdatingLauncher || manager.isForceUpdateRequired)
        }
        .onAppear {
            withAnimation(.easeInOut(duration: 1.3).repeatForever(autoreverses: true)) {
                pulseDot = true
            }
        }
    }

    // MARK: - Style C Ready & Running Layer

    private var readyAndRunningLayer: some View {
        ZStack {
            // Right middle-upper hero block (Style C signature)
            VStack(alignment: .trailing, spacing: 0) {
                Spacer()
                    .frame(height: 118)

                HStack {
                    Spacer()
                    VStack(alignment: .trailing, spacing: 10) {
                        Text("NATIVE ARM64EC · INDEPENDENT CONTAINER")
                            .font(.system(size: 11, weight: .bold))
                            .tracking(2.4)
                            .foregroundStyle(Color.valRed)

                        Text("无畏契约")
                            .font(.system(size: 42, weight: .black))
                            .tracking(1.5)
                            .foregroundStyle(.white)

                        Text(heroSubtitle)
                            .font(.system(size: 12.5))
                            .lineSpacing(6)
                            .multilineTextAlignment(.trailing)
                            .foregroundStyle(.white.opacity(0.64))
                    }
                    .frame(width: 340, alignment: .trailing)
                }
                .padding(.trailing, 36)

                Spacer()
            }

            // Bottom main bar: Brand + Status on left, Timer + Double-frame CTA on right
            VStack {
                Spacer()

                HStack(alignment: .bottom, spacing: 20) {
                    // Bottom-left brand & container status indicator
                    VStack(alignment: .leading, spacing: 7) {
                        Text("VAL-WINE")
                            .font(.system(size: 34, weight: .heavy))
                            .tracking(3.0)
                            .foregroundStyle(.white)

                        HStack(spacing: 8) {
                            statusIndicatorDot

                            Text(statusLineText)
                                .font(.system(size: 12))
                                .foregroundStyle(manager.errorMessage != nil ? Color(hex: 0xFF8A94) : .white.opacity(0.70))
                                .lineLimit(1)
                                .truncationMode(.tail)
                        }
                    }

                    Spacer()

                    // Bottom-right runtime timer + Style C double-frame tactical button
                    HStack(alignment: .center, spacing: 14) {
                        if isRunning {
                            Text(manager.formattedElapsedTime)
                                .font(.system(size: 12.5, weight: .medium, design: .monospaced))
                                .foregroundStyle(.white.opacity(0.74))
                                .padding(.horizontal, 10)
                                .padding(.vertical, 6)
                                .background(Color.black.opacity(0.38))
                                .overlay(
                                    RoundedRectangle(cornerRadius: 6)
                                        .stroke(Color.white.opacity(0.12), lineWidth: 1)
                                )
                                .clipShape(RoundedRectangle(cornerRadius: 6))
                                .transition(.opacity)
                        }

                        tacticalCtaButton
                    }
                }
                .padding(.horizontal, 34)
                .padding(.bottom, 30)
            }

            // Top-right update & developer mode toggle bar (topmost layer for hit-testing)
            VStack {
                HStack(spacing: 8) {
                    Spacer()

                    Button(action: {
                        if manager.latestManifest != nil {
                            manager.showUpdateSheet = true
                        } else {
                            Task { await manager.checkForRuntimeUpdates(silent: false) }
                        }
                    }) {
                        HStack(spacing: 6) {
                            if manager.isCheckingUpdate || manager.isUpdatingRuntime || manager.isUpdatingLauncher {
                                ProgressView()
                                    .controlSize(.mini)
                                    .tint(.white)
                            } else {
                                Circle()
                                    .fill(manager.hasAnyUpdate ? Color.valRed : Color(hex: 0x34D399))
                                    .frame(width: 7, height: 7)
                                    .shadow(color: (manager.hasAnyUpdate ? Color.valRed : Color(hex: 0x34D399)).opacity(0.8), radius: 4)
                            }

                            Text(runtimeBadgeLabel)
                                .font(.system(size: 11.5, weight: .semibold))
                                .tracking(0.4)
                        }
                        .foregroundStyle(manager.hasAnyUpdate ? Color(hex: 0xFFB4BC) : .white.opacity(0.82))
                        .padding(.horizontal, 11)
                        .padding(.vertical, 6)
                        .background(manager.hasAnyUpdate ? Color.valRed.opacity(0.20) : Color.black.opacity(0.38))
                        .overlay(
                            Capsule()
                                .stroke(
                                    manager.hasAnyUpdate ? Color.valRed.opacity(0.75) : Color.white.opacity(0.16),
                                    lineWidth: 1
                                )
                        )
                        .clipShape(Capsule())
                    }
                    .buttonStyle(.plain)
                    .help("检查或热更新 Val-Wine 运行时（dl.yuxi0625.top）")
                    .onHover { hovering in
                        if hovering { NSCursor.pointingHand.set() } else { NSCursor.arrow.set() }
                    }

                    if manager.state.developerMode {
                        Button(action: { manager.openLogsDirectory() }) {
                            HStack(spacing: 5) {
                                Image(systemName: "doc.text.magnifyingglass")
                                    .font(.system(size: 11, weight: .semibold))
                                Text("日志")
                                    .font(.system(size: 11.5, weight: .semibold))
                            }
                            .foregroundStyle(.white.opacity(0.86))
                            .padding(.horizontal, 10)
                            .padding(.vertical, 6)
                            .background(Color.black.opacity(0.42))
                            .overlay(
                                Capsule()
                                    .stroke(Color.white.opacity(0.18), lineWidth: 1)
                            )
                            .clipShape(Capsule())
                        }
                        .buttonStyle(.plain)
                        .help("打开诊断日志目录")
                        .onHover { hovering in
                            if hovering { NSCursor.pointingHand.set() } else { NSCursor.arrow.set() }
                        }
                        .transition(.opacity.combined(with: .move(edge: .trailing)))
                    }

                    Button(action: { manager.toggleDeveloperMode() }) {
                        HStack(spacing: 7) {
                            Circle()
                                .fill(manager.state.developerMode ? Color(hex: 0xF59E0B) : Color.white.opacity(0.35))
                                .frame(width: 7, height: 7)
                                .shadow(color: manager.state.developerMode ? Color(hex: 0xF59E0B).opacity(0.85) : .clear, radius: 5)

                            Text(manager.state.developerMode ? "开发者模式 · 开" : "开发者模式")
                                .font(.system(size: 11.5, weight: .semibold))
                                .tracking(0.6)
                        }
                        .foregroundStyle(manager.state.developerMode ? Color(hex: 0xFDE68A) : .white.opacity(0.76))
                        .padding(.horizontal, 12)
                        .padding(.vertical, 6)
                        .background(manager.state.developerMode ? Color(hex: 0xF59E0B).opacity(0.18) : Color.black.opacity(0.38))
                        .overlay(
                            Capsule()
                                .stroke(
                                    manager.state.developerMode ? Color(hex: 0xF59E0B).opacity(0.72) : Color.white.opacity(0.16),
                                    lineWidth: 1
                                )
                        )
                        .clipShape(Capsule())
                    }
                    .buttonStyle(.plain)
                    .help(manager.state.developerMode ? "当前：开发者模式（启动游戏自动抓取全量诊断日志）" : "当前：正常模式（WINEDEBUG=-all）")
                    .onHover { hovering in
                        if hovering { NSCursor.pointingHand.set() } else { NSCursor.arrow.set() }
                    }
                }
                .padding(.top, 18)
                .padding(.trailing, 24)
                .animation(.easeInOut(duration: 0.2), value: manager.state.developerMode)

                Spacer()
            }
        }
    }

    private var heroSubtitle: String {
        var tags: [String] = ["Apple Silicon Metal"]
        if manager.state.force43Stretch { tags.append("4:3 拉伸") }
        if manager.state.metalHUDEnabled { tags.append("Metal HUD") }
        if manager.state.developerMode { tags.append("开发者日志") }
        let tagLine = tags.joined(separator: " · ")

        if isRunning {
            return "独立容器运行中 · \(tagLine)\n点击右下角按钮将安全关闭并清场"
        } else {
            return "独立容器已就绪 · \(tagLine)\n点击右下角按钮直接拉起官方启动器"
        }
    }

    private var statusLineText: String {
        if let err = manager.errorMessage {
            return err
        }
        if let banner = manager.statusBannerMessage {
            return banner
        }
        switch manager.phase {
        case .launching:
            return "正在拉起独立容器与官方启动器..."
        case .running:
            return "运行中 · 官方启动器 / 游戏进程活跃（点击右侧安全关闭）"
        case .stopping:
            return "正在执行 wineserver -k 安全关闭并清理容器进程..."
        default:
            if manager.runtimeInfo == nil {
                return "独立容器已配置 · 未检测到 ARM64EC Wine 运行时"
            }
            if let name = manager.state.launcherDisplayName {
                return "独立容器已就绪 · \(name)"
            }
            return "独立容器已就绪 · 点击右下角启动官方启动器"
        }
    }

    private var statusIndicatorDot: some View {
        let isActiveRed = manager.phase == .running || manager.phase == .launching || manager.phase == .stopping
        let dotColor: Color = isActiveRed ? Color.valRed : Color(hex: 0x34D399)

        return Circle()
            .fill(dotColor)
            .frame(width: 8, height: 8)
            .shadow(color: dotColor.opacity(0.85), radius: 6)
            .scaleEffect(isActiveRed && pulseDot ? 1.28 : 1.0)
            .opacity(isActiveRed && pulseDot ? 0.55 : 1.0)
    }

    /// Style C Double-Frame Tactical CTA Button (`▶ 启动游戏` <-> `■ 关闭游戏`)
    private var tacticalCtaButton: some View {
        let fillColor: Color = {
            if isRunning {
                return isCtaHovered ? Color.valRed.opacity(0.24) : Color(hex: 0x161D27)
            } else {
                return isCtaHovered ? Color.valRedHover : Color.valRed
            }
        }()

        let outerBorderColor: Color = {
            if isRunning {
                return Color.valRed.opacity(isCtaHovered ? 0.95 : 0.72)
            } else {
                return isCtaHovered ? Color.valRed : Color.white.opacity(0.32)
            }
        }()

        let foregroundColor: Color = {
            if isRunning {
                return isCtaHovered ? .white : Color(hex: 0xFF6B77)
            } else {
                return .white
            }
        }()

        return Button(action: { manager.toggleGame() }) {
            HStack(spacing: 10) {
                if isBusy {
                    ProgressView()
                        .controlSize(.small)
                        .tint(.white)
                } else {
                    Text(isRunning ? "■" : "▶")
                        .font(.system(size: isRunning ? 13 : 14, weight: .bold))
                }

                Text(ctaLabel)
                    .font(.system(size: 16, weight: .bold))
                    .tracking(2.0)
            }
            .foregroundStyle(foregroundColor)
            .frame(minWidth: 210, minHeight: 58, maxHeight: 58)
            .padding(.horizontal, 16)
            .background(fillColor)
            // Subtle inner highlight
            .overlay(
                Rectangle()
                    .stroke(Color.white.opacity(isRunning ? 0.08 : 0.14), lineWidth: 1)
            )
            // Style C outer offset frame (4pt gap)
            .padding(5)
            .overlay(
                Rectangle()
                    .stroke(outerBorderColor, lineWidth: 1)
            )
            .shadow(
                color: isRunning ? .black.opacity(0.35) : Color.valRed.opacity(isCtaHovered ? 0.45 : 0.25),
                radius: isCtaHovered ? 20 : 12,
                x: 0,
                y: 6
            )
        }
        .buttonStyle(.plain)
        .disabled(isBusy)
        .offset(y: isCtaHovered && !isBusy ? -2 : 0)
        .animation(.easeOut(duration: 0.18), value: isCtaHovered)
        .onHover { hovering in
            isCtaHovered = hovering
            if hovering && !isBusy {
                NSCursor.pointingHand.set()
            } else {
                NSCursor.arrow.set()
            }
        }
        .onDisappear {
            NSCursor.arrow.set()
        }
    }

    private var runtimeBadgeLabel: String {
        if manager.isUpdatingLauncher {
            return "更新启动器 \(Int(manager.launcherUpdateProgress * 100))%"
        }
        if manager.isUpdatingRuntime, let p = manager.updateProgress {
            return "更新中 \(Int(p.fraction * 100))%"
        }
        if manager.isCheckingUpdate {
            return "检查更新..."
        }
        if let launcher = manager.latestManifest?.launcherLatest, manager.hasLauncherUpdate {
            return manager.isLauncherForceUpdateRequired ? "必须更新启动器 v\(launcher.version)" : "启动器可更新 v\(launcher.version)"
        }
        if let latest = manager.latestManifest, manager.hasRuntimeUpdate {
            return manager.isForceUpdateRequired ? "必须更新 v\(latest.version)" : "可更新 v\(latest.version)"
        }
        if let local = manager.localRuntimeVersion, !local.isEmpty {
            return "Runtime v\(local)"
        }
        return "检查更新"
    }

    private var ctaLabel: String {
        switch manager.phase {
        case .launching:
            return "正在启动"
        case .stopping:
            return "正在关闭"
        case .running:
            return "关闭游戏"
        default:
            return manager.isForceUpdateRequired ? "更新运行时" : "启动游戏"
        }
    }
}

// MARK: - Transparent Full-Size macOS Window Configurator

private struct WindowConfigurator: NSViewRepresentable {
    func makeNSView(context: Context) -> NSView {
        let view = NSView()
        DispatchQueue.main.async {
            configure(window: view.window)
        }
        return view
    }

    func updateNSView(_ nsView: NSView, context: Context) {
        DispatchQueue.main.async {
            configure(window: nsView.window)
        }
    }

    private func configure(window: NSWindow?) {
        guard let window else { return }
        window.titlebarAppearsTransparent = true
        window.titleVisibility = .hidden
        window.styleMask.insert(.fullSizeContentView)
        window.isMovableByWindowBackground = true
        window.backgroundColor = NSColor(red: 10.0 / 255.0, green: 16.0 / 255.0, blue: 23.0 / 255.0, alpha: 1.0)
        window.isOpaque = true
    }
}
