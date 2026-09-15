import SwiftUI
import ServiceManagement

// MARK: - Dedicated Desktop Settings View

public struct DesktopSettingsView: View {
    @ObservedObject var configManager: ConfigManager
    @ObservedObject var dsaManager = DSAManager.shared

    @State private var newAppName: String = ""
    @State private var newAppCategory: AppCategory = .productive
    @State private var searchAppQuery: String = ""
    @State private var exportStatusMessage: String? = nil
    @State private var isExporting: Bool = false
    @State private var activeTab: SettingsTab = .general

    @State private var leetcodeSettingsInput: String = ""
    @State private var isSettingsConnecting: Bool = false

    @Namespace private var settingsTabNamespace

    public enum SettingsTab: String, CaseIterable, Identifiable {
        case general = "General & Goals"
        case appearance = "Appearance & Themes"
        case rules = "App Rules"
        case data = "Data & Storage"

        public var id: String { rawValue }

        public var icon: String {
            switch self {
            case .general: return "target"
            case .appearance: return "paintpalette.fill"
            case .rules: return "square.grid.2x2.fill"
            case .data: return "externaldrive.fill"
            }
        }
    }

    public var isCompact: Bool

    public init(configManager: ConfigManager, isCompact: Bool = false) {
        self.configManager = configManager
        self.isCompact = isCompact
    }

    public var body: some View {
        VStack(alignment: .leading, spacing: 20) {
            // Header Banner
            desktopHeaderBanner

            // Segmented Section Navigation
            settingsTabBar

            // Tab Content with Fluid Transition
            Group {
                switch activeTab {
                case .general:
                    generalSettingsSection
                case .appearance:
                    appearanceSettingsSection
                case .rules:
                    appRulesSettingsSection
                case .data:
                    dataSettingsSection
                }
            }
            .id(activeTab.rawValue)
            .transition(
                .asymmetric(
                    insertion: .opacity.combined(with: .scale(scale: 0.985)),
                    removal: .opacity.combined(with: .scale(scale: 1.01))
                )
            )
        }
        .frame(maxWidth: .infinity, alignment: .topLeading)
        .animation(.spring(response: 0.34, dampingFraction: 0.82), value: activeTab)
    }


    // MARK: - Desktop Header Banner
    private var desktopHeaderBanner: some View {
        Group {
            if isCompact {
                VStack(alignment: .leading, spacing: 12) {
                    HStack(spacing: 12) {
                        ZStack {
                            Circle()
                                .fill(configManager.config.themePreset.accentColor.opacity(0.16))
                                .frame(width: 44, height: 44)
                            Image(systemName: "gearshape.fill")
                                .font(.system(size: 20, weight: .bold))
                                .foregroundColor(configManager.config.themePreset.accentColor)
                        }

                        VStack(alignment: .leading, spacing: 2) {
                            HStack(spacing: 6) {
                                Text("Flashy Eyes Preferences")
                                    .font(.system(size: 17, weight: .bold, design: .rounded))
                                Text("Pro")
                                    .font(.system(size: 9, weight: .bold))
                                    .padding(.horizontal, 6)
                                    .padding(.vertical, 2)
                                    .background(Capsule().fill(configManager.config.themePreset.accentColor.opacity(0.18)))
                                    .foregroundColor(configManager.config.themePreset.accentColor)
                            }

                            Text("Fine-tune daily focus limits, appearance, and rules.")
                                .font(.system(size: 11))
                                .foregroundColor(.secondary)
                        }
                    }

                    HStack {
                        Spacer()
                        Button(action: { FloatingTimerWindowController.shared.toggle() }) {
                            HStack(spacing: 6) {
                                Image(systemName: "pip.enter")
                                    .font(.system(size: 11, weight: .semibold))
                                Text("Floating Timer")
                                    .font(.system(size: 11, weight: .medium))
                            }
                            .padding(.horizontal, 12)
                            .padding(.vertical, 6)
                            .background(RoundedRectangle(cornerRadius: 8, style: .continuous).fill(Color.primary.opacity(0.06)))
                        }
                        .buttonStyle(.plain)
                    }
                }
            } else {
                HStack(spacing: 16) {
                    ZStack {
                        Circle()
                            .fill(configManager.config.themePreset.accentColor.opacity(0.16))
                            .frame(width: 50, height: 50)
                        Image(systemName: "gearshape.fill")
                            .font(.system(size: 22, weight: .bold))
                            .foregroundColor(configManager.config.themePreset.accentColor)
                    }

                    VStack(alignment: .leading, spacing: 3) {
                        HStack(spacing: 8) {
                            Text("Flashy Eyes Preferences")
                                .font(.system(size: 19, weight: .bold, design: .rounded))
                            Text("Desktop Pro")
                                .font(.system(size: 10, weight: .bold))
                                .padding(.horizontal, 7)
                                .padding(.vertical, 3)
                                .background(Capsule().fill(configManager.config.themePreset.accentColor.opacity(0.18)))
                                .foregroundColor(configManager.config.themePreset.accentColor)
                        }

                        Text("Fine-tune daily focus limits, idle timeout thresholds, theme appearance, and automatic app classification rules.")
                            .font(.system(size: 12))
                            .foregroundColor(.secondary)
                    }

                    Spacer(minLength: 12)

                    Button(action: { FloatingTimerWindowController.shared.toggle() }) {
                        HStack(spacing: 6) {
                            Image(systemName: "pip.enter")
                                .font(.system(size: 12, weight: .semibold))
                            Text("Floating Timer")
                                .font(.system(size: 12, weight: .medium))
                        }
                        .padding(.horizontal, 12)
                        .padding(.vertical, 8)
                        .background(RoundedRectangle(cornerRadius: 9, style: .continuous).fill(Color.primary.opacity(0.06)))
                    }
                    .buttonStyle(.plain)
                    .help("Toggle Always-on-Top Floating Timer Window")
                }
            }
        }
        .padding(16)
        .macCard(cornerRadius: 14, tint: configManager.config.themePreset.accentColor)
    }

