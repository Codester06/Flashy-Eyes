import SwiftUI

public enum MainTab: String, CaseIterable, Identifiable {
    case today = "Today"
    case velocity = "Velocity"
    case insights = "Insights"
    case settings = "Settings"

    public var id: String { rawValue }

    public var icon: String {
        switch self {
        case .today: return "calendar"
        case .velocity: return "chart.xyaxis.line"
        case .insights: return "sparkles"
        case .settings: return "gearshape"
        }
    }
}

public struct ContentView: View {
    @ObservedObject var configManager = ConfigManager.shared
    @ObservedObject var tracker = ActivityTracker.shared

    @State private var selectedTab: MainTab = .today
    @Namespace private var tabNamespace
    @State private var todaySummaries: [CategorySummary] = []
    @State private var todayFocusScore: Double = 100
    @State private var currentStreak: Int = 0
    @State private var hourlyVelocity: [HourlyVelocityPoint] = []

    @State private var weekDailyTotals: [DailyStackedSummary] = []
    @State private var weekTopApps: [AppUsageSummary] = []
    @State private var weekOverWeekChange: Double = 0
    @State private var weeklyGrowth: WeeklyGrowthComparison = WeeklyGrowthComparison()

    @State private var heatmapCells: [HeatmapCell] = []
    @State private var trendPoints: [TrendPoint] = []
    @State private var bestDay: String = "No data"
    @State private var mostDistractingApp: String = "None"

    public init() {}

    private var productiveMinutes: Double {
        todaySummaries.first(where: { $0.category == .productive })?.minutes ?? 0
    }

    private var distractingMinutes: Double {
        todaySummaries.first(where: { $0.category == .distracting })?.minutes ?? 0
    }

    public var body: some View {
        ZStack {
            VisualEffectView(material: .hudWindow, blendingMode: .behindWindow)
                .ignoresSafeArea()

            VStack(alignment: .leading, spacing: 14) {
                // Header Bar: Brand, Window Expand, Refresh, Quit
                headerBar

                // Live Active Tracking Strip (isolated from 1-sec ticks)
                LiveTrackingStripView()

                // Top KPI Summary Strip
                kpiSummaryStrip

                // Goal Warning Banner (isolated)
                GoalWarningSection()

                // Apple-style Segmented Navigation Bar
                segmentedNavBar

                // Scrollable Tab Content
                ScrollView(.vertical, showsIndicators: true) {
                    VStack(alignment: .leading, spacing: 16) {
                        switch selectedTab {
                        case .today:
                            TodayView(
                                summaries: todaySummaries,
                                focusScore: todayFocusScore,
                                streak: currentStreak,
                                hourlyVelocity: hourlyVelocity
                            )
                        case .velocity:
                            WeekView(
                                hourlyVelocity: hourlyVelocity,
                                dailyTotals: weekDailyTotals,
                                topApps: weekTopApps,
                                weekOverWeekChange: weekOverWeekChange,
                                weeklyGrowth: weeklyGrowth
                            )
                        case .insights:
                            InsightsView(
                                heatmapCells: heatmapCells,
                                trendPoints: trendPoints,
                                bestDay: bestDay,
                                mostDistractingApp: mostDistractingApp
                            )
                        case .settings:
                            SettingsView(configManager: configManager)
                        }
                    }
                    .padding(.horizontal, 2)
                    .padding(.bottom, 8)
                }
            }
            .padding(16)
        }
        .frame(width: 380, height: 540)
        .preferredColorScheme(configManager.config.appearanceMode.colorScheme)
        .onAppear {
            refreshData()
        }
        .onReceive(NotificationCenter.default.publisher(for: .dailyMetricsDidReset)) { _ in
            refreshData()
        }
        .onReceive(Timer.publish(every: 30, on: .main, in: .common).autoconnect()) { _ in
            refreshData()
        }
    }

