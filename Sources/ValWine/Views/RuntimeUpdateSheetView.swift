import AppKit
import SwiftUI

struct RuntimeUpdateSheetView: View {
    @ObservedObject var manager: WineContainerManager

    private var manifest: RuntimeManifest? {
        manager.latestManifest
    }

    private var currentVersionLabel: String {
        if let v = manager.localRuntimeVersion, !v.isEmpty {
            return "Vw \(v)"
        }
        return manager.runtimeInfo == nil ? "未安装" : "自定义 / 未知版本"
    }

    private var canDismiss: Bool {
        !manager.isUpdatingRuntime && !manager.isUpdatingLauncher && !manager.isForceUpdateRequired
    }

    var body: some View {
        VStack(alignment: .leading, spacing: 0) {
            // Header
            HStack(alignment: .center, spacing: 10) {
                VStack(alignment: .leading, spacing: 4) {
                    HStack(spacing: 8) {
                        Text("VAL-WINE 运行时云端更新")
                            .font(.system(size: 11, weight: .bold))
                            .tracking(1.6)
                            .foregroundStyle(Color.valRed)

                        if manager.isForceUpdateRequired {
                            Text("必须更新")
                                .font(.system(size: 10, weight: .bold))
                                .foregroundStyle(.white)
                                .padding(.horizontal, 7)
                                .padding(.vertical, 2)
                                .background(Color.valRed)
                                .clipShape(Capsule())
                        }
                    }

                    Text(headerTitle)
                        .font(.system(size: 20, weight: .bold))
                        .foregroundStyle(.white)
                }

                Spacer()

                if canDismiss {
                    Button(action: { manager.showUpdateSheet = false }) {
                        Image(systemName: "xmark")
                            .font(.system(size: 12, weight: .bold))
                            .foregroundStyle(.white.opacity(0.65))
                            .frame(width: 26, height: 26)
                            .background(Color.white.opacity(0.08))
                            .clipShape(Circle())
                    }
                    .buttonStyle(.plain)
                }
            }
            .padding(.bottom, 16)

            // Version summary: Launcher App vs Wine Runtime clearly separated
            VStack(spacing: 8) {
                HStack(spacing: 12) {
                    versionBadge(label: "启动器本体（当前）", value: "L \(manager.currentLauncherVersion)", highlight: false)
                    Image(systemName: "arrow.right")
                        .font(.system(size: 12, weight: .bold))
                        .foregroundStyle(.white.opacity(0.45))
                    versionBadge(
                        label: "启动器本体（云端）",
                        value: manifest?.launcherLatest.map { "L \($0.version)" } ?? "L \(manager.currentLauncherVersion)",
                        highlight: manager.hasLauncherUpdate
                    )
                }

                HStack(spacing: 12) {
                    versionBadge(label: "Wine 运行时（当前）", value: currentVersionLabel, highlight: false)
                    Image(systemName: "arrow.right")
                        .font(.system(size: 12, weight: .bold))
                        .foregroundStyle(.white.opacity(0.45))
                    versionBadge(
                        label: "Wine 运行时（云端）",
                        value: manifest.map { "Vw \($0.version)" } ?? (manager.isCheckingUpdate ? "检测中..." : "未获取"),
                        highlight: manager.hasRuntimeUpdate
                    )
                }
            }
            .padding(.bottom, 14)

            // Update mode explanation pill
            if let manifest {
                HStack(spacing: 8) {
                    Image(systemName: RuntimeUpdater.hasUsableManagedRuntime(paths: manager.paths) ? "bolt.fill" : "arrow.down.circle.fill")
                        .font(.system(size: 12))
                        .foregroundStyle(Color(hex: 0x34D399))

                    Text(
                        RuntimeUpdater.hasUsableManagedRuntime(paths: manager.paths)
                            ? "支持文件级热更新：自动比对本地哈希，仅下载改动文件（大版本自动回退全量包），绝不影响已下载的游戏本体。"
                            : "首次安装将下载全量压缩包（约 \(RuntimeUpdater.formatBytes(manifest.fullArchive.size))），后续更新均支持秒级文件热更新。"
                    )
                    .font(.system(size: 11.5))
                    .foregroundStyle(.white.opacity(0.76))
                    .fixedSize(horizontal: false, vertical: true)
                }
                .padding(.horizontal, 12)
                .padding(.vertical, 9)
                .frame(maxWidth: .infinity, alignment: .leading)
                .background(Color(hex: 0x34D399).opacity(0.09))
                .overlay(
                    RoundedRectangle(cornerRadius: 6)
                        .stroke(Color(hex: 0x34D399).opacity(0.28), lineWidth: 1)
                )
                .clipShape(RoundedRectangle(cornerRadius: 6))
                .padding(.bottom, 14)
            }

            // Changelog box
            VStack(alignment: .leading, spacing: 6) {
                HStack {
                    Text("更新日志")
                        .font(.system(size: 12, weight: .semibold))
                        .foregroundStyle(.white.opacity(0.85))
                    Spacer()
                    if let published = manifest?.publishedAt, !published.isEmpty {
                        Text(published)
                            .font(.system(size: 11, design: .monospaced))
                            .foregroundStyle(.white.opacity(0.45))
                    }
                }

                ScrollView {
                    Text(changelogText)
                        .font(.system(size: 12.5))
                        .lineSpacing(4)
                        .foregroundStyle(.white.opacity(0.78))
                        .frame(maxWidth: .infinity, alignment: .leading)
                        .textSelection(.enabled)
                }
                .frame(height: 128)
                .padding(12)
                .background(Color.black.opacity(0.32))
                .overlay(
                    RoundedRectangle(cornerRadius: 6)
                        .stroke(Color.white.opacity(0.10), lineWidth: 1)
                )
                .clipShape(RoundedRectangle(cornerRadius: 6))
            }
            .padding(.bottom, 14)

            // Progress section when downloading / applying
            if manager.isUpdatingRuntime, let progress = manager.updateProgress {
                VStack(alignment: .leading, spacing: 6) {
                    HStack {
                        Text("[\(progress.mode.rawValue)] \(progress.title)")
                            .font(.system(size: 12, weight: .semibold))
                            .foregroundStyle(.white)
                            .lineLimit(1)
                        Spacer()
                        Text("\(Int(progress.fraction * 100))%")
                            .font(.system(size: 12, weight: .bold, design: .monospaced))
                            .foregroundStyle(Color.valRed)
                    }

                    GeometryReader { proxy in
                        ZStack(alignment: .leading) {
                            Capsule().fill(Color.white.opacity(0.12))
                            Capsule()
                                .fill(
                                    LinearGradient(
                                        colors: [Color.valRed, Color(hex: 0xFF7B86)],
                                        startPoint: .leading,
                                        endPoint: .trailing
                                    )
                                )
                                .frame(width: max(8, proxy.size.width * min(1.0, max(0.0, progress.fraction))))
                                .animation(.easeInOut(duration: 0.2), value: progress.fraction)
                        }
                    }
                    .frame(height: 7)

                    Text(progress.detail)
                        .font(.system(size: 11, design: .monospaced))
                        .foregroundStyle(.white.opacity(0.65))
                        .lineLimit(1)
                        .truncationMode(.middle)
                }
                .padding(12)
                .background(Color.white.opacity(0.04))
                .overlay(
                    RoundedRectangle(cornerRadius: 6)
                        .stroke(Color.white.opacity(0.10), lineWidth: 1)
                )
                .clipShape(RoundedRectangle(cornerRadius: 6))
                .padding(.bottom, 14)
            }

            // Error box
            if let err = manager.updateErrorMessage {
                HStack(alignment: .top, spacing: 8) {
                    Image(systemName: "exclamationmark.triangle.fill")
                        .font(.system(size: 12))
                        .foregroundStyle(Color.valRed)
                        .padding(.top, 1)
                    Text(err)
                        .font(.system(size: 11.5))
                        .foregroundStyle(Color(hex: 0xFF9AA2))
                        .fixedSize(horizontal: false, vertical: true)
                }
                .padding(10)
                .frame(maxWidth: .infinity, alignment: .leading)
                .background(Color.valRed.opacity(0.12))
                .overlay(
                    RoundedRectangle(cornerRadius: 6)
                        .stroke(Color.valRed.opacity(0.35), lineWidth: 1)
                )
                .clipShape(RoundedRectangle(cornerRadius: 6))
                .padding(.bottom, 12)
            }

            // Dedicated Launcher Self-Update Card when a newer Val-Wine.app is published
            if let launcherLatest = manifest?.launcherLatest, manager.hasLauncherUpdate {
                VStack(alignment: .leading, spacing: 8) {
                    HStack(spacing: 8) {
                        Image(systemName: "sparkles")
                            .font(.system(size: 12, weight: .bold))
                            .foregroundStyle(Color(hex: 0xFBBF24))
                        Text("启动器本体有新版：L \(manager.currentLauncherVersion) → L \(launcherLatest.version)")
                            .font(.system(size: 12.5, weight: .bold))
                            .foregroundStyle(Color(hex: 0xFEF3C7))
                        Spacer()
                        if let sz = launcherLatest.size, sz > 0 {
                            Text(RuntimeUpdater.formatBytes(sz))
                                .font(.system(size: 11, design: .monospaced))
                                .foregroundStyle(.white.opacity(0.6))
                        }
                    }

                    if let note = launcherLatest.changelog, !note.isEmpty {
                        Text(note)
                            .font(.system(size: 11.5))
                            .lineSpacing(3)
                            .foregroundStyle(.white.opacity(0.78))
                            .fixedSize(horizontal: false, vertical: true)
                    }

                    if manager.isUpdatingLauncher {
                        VStack(alignment: .leading, spacing: 5) {
                            GeometryReader { proxy in
                                ZStack(alignment: .leading) {
                                    Capsule().fill(Color.white.opacity(0.14))
                                    Capsule()
                                        .fill(Color(hex: 0xF59E0B))
                                        .frame(width: max(8, proxy.size.width * min(1.0, max(0.0, manager.launcherUpdateProgress))))
                                        .animation(.easeInOut(duration: 0.2), value: manager.launcherUpdateProgress)
                                }
                            }
                            .frame(height: 6)

                            HStack {
                                Text(manager.launcherUpdateStatus ?? "正在更新启动器...")
                                    .font(.system(size: 11, design: .monospaced))
                                    .foregroundStyle(.white.opacity(0.75))
                                    .lineLimit(1)
                                Spacer()
                                Button("取消") {
                                    manager.cancelLauncherUpdate()
                                }
                                .buttonStyle(.plain)
                                .font(.system(size: 11, weight: .semibold))
                                .foregroundStyle(.white.opacity(0.8))
                            }
                        }
                    } else {
                        HStack(spacing: 10) {
                            if let arch = launcherLatest.archiveURL, !arch.isEmpty {
                                Button(action: { manager.startLauncherSelfUpdate() }) {
                                    HStack(spacing: 5) {
                                        Image(systemName: "arrow.triangle.2.circlepath")
                                            .font(.system(size: 11, weight: .bold))
                                        Text(manager.phase.isRunningOrTransitioning ? "请先关闭游戏" : "一键更新并重启启动器")
                                            .font(.system(size: 12, weight: .bold))
                                    }
                                    .foregroundStyle(Color(hex: 0x0B1119))
                                    .padding(.horizontal, 12)
                                    .padding(.vertical, 6)
                                    .background(Color(hex: 0xFBBF24))
                                    .clipShape(RoundedRectangle(cornerRadius: 5))
                                }
                                .buttonStyle(.plain)
                                .disabled(manager.isUpdatingRuntime || manager.phase.isRunningOrTransitioning)
                            }

                            if let url = URL(string: launcherLatest.releaseURL) {
                                Button("GitHub Releases ↗") {
                                    NSWorkspace.shared.open(url)
                                }
                                .buttonStyle(.plain)
                                .font(.system(size: 11.5, weight: .medium))
                                .foregroundStyle(.white.opacity(0.78))
                            }
                        }
                    }

                    if let err = manager.launcherUpdateError {
                        Text(err)
                            .font(.system(size: 11))
                            .foregroundStyle(Color(hex: 0xFF9AA2))
                            .fixedSize(horizontal: false, vertical: true)
                    }
                }
                .padding(12)
                .frame(maxWidth: .infinity, alignment: .leading)
                .background(Color(hex: 0xF59E0B).opacity(0.13))
                .overlay(
                    RoundedRectangle(cornerRadius: 6)
                        .stroke(Color(hex: 0xF59E0B).opacity(0.45), lineWidth: 1)
                )
                .clipShape(RoundedRectangle(cornerRadius: 6))
                .padding(.bottom, 14)
            }

            // Action footer
            HStack(spacing: 10) {
                Button(action: {
                    Task { await manager.checkForRuntimeUpdates(silent: false) }
                }) {
                    HStack(spacing: 5) {
                        if manager.isCheckingUpdate {
                            ProgressView().controlSize(.mini).tint(.white)
                        } else {
                            Image(systemName: "arrow.clockwise")
                                .font(.system(size: 11, weight: .semibold))
                        }
                        Text("重新检查")
                            .font(.system(size: 12, weight: .semibold))
                    }
                    .foregroundStyle(.white.opacity(0.8))
                    .padding(.horizontal, 12)
                    .padding(.vertical, 8)
                    .background(Color.white.opacity(0.08))
                    .clipShape(RoundedRectangle(cornerRadius: 5))
                }
                .buttonStyle(.plain)
                .disabled(manager.isCheckingUpdate || manager.isUpdatingRuntime || manager.isUpdatingLauncher)

                Spacer()

                if manager.isUpdatingRuntime {
                    Button(action: { manager.cancelRuntimeUpdate() }) {
                        Text("取消更新")
                            .font(.system(size: 12.5, weight: .semibold))
                            .foregroundStyle(.white.opacity(0.85))
                            .padding(.horizontal, 14)
                            .padding(.vertical, 8)
                            .background(Color.white.opacity(0.12))
                            .clipShape(RoundedRectangle(cornerRadius: 5))
                    }
                    .buttonStyle(.plain)
                } else {
                    if canDismiss {
                        Button(action: { manager.showUpdateSheet = false }) {
                            Text("稍后再说")
                                .font(.system(size: 12.5, weight: .medium))
                                .foregroundStyle(.white.opacity(0.70))
                                .padding(.horizontal, 14)
                                .padding(.vertical, 8)
                                .background(Color.white.opacity(0.07))
                                .clipShape(RoundedRectangle(cornerRadius: 5))
                        }
                        .buttonStyle(.plain)
                    }

                    if manifest != nil {
                        Button(action: { manager.startRuntimeUpdate() }) {
                            Text(primaryActionLabel)
                                .font(.system(size: 13, weight: .bold))
                                .foregroundStyle(.white)
                                .padding(.horizontal, 18)
                                .padding(.vertical, 8)
                                .background(Color.valRed)
                                .clipShape(RoundedRectangle(cornerRadius: 5))
                        }
                        .buttonStyle(.plain)
                        .disabled(manager.isCheckingUpdate || manager.isUpdatingLauncher || manager.phase.isRunningOrTransitioning)
                    }
                }
            }
        }
        .padding(24)
        .frame(width: 520)
        .background(Color(hex: 0x0D141F))
        .overlay(
            Rectangle()
                .stroke(Color.white.opacity(0.12), lineWidth: 1)
        )
        .overlay(alignment: .leading) {
            Rectangle()
                .fill(Color.valRed)
                .frame(width: 3)
        }
    }