    // MARK: - Settings Tab Bar
    private var settingsTabBar: some View {
        ScrollView(.horizontal, showsIndicators: false) {
            HStack(spacing: 6) {
                ForEach(SettingsTab.allCases) { tab in
                    let isSelected = activeTab == tab
                    Button(action: {
                        withAnimation(.spring(response: 0.30, dampingFraction: 0.74)) {
                            activeTab = tab
                        }
                    }) {
                        HStack(spacing: 6) {
                            Image(systemName: tab.icon)
                                .font(.system(size: 12, weight: isSelected ? .bold : .semibold))
                                .foregroundColor(isSelected ? configManager.config.themePreset.accentColor : .secondary)
                            Text(tab.rawValue)
                                .font(.system(size: 12, weight: isSelected ? .bold : .medium))
                                .foregroundColor(isSelected ? .primary : .secondary)
                        }
                        .padding(.horizontal, 14)
                        .padding(.vertical, 8)
                        .background(
                            ZStack {
                                if isSelected {
                                    RoundedRectangle(cornerRadius: 9, style: .continuous)
                                        .fill(.ultraThinMaterial)
                                        .matchedGeometryEffect(id: "settingsActiveTab", in: settingsTabNamespace)
                                        .overlay(
                                            RoundedRectangle(cornerRadius: 9, style: .continuous)
                                                .fill(configManager.config.themePreset.accentColor.opacity(0.18))
                                        )
                                        .overlay(
                                            RoundedRectangle(cornerRadius: 9, style: .continuous)
                                                .strokeBorder(
                                                    LinearGradient(
                                                        colors: [Color.white.opacity(0.45), configManager.config.themePreset.accentColor.opacity(0.40)],
                                                        startPoint: .topLeading,
                                                        endPoint: .bottomTrailing
                                                    ),
                                                    lineWidth: 0.8
                                                )
                                        )
                                        .shadow(color: configManager.config.themePreset.accentColor.opacity(0.20), radius: 6, y: 2)
                                } else {
                                    RoundedRectangle(cornerRadius: 9, style: .continuous)
                                        .fill(Color.primary.opacity(0.03))
                                }
                            }
                        )
                    }
                    .buttonStyle(.plain)
                }
            }
            .padding(4)
            .background(
                RoundedRectangle(cornerRadius: 12, style: .continuous)
                    .fill(.ultraThinMaterial)
                    .overlay(
                        RoundedRectangle(cornerRadius: 12, style: .continuous)
                            .strokeBorder(Color.white.opacity(0.18), lineWidth: 0.5)
                    )
            )
            .padding(.vertical, 2)
        }
    }


