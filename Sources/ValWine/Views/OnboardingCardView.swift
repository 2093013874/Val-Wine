import SwiftUI
import UniformTypeIdentifiers

struct OnboardingCardView: View {
    @ObservedObject var manager: WineContainerManager
    @State private var isDropTargeted = false
    @State private var isDropZoneHovered = false

    private var installingInfo: (progress: Double, message: String)? {
        if case let .installing(progress, message) = manager.phase {
            return (progress, message)
        }
        return nil
    }

    var body: some View {
        HStack {
            Spacer(minLength: 24)

            VStack(alignment: .leading, spacing: 0) {
                Text("VAL-WINE · 首次激活引导")
                    .font(.system(size: 11, weight: .bold))
                    .tracking(1.5)
                    .foregroundStyle(Color.valRed)
                    .padding(.bottom, 10)

                Text("安装《无畏契约》启动器")
                    .font(.system(size: 23, weight: .bold))
                    .foregroundStyle(.white)
                    .padding(.bottom, 8)

                Text("本应用不捆绑游戏文件。请先通过浏览器下载官方安装包，拖入下方区域后将自动创建独立 Wine 容器与独立配置并开始安装。")
                    .font(.system(size: 13))
                    .lineSpacing(4)
                    .foregroundStyle(.white.opacity(0.72))
                    .padding(.bottom, 16)

                // Step 1: Cloud Runtime Download when missing, otherwise Drag & Drop Installer Zone
                if manager.runtimeInfo == nil {
                    runtimeDownloadZoneView
                } else {
                    // Step 1 & Step 2 chips
                    HStack(alignment: .top, spacing: 10) {
                        stepChip(
                            title: "1. 浏览器下载官方安装器",
                            body: "前往无畏契约官网下载 Windows 版启动器安装包（.exe）"
                        )
                        stepChip(
                            title: "2. 拖入这里自动建容器",
                            body: "松手即自动初始化独立容器并启动安装向导"
                        )
                    }
                    .padding(.bottom, 16)

                    // Dashed Drag & Drop Zone
                    dropZoneView
                }

                // Inline error alert if any
                if let error = manager.errorMessage ?? manager.updateErrorMessage {
                    HStack(alignment: .top, spacing: 8) {
                        Image(systemName: "exclamationmark.triangle.fill")
                            .font(.system(size: 12))
                            .foregroundStyle(Color.valRed)
                            .padding(.top, 1)
                        Text(error)
                            .font(.system(size: 11.5))
                            .foregroundStyle(Color(hex: 0xFF9AA2))
                            .fixedSize(horizontal: false, vertical: true)
                    }
                    .padding(.horizontal, 10)
                    .padding(.vertical, 8)
                    .frame(maxWidth: .infinity, alignment: .leading)
                    .background(Color.valRed.opacity(0.12))
                    .overlay(
                        RoundedRectangle(cornerRadius: 4)
                            .stroke(Color.valRed.opacity(0.35), lineWidth: 1)
                    )
                    .clipShape(RoundedRectangle(cornerRadius: 4))
                    .padding(.top, 12)
                }

                // Bottom utility links inside card
                HStack {
                    Button(action: { manager.pickExistingLauncherViaPanel() }) {
                        HStack(spacing: 4) {
                            Image(systemName: "folder")
                                .font(.system(size: 11))
                            Text("选择已有启动器...")
                        }
                        .font(.system(size: 12, weight: .medium))
                        .foregroundStyle(.white.opacity(0.65))
                    }
                    .buttonStyle(.plain)
                    .disabled(installingInfo != nil)
                    .onHover { hovering in
                        if hovering { NSCursor.pointingHand.set() } else { NSCursor.arrow.set() }
                    }
                    .onDisappear { NSCursor.arrow.set() }

                    Spacer()

                    Button(action: { manager.openOfficialDownloadPage() }) {
                        Text("打开官方下载页 ↗")
                            .font(.system(size: 12, weight: .semibold))
                            .foregroundStyle(Color(hex: 0xFF7A85))
                    }
                    .buttonStyle(.plain)
                    .onHover { hovering in
                        if hovering { NSCursor.pointingHand.set() } else { NSCursor.arrow.set() }
                    }
                    .onDisappear { NSCursor.arrow.set() }
                }
                .padding(.top, 14)

                // Runtime availability hint when missing
                if manager.runtimeInfo == nil {
                    Text("提示：运行时托管于云端（dl.yuxi0625.top），首次下载全量压缩包，后续均支持文件级热更新。")
                        .font(.system(size: 10.5))
                        .foregroundStyle(.white.opacity(0.55))
                        .padding(.top, 8)
                }
            }
            .padding(.horizontal, 30)
            .padding(.vertical, 26)
            .frame(width: 424)
            .background(
                ZStack {
                    Color(hex: 0x0B1119, alpha: 0.88)
                    Rectangle().fill(.ultraThinMaterial).opacity(0.35)
                }
            )
            // Style C signature: 3pt Valorant red left border + 1pt subtle frame
            .overlay(
                Rectangle()
                    .stroke(Color.white.opacity(0.10), lineWidth: 1)
            )
            .overlay(alignment: .leading) {
                Rectangle()
                    .fill(Color.valRed)
                    .frame(width: 3)
            }
            .shadow(color: .black.opacity(0.45), radius: 28, x: 0, y: 14)
        }
        .padding(.horizontal, 36)
        .padding(.vertical, 36)
    }

