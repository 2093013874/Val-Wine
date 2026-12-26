import Foundation
import SwiftUI

enum MacOSPermissionState: Equatable {
    case granted
    case denied
    case notDetermined
    case unknown

    var label: String {
        switch self {
        case .granted: return "已授权"
        case .denied: return "未开启"
        case .notDetermined: return "未申请"
        case .unknown: return "待检测"
        }
    }

    var foregroundColor: Color {
        switch self {
        case .granted: return Color(hex: 0x34D399)
        case .denied: return Color(hex: 0xFF8A94)
        case .notDetermined: return Color(hex: 0xFBBF24)
        case .unknown: return .white.opacity(0.65)
        }
    }

    var backgroundColor: Color {
        switch self {
        case .granted: return Color(hex: 0x34D399).opacity(0.16)
        case .denied: return Color.valRed.opacity(0.18)
        case .notDetermined: return Color(hex: 0xF59E0B).opacity(0.18)
        case .unknown: return Color.white.opacity(0.10)
        }
    }
}

/// Persisted state stored at ~/Library/Application Support/Val-Wine/config/state.json
struct ContainerState: Codable, Equatable {
    var isInstalled: Bool = false
    /// Windows path (e.g. "C:/Program Files (x86)/ACLOS/aclos-launcher.exe") or macOS POSIX path
    var launcherPath: String? = nil
    var launcherDisplayName: String? = nil
    var force43Stretch: Bool = true
    var metalHUDEnabled: Bool = false
    var developerMode: Bool = false
    var containerInitialized: Bool = false
    var lastLaunchedAt: Date? = nil
    var customRuntimePath: String? = nil
    var installedRuntimeVersion: String? = nil
    var runtimeUpdateBaseURL: String? = nil
    var isAnnouncementCollapsed: Bool = false

    init() {}

    init(from decoder: Decoder) throws {
        let c = try decoder.container(keyedBy: CodingKeys.self)
        isInstalled = try c.decodeIfPresent(Bool.self, forKey: .isInstalled) ?? false
        launcherPath = try c.decodeIfPresent(String.self, forKey: .launcherPath)
        launcherDisplayName = try c.decodeIfPresent(String.self, forKey: .launcherDisplayName)
        force43Stretch = try c.decodeIfPresent(Bool.self, forKey: .force43Stretch) ?? true
        metalHUDEnabled = try c.decodeIfPresent(Bool.self, forKey: .metalHUDEnabled) ?? false
        developerMode = try c.decodeIfPresent(Bool.self, forKey: .developerMode) ?? false
        containerInitialized = try c.decodeIfPresent(Bool.self, forKey: .containerInitialized) ?? false
        lastLaunchedAt = try c.decodeIfPresent(Date.self, forKey: .lastLaunchedAt)
        customRuntimePath = try c.decodeIfPresent(String.self, forKey: .customRuntimePath)
        installedRuntimeVersion = try c.decodeIfPresent(String.self, forKey: .installedRuntimeVersion)
        runtimeUpdateBaseURL = try c.decodeIfPresent(String.self, forKey: .runtimeUpdateBaseURL)
        isAnnouncementCollapsed = try c.decodeIfPresent(Bool.self, forKey: .isAnnouncementCollapsed) ?? false
    }
}

/// High-level UI lifecycle phase
enum LauncherPhase: Equatable {
    case onboarding
    case installing(progress: Double, message: String)
    case ready
    case launching
    case running
    case stopping

    var isOnboardingVisible: Bool {
        switch self {
        case .onboarding, .installing:
            return true
        case .ready, .launching, .running, .stopping:
            return false
        }
    }

    var isRunningOrTransitioning: Bool {
        switch self {
        case .launching, .running, .stopping:
            return true
        default:
            return false
        }
    }
}

/// Canonical paths for the completely isolated Val-Wine container
struct ContainerPaths {
    static let officialDownloadURL = URL(string: "https://val.qq.com/download.html")!

    let rootURL: URL
    let managedRuntimeURL: URL
    let prefixURL: URL
    let gamesURL: URL
    let configURL: URL
    let logsURL: URL
    let cacheURL: URL
    let dxmtCacheURL: URL
    let downloadsCacheURL: URL
    let cross86ConfigURL: URL
    let dxmtConfigURL: URL
    let stateURL: URL