    // MARK: - Section 1: General & Goals
    private var generalSettingsSection: some View {
        VStack(spacing: 18) {
            // Card: Daily Focus Targets
            VStack(alignment: .leading, spacing: 16) {
                HStack {
                    Label("Daily Focus Targets & Ceilings", systemImage: "target")
                        .font(.system(size: 15, weight: .bold))
                    Spacer()
                    Text("Configured daily limits")
                        .font(.system(size: 11))
                        .foregroundColor(.secondary)
                }

                VStack(spacing: 10) {
                    ForEach(AppCategory.allCases) { category in
                        let currentMinutes = configManager.config.dailyGoalMinutes[category.rawValue] ?? 0
                        HStack(spacing: 10) {
                            Circle()
                                .fill(category.color)
                                .frame(width: 10, height: 10)

                            VStack(alignment: .leading, spacing: 2) {
                                Text(category.displayName)
                                    .font(.system(size: 13, weight: .semibold))
                                Text(categoryDescription(category))
                                    .font(.system(size: 11))
                                    .foregroundColor(.secondary)
                                    .lineLimit(1)
                            }

                            Spacer(minLength: 8)

                            // Duration Text
                            Text("\(currentMinutes)m (\(String(format: "%.1f", Double(currentMinutes) / 60.0))h)")
                                .font(.system(size: 12, weight: .bold, design: .monospaced))
                                .foregroundColor(.primary)
                                .lineLimit(1)

                            // Quick Steppers
                            HStack(spacing: 4) {
                                Button(action: {
                                    let updated = max(0, currentMinutes - 15)
                                    configManager.setGoalMinutes(category: category, minutes: updated)
                                }) {
                                    Image(systemName: "minus")
                                        .font(.system(size: 10, weight: .bold))
                                        .frame(width: 24, height: 24)
                                        .background(Circle().fill(Color.primary.opacity(0.06)))
                                }
                                .buttonStyle(.plain)

                                Button(action: {
                                    let updated = min(720, currentMinutes + 15)
                                    configManager.setGoalMinutes(category: category, minutes: updated)
                                }) {
                                    Image(systemName: "plus")
                                        .font(.system(size: 10, weight: .bold))
                                        .frame(width: 24, height: 24)
                                        .background(Circle().fill(Color.primary.opacity(0.06)))
                                }
                                .buttonStyle(.plain)
                            }
                        }
                        .padding(.horizontal, 12)
                        .padding(.vertical, 8)
                        .background(RoundedRectangle(cornerRadius: 10, style: .continuous).fill(Color.primary.opacity(0.03)))
                    }
                }
            }
            .padding(18)
            .macCard(cornerRadius: 16, tint: AppCategory.productive.color)

            // Card: Tracking & Idle Detection
            VStack(alignment: .leading, spacing: 16) {
                Label("Tracking & System Automation", systemImage: "waveform.badge.magnifyingglass")
                    .font(.system(size: 15, weight: .bold))

                VStack(spacing: 14) {
                    // Idle Timeout Row
                    VStack(alignment: .leading, spacing: 8) {
                        HStack {
                            VStack(alignment: .leading, spacing: 2) {
                                Text("Idle Inactivity Timeout")
                                    .font(.system(size: 13, weight: .semibold))
                                Text("Automatically pauses time recording when keyboard and mouse are idle.")
                                    .font(.system(size: 11))
                                    .foregroundColor(.secondary)
                            }
                            Spacer()
                            Text("\(Int(configManager.config.idleThresholdSeconds))s (\(Int(configManager.config.idleThresholdSeconds) / 60)m)")
                                .font(.system(size: 13, weight: .bold, design: .monospaced))
                                .foregroundColor(configManager.config.themePreset.accentColor)
                                .padding(.horizontal, 10)
                                .padding(.vertical, 4)
                                .background(Capsule().fill(configManager.config.themePreset.accentColor.opacity(0.15)))
                        }

                        Slider(
                            value: Binding(
                                get: { configManager.config.idleThresholdSeconds },
                                set: { configManager.setIdleThreshold(seconds: $0) }
                            ),
                            in: 30...600,
                            step: 15
                        )
                        .accentColor(configManager.config.themePreset.accentColor)
                    }
                    .padding(14)
                    .background(RoundedRectangle(cornerRadius: 10, style: .continuous).fill(Color.primary.opacity(0.03)))

                    // Launch at Login Toggle
                    Toggle(isOn: Binding(
                        get: { configManager.config.launchAtLogin },
                        set: { configManager.setLaunchAtLogin(enabled: $0) }
                    )) {
                        VStack(alignment: .leading, spacing: 2) {
                            Text("Launch at Login")
                                .font(.system(size: 13, weight: .semibold))
                            Text("Automatically launch Flashy Eyes in the menu bar when macOS starts.")
                                .font(.system(size: 11))
                                .foregroundColor(.secondary)
                        }
                    }
                    .padding(14)
                    .background(RoundedRectangle(cornerRadius: 10, style: .continuous).fill(Color.primary.opacity(0.03)))

                    // Window Title Tracking Toggle
                    Toggle(isOn: Binding(
                        get: { configManager.config.windowTitleTrackingEnabled },
                        set: { configManager.setWindowTitleTracking(enabled: $0) }
                    )) {
                        VStack(alignment: .leading, spacing: 2) {
                            Text("Track Active Window Titles")
                                .font(.system(size: 13, weight: .semibold))
                            Text("Enables document, website tab, and project title detection (requires macOS Accessibility permissions).")
                                .font(.system(size: 11))
                                .foregroundColor(.secondary)
                        }
                    }
                    .padding(14)
                    .background(RoundedRectangle(cornerRadius: 10, style: .continuous).fill(Color.primary.opacity(0.03)))
                }
            }
            .padding(18)
            .macCard(cornerRadius: 16, tint: Color.blue)

            // Card: LeetCode Account & Automatic Sync
            VStack(alignment: .leading, spacing: 16) {
                HStack {
                    Label("LeetCode DSA Sync Integration", systemImage: "chevron.left.forwardslash.chevron.right")
                        .font(.system(size: 15, weight: .bold))
                    Spacer()
                    if !dsaManager.leetcodeUsername.isEmpty {
                        HStack(spacing: 4) {
                            Circle().fill(Color.green).frame(width: 6, height: 6)
                            Text("Connected")
                                .font(.system(size: 11, weight: .semibold))
                                .foregroundColor(.green)
                        }
                        .padding(.horizontal, 6)
                        .padding(.vertical, 2)
                        .background(Capsule().fill(Color.green.opacity(0.12)))
                    }
                }

                VStack(spacing: 12) {
                    if dsaManager.leetcodeUsername.isEmpty {
                        VStack(alignment: .leading, spacing: 8) {
                            Text("Connect your public LeetCode profile to automatically import accepted submissions, track streaks, and analyze difficulty distributions.")
                                .font(.system(size: 12))
                                .foregroundColor(.secondary)

                            HStack(spacing: 8) {
                                HStack(spacing: 4) {
                                    Text("@")
                                        .font(.system(size: 13, weight: .bold))
                                        .foregroundColor(.secondary)
                                    TextField("LeetCode username", text: $leetcodeSettingsInput)
                                        .textFieldStyle(.plain)
                                        .font(.system(size: 12))
                                }
                                .padding(.horizontal, 10)
                                .padding(.vertical, 7)
                                .background(RoundedRectangle(cornerRadius: 8).fill(Color.primary.opacity(0.06)))
                                .overlay(RoundedRectangle(cornerRadius: 8).strokeBorder(Color.primary.opacity(0.12), lineWidth: 1))

                                Button(action: {
                                    guard !leetcodeSettingsInput.isEmpty else { return }
                                    isSettingsConnecting = true
                                    Task {
                                        _ = await dsaManager.connectLeetCode(username: leetcodeSettingsInput)
                                        await MainActor.run {
                                            isSettingsConnecting = false
                                        }
                                    }
                                }) {
                                    HStack(spacing: 5) {
                                        if isSettingsConnecting {
                                            ProgressView().controlSize(.small)
                                        } else {
                                            Image(systemName: "link").font(.system(size: 11, weight: .bold))
                                        }
                                        Text(isSettingsConnecting ? "Connecting..." : "Connect")
                                            .font(.system(size: 12, weight: .semibold))
                                    }
                                    .padding(.horizontal, 14)
                                    .padding(.vertical, 7)
                                    .background(RoundedRectangle(cornerRadius: 8).fill(Color.orange))
                                    .foregroundColor(.white)
                                }
                                .buttonStyle(.plain)
                                .disabled(isSettingsConnecting || leetcodeSettingsInput.isEmpty)
                            }
                        }
                        .padding(14)
                        .background(RoundedRectangle(cornerRadius: 10, style: .continuous).fill(Color.primary.opacity(0.03)))
                    } else {
                        // Connected State
                        HStack {
                            VStack(alignment: .leading, spacing: 3) {
                                HStack(spacing: 6) {
                                    Text("@\(dsaManager.leetcodeUsername)")
                                        .font(.system(size: 14, weight: .bold, design: .rounded))

                                    if let stats = dsaManager.leetcodeStats {
                                        Text("• \(stats.totalSolved) Solved")
                                            .font(.system(size: 12, weight: .semibold))
                                            .foregroundColor(.secondary)
                                    }
                                }

                                if let date = dsaManager.lastSyncedAt {
                                    Text("Last synced: \(date.formatted(date: .abbreviated, time: .shortened))")
                                        .font(.system(size: 11))
                                        .foregroundColor(.secondary)
                                }
                            }

                            Spacer()

                            HStack(spacing: 8) {
                                Button(action: {
                                    Task {
                                        _ = await dsaManager.syncLeetCodeNow()
                                    }
                                }) {
                                    HStack(spacing: 4) {
                                        Image(systemName: "arrow.triangle.2.circlepath")
                                            .font(.system(size: 11, weight: .bold))
                                            .rotationEffect(.degrees(dsaManager.isSyncingLeetCode ? 360 : 0))
                                        Text(dsaManager.isSyncingLeetCode ? "Syncing..." : "Sync Now")
                                            .font(.system(size: 11, weight: .semibold))
                                    }
                                    .padding(.horizontal, 10)
                                    .padding(.vertical, 6)
                                    .background(RoundedRectangle(cornerRadius: 8).fill(Color.orange.opacity(0.16)))
                                    .foregroundColor(.orange)
                                }
                                .buttonStyle(.plain)
                                .disabled(dsaManager.isSyncingLeetCode)

                                Button(action: {
                                    withAnimation {
                                        dsaManager.disconnectLeetCode()
                                    }
                                }) {
                                    Text("Disconnect")
                                        .font(.system(size: 11, weight: .medium))
                                        .foregroundColor(.red)
                                        .padding(.horizontal, 10)
                                        .padding(.vertical, 6)
                                        .background(RoundedRectangle(cornerRadius: 8).fill(Color.red.opacity(0.08)))
                                }
                                .buttonStyle(.plain)
                            }
                        }
                        .padding(14)
                        .background(RoundedRectangle(cornerRadius: 10, style: .continuous).fill(Color.primary.opacity(0.03)))

                        // Auto-Sync Toggle
                        Toggle(isOn: Binding(
                            get: { dsaManager.autoSyncEnabled },
                            set: { _ in dsaManager.toggleAutoSync() }
                        )) {
                            VStack(alignment: .leading, spacing: 2) {
                                Text("Periodic Background Auto-Sync")
                                    .font(.system(size: 13, weight: .semibold))
                                Text("Automatically imports new LeetCode solutions every 15 minutes while Flashy Eyes is running.")
                                    .font(.system(size: 11))
                                    .foregroundColor(.secondary)
                            }
                        }
                        .padding(14)
                        .background(RoundedRectangle(cornerRadius: 10, style: .continuous).fill(Color.primary.opacity(0.03)))
                    }
                }
            }
            .padding(18)
            .macCard(cornerRadius: 16, tint: Color.orange)
        }
    }