    private var headerTitle: String {
        if manager.runtimeInfo == nil {
            return "下载并安装 Val-Wine 运行时"
        }
        if manager.isForceUpdateRequired {
            return "检测到必须升级的运行时版本"
        }
        if manager.hasRuntimeUpdate {
            return "发现新版运行时，建议立即更新"
        }
        return "运行时版本管理与校验"
    }

    private var changelogText: String {
        if let manifest {
            return manifest.changelog.isEmpty ? "常规兼容性修复与稳定性提升。" : manifest.changelog
        }
        if manager.isCheckingUpdate {
            return "正在连接 \(RuntimeUpdater.normalizedBaseURL(manager.state.runtimeUpdateBaseURL))/manifest.json ..."
        }
        return "暂未拉取到云端版本清单，请点击左下角「重新检查」。"
    }

    private var primaryActionLabel: String {
        if manager.phase.isRunningOrTransitioning {
            return "请先关闭游戏"
        }
        if !RuntimeUpdater.hasUsableManagedRuntime(paths: manager.paths) {
            return "下载并安装运行时"
        }
        return manager.hasRuntimeUpdate ? "立即热更新" : "重新校验 / 修复运行时"
    }

    private func versionBadge(label: String, value: String, highlight: Bool) -> some View {
        VStack(alignment: .leading, spacing: 3) {
            Text(label)
                .font(.system(size: 10.5))
                .foregroundStyle(.white.opacity(0.55))
            Text(value)
                .font(.system(size: 14, weight: .bold, design: .monospaced))
                .foregroundStyle(highlight ? Color(hex: 0xFF7A85) : .white)
        }
        .padding(.horizontal, 12)
        .padding(.vertical, 8)
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(Color.white.opacity(0.05))
        .overlay(
            RoundedRectangle(cornerRadius: 6)
                .stroke(highlight ? Color.valRed.opacity(0.45) : Color.white.opacity(0.10), lineWidth: 1)
        )
        .clipShape(RoundedRectangle(cornerRadius: 6))
    }
}