    // MARK: - Header Bar (Apple Control Center Aesthetic)
    private var headerBar: some View {
        HStack(spacing: 8) {
            HStack(spacing: 8) {
                if let iconPath = Bundle.main.path(forResource: "AppIcon", ofType: "png") ?? Bundle.main.path(forResource: "dart", ofType: "png"),
                   let img = NSImage(contentsOfFile: iconPath) {
                    Image(nsImage: img)
                        .resizable()
                        .scaledToFit()
                        .frame(width: 22, height: 22)
                        .clipShape(RoundedRectangle(cornerRadius: 5.5, style: .continuous))
                } else {
                    Image(systemName: configManager.config.menuBarIcon.systemName)
                        .foregroundColor(configManager.config.themePreset.accentColor)
                        .font(.system(size: 16, weight: .bold))
                }

                Text("Flashy Eyes")
                    .font(.system(size: 15, weight: .bold, design: .rounded))

                // Live Tracking State Badge
                HStack(spacing: 4) {
                    Circle()
                        .fill(tracker.isIdle ? Color.orange : (tracker.isTracking ? Color.green : Color.secondary))
                        .frame(width: 6, height: 6)
                    Text(tracker.isIdle ? "Idle" : "Active")
                        .font(.system(size: 10, weight: .semibold))
                        .foregroundColor(tracker.isIdle ? .orange : .green)
                }
                .padding(.horizontal, 6)
                .padding(.vertical, 2.5)
                .background(Capsule().fill(tracker.isIdle ? Color.orange.opacity(0.12) : Color.green.opacity(0.12)))
            }

            Spacer()

            // Quick Actions Cluster
            HStack(spacing: 5) {
                // Floating Timer Window Toggle
                InteractiveIconButton(
                    icon: "pip.enter",
                    tooltip: "Toggle Floating Timer HUD",
                    hoverColor: .orange
                ) {
                    FloatingTimerWindowController.shared.toggle()
                }

                // Open Full Desktop Dashboard Window
                InteractiveIconButton(
                    icon: "arrow.up.left.and.arrow.down.right",
                    tooltip: "Open Full Desktop Dashboard",
                    hoverColor: configManager.config.themePreset.accentColor
                ) {
                    WindowManager.shared.showDashboard()
                }

                // Refresh Activity Data
                InteractiveIconButton(
                    icon: "arrow.clockwise",
                    tooltip: "Reload activity data",
                    rotationOnTap: true
                ) {
                    refreshData()
                }

                // Quit Flashy Eyes
                InteractiveIconButton(
                    icon: "xmark.circle.fill",
                    tooltip: "Quit Flashy Eyes",
                    hoverColor: AppCategory.distracting.color
                ) {
                    ActivityTracker.shared.flushCurrentSegment()
                    NSApplication.shared.terminate(nil)
                }
            }
        }
    }

    // MARK: - Top KPI Summary Deck (3-Chip Balanced Architecture)
    private var kpiSummaryStrip: some View {
        HStack(spacing: 8) {
            // Chip 1: Focus Score Mini Gauge
            HStack(spacing: 8) {
                FocusMiniRing(score: todayFocusScore, size: 30)
                VStack(alignment: .leading, spacing: 1) {
                    Text("Focus")
                        .font(.system(size: 9, weight: .semibold))
                        .foregroundColor(.secondary)
                    Text("\(Int(todayFocusScore))%")
                        .font(.system(size: 13, weight: .bold, design: .rounded))
                        .monospacedDigit()
                        .foregroundColor(todayFocusScore >= 70 ? AppCategory.productive.color : AppCategory.distracting.color)
                }
            }
            .frame(maxWidth: .infinity, alignment: .leading)
            .padding(.horizontal, 10)
            .padding(.vertical, 8)
            .background(RoundedRectangle(cornerRadius: 10).fill(Color.primary.opacity(0.04)))

            // Chip 2: Productive vs Distracting Split
            HStack(spacing: 8) {
                VStack(alignment: .leading, spacing: 3) {
                    HStack(spacing: 4) {
                        Circle().fill(AppCategory.productive.color).frame(width: 5.5, height: 5.5)
                        Text(formatDuration(productiveMinutes))
                            .font(.system(size: 11, weight: .bold))
                            .monospacedDigit()
                    }
                    HStack(spacing: 4) {
                        Circle().fill(AppCategory.distracting.color).frame(width: 5.5, height: 5.5)
                        Text(formatDuration(distractingMinutes))
                            .font(.system(size: 10, weight: .medium))
                            .monospacedDigit()
                            .foregroundColor(.secondary)
                    }
                }
            }
            .frame(maxWidth: .infinity, alignment: .leading)
            .padding(.horizontal, 10)
            .padding(.vertical, 8)
            .background(RoundedRectangle(cornerRadius: 10).fill(Color.primary.opacity(0.04)))

            // Chip 3: Consecutive Daily Streak
            HStack(spacing: 7) {
                ZStack {
                    Circle()
                        .fill(Color.orange.opacity(0.14))
                        .frame(width: 26, height: 26)
                    Image(systemName: "flame.fill")
                        .foregroundColor(.orange)
                        .font(.system(size: 12))
                }
                VStack(alignment: .leading, spacing: 1) {
                    Text("Streak")
                        .font(.system(size: 9, weight: .semibold))
                        .foregroundColor(.secondary)
                    Text("\(currentStreak)d")
                        .font(.system(size: 13, weight: .bold, design: .rounded))
                        .monospacedDigit()
                        .foregroundColor(.orange)
                }
            }
            .frame(maxWidth: .infinity, alignment: .leading)
            .padding(.horizontal, 10)
            .padding(.vertical, 8)
            .background(RoundedRectangle(cornerRadius: 10).fill(Color.primary.opacity(0.04)))
        }
        .padding(6)
        .macCard(cornerRadius: 12)
    }