    // MARK: - Section 2: Appearance & Themes
    private var appearanceSettingsSection: some View {
        VStack(spacing: 18) {
            // Card 1: Appearance Mode (Light / Dark / System)
            VStack(alignment: .leading, spacing: 14) {
                Label("Color Scheme & Mode", systemImage: "circle.righthalf.filled")
                    .font(.system(size: 15, weight: .bold))

                HStack(spacing: 14) {
                    ForEach(AppearanceMode.allCases) { mode in
                        let isSelected = configManager.config.appearanceMode == mode
                        Button(action: {
                            withAnimation(.spring(response: 0.28, dampingFraction: 0.75)) {
                                configManager.setAppearanceMode(mode)
                            }
                        }) {
                            VStack(spacing: 10) {
                                Image(systemName: modeIcon(mode))
                                    .font(.system(size: 26, weight: .semibold))
                                    .foregroundColor(isSelected ? configManager.config.themePreset.accentColor : .secondary)

                                Text(mode.rawValue)
                                    .font(.system(size: 13, weight: isSelected ? .bold : .medium))
                                    .foregroundColor(isSelected ? .primary : .secondary)

                                if isSelected {
                                    HStack(spacing: 4) {
                                        Image(systemName: "checkmark")
                                            .font(.system(size: 9, weight: .bold))
                                        Text("Active")
                                            .font(.system(size: 10, weight: .bold))
                                    }
                                    .foregroundColor(configManager.config.themePreset.accentColor)
                                } else {
                                    Text("Select")
                                        .font(.system(size: 10))
                                        .foregroundColor(.secondary.opacity(0.6))
                                }
                            }
                            .frame(maxWidth: .infinity)
                            .padding(.vertical, 16)
                            .background(
                                RoundedRectangle(cornerRadius: 12, style: .continuous)
                                    .fill(isSelected ? configManager.config.themePreset.accentColor.opacity(0.12) : Color.primary.opacity(0.04))
                            )
                            .overlay(
                                RoundedRectangle(cornerRadius: 12, style: .continuous)
                                    .strokeBorder(isSelected ? configManager.config.themePreset.accentColor.opacity(0.4) : Color.primary.opacity(0.06), lineWidth: 1.5)
                            )
                        }
                        .buttonStyle(.plain)
                    }
                }
            }
            .padding(18)
            .macCard(cornerRadius: 16, tint: configManager.config.themePreset.accentColor)

            // Card 2: Theme Presets
            VStack(alignment: .leading, spacing: 14) {
                HStack {
                    Label("Accent Color Palette", systemImage: "paintpalette.fill")
                        .font(.system(size: 15, weight: .bold))
                    Spacer()
                    Text("Theme: \(configManager.config.themePreset.rawValue)")
                        .font(.system(size: 11, weight: .semibold))
                        .foregroundColor(configManager.config.themePreset.accentColor)
                }

                LazyVGrid(columns: [GridItem(.adaptive(minimum: 155, maximum: 260), spacing: 10)], spacing: 10) {
                    ForEach(ThemePreset.allCases) { preset in
                        let isSelected = configManager.config.themePreset == preset
                        Button(action: {
                            withAnimation(.spring(response: 0.28, dampingFraction: 0.75)) {
                                configManager.setThemePreset(preset)
                            }
                        }) {
                            HStack(spacing: 12) {
                                Circle()
                                    .fill(preset.accentColor)
                                    .frame(width: 18, height: 18)
                                    .overlay(Circle().strokeBorder(Color.white.opacity(0.4), lineWidth: 1))

                                VStack(alignment: .leading, spacing: 2) {
                                    Text(preset.rawValue)
                                        .font(.system(size: 13, weight: isSelected ? .bold : .medium))
                                        .foregroundColor(isSelected ? .primary : .secondary)

                                    // Category color preview mini dots
                                    HStack(spacing: 3) {
                                        Circle().fill(preset.productiveColor).frame(width: 5, height: 5)
                                        Circle().fill(preset.neutralColor).frame(width: 5, height: 5)
                                        Circle().fill(preset.distractingColor).frame(width: 5, height: 5)
                                    }
                                }

                                Spacer()

                                if isSelected {
                                    Image(systemName: "checkmark.circle.fill")
                                        .font(.system(size: 15))
                                        .foregroundColor(preset.accentColor)
                                }
                            }
                            .padding(.horizontal, 14)
                            .padding(.vertical, 12)
                            .background(
                                RoundedRectangle(cornerRadius: 10, style: .continuous)
                                    .fill(isSelected ? preset.accentColor.opacity(0.12) : Color.primary.opacity(0.04))
                            )
                            .overlay(
                                RoundedRectangle(cornerRadius: 10, style: .continuous)
                                    .strokeBorder(isSelected ? preset.accentColor.opacity(0.4) : Color.primary.opacity(0.06), lineWidth: 1.2)
                            )
                        }
                        .buttonStyle(.plain)
                    }
                }
            }
            .padding(18)
            .macCard(cornerRadius: 16, tint: configManager.config.themePreset.accentColor)

            // Card 3: Menu Bar Icon Style
            VStack(alignment: .leading, spacing: 14) {
                Label("Menu Bar Focus Symbol", systemImage: "menubar.rectangle")
                    .font(.system(size: 15, weight: .bold))

                LazyVGrid(columns: [GridItem(.adaptive(minimum: 135, maximum: 240), spacing: 8)], spacing: 8) {
                    ForEach(MenuBarIconStyle.allCases) { iconStyle in
                        let isSelected = configManager.config.menuBarIcon == iconStyle
                        Button(action: {
                            withAnimation(.spring(response: 0.28, dampingFraction: 0.75)) {
                                configManager.setMenuBarIcon(iconStyle)
                            }
                        }) {
                            HStack(spacing: 10) {
                                Image(systemName: iconStyle.systemName)
                                    .font(.system(size: 16, weight: .semibold))
                                    .foregroundColor(isSelected ? configManager.config.themePreset.accentColor : .secondary)
                                    .frame(width: 22)

                                Text(iconStyle.rawValue)
                                    .font(.system(size: 12, weight: isSelected ? .bold : .medium))
                                    .foregroundColor(isSelected ? .primary : .secondary)

                                Spacer()

                                if isSelected {
                                    Image(systemName: "checkmark")
                                        .font(.system(size: 10, weight: .bold))
                                        .foregroundColor(configManager.config.themePreset.accentColor)
                                }
                            }
                            .padding(.horizontal, 12)
                            .padding(.vertical, 10)
                            .background(
                                RoundedRectangle(cornerRadius: 8, style: .continuous)
                                    .fill(isSelected ? configManager.config.themePreset.accentColor.opacity(0.12) : Color.primary.opacity(0.04))
                            )
                            .overlay(
                                RoundedRectangle(cornerRadius: 8, style: .continuous)
                                    .strokeBorder(isSelected ? configManager.config.themePreset.accentColor.opacity(0.35) : Color.clear, lineWidth: 1)
                            )
                        }
                        .buttonStyle(.plain)
                    }
                }
            }
            .padding(18)
            .macCard(cornerRadius: 16, tint: configManager.config.themePreset.accentColor)
        }
    }

