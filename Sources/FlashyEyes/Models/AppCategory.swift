import SwiftUI

public enum AppCategory: String, CaseIterable, Codable, Identifiable {
    case productive = "productive"
    case neutral = "neutral"
    case distracting = "distracting"

    public var id: String { rawValue }

    public var displayName: String {
        switch self {
        case .productive:
            return "Productive"
        case .neutral:
            return "Neutral"
        case .distracting:
            return "Distracting"
        }
    }

    /// Dynamic clean designer color (no glow, crisp native Apple look)
    public var color: Color {
        let theme = ConfigManager.shared.config.themePreset
        return color(for: theme)
    }

    public func color(for theme: ThemePreset) -> Color {
        switch self {
        case .productive:
            return theme.productiveColor
        case .neutral:
            return theme.neutralColor
        case .distracting:
            return theme.distractingColor
        }
    }

    public var gradient: LinearGradient {
        let base = color
        return LinearGradient(
            colors: [base, base.opacity(0.85)],
            startPoint: .topLeading,
            endPoint: .bottomTrailing
        )
    }

    public var systemImage: String {
        switch self {
        case .productive:
            return "bolt.fill"
        case .neutral:
            return "minus.circle.fill"
        case .distracting:
            return "hand.raised.fill"
        }
    }
}