    // MARK: - Apple-Style Segmented Nav Bar
    private var segmentedNavBar: some View {
        HStack(spacing: 2) {
            ForEach(MainTab.allCases) { tab in
                let isSelected = selectedTab == tab
                Button(action: {
                    withAnimation(AdaptiveSyncEngine.shared.snappySpring) {
                        selectedTab = tab
                        refreshData()
                    }
                }) {
                    HStack(spacing: 5) {
                        Image(systemName: tab.icon)
                            .font(.system(size: 11, weight: isSelected ? .bold : .semibold))
                        Text(tab.rawValue)
                            .font(.system(size: 11.5, weight: isSelected ? .bold : .medium))
                    }
                    .frame(maxWidth: .infinity)
                    .padding(.vertical, 6)
                    .background(
                        ZStack {
                            if isSelected {
                                RoundedRectangle(cornerRadius: 8, style: .continuous)
                                    .fill(Color.primary.opacity(0.12))
                                    .matchedGeometryEffect(id: "activeTabIndicator", in: tabNamespace)
                                    .overlay(
                                        RoundedRectangle(cornerRadius: 8, style: .continuous)
                                            .strokeBorder(Color.primary.opacity(0.10), lineWidth: 0.5)
                                    )
                            }
                        }
                    )
                    .foregroundColor(isSelected ? .primary : .secondary)
                }
                .buttonStyle(.plain)
            }
        }
        .padding(3)
        .liquidGlassCard(cornerRadius: 10, elevation: 0.4)
    }

    private func formatDuration(_ mins: Double) -> String {
        let total = Int(mins)
        let hrs = total / 60
        let m = total % 60
        if hrs > 0 {
            return "\(hrs)h \(m)m"
        } else {
            return "\(m)m"
        }
    }

    // MARK: - Data Refresh (Fast In-Memory)
    private func refreshData() {
        let events = CSVLogger.shared.readEvents(for: Date())
        todaySummaries = FocusScoreCalculator.computeCategorySummaries(events: events)
        todayFocusScore = FocusScoreCalculator.computeScore(from: events)
        currentStreak = FocusScoreCalculator.computeStreak()
        hourlyVelocity = FocusScoreCalculator.computeHourlyVelocity(for: Date())

        weekDailyTotals = FocusScoreCalculator.computeWeekStackedTotals()
        weekTopApps = FocusScoreCalculator.computeTopApps(days: 7)
        weekOverWeekChange = FocusScoreCalculator.computeWeekOverWeekChange()
        weeklyGrowth = FocusScoreCalculator.computeWeeklyGrowthComparison()

        heatmapCells = FocusScoreCalculator.computeHeatmap(days: 7)
        trendPoints = FocusScoreCalculator.compute30DayTrend()
        let callouts = FocusScoreCalculator.computeInsightsCallouts()
        bestDay = callouts.bestDay
        mostDistractingApp = callouts.mostDistracting
    }
}

// MARK: - Isolated Subviews for 1-Second Timer Ticks

private struct LiveTrackingStripView: View {
    @ObservedObject var tracker = ActivityTracker.shared
    @State private var isExpanded: Bool = false

    private func formatElapsed(_ secs: TimeInterval) -> String {
        let total = Int(secs)
        let hrs = total / 3600
        let mins = (total % 3600) / 60
        let s = total % 60
        if hrs > 0 {
            return String(format: "%02d:%02d:%02d", hrs, mins, s)
        } else {
            return String(format: "%02d:%02d", mins, s)
        }
    }

    private var otherApps: [(key: String, value: TimeInterval)] {
        tracker.appSessionSeconds
            .filter { $0.key != tracker.currentApp }
            .sorted { $0.value > $1.value }
    }