    // MARK: - Section 3: App Rules
    private var appRulesSettingsSection: some View {
        VStack(spacing: 18) {
            // Card: Add New Rule & Filter
            VStack(alignment: .leading, spacing: 14) {
                HStack {
                    Label("Application Classification Rules", systemImage: "square.grid.2x2.fill")
                        .font(.system(size: 15, weight: .bold))
                    Spacer()
                    Text("\(configManager.config.categories.count) mapped applications")
                        .font(.system(size: 11, weight: .semibold))
                        .padding(.horizontal, 8)
                        .padding(.vertical, 3)
                        .background(Capsule().fill(Color.primary.opacity(0.06)))
                        .foregroundColor(.secondary)
                }

                // Quick Add Form (Responsive)
                Group {
                    if isCompact {
                        VStack(spacing: 8) {
                            TextField("Enter application name (e.g. Xcode, Safari)...", text: $newAppName)
                                .textFieldStyle(.roundedBorder)
                                .font(.system(size: 12))

                            HStack(spacing: 8) {
                                Picker("", selection: $newAppCategory) {
                                    ForEach(AppCategory.allCases) { cat in
                                        Text(cat.displayName).tag(cat)
                                    }
                                }
                                .labelsHidden()

                                Spacer()

                                Button(action: addCategoryMapping) {
                                    HStack(spacing: 4) {
                                        Image(systemName: "plus")
                                            .font(.system(size: 10, weight: .bold))
                                        Text("Add Rule")
                                            .font(.system(size: 11, weight: .semibold))
                                    }
                                    .padding(.horizontal, 12)
                                    .padding(.vertical, 6)
                                    .background(RoundedRectangle(cornerRadius: 7, style: .continuous).fill(AppCategory.productive.color))
                                    .foregroundColor(.white)
                                }
                                .buttonStyle(.plain)
                                .disabled(newAppName.trimmingCharacters(in: .whitespaces).isEmpty)
                            }
                        }
                    } else {
                        HStack(spacing: 10) {
                            TextField("Enter application name (e.g. Xcode, Safari, Figma)...", text: $newAppName)
                                .textFieldStyle(.roundedBorder)
                                .font(.system(size: 12))

                            Picker("", selection: $newAppCategory) {
                                ForEach(AppCategory.allCases) { cat in
                                    Text(cat.displayName).tag(cat)
                                }
                            }
                            .labelsHidden()
                            .frame(width: 130)

                            Button(action: addCategoryMapping) {
                                HStack(spacing: 5) {
                                    Image(systemName: "plus")
                                        .font(.system(size: 11, weight: .bold))
                                    Text("Add Rule")
                                        .font(.system(size: 12, weight: .semibold))
                                }
                                .padding(.horizontal, 14)
                                .padding(.vertical, 6)
                                .background(RoundedRectangle(cornerRadius: 7, style: .continuous).fill(AppCategory.productive.color))
                                .foregroundColor(.white)
                            }
                            .buttonStyle(.plain)
                            .disabled(newAppName.trimmingCharacters(in: .whitespaces).isEmpty)
                        }
                    }
                }
                .padding(12)
                .background(RoundedRectangle(cornerRadius: 10, style: .continuous).fill(Color.primary.opacity(0.03)))

                // Filter search
                HStack(spacing: 8) {
                    Image(systemName: "magnifyingglass")
                        .font(.system(size: 12))
                        .foregroundColor(.secondary)
                    TextField("Filter rules by application name...", text: $searchAppQuery)
                        .font(.system(size: 12))
                        .textFieldStyle(.plain)
                    if !searchAppQuery.isEmpty {
                        Button(action: { searchAppQuery = "" }) {
                            Image(systemName: "xmark.circle.fill")
                                .font(.system(size: 12))
                                .foregroundColor(.secondary)
                        }
                        .buttonStyle(.plain)
                    }
                }
                .padding(10)
                .background(RoundedRectangle(cornerRadius: 8, style: .continuous).fill(Color.primary.opacity(0.04)))

                // Mapped Rules Table
                VStack(spacing: 4) {
                    ForEach(filteredAppKeys, id: \.self) { app in
                        let cat = configManager.config.categories[app] ?? .neutral
                        HStack(spacing: 12) {
                            Circle()
                                .fill(cat.color)
                                .frame(width: 9, height: 9)

                            Text(app)
                                .font(.system(size: 13, weight: .medium))
                                .foregroundColor(.primary)
                                .lineLimit(1)

                            Spacer()

                            Picker("", selection: Binding(
                                get: { cat },
                                set: { configManager.setCategory(for: app, category: $0) }
                            )) {
                                ForEach(AppCategory.allCases) { c in
                                    Text(c.displayName).tag(c)
                                }
                            }
                            .labelsHidden()
                            .frame(width: 125)

                            Button(role: .destructive, action: {
                                withAnimation(.spring(response: 0.25, dampingFraction: 0.75)) {
                                    configManager.removeCategory(for: app)
                                }
                            }) {
                                Image(systemName: "trash")
                                    .font(.system(size: 11))
                                    .foregroundColor(.secondary)
                                    .padding(6)
                                    .background(Circle().fill(Color.primary.opacity(0.04)))
                            }
                            .buttonStyle(.plain)
                            .help("Remove rule for \(app)")
                        }
                        .padding(.horizontal, 14)
                        .padding(.vertical, 8)
                        .background(RoundedRectangle(cornerRadius: 8, style: .continuous).fill(Color.primary.opacity(0.02)))
                    }
                }
            }
            .padding(18)
            .macCard(cornerRadius: 16, tint: configManager.config.themePreset.accentColor)
        }
    }