    private func stepChip(title: String, body: String) -> some View {
        VStack(alignment: .leading, spacing: 3) {
            Text(title)
                .font(.system(size: 12, weight: .semibold))
                .foregroundStyle(.white)
            Text(body)
                .font(.system(size: 11.5))
                .lineSpacing(2)
                .foregroundStyle(.white.opacity(0.70))
                .fixedSize(horizontal: false, vertical: true)
        }
        .padding(.horizontal, 11)
        .padding(.vertical, 10)
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(Color.white.opacity(0.05))
        .overlay(
            RoundedRectangle(cornerRadius: 6)
                .stroke(Color.white.opacity(0.09), lineWidth: 1)
        )
        .clipShape(RoundedRectangle(cornerRadius: 6))
    }

    private var runtimeDownloadZoneView: some View {
        VStack(spacing: 10) {
            if manager.isUpdatingRuntime, let progress = manager.updateProgress {
                Image(systemName: "arrow.down.circle.fill")
                    .font(.system(size: 24))
                    .foregroundStyle(Color.valRed)
                    .symbolEffect(.pulse, value: progress.fraction)

                Text("[\(progress.mode.rawValue)] \(progress.title)")
                    .font(.system(size: 13.5, weight: .semibold))
                    .foregroundStyle(.white)
                    .multilineTextAlignment(.center)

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
                .frame(height: 6)

                Text(progress.detail)
                    .font(.system(size: 11, design: .monospaced))
                    .foregroundStyle(.white.opacity(0.72))
                    .lineLimit(1)
                    .truncationMode(.middle)

                Button(action: { manager.cancelRuntimeUpdate() }) {
                    Text("取消下载")
                        .font(.system(size: 11.5, weight: .medium))
                        .foregroundStyle(.white.opacity(0.78))
                        .padding(.horizontal, 12)
                        .padding(.vertical, 4)
                        .background(Color.white.opacity(0.10))
                        .clipShape(RoundedRectangle(cornerRadius: 4))
                }
                .buttonStyle(.plain)
            } else {
                Image(systemName: "icloud.and.arrow.down.fill")
                    .font(.system(size: 26))
                    .foregroundStyle(Color.valRed)

                Text("第一步：下载 Val-Wine 云端运行时")
                    .font(.system(size: 14.5, weight: .bold))
                    .foregroundStyle(.white)

                Text(
                    manager.latestManifest.map {
                        "最新版本 Vw \($0.version)（全量包约 \(RuntimeUpdater.formatBytes($0.fullArchive.size))），下载解压后即可拖入官方安装包。"
                    } ?? "从 Cloudflare R2（dl.yuxi0625.top）自动拉取最新版 ARM64EC Wine 运行时，后续自动支持文件级热更新。"
                )
                .font(.system(size: 11.5))
                .lineSpacing(3)
                .foregroundStyle(.white.opacity(0.70))
                .multilineTextAlignment(.center)

                HStack(spacing: 10) {
                    Button(action: { manager.startRuntimeUpdate() }) {
                        HStack(spacing: 6) {
                            Image(systemName: "arrow.down.to.line")
                                .font(.system(size: 12, weight: .bold))
                            Text("一键下载并安装运行时")
                                .font(.system(size: 12.5, weight: .bold))
                        }
                        .foregroundStyle(.white)
                        .padding(.horizontal, 16)
                        .padding(.vertical, 8)
                        .background(Color.valRed)
                        .clipShape(RoundedRectangle(cornerRadius: 5))
                    }
                    .buttonStyle(.plain)
                    .disabled(manager.isCheckingUpdate)

                    Button(action: {
                        Task { await manager.checkForRuntimeUpdates(silent: false) }
                    }) {
                        Text(manager.isCheckingUpdate ? "检测中..." : "刷新版本")
                            .font(.system(size: 12, weight: .medium))
                            .foregroundStyle(.white.opacity(0.78))
                            .padding(.horizontal, 12)
                            .padding(.vertical, 8)
                            .background(Color.white.opacity(0.08))
                            .clipShape(RoundedRectangle(cornerRadius: 5))
                    }
                    .buttonStyle(.plain)
                    .disabled(manager.isCheckingUpdate)
                }
                .padding(.top, 4)
            }
        }
        .padding(.horizontal, 18)
        .padding(.vertical, 20)
        .frame(maxWidth: .infinity)
        .background(
            RoundedRectangle(cornerRadius: 6)
                .fill(Color.white.opacity(0.05))
        )
        .overlay(
            RoundedRectangle(cornerRadius: 6)
                .stroke(Color.valRed.opacity(0.45), lineWidth: 1.2)
        )
    }

