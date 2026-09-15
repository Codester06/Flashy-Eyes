import SwiftUI

// MARK: - Compact Menu Bar Settings

public struct SettingsView: View {
    @ObservedObject var configManager: ConfigManager

    @State private var newAppName: String = ""
    @State private var newAppCategory: AppCategory = .productive
    @State private var searchAppQuery: String = ""
    @State private var exportStatusMessage: String? = nil
    @State private var isExporting: Bool = false

    // Collapsible section state
    @State private var goalsExpanded: Bool = true
    @State private var trackingExpanded: Bool = false
    @State private var appearanceExpanded: Bool = false
    @State private var appsExpanded: Bool = false

    public init(configManager: ConfigManager) {
        self.configManager = configManager
    }

    public var body: some View {
        VStack(spacing: 6) {

            // ── Quick Actions Row ─────────────────────────────────────────
            HStack(spacing: 8) {
                Button(action: { FloatingTimerWindowController.shared.toggle() }) {
                    Label("Timer", systemImage: "pip.enter")
                        .font(.system(size: 11, weight: .medium))
                        .frame(maxWidth: .infinity)
                        .padding(.vertical, 6)
                        .background(RoundedRectangle(cornerRadius: 7).fill(Color.white.opacity(0.07)))
                }
                .buttonStyle(.plain)
                .help("Toggle Floating Timer")

                Button(action: exportCSVLogs) {
                    HStack(spacing: 4) {
                        if isExporting {
                            ProgressView().scaleEffect(0.55)
                        } else {
                            Image(systemName: "square.and.arrow.up")
                                .font(.system(size: 11))
                        }
                        Text(isExporting ? "Exporting…" : "Export CSV")
                            .font(.system(size: 11, weight: .medium))
                    }
                    .frame(maxWidth: .infinity)
                    .padding(.vertical, 6)
                    .background(RoundedRectangle(cornerRadius: 7).fill(Color.white.opacity(0.07)))
                }
                .buttonStyle(.plain)
                .disabled(isExporting)
            }

            if let msg = exportStatusMessage {
                HStack(spacing: 5) {
                    Image(systemName: "checkmark.circle.fill").foregroundColor(.green).font(.system(size: 10))
                    Text(msg).font(.system(size: 10)).foregroundColor(.secondary).lineLimit(1)
                }
                .padding(.horizontal, 8).padding(.vertical, 4)
                .background(RoundedRectangle(cornerRadius: 6).fill(Color.green.opacity(0.08)))
            }

            Divider().opacity(0.15)

            // ── Section: Daily Goals ──────────────────────────────────────
            SettingsSectionHeader(
                icon: "target", iconColor: AppCategory.productive.color,
                title: "Daily Focus Goals", isExpanded: $goalsExpanded
            )
            if goalsExpanded {
                VStack(spacing: 3) {
                    ForEach(AppCategory.allCases) { category in
                        let currentMinutes = configManager.config.dailyGoalMinutes[category.rawValue] ?? 0
                        HStack(spacing: 8) {
                            Circle().fill(category.color).frame(width: 7, height: 7)
                            Text(category.displayName)
                                .font(.system(size: 12, weight: .medium))
                                .frame(width: 85, alignment: .leading)
                            Spacer()
                            Text("\(currentMinutes)m")
                                .font(.system(size: 11, design: .monospaced))
                                .foregroundColor(.secondary)
                                .frame(width: 34, alignment: .trailing)
                            HStack(spacing: 2) {
                                Button(action: {
                                    configManager.setGoalMinutes(category: category, minutes: max(0, currentMinutes - 15))
                                }) {
                                    Image(systemName: "minus")
                                        .font(.system(size: 9, weight: .bold))
                                        .frame(width: 20, height: 20)
                                        .background(Circle().fill(Color.white.opacity(0.07)))
                                }
                                .buttonStyle(.plain)

                                Button(action: {
                                    configManager.setGoalMinutes(category: category, minutes: min(720, currentMinutes + 15))
                                }) {
                                    Image(systemName: "plus")
                                        .font(.system(size: 9, weight: .bold))
                                        .frame(width: 20, height: 20)
                                        .background(Circle().fill(Color.white.opacity(0.07)))
                                }
                                .buttonStyle(.plain)
                            }
                        }
                        .padding(.horizontal, 10)
                        .padding(.vertical, 5)
                        .background(RoundedRectangle(cornerRadius: 7).fill(Color.white.opacity(0.03)))
                    }
                }
                .transition(.opacity.combined(with: .move(edge: .top)))
            }

            Divider().opacity(0.15)

            // ── Section: Tracking ─────────────────────────────────────────
            SettingsSectionHeader(
                icon: "waveform.badge.magnifyingglass", iconColor: .blue,
                title: "Tracking & Idle", isExpanded: $trackingExpanded
            )
            if trackingExpanded {
                VStack(spacing: 3) {
                    // Idle Threshold
                    VStack(alignment: .leading, spacing: 4) {
                        HStack {
                            Text("Idle Timeout")
                                .font(.system(size: 12, weight: .medium))
                            Spacer()
                            Text("\(Int(configManager.config.idleThresholdSeconds))s")
                                .font(.system(size: 11, design: .monospaced))
                                .foregroundColor(configManager.config.themePreset.accentColor)
                                .padding(.horizontal, 6).padding(.vertical, 2)
                                .background(Capsule().fill(configManager.config.themePreset.accentColor.opacity(0.12)))
                        }
                        Slider(
                            value: Binding(
                                get: { configManager.config.idleThresholdSeconds },
                                set: { configManager.setIdleThreshold(seconds: $0) }
                            ),
                            in: 30...600, step: 15
                        )
                        .accentColor(configManager.config.themePreset.accentColor)
                    }
                    .padding(.horizontal, 10).padding(.vertical, 7)
                    .background(RoundedRectangle(cornerRadius: 7).fill(Color.white.opacity(0.03)))

                    // Launch at Login
                    CompactToggleRow(
                        title: "Launch at Login",
                        subtitle: "Start in menu bar on macOS boot",
                        isOn: Binding(
                            get: { configManager.config.launchAtLogin },
                            set: { configManager.setLaunchAtLogin(enabled: $0) }
                        )
                    )

                    // Window Title Tracking
                    CompactToggleRow(
                        title: "Track Window Titles",
                        subtitle: "Requires Accessibility permission",
                        isOn: Binding(
                            get: { configManager.config.windowTitleTrackingEnabled },
                            set: { configManager.setWindowTitleTracking(enabled: $0) }
                        )
                    )
                }
                .transition(.opacity.combined(with: .move(edge: .top)))
            }

            Divider().opacity(0.15)

            // ── Section: Appearance ───────────────────────────────────────
            SettingsSectionHeader(
                icon: "paintpalette.fill", iconColor: configManager.config.themePreset.accentColor,
                title: "Appearance", isExpanded: $appearanceExpanded
            )
            if appearanceExpanded {
                VStack(spacing: 6) {
                    // Appearance mode pills
                    HStack(spacing: 0) {
                        ForEach(AppearanceMode.allCases) { mode in
                            let isSel = configManager.config.appearanceMode == mode
                            Button(action: {
                                withAnimation(.spring(response: 0.2, dampingFraction: 0.8)) {
                                    configManager.setAppearanceMode(mode)
                                }
                            }) {
                                HStack(spacing: 4) {
                                    Image(systemName: modeIcon(mode)).font(.system(size: 10))
                                    Text(mode.rawValue).font(.system(size: 11, weight: isSel ? .bold : .medium))
                                }
                                .frame(maxWidth: .infinity)
                                .padding(.vertical, 5)
                                .background(isSel ? Color.white.opacity(0.14) : Color.clear)
                                .foregroundColor(isSel ? .primary : .secondary)
                            }
                            .buttonStyle(.plain)
                        }
                    }
                    .background(RoundedRectangle(cornerRadius: 7).fill(Color.white.opacity(0.05)))
                    .clipShape(RoundedRectangle(cornerRadius: 7))

                    // Theme palette — compact 2-column grid
                    LazyVGrid(columns: [GridItem(.flexible()), GridItem(.flexible())], spacing: 4) {
                        ForEach(ThemePreset.allCases) { preset in
                            let isSel = configManager.config.themePreset == preset
                            Button(action: {
                                withAnimation(.spring(response: 0.2, dampingFraction: 0.8)) {
                                    configManager.setThemePreset(preset)
                                }
                            }) {
                                HStack(spacing: 6) {
                                    Circle().fill(preset.accentColor).frame(width: 9, height: 9)
                                    Text(preset.rawValue)
                                        .font(.system(size: 11, weight: isSel ? .bold : .medium))
                                        .lineLimit(1)
                                    Spacer()
                                    if isSel {
                                        Image(systemName: "checkmark")
                                            .font(.system(size: 8, weight: .bold))
                                            .foregroundColor(preset.accentColor)
                                    }
                                }
                                .padding(.horizontal, 8).padding(.vertical, 5)
                                .background(
                                    RoundedRectangle(cornerRadius: 7)
                                        .fill(isSel ? preset.accentColor.opacity(0.14) : Color.white.opacity(0.04))
                                )
                                .overlay(
                                    RoundedRectangle(cornerRadius: 7)
                                        .strokeBorder(isSel ? preset.accentColor.opacity(0.35) : Color.clear, lineWidth: 1)
                                )
                            }
                            .buttonStyle(.plain)
                        }
                    }

                    // Menu bar icon grid — compact 2-column
                    Text("Menu Bar Icon")
                        .font(.system(size: 10, weight: .semibold))
                        .foregroundColor(.secondary)
                        .frame(maxWidth: .infinity, alignment: .leading)

                    LazyVGrid(columns: [GridItem(.flexible()), GridItem(.flexible())], spacing: 4) {
                        ForEach(MenuBarIconStyle.allCases) { iconStyle in
                            let isSel = configManager.config.menuBarIcon == iconStyle
                            Button(action: {
                                withAnimation(.spring(response: 0.2, dampingFraction: 0.8)) {
                                    configManager.setMenuBarIcon(iconStyle)
                                }
                            }) {
                                HStack(spacing: 6) {
                                    Image(systemName: iconStyle.systemName)
                                        .font(.system(size: 12, weight: .semibold))
                                        .foregroundColor(isSel ? configManager.config.themePreset.accentColor : .secondary)
                                        .frame(width: 16)
                                    Text(iconStyle.rawValue)
                                        .font(.system(size: 11, weight: isSel ? .bold : .medium))
                                        .lineLimit(1)
                                    Spacer()
                                    if isSel {
                                        Image(systemName: "checkmark")
                                            .font(.system(size: 8, weight: .bold))
                                            .foregroundColor(configManager.config.themePreset.accentColor)
                                    }
                                }
                                .padding(.horizontal, 8).padding(.vertical, 5)
                                .background(
                                    RoundedRectangle(cornerRadius: 7)
                                        .fill(isSel ? configManager.config.themePreset.accentColor.opacity(0.14) : Color.white.opacity(0.04))
                                )
                                .overlay(
                                    RoundedRectangle(cornerRadius: 7)
                                        .strokeBorder(isSel ? configManager.config.themePreset.accentColor.opacity(0.35) : Color.clear, lineWidth: 1)
                                )
                            }
                            .buttonStyle(.plain)
                        }
                    }
                }
                .transition(.opacity.combined(with: .move(edge: .top)))
            }

            Divider().opacity(0.15)

            // ── Section: App Rules ────────────────────────────────────────
            SettingsSectionHeader(
                icon: "square.grid.2x2.fill", iconColor: .orange,
                title: "App Rules", isExpanded: $appsExpanded
            )
            if appsExpanded {
                VStack(spacing: 5) {
                    // Quick add
                    HStack(spacing: 6) {
                        TextField("App name…", text: $newAppName)
                            .textFieldStyle(.roundedBorder)
                            .font(.system(size: 11))

                        Picker("", selection: $newAppCategory) {
                            ForEach(AppCategory.allCases) { cat in
                                Text(cat.displayName).tag(cat)
                            }
                        }
                        .labelsHidden()
                        .frame(width: 90)

                        Button(action: addCategoryMapping) {
                            Image(systemName: "plus")
                                .font(.system(size: 11, weight: .bold))
                                .frame(width: 26, height: 26)
                                .background(Circle().fill(AppCategory.productive.color))
                                .foregroundColor(.white)
                        }
                        .buttonStyle(.plain)
                        .disabled(newAppName.trimmingCharacters(in: .whitespaces).isEmpty)
                    }

                    // Search
                    HStack(spacing: 5) {
                        Image(systemName: "magnifyingglass").font(.system(size: 10)).foregroundColor(.secondary)
                        TextField("Filter rules…", text: $searchAppQuery).font(.system(size: 11)).textFieldStyle(.plain)
                        if !searchAppQuery.isEmpty {
                            Button(action: { searchAppQuery = "" }) {
                                Image(systemName: "xmark.circle.fill").font(.system(size: 10)).foregroundColor(.secondary)
                            }.buttonStyle(.plain)
                        }
                    }
                    .padding(6)
                    .background(RoundedRectangle(cornerRadius: 6).fill(Color.white.opacity(0.04)))

                    // Rules list
                    VStack(spacing: 2) {
                        ForEach(filteredAppKeys, id: \.self) { app in
                            let cat = configManager.config.categories[app] ?? .neutral
                            HStack(spacing: 6) {
                                Circle().fill(cat.color).frame(width: 7, height: 7)
                                Text(app)
                                    .font(.system(size: 11, weight: .medium))
                                    .lineLimit(1)
                                Spacer()
                                Picker("", selection: Binding(
                                    get: { cat },
                                    set: { configManager.setCategory(for: app, category: $0) }
                                )) {
                                    ForEach(AppCategory.allCases) { c in Text(c.displayName).tag(c) }
                                }
                                .labelsHidden()
                                .frame(width: 95)

                                Button(role: .destructive, action: {
                                    withAnimation { configManager.removeCategory(for: app) }
                                }) {
                                    Image(systemName: "trash")
                                        .font(.system(size: 10))
                                        .foregroundColor(.secondary)
                                }
                                .buttonStyle(.plain)
                            }
                            .padding(.horizontal, 8).padding(.vertical, 4)
                            .background(RoundedRectangle(cornerRadius: 6).fill(Color.white.opacity(0.02)))
                        }
                    }
                }
                .transition(.opacity.combined(with: .move(edge: .top)))
            }

        }
        .animation(.spring(response: 0.25, dampingFraction: 0.8), value: goalsExpanded)
        .animation(.spring(response: 0.25, dampingFraction: 0.8), value: trackingExpanded)
        .animation(.spring(response: 0.25, dampingFraction: 0.8), value: appearanceExpanded)
        .animation(.spring(response: 0.25, dampingFraction: 0.8), value: appsExpanded)
    }

