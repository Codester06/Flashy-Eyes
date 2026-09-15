import Foundation

public struct AppConfig: Codable {
    public var categories: [String: AppCategory]
    public var dailyGoalMinutes: [String: Int]
    public var idleThresholdSeconds: Double
    public var windowTitleTrackingEnabled: Bool
    public var launchAtLogin: Bool
    public var themePreset: ThemePreset
    public var appearanceMode: AppearanceMode
    public var translucencyLevel: TranslucencyLevel
    public var menuBarIcon: MenuBarIconStyle

    public init(
        categories: [String: AppCategory] = AppConfig.defaultCategories,
        dailyGoalMinutes: [String: Int] = AppConfig.defaultGoals,
        idleThresholdSeconds: Double = 120,
        windowTitleTrackingEnabled: Bool = false,
        launchAtLogin: Bool = false,
        themePreset: ThemePreset = .emerald,
        appearanceMode: AppearanceMode = .system,
        translucencyLevel: TranslucencyLevel = .medium,
        menuBarIcon: MenuBarIconStyle = .target
    ) {
        self.categories = categories
        self.dailyGoalMinutes = dailyGoalMinutes
        self.idleThresholdSeconds = idleThresholdSeconds
        self.windowTitleTrackingEnabled = windowTitleTrackingEnabled
        self.launchAtLogin = launchAtLogin
        self.themePreset = themePreset
        self.appearanceMode = appearanceMode
        self.translucencyLevel = translucencyLevel
        self.menuBarIcon = menuBarIcon
    }

    public init(from decoder: Decoder) throws {
        let container = try decoder.container(keyedBy: CodingKeys.self)
        self.categories = (try? container.decode([String: AppCategory].self, forKey: .categories)) ?? AppConfig.defaultCategories
        self.dailyGoalMinutes = (try? container.decode([String: Int].self, forKey: .dailyGoalMinutes)) ?? AppConfig.defaultGoals
        self.idleThresholdSeconds = (try? container.decode(Double.self, forKey: .idleThresholdSeconds)) ?? 120
        self.windowTitleTrackingEnabled = (try? container.decode(Bool.self, forKey: .windowTitleTrackingEnabled)) ?? false
        self.launchAtLogin = (try? container.decode(Bool.self, forKey: .launchAtLogin)) ?? false
        self.themePreset = (try? container.decode(ThemePreset.self, forKey: .themePreset)) ?? .emerald
        self.appearanceMode = (try? container.decode(AppearanceMode.self, forKey: .appearanceMode)) ?? .system
        self.translucencyLevel = (try? container.decode(TranslucencyLevel.self, forKey: .translucencyLevel)) ?? .medium
        self.menuBarIcon = (try? container.decode(MenuBarIconStyle.self, forKey: .menuBarIcon)) ?? .target
    }

    public static let defaultCategories: [String: AppCategory] = [
        // Productive
        "Xcode": .productive,
        "Code": .productive,
        "Visual Studio Code": .productive,
        "Terminal": .productive,
        "iTerm2": .productive,
        "iTerm": .productive,
        "Cursor": .productive,
        "Sublime Text": .productive,
        "IntelliJ IDEA": .productive,
        "PyCharm": .productive,
        "WebStorm": .productive,
        "GitHub Desktop": .productive,
        "Notion": .productive,
        "Linear": .productive,
        "Slack": .productive,

        // Distracting
        "Twitter": .distracting,
        "X": .distracting,
        "Reddit": .distracting,
        "YouTube": .distracting,
        "Discord": .distracting,
        "Steam": .distracting,
        "TikTok": .distracting,
        "Instagram": .distracting,
        "Netflix": .distracting,
        "Twitch": .distracting,

        // Neutral
        "Finder": .neutral,
        "Notes": .neutral,
        "TextEdit": .neutral,
        "System Settings": .neutral,
        "Calculator": .neutral,
        "Preview": .neutral,
        "Safari": .neutral,
        "Google Chrome": .neutral,
        "Arc": .neutral
    ]

    public static let defaultGoals: [String: Int] = [
        AppCategory.productive.rawValue: 240, // 4 hours
        AppCategory.distracting.rawValue: 60, // 1 hour maximum
        AppCategory.neutral.rawValue: 120
    ]

    public func category(for appName: String) -> AppCategory {
        if let direct = categories[appName] {
            return direct
        }
        let lower = appName.lowercased()
        for (key, cat) in categories {
            if key.lowercased() == lower {
                return cat
            }
        }
        return .neutral
    }
}
