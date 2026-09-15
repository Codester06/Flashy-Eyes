import Foundation
import SwiftUI
import ServiceManagement

public class ConfigManager: ObservableObject {
    public static let shared = ConfigManager()

    @Published public var config: AppConfig

    private let fileManager = FileManager.default
    private let configURL: URL

    public init() {
        let homeDir = fileManager.homeDirectoryForCurrentUser
        let baseDir = homeDir.appendingPathComponent(".flashyeyes", isDirectory: true)
        if !fileManager.fileExists(atPath: baseDir.path) {
            try? fileManager.createDirectory(at: baseDir, withIntermediateDirectories: true)
        }
        self.configURL = baseDir.appendingPathComponent("config.json")

        if let data = try? Data(contentsOf: configURL),
           let loaded = try? JSONDecoder().decode(AppConfig.self, from: data) {
            self.config = loaded
        } else {
            let initial = AppConfig()
            self.config = initial
            Self.saveConfig(initial, to: configURL)
        }
    }

    public func save() {
        Self.saveConfig(config, to: configURL)
        objectWillChange.send()
    }

    private static func saveConfig(_ cfg: AppConfig, to url: URL) {
        let encoder = JSONEncoder()
        encoder.outputFormatting = [.prettyPrinted, .sortedKeys]
        if let data = try? encoder.encode(cfg) {
            try? data.write(to: url, options: .atomic)
        }
    }

    public func setCategory(for appName: String, category: AppCategory) {
        config.categories[appName] = category
        save()
    }

    public func removeCategory(for appName: String) {
        config.categories.removeValue(forKey: appName)
        save()
    }

    public func setGoalMinutes(category: AppCategory, minutes: Int) {
        config.dailyGoalMinutes[category.rawValue] = max(0, minutes)
        save()
    }

    public func setIdleThreshold(seconds: Double) {
        config.idleThresholdSeconds = min(600, max(30, seconds))
        save()
    }

    public func setWindowTitleTracking(enabled: Bool) {
        config.windowTitleTrackingEnabled = enabled
        save()
    }

    public func setLaunchAtLogin(enabled: Bool) {
        config.launchAtLogin = enabled
        save()

        if #available(macOS 13.0, *) {
            do {
                if enabled {
                    try SMAppService.mainApp.register()
                } else {
                    try SMAppService.mainApp.unregister()
                }
            } catch {
                print("Failed to toggle SMAppService launch at login: \(error)")
            }
        }
    }

    public func setThemePreset(_ preset: ThemePreset) {
        config.themePreset = preset
        save()
    }

    public func setAppearanceMode(_ mode: AppearanceMode) {
        config.appearanceMode = mode
        save()
    }

    public func setTranslucencyLevel(_ level: TranslucencyLevel) {
        config.translucencyLevel = level
        save()
    }

    public func setMenuBarIcon(_ icon: MenuBarIconStyle) {
        config.menuBarIcon = icon
        save()
        NotificationCenter.default.post(name: Notification.Name("FlashyEyesMenuBarIconChanged"), object: icon)
    }
}