    // MARK: - Section 4: Data & Storage
    private var dataSettingsSection: some View {
        VStack(spacing: 18) {
            VStack(alignment: .leading, spacing: 16) {
                Label("CSV Event Logs & Export", systemImage: "externaldrive.fill")
                    .font(.system(size: 15, weight: .bold))

                VStack(spacing: 12) {
                    HStack {
                        VStack(alignment: .leading, spacing: 3) {
                            Text("Export 7-Day Activity Logs to Desktop")
                                .font(.system(size: 13, weight: .semibold))
                            Text("Exports timestamps, active applications, window titles, and focus scores to CSV.")
                                .font(.system(size: 11))
                                .foregroundColor(.secondary)
                        }

                        Spacer()

                        Button(action: exportCSVLogs) {
                            HStack(spacing: 6) {
                                if isExporting {
                                    ProgressView().scaleEffect(0.6)
                                } else {
                                    Image(systemName: "square.and.arrow.up")
                                        .font(.system(size: 12))
                                    Text("Export CSV")
                                        .font(.system(size: 12, weight: .semibold))
                                }
                            }
                            .padding(.horizontal, 16)
                            .padding(.vertical, 8)
                            .background(RoundedRectangle(cornerRadius: 8, style: .continuous).fill(configManager.config.themePreset.accentColor.opacity(0.18)))
                            .foregroundColor(configManager.config.themePreset.accentColor)
                        }
                        .buttonStyle(.plain)
                        .disabled(isExporting)
                    }
                    .padding(14)
                    .background(RoundedRectangle(cornerRadius: 10, style: .continuous).fill(Color.primary.opacity(0.03)))

                    if let message = exportStatusMessage {
                        HStack(spacing: 8) {
                            Image(systemName: "checkmark.circle.fill")
                                .foregroundColor(.green)
                            Text(message)
                                .font(.system(size: 12, weight: .medium))
                        }
                        .padding(10)
                        .frame(maxWidth: .infinity, alignment: .leading)
                        .background(RoundedRectangle(cornerRadius: 8, style: .continuous).fill(Color.green.opacity(0.1)))
                    }

                    // Storage path note
                    HStack(spacing: 8) {
                        Image(systemName: "folder.fill")
                            .foregroundColor(.secondary)
                            .font(.system(size: 12))
                        Text("Local database path: ~/.flashyeyes/activity_logs.csv")
                            .font(.system(size: 11, design: .monospaced))
                            .foregroundColor(.secondary)
                    }
                    .padding(10)
                }
            }
            .padding(18)
            .macCard(cornerRadius: 16, tint: Color.teal)
        }
    }

