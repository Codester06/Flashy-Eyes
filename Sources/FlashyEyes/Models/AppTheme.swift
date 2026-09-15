import SwiftUI

public enum ThemePreset: String, CaseIterable, Codable, Identifiable {
    case emerald = "Emerald Mint"
    case cobalt = "Pacific Cobalt"
    case cyan = "Ocean Cyan"
    case rose = "Sunset Rose"
    case amber = "Golden Amber"
    case system = "macOS System"

    public var id: String { rawValue }

    public var accentColor: Color {
        switch self {
        case .emerald:
            return Color(red: 0.18, green: 0.80, blue: 0.55)
        case .cobalt:
            return Color.macAccent
        case .cyan:
            return Color(red: 0.22, green: 0.74, blue: 0.97)
        case .rose:
            return Color(red: 0.98, green: 0.44, blue: 0.52)
        case .amber:
            return Color(red: 1.00, green: 0.62, blue: 0.04)
        case .system:
            return Color.macAccent
        }
    }

    public var productiveColor: Color {
        switch self {
        case .emerald:
            return Color.macSuccess
        case .cobalt:
            return Color.macSuccess
        case .cyan:
            return Color(red: 0.20, green: 0.84, blue: 0.76)
        case .rose:
            return Color(red: 0.24, green: 0.84, blue: 0.62)
        case .amber:
            return Color(red: 0.22, green: 0.82, blue: 0.60)
        case .system:
            return Color.macSuccess
        }
    }

    public var neutralColor: Color {
        switch self {
        case .emerald:
            return Color(red: 0.42, green: 0.60, blue: 0.75)
        case .cobalt:
            return Color(red: 0.35, green: 0.55, blue: 0.82)
        case .cyan:
            return Color(red: 0.35, green: 0.62, blue: 0.80)
        case .rose:
            return Color(red: 0.72, green: 0.58, blue: 0.62)
        case .amber:
            return Color(red: 0.95, green: 0.72, blue: 0.30)
        case .system:
            return Color.macLabelSecondary
        }
    }

    public var distractingColor: Color {
        switch self {
        case .emerald:
            return Color.macError
        case .cobalt:
            return Color.macError
        case .cyan:
            return Color.macError
        case .rose:
            return Color.macError
        case .amber:
            return Color.macError
        case .system:
            return Color.macError
        }
    }
}

public enum AppearanceMode: String, CaseIterable, Codable, Identifiable {
    case system = "System"
    case dark = "Dark"
    case light = "Light"

    public var id: String { rawValue }

    public var colorScheme: ColorScheme? {
        switch self {
        case .system: return nil
        case .dark: return .dark
        case .light: return .light
        }
    }
}

public enum TranslucencyLevel: String, CaseIterable, Codable, Identifiable {
    case subtle = "Subtle Blur"
    case medium = "Balanced Glass"
    case deepGlass = "Deep Frost"

    public var id: String { rawValue }

    public var backgroundOpacity: Double {
        switch self {
        case .subtle: return 0.25
        case .medium: return 0.50
        case .deepGlass: return 0.80
        }
    }
}