    var body: some View {
        VStack(spacing: 5) {
            // Main Active App Row
            HStack(spacing: 8) {
                PulsingStatusDot(
                    isActive: tracker.isTracking && !tracker.isIdle,
                    categoryColor: tracker.currentCategory.color
                )

                VStack(alignment: .leading, spacing: 1) {
                    HStack(spacing: 5) {
                        Text(tracker.isIdle ? "System Idle" : tracker.currentApp)
                            .font(.system(size: 13, weight: .bold))
                            .lineLimit(1)

                        if !tracker.isIdle {
                            Text("• \(tracker.currentCategory.displayName)")
                                .font(.system(size: 10, weight: .semibold))
                                .foregroundColor(tracker.currentCategory.color)
                        }
                    }

                    if !tracker.currentWindowTitle.isEmpty && !tracker.isIdle {
                        Text(tracker.currentWindowTitle)
                            .font(.system(size: 10))
                            .foregroundColor(.secondary)
                            .lineLimit(1)
                    }
                }

                Spacer(minLength: 4)

                // Current App Live Elapsed Timer
                HStack(spacing: 4) {
                    Image(systemName: "play.fill")
                        .font(.system(size: 7))
                        .foregroundColor(tracker.currentCategory.color)
                    Text(formatElapsed(tracker.currentSegmentElapsed))
                        .font(.system(size: 12, weight: .bold, design: .monospaced))
                        .foregroundColor(tracker.currentCategory.color)
                        .monospacedDigit()
                }

                // If other apps exist, provide dropdown toggle to see background paused timers
                if !otherApps.isEmpty {
                    Button(action: {
                        withAnimation(.spring(response: 0.28, dampingFraction: 0.76)) {
                            isExpanded.toggle()
                        }
                    }) {
                        HStack(spacing: 2) {
                            Text("+\(otherApps.count)")
                                .font(.system(size: 10, weight: .bold))
                            Image(systemName: isExpanded ? "chevron.up" : "chevron.down")
                                .font(.system(size: 8, weight: .bold))
                        }
                        .foregroundColor(.secondary)
                        .padding(.horizontal, 5)
                        .padding(.vertical, 2)
                        .background(Capsule().fill(Color.primary.opacity(0.06)))
                    }
                    .buttonStyle(.plain)
                    .help(isExpanded ? "Hide other app timers" : "View paused background timers for other apps")
                }
            }
            .padding(.horizontal, 10)
            .padding(.vertical, 7)

            // Background Paused Apps Timers (Auto-pause/resume visualizer)
            if isExpanded && !otherApps.isEmpty {
                VStack(spacing: 3) {
                    Divider().opacity(0.4)
                    ForEach(otherApps, id: \.key) { entry in
                        let cat = ConfigManager.shared.config.category(for: entry.key)
                        HStack(spacing: 6) {
                            Circle()
                                .fill(Color.secondary.opacity(0.35))
                                .frame(width: 5, height: 5)
                            Text(entry.key)
                                .font(.system(size: 11, weight: .medium))
                                .foregroundColor(.secondary)
                                .lineLimit(1)

                            Spacer()

                            Text(cat.displayName)
                                .font(.system(size: 9))
                                .foregroundColor(cat.color.opacity(0.85))
                                .padding(.horizontal, 4)
                                .padding(.vertical, 1)
                                .background(Capsule().fill(cat.color.opacity(0.08)))

                            Text(formatElapsed(entry.value))
                                .font(.system(size: 11, weight: .medium, design: .monospaced))
                                .foregroundColor(.secondary)
                                .monospacedDigit()

                            Image(systemName: "pause.fill")
                                .font(.system(size: 7))
                                .foregroundColor(Color.secondary.opacity(0.4))
                        }
                        .padding(.horizontal, 6)
                        .padding(.vertical, 2)
                    }
                }
                .padding(.horizontal, 6)
                .padding(.bottom, 4)
            }
        }
        .liquidGlassCard(cornerRadius: 12, accentColor: tracker.currentCategory.color, elevation: 0.6)
    }
}

private struct GoalWarningSection: View {
    @ObservedObject var tracker = ActivityTracker.shared

    var body: some View {
        if let warning = tracker.activeGoalWarning {
            HStack(spacing: 8) {
                Image(systemName: "exclamationmark.triangle.fill")
                    .foregroundColor(warning.category.color)
                    .font(.system(size: 13, weight: .bold))

                Text(warning.message)
                    .font(.system(size: 12, weight: .medium))
                    .lineLimit(2)

                Spacer()

                Button(action: {
                    withAnimation(AdaptiveSyncEngine.shared.snappySpring) {
                        tracker.dismissGoalWarning()
                    }
                }) {
                    Image(systemName: "xmark")
                        .font(.system(size: 10, weight: .bold))
                        .foregroundColor(.secondary)
                }
                .buttonStyle(.plain)
            }
            .padding(.horizontal, 12)
            .padding(.vertical, 9)
            .liquidGlassCard(cornerRadius: 10, accentColor: warning.category.color, elevation: 0.8)
            .transition(.move(edge: .top).combined(with: .opacity))
        }
    }
}