    // MARK: - Helpers
    private func categoryDescription(_ cat: AppCategory) -> String {
        switch cat {
        case .productive: return "Code, writing, design, research"
        case .neutral: return "System utilities, finder, mail, notes"
        case .distracting: return "Social media, streaming, games"
        }
    }

    private func modeIcon(_ mode: AppearanceMode) -> String {
        switch mode {
        case .system: return "circle.lefthalf.filled"
        case .dark: return "moon.fill"
        case .light: return "sun.max.fill"
        }
    }

    private var filteredAppKeys: [String] {
        let keys = configManager.config.categories.keys.sorted()
        let query = searchAppQuery.trimmingCharacters(in: .whitespaces).lowercased()
        if query.isEmpty { return keys }
        return keys.filter { $0.lowercased().contains(query) }
    }

    private func addCategoryMapping() {
        let name = newAppName.trimmingCharacters(in: .whitespaces)
        guard !name.isEmpty else { return }
        withAnimation {
            configManager.setCategory(for: name, category: newAppCategory)
            newAppName = ""
        }
    }

    private func exportCSVLogs() {
        isExporting = true
        DispatchQueue.global(qos: .userInitiated).async {
            let result = CSVLogger.shared.exportLogs(days: 7)
            DispatchQueue.main.async {
                isExporting = false
                switch result {
                case .success(let url):
                    exportStatusMessage = "Successfully exported to ~/Desktop/\(url.lastPathComponent)"
                case .failure(let err):
                    exportStatusMessage = "Export failed: \(err.localizedDescription)"
                }
                DispatchQueue.main.asyncAfter(deadline: .now() + 5) {
                    withAnimation { exportStatusMessage = nil }
                }
            }
        }
    }
}