    // MARK: - Helpers

    private func modeIcon(_ mode: AppearanceMode) -> String {
        switch mode {
        case .system: return "circle.lefthalf.filled"
        case .dark:   return "moon.fill"
        case .light:  return "sun.max.fill"
        }
    }

    private var filteredAppKeys: [String] {
        let keys = configManager.config.categories.keys.sorted()
        let q = searchAppQuery.trimmingCharacters(in: .whitespaces).lowercased()
        return q.isEmpty ? keys : keys.filter { $0.lowercased().contains(q) }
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
                    exportStatusMessage = "Saved to ~/Desktop/\(url.lastPathComponent)"
                case .failure(let err):
                    exportStatusMessage = "Failed: \(err.localizedDescription)"
                }
                DispatchQueue.main.asyncAfter(deadline: .now() + 4) {
                    withAnimation { exportStatusMessage = nil }
                }
            }
        }
    }
}

// MARK: - Reusable Components

/// Tappable section header with chevron toggle
private struct SettingsSectionHeader: View {
    let icon: String
    let iconColor: Color
    let title: String
    @Binding var isExpanded: Bool

    var body: some View {
        Button(action: {
            withAnimation(.spring(response: 0.25, dampingFraction: 0.8)) { isExpanded.toggle() }
        }) {
            HStack(spacing: 7) {
                Image(systemName: icon)
                    .font(.system(size: 11, weight: .semibold))
                    .foregroundColor(iconColor)
                    .frame(width: 16)
                Text(title)
                    .font(.system(size: 12, weight: .semibold))
                    .foregroundColor(.primary)
                Spacer()
                Image(systemName: isExpanded ? "chevron.up" : "chevron.down")
                    .font(.system(size: 9, weight: .semibold))
                    .foregroundColor(.secondary)
            }
            .padding(.horizontal, 4)
            .padding(.vertical, 2)
            .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
    }
}

/// Single compact toggle row
private struct CompactToggleRow: View {
    let title: String
    let subtitle: String
    @Binding var isOn: Bool

    var body: some View {
        Toggle(isOn: $isOn) {
            VStack(alignment: .leading, spacing: 1) {
                Text(title).font(.system(size: 12, weight: .medium))
                Text(subtitle).font(.system(size: 10)).foregroundColor(.secondary)
            }
        }
        .padding(.horizontal, 10).padding(.vertical, 6)
        .background(RoundedRectangle(cornerRadius: 7).fill(Color.white.opacity(0.03)))
    }
}
