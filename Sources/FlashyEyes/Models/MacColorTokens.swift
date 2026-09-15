import SwiftUI
import AppKit

public extension Color {
    // MARK: - Native macOS Core Semantic Palette (Dynamic Light/Dark)

    /// Base window & card background: #FFFFFF (Light) / #1E1E1E (Dark)
    static let macBgPrimary = Color(nsColor: NSColor(name: nil, dynamicProvider: { appearance in
        appearance.bestMatch(from: [.aqua, .darkAqua]) == .darkAqua
            ? NSColor(red: 0.118, green: 0.118, blue: 0.118, alpha: 1.0) // #1E1E1E
            : NSColor(red: 1.000, green: 1.000, blue: 1.000, alpha: 1.0) // #FFFFFF
    }))

    /// Secondary background (sidebar, groupings): #F5F5F7 (Light) / #2C2C2E (Dark)
    static let macBgSecondary = Color(nsColor: NSColor(name: nil, dynamicProvider: { appearance in
        appearance.bestMatch(from: [.aqua, .darkAqua]) == .darkAqua
            ? NSColor(red: 0.173, green: 0.173, blue: 0.180, alpha: 1.0) // #2C2C2E
            : NSColor(red: 0.961, green: 0.961, blue: 0.969, alpha: 1.0) // #F5F5F7
    }))

    /// Tertiary background (pills, subtle hover tracks): #EDEDED (Light) / #3A3A3C (Dark)
    static let macBgTertiary = Color(nsColor: NSColor(name: nil, dynamicProvider: { appearance in
        appearance.bestMatch(from: [.aqua, .darkAqua]) == .darkAqua
            ? NSColor(red: 0.227, green: 0.227, blue: 0.235, alpha: 1.0) // #3A3A3C
            : NSColor(red: 0.929, green: 0.929, blue: 0.929, alpha: 1.0) // #EDEDED
    }))

    /// Primary text label: #1D1D1F (Light) / #F5F5F7 (Dark)
    static let macLabelPrimary = Color(nsColor: NSColor(name: nil, dynamicProvider: { appearance in
        appearance.bestMatch(from: [.aqua, .darkAqua]) == .darkAqua
            ? NSColor(red: 0.961, green: 0.961, blue: 0.969, alpha: 1.0) // #F5F5F7
            : NSColor(red: 0.114, green: 0.114, blue: 0.122, alpha: 1.0) // #1D1D1F
    }))

    /// Secondary text label: #6E6E73 (Light) / #98989D (Dark)
    static let macLabelSecondary = Color(nsColor: NSColor(name: nil, dynamicProvider: { appearance in
        appearance.bestMatch(from: [.aqua, .darkAqua]) == .darkAqua
            ? NSColor(red: 0.596, green: 0.596, blue: 0.616, alpha: 1.0) // #98989D
            : NSColor(red: 0.431, green: 0.431, blue: 0.451, alpha: 1.0) // #6E6E73
    }))

    /// Structural separator: #D2D2D7 (Light) / #48484A (Dark)
    static let macSeparator = Color(nsColor: NSColor(name: nil, dynamicProvider: { appearance in
        appearance.bestMatch(from: [.aqua, .darkAqua]) == .darkAqua
            ? NSColor(red: 0.282, green: 0.282, blue: 0.290, alpha: 1.0) // #48484A
            : NSColor(red: 0.824, green: 0.824, blue: 0.843, alpha: 1.0) // #D2D2D7
    }))

    /// Single primary accent: #007AFF (Light) / #0A84FF (Dark)
    static let macAccent = Color(nsColor: NSColor(name: nil, dynamicProvider: { appearance in
        appearance.bestMatch(from: [.aqua, .darkAqua]) == .darkAqua
            ? NSColor(red: 0.039, green: 0.518, blue: 1.000, alpha: 1.0) // #0A84FF
            : NSColor(red: 0.000, green: 0.478, blue: 1.000, alpha: 1.0) // #007AFF
    }))

    /// Success indicator: #28CD41 (Light) / #30D158 (Dark)
    static let macSuccess = Color(nsColor: NSColor(name: nil, dynamicProvider: { appearance in
        appearance.bestMatch(from: [.aqua, .darkAqua]) == .darkAqua
            ? NSColor(red: 0.188, green: 0.820, blue: 0.345, alpha: 1.0) // #30D158
            : NSColor(red: 0.157, green: 0.804, blue: 0.255, alpha: 1.0) // #28CD41
    }))

    /// Warning indicator: #FF9F0A (Light) / #FF9F0A (Dark)
    static let macWarning = Color(red: 1.000, green: 0.624, blue: 0.039) // #FF9F0A

    /// Error / Urgent indicator: #FF3B30 (Light) / #FF453A (Dark)
    static let macError = Color(nsColor: NSColor(name: nil, dynamicProvider: { appearance in
        appearance.bestMatch(from: [.aqua, .darkAqua]) == .darkAqua
            ? NSColor(red: 1.000, green: 0.271, blue: 0.227, alpha: 1.0) // #FF453A
            : NSColor(red: 1.000, green: 0.231, blue: 0.188, alpha: 1.0) // #FF3B30
    }))
    static let macDestructive = macError

    // MARK: - Category Recognition Palette (Strictly Purple-Free)

    /// Development: System Blue #007AFF
    static let macCatDev = Color(red: 0.000, green: 0.478, blue: 1.000)

    /// Design: Crisp Light Blue #5AC8FA (Reads cleanly as Blue, zero purple)
    static let macCatDesign = Color(red: 0.353, green: 0.784, blue: 0.980)

    /// Marketing: Warm Amber #FF9F0A
    static let macCatMarketing = Color(red: 1.000, green: 0.624, blue: 0.039)

    /// Research: Native Emerald #30D158
    static let macCatResearch = Color(red: 0.188, green: 0.820, blue: 0.345)

    /// Urgent / Bug: Native Coral Red #FF453A
    static let macCatUrgent = Color(red: 1.000, green: 0.271, blue: 0.227)

    /// Personal: Soft Teal #64D2FF
    static let macCatPersonal = Color(red: 0.392, green: 0.824, blue: 1.000)
}

public extension Color {
    init(hex: String) {
        let hex = hex.trimmingCharacters(in: CharacterSet.alphanumerics.inverted)
        var int: UInt64 = 0
        Scanner(string: hex).scanHexInt64(&int)
        let a, r, g, b: UInt64
        switch hex.count {
        case 3: // RGB (12-bit)
            (a, r, g, b) = (255, (int >> 8) * 17, (int >> 4 & 0xF) * 17, (int & 0xF) * 17)
        case 6: // RGB (24-bit)
            (a, r, g, b) = (255, int >> 16, int >> 8 & 0xFF, int & 0xFF)
        case 8: // ARGB (32-bit)
            (a, r, g, b) = (int >> 24, int >> 16 & 0xFF, int >> 8 & 0xFF, int & 0xFF)
        default:
            (a, r, g, b) = (255, 0, 122, 255)
        }
        self.init(
            .sRGB,
            red: Double(r) / 255,
            green: Double(g) / 255,
            blue:  Double(b) / 255,
            opacity: Double(a) / 255
        )
    }
}