    private var dropZoneView: some View {
        let isHighlighted = isDropTargeted || isDropZoneHovered

        return VStack(spacing: 6) {
            if let info = installingInfo {
                Image(systemName: "gearshape.2.fill")
                    .font(.system(size: 24))
                    .foregroundStyle(Color.valRed)
                    .symbolEffect(.pulse, value: info.progress)
                    .padding(.bottom, 2)

                Text("正在初始化独立容器并安装")
                    .font(.system(size: 14, weight: .semibold))
                    .foregroundStyle(.white)

                // Progress track
                GeometryReader { proxy in
                    ZStack(alignment: .leading) {
                        Capsule()
                            .fill(Color.white.opacity(0.12))
                        Capsule()
                            .fill(
                                LinearGradient(
                                    colors: [Color.valRed, Color(hex: 0xFF7B86)],
                                    startPoint: .leading,
                                    endPoint: .trailing
                                )
                            )
                            .frame(width: max(8, proxy.size.width * info.progress))
                            .animation(.easeInOut(duration: 0.25), value: info.progress)
                    }
                }
                .frame(height: 6)
                .padding(.top, 6)

                Text(info.message)
                    .font(.system(size: 11.5))
                    .foregroundStyle(.white.opacity(0.75))
                    .multilineTextAlignment(.center)
                    .padding(.top, 4)

                if info.progress >= 0.7 {
                    Button(action: { manager.finishInstallerAndScanNow() }) {
                        Text("安装已完成？立即扫描启动器")
                            .font(.system(size: 11.5, weight: .semibold))
                            .foregroundStyle(.white)
                            .padding(.horizontal, 12)
                            .padding(.vertical, 5)
                            .background(Color.valRed.opacity(0.85))
                            .clipShape(RoundedRectangle(cornerRadius: 4))
                    }
                    .buttonStyle(.plain)
                    .padding(.top, 6)
                }
            } else {
                Image(systemName: isDropTargeted ? "arrow.down.circle.fill" : "arrow.down.to.line")
                    .font(.system(size: 24, weight: .medium))
                    .foregroundStyle(isHighlighted ? Color.valRed : .white.opacity(0.9))
                    .padding(.bottom, 2)

                Text("将无畏契约安装包 (.exe) 拖到此处")
                    .font(.system(size: 14.5, weight: .semibold))
                    .foregroundStyle(.white)

                Text("或点击此处浏览选择 .exe，松手即自动创建独立容器")
                    .font(.system(size: 11.5))
                    .foregroundStyle(.white.opacity(0.58))
            }
        }
        .padding(.horizontal, 18)
        .padding(.vertical, 22)
        .frame(maxWidth: .infinity)
        .background(
            RoundedRectangle(cornerRadius: 6)
                .fill(isHighlighted ? Color.valRed.opacity(0.12) : Color.white.opacity(0.04))
        )
        .overlay(
            RoundedRectangle(cornerRadius: 6)
                .stroke(
                    isHighlighted ? Color.valRed : Color.white.opacity(0.28),
                    style: StrokeStyle(lineWidth: 1.5, dash: [6, 4])
                )
        )
        .contentShape(Rectangle())
        .onTapGesture {
            guard installingInfo == nil else { return }
            manager.pickInstallerViaPanel()
        }
        .onHover { hovering in
            withAnimation(.easeOut(duration: 0.16)) {
                isDropZoneHovered = hovering && installingInfo == nil
            }
        }
        .onDrop(of: [UTType.fileURL], isTargeted: $isDropTargeted) { providers in
            guard installingInfo == nil else { return false }
            return handleDrop(providers: providers)
        }
    }

    private func handleDrop(providers: [NSItemProvider]) -> Bool {
        guard let provider = providers.first(where: { $0.hasItemConformingToTypeIdentifier(UTType.fileURL.identifier) }) else {
            return false
        }
        provider.loadItem(forTypeIdentifier: UTType.fileURL.identifier, options: nil) { item, _ in
            let url: URL?
            if let data = item as? Data {
                url = URL(dataRepresentation: data, relativeTo: nil)
            } else if let directURL = item as? URL {
                url = directURL
            } else if let str = item as? String {
                url = URL(string: str)
            } else {
                url = nil
            }
            guard let resolvedURL = url else { return }
            Task { @MainActor in
                manager.installFromDroppedExecutable(resolvedURL)
            }
        }
        return true
    }
}