    init(fileManager: FileManager = .default) {
        let appSupport = fileManager.urls(for: .applicationSupportDirectory, in: .userDomainMask).first
            ?? URL(fileURLWithPath: NSHomeDirectory()).appendingPathComponent("Library/Application Support", isDirectory: true)
        self.rootURL = appSupport.appendingPathComponent("Val-Wine", isDirectory: true)
        self.managedRuntimeURL = rootURL.appendingPathComponent("runtime", isDirectory: true)
        self.prefixURL = rootURL.appendingPathComponent("prefix", isDirectory: true)
        self.gamesURL = rootURL.appendingPathComponent("games", isDirectory: true)
        self.configURL = rootURL.appendingPathComponent("config", isDirectory: true)
        self.logsURL = rootURL.appendingPathComponent("logs", isDirectory: true)
        self.cacheURL = rootURL.appendingPathComponent("cache", isDirectory: true)
        self.dxmtCacheURL = cacheURL.appendingPathComponent("dxmt", isDirectory: true)
        self.downloadsCacheURL = cacheURL.appendingPathComponent("downloads", isDirectory: true)
        self.cross86ConfigURL = configURL.appendingPathComponent("cross86-config.json", isDirectory: false)
        self.dxmtConfigURL = configURL.appendingPathComponent("dxmt.conf", isDirectory: false)
        self.stateURL = configURL.appendingPathComponent("state.json", isDirectory: false)
    }

    var runtimeVersionURL: URL {
        managedRuntimeURL.appendingPathComponent("version.json", isDirectory: false)
    }

    var driveCURL: URL {
        prefixURL.appendingPathComponent("drive_c", isDirectory: true)
    }

    var dosdevicesURL: URL {
        prefixURL.appendingPathComponent("dosdevices", isDirectory: true)
    }

    var userRegURL: URL {
        prefixURL.appendingPathComponent("user.reg", isDirectory: false)
    }

    var systemRegURL: URL {
        prefixURL.appendingPathComponent("system.reg", isDirectory: false)
    }
}

/// Locates the embedded or developer-configured ARM64EC Wine runtime without modifying it
struct WineRuntimeInfo: Equatable {
    let rootURL: URL
    let wineExecutable: URL
    let wineserverExecutable: URL
    let sourceLabel: String

    var libURL: URL { rootURL.appendingPathComponent("lib", isDirectory: true) }
    var dxmtDllPath: URL { libURL.appendingPathComponent("gfx-dxmt", isDirectory: true) }
    var vulkanICDURL: URL { rootURL.appendingPathComponent("share/vulkan/icd.d/MoltenVK_icd.json", isDirectory: false) }
}

enum RuntimeResolver {
    static func resolve(paths: ContainerPaths, customPath: String? = nil) -> WineRuntimeInfo? {
        var candidates: [(URL, String)] = []

        // 1. Explicit developer/user environment override
        if let envPath = ProcessInfo.processInfo.environment["VAL_WINE_RUNTIME"], !envPath.isEmpty {
            candidates.append((URL(fileURLWithPath: envPath, isDirectory: true), "环境变量 VAL_WINE_RUNTIME"))
        }

        // 2. Persisted custom runtime path
        if let customPath, !customPath.isEmpty {
            candidates.append((URL(fileURLWithPath: customPath, isDirectory: true), "自定义运行时"))
        }

        // 3. Managed cloud-updated runtime in ~/Library/Application Support/Val-Wine/runtime (primary)
        candidates.append((paths.managedRuntimeURL, "云端托管运行时"))

        // 4. Optional offline embedded runtime inside Val-Wine.app/Contents/Resources/runtime
        if let resourceURL = Bundle.main.resourceURL {
            candidates.append((resourceURL.appendingPathComponent("runtime", isDirectory: true), "内置运行时"))
        }

        let fm = FileManager.default
        for (dir, label) in candidates {
            let wine = dir.appendingPathComponent("bin/wine", isDirectory: false)
            let wineserver = dir.appendingPathComponent("bin/wineserver", isDirectory: false)
            if fm.isExecutableFile(atPath: wine.path) && fm.isExecutableFile(atPath: wineserver.path) {
                return WineRuntimeInfo(
                    rootURL: dir,
                    wineExecutable: wine,
                    wineserverExecutable: wineserver,
                    sourceLabel: label
                )
            }
        }
        return nil
    }
}
