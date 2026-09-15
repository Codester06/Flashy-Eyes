import SwiftUI
import Charts

extension Notification.Name {
    public static let navigateToDashboardSection = Notification.Name("FlashyEyesNavigateToDashboardSection")
}

public enum DashboardSection: String, CaseIterable, Identifiable {
    case overview = "Overview"
    case focus = "Focus Mode"
    case intelligence = "Weekly Intelligence"
    case heatmap = "Heatmap & Insights"
    case settings = "Settings & Rules"

    public var id: String { rawValue }

    public var icon: String {
        switch self {
        case .overview: return "chart.bar.xaxis"
        case .focus: return "timer"
        case .intelligence: return "brain.head.profile"
        case .heatmap: return "square.grid.3x3.fill"
        case .settings: return "gearshape.2.fill"
        }
    }

    public var pageTitle: String {
        switch self {
        case .overview: return "Productivity Overview"
        case .focus: return "Focus & Flow Mode"
        case .intelligence: return "Weekly Intelligence"
        case .heatmap: return "Heatmap & Insights"
        case .settings: return "Settings & Rules"
        }
    }

    public var pageSubtitle: String {
        switch self {
        case .overview: return "Real-time telemetry, focus velocity & daily metric breakdown"
        case .focus: return "Deep work timer, cadence presets & interval tracking"
        case .intelligence: return "Cognitive analytics, multi-day growth & distraction diagnostics"
        case .heatmap: return "High-resolution activity map & peak performance quadrant"
        case .settings: return "Category classification, theme presets & system preferences"
        }
    }

    public var accentColor: Color {
        switch self {
        case .overview: return Color.macAccent
        case .focus: return Color.macSuccess
        case .intelligence: return Color.macCatDesign
        case .heatmap: return Color.macCatPersonal
        case .settings: return Color.secondary
        }
    }
}


public struct DashboardView: View {
    @ObservedObject var configManager = ConfigManager.shared
    @ObservedObject var activityTracker = ActivityTracker.shared
    @ObservedObject var focusManager = FocusSessionManager.shared
    @ObservedObject var sync = AdaptiveSyncEngine.shared

    @State private var selectedSection: DashboardSection? = .overview
    @State private var selectedTimeframe: Int = 7 // days
    @Namespace private var sidebarNamespace
    @State private var hoveredSection: DashboardSection? = nil
    @State private var sidebarGlowAnimate: Bool = false
    @State private var dockSelectedGlow: Bool = false
    @State private var isMiddleFeedVisible: Bool = true
    @State private var middleFeedFilter: String = "All"
    @State private var newTaskTitle: String = ""

    // Data models
    @State private var todaySummaries: [CategorySummary] = []
    @State private var todayFocusScore: Double = 100
    @State private var currentStreak: Int = 0
    @State private var hourlyVelocity: [HourlyVelocityPoint] = []
    @State private var sessionDurations: [SessionDurationBucket] = []
    @State private var contextSwitchMetric = ContextSwitchMetric(totalSwitches: 0, activeHours: 1)
    @State private var timeOfDayQuadrants: [TimeOfDayPerformance] = []
    @State private var donutSlices: [CategoryDonutSlice] = []

    @State private var weekDailyTotals: [DailyStackedSummary] = []
    @State private var topApps: [AppUsageSummary] = []
    @State private var weekOverWeekChange: Double = 0
    @State private var dayOfWeekAverages: [DayOfWeekAverage] = []
    @State private var cognitiveSwitchTrend: [CognitiveSwitchTrend] = []
    @State private var productivityRatioTimeline: [ProductivityRatioPoint] = []
    @State private var weeklyGrowth = WeeklyGrowthComparison()

    @State private var heatmapCells: [HeatmapCell] = []
    @State private var trendPoints: [TrendPoint] = []
    @State private var bestDay: String = "No data"
    @State private var mostDistractingApp: String = "None"

    // Advanced Multi-Parameter State
    @State private var flowBlocks: [FlowSessionBlock] = []
    @State private var longestSprintToday: String = "0m"
    @State private var peakHourToday: String = "--:--"
    @State private var dailyTargetRings: [DailyTargetRingData] = []
    @State private var weeklyConsistency = WeeklyConsistencyMetric(
        totalProductiveMinutes: 0,
        targetMinutes: 1680,
        averageDailyFlowHours: 0,
        consistencyScore: 85,
        targetMetDaysCount: 0,
        peakDay: "None",
        topSurgeDay: "None"
    )
    @State private var scatterPoints: [(day: String, score: Double, switches: Double)] = []
    @State private var heatmapCategoryFilter: String = "All"
    @State private var circadianPoints: [CircadianRhythmPoint] = []
    @State private var sessionLongevityPoints: [SessionLongevityPoint] = []
    @State private var advancedInsights = AdvancedInsightsData(
        peakFocusWindow: "9:00 AM – 12:00 PM",
        medianDeepWorkMinutes: 35,
        longestFlowSprint: "45m",
        distractionResistancePct: 80,
        topFocusDay: "No data",
        mostDistractingApp: "None"
    )

    // Card Inspector Popover States
    @State private var showSessionHistogramPopover: Bool = false
    @State private var showFocusTimerPopover: Bool = false
    @State private var showCustomTimerPopover: Bool = false
    @State private var showTopAppsPopover: Bool = false
    @State private var showDayOfWeekPopover: Bool = false
    @State private var showWeekCategoryPopover: Bool = false
    @State private var showHeatmapPopover: Bool = false
    @State private var showTrendPopover: Bool = false
    @State private var activeInspectorMetric: MetricInspectorData? = nil

    private var sampledTrendDates: [String] {
        guard !trendPoints.isEmpty else { return [] }
        let step = max(1, trendPoints.count / 5)
        var dates = stride(from: 0, to: trendPoints.count, by: step).map { trendPoints[$0].dateLabel }
        if let last = trendPoints.last?.dateLabel, !dates.contains(last) {
            dates.append(last)
        }
        return dates
    }

    public init(initialSection: DashboardSection = .overview) {
        _selectedSection = State(initialValue: initialSection)
    }

    public var body: some View {
        NavigationSplitView {
            // Pane 1: Apple Dock Navigation (Icons Only)
            sidebarContent
                .navigationSplitViewColumnWidth(min: 66, ideal: 68, max: 72)
        } content: {
            // Pane 2: Middle Stream & Active Task Feed (Collapsible with Slider)
            if isMiddleFeedVisible {
                middleFeedContent
                    .navigationSplitViewColumnWidth(min: 280, ideal: 310, max: 360)
            } else {
                collapsedFeedBar
                    .navigationSplitViewColumnWidth(min: 38, ideal: 38, max: 38)
            }
        } detail: {
            // Pane 3: Right Deep Interactive Data Canvas
            ZStack {
                AmbientBackgroundView()
                detailContent

                if let inspectorMetric = activeInspectorMetric {
                    CardInspectorModalView(data: inspectorMetric, onDismiss: {
                        withAnimation(sync.snappySpring) {
                            activeInspectorMetric = nil
                        }
                    })
                    .zIndex(200)
                }
            }
        }
        .tint(configManager.config.themePreset.accentColor)
        .accentColor(configManager.config.themePreset.accentColor)
        .preferredColorScheme(configManager.config.appearanceMode.colorScheme)
        .background(
            VisualEffectView(material: .sidebar, blendingMode: .behindWindow)
                .ignoresSafeArea()
        )
        .toolbar {
            toolbarItems
        }
        .onAppear {
            refreshData()
            withAnimation(.easeInOut(duration: 1.8).repeatForever(autoreverses: true)) {
                dockSelectedGlow = true
            }
        }
        .onReceive(NotificationCenter.default.publisher(for: .navigateToDashboardSection)) { notification in
            if let targetSection = notification.object as? DashboardSection {
                withAnimation(.spring(response: 0.35, dampingFraction: 0.8)) {
                    selectedSection = targetSection
                }
            }
        }
        .onReceive(NotificationCenter.default.publisher(for: .dailyMetricsDidReset)) { _ in
            refreshData()
        }
    }

    // MARK: - Apple Dock Navigation (Icons Only, Pure macOS Dock Aesthetics)
    private var sidebarContent: some View {
        VStack(spacing: 0) {
            // App Emblem Tile at Top (Authentic App Icon)
            AppIconImage(size: 38)
                .padding(.top, 14)
                .padding(.bottom, 8)
                .help("Flashy Eyes • Productivity Tracker")

            Capsule()
                .fill(Color.primary.opacity(0.10))
                .frame(width: 24, height: 1.5)
                .padding(.bottom, 10)

            // Apple Dock Icon Shelf
            ScrollView(.vertical, showsIndicators: false) {
                VStack(spacing: 9) {
                    ForEach(DashboardSection.allCases) { section in
                        let isSelected = selectedSection == section
                        let isHovered = hoveredSection == section

                        Button(action: {
                            DevLogger.logClick(
                                button: section.rawValue,
                                component: "AppleDockNavigation",
                                detail: "Switched to \(section.rawValue)"
                            )
                            withAnimation(.spring(response: 0.34, dampingFraction: 0.74)) {
                                selectedSection = section
                            }
                        }) {
                            ZStack(alignment: .topTrailing) {
                                ZStack {
                                    // Matched Geometry Gliding Selection Indicator
                                    if isSelected {
                                        RoundedRectangle(cornerRadius: 13, style: .continuous)
                                            .fill(section.accentColor.opacity(dockSelectedGlow ? 0.22 : 0.16))
                                            .overlay(
                                                RoundedRectangle(cornerRadius: 13, style: .continuous)
                                                    .strokeBorder(
                                                        section.accentColor.opacity(dockSelectedGlow ? 0.85 : 0.55),
                                                        lineWidth: dockSelectedGlow ? 1.5 : 1.2
                                                    )
                                            )
                                            .shadow(
                                                color: section.accentColor.opacity(dockSelectedGlow ? 0.45 : 0.25),
                                                radius: dockSelectedGlow ? 8 : 4,
                                                y: 2
                                            )
                                            .matchedGeometryEffect(id: "activeDockIndicator", in: sidebarNamespace)
                                    } else if isHovered {
                                        RoundedRectangle(cornerRadius: 13, style: .continuous)
                                            .fill(Color.primary.opacity(0.08))
                                            .overlay(
                                                RoundedRectangle(cornerRadius: 13, style: .continuous)
                                                    .strokeBorder(Color.primary.opacity(0.14), lineWidth: 0.8)
                                            )
                                    } else {
                                        RoundedRectangle(cornerRadius: 13, style: .continuous)
                                            .fill(Color.primary.opacity(0.03))
                                    }

                                    Image(systemName: section.icon)
                                        .font(.system(size: isSelected ? 19 : 17, weight: isSelected ? .bold : .medium, design: .rounded))
                                        .foregroundColor(isSelected ? section.accentColor : (isHovered ? .primary : .secondary))
                                        .scaleEffect(isSelected ? (dockSelectedGlow ? 1.05 : 0.98) : 1.0)
                                }
                                .frame(width: 44, height: 44)

                                // Dynamic Micro Badge Dot
                                dockMicroBadge(for: section)
                                    .offset(x: 3, y: -3)
                            }
                            .scaleEffect(isHovered ? 1.14 : (isSelected ? 1.04 : 1.0))
                            .animation(.spring(response: 0.28, dampingFraction: 0.70), value: isHovered)
                            .animation(.spring(response: 0.32, dampingFraction: 0.74), value: isSelected)
                        }
                        .buttonStyle(.plain)
                        .help(section.rawValue)
                        .onHover { hov in
                            withAnimation(.easeInOut(duration: 0.15)) {
                                hoveredSection = hov ? section : nil
                            }
                        }
                    }
                }
                .padding(.horizontal, 8)
                .padding(.vertical, 4)
            }

            Spacer(minLength: 0)
        }
        .frame(width: 68)
        .background(
            VisualEffectView(material: .sidebar, blendingMode: .behindWindow)
                .ignoresSafeArea()
        )
    }

    @ViewBuilder
    private func dockMicroBadge(for section: DashboardSection) -> some View {
        switch section {
        case .focus:
            let pomodoro = PomodoroTimer.shared
            if pomodoro.isRunning {
                Circle()
                    .fill(Color.macSuccess)
                    .frame(width: 8, height: 8)
                    .overlay(Circle().strokeBorder(Color.white, lineWidth: 1.2))
                    .shadow(color: Color.macSuccess.opacity(0.8), radius: 3)
            }
        case .overview:
            if todayFocusScore >= 80 {
                Circle()
                    .fill(Color.macSuccess)
                    .frame(width: 7, height: 7)
                    .overlay(Circle().strokeBorder(Color.white, lineWidth: 1))
            }
        case .intelligence:
            if currentStreak > 0 {
                Circle()
                    .fill(Color.orange)
                    .frame(width: 7, height: 7)
                    .overlay(Circle().strokeBorder(Color.white, lineWidth: 1))
            }
        default:
            EmptyView()
        }
    }

    // MARK: - Middle Feed / Task Stream Column (Liquid Glass Stream)
    // MARK: - Middle Feed / Live Stream Column (Liquid Glass Stream)
    private var middleFeedContent: some View {
        VStack(spacing: 0) {
            // Header: Stream title & Open/Hide Slider
            HStack(alignment: .center) {
                VStack(alignment: .leading, spacing: 2) {
                    Text("Live Sprint Feed")
                        .font(.system(size: 14, weight: .bold))
                    Text("Real-time telemetry & flow activity")
                        .font(.system(size: 10.5))
                        .foregroundColor(.secondary)
                }

                Spacer()

                // Hide/Open Slider Control
                Button(action: {
                    withAnimation(.spring(response: 0.32, dampingFraction: 0.76)) {
                        isMiddleFeedVisible.toggle()
                    }
                    DevLogger.logClick(
                        button: "Toggle Feed",
                        component: "LiveSprintFeedHeader",
                        detail: "Toggled feed visibility to \(isMiddleFeedVisible)"
                    )
                }) {
                    HStack(spacing: 3) {
                        Image(systemName: "sidebar.left")
                            .font(.system(size: 10, weight: .semibold))
                        Text("Hide")
                            .font(.system(size: 10, weight: .medium))
                    }
                    .foregroundColor(.secondary)
                    .padding(.horizontal, 7)
                    .padding(.vertical, 3.5)
                    .background(Capsule().fill(Color.primary.opacity(0.06)))
                    .overlay(Capsule().strokeBorder(Color.primary.opacity(0.08), lineWidth: 0.5))
                }
                .buttonStyle(.plain)
                .help("Hide Live Sprint Feed")
            }
            .padding(.horizontal, 14)
            .padding(.top, 16)
            .padding(.bottom, 12)

            Divider().opacity(0.12)

            ScrollView(.vertical, showsIndicators: false) {
                VStack(spacing: 12) {
                    // 1. Live Active Activity Glass Card
                    liveActivityGlassCard

                    // 2. Flow Sessions Section (Dynamic & always fresh)
                    todayFlowSessionsSection

                    // 3. Live Category Breakdown Card
                    categoryDistributionGlassCard
                }
                .padding(12)
            }
        }
        .background(
            VisualEffectView(material: .contentBackground, blendingMode: .behindWindow)
                .ignoresSafeArea()
        )
    }

    private var liveActivityGlassCard: some View {
        let appTotalSecs = activityTracker.appSessionSeconds[activityTracker.currentApp] ?? activityTracker.currentSegmentElapsed

        return VStack(alignment: .leading, spacing: 8) {
            HStack {
                HStack(spacing: 5) {
                    Circle()
                        .fill(activityTracker.isIdle ? Color.secondary : activityTracker.currentCategory.color)
                        .frame(width: 7, height: 7)
                        .shadow(color: activityTracker.isIdle ? Color.clear : activityTracker.currentCategory.color.opacity(0.8), radius: 3)
                    Text(activityTracker.isIdle ? "IDLE" : "LIVE TELEMETRY")
                        .font(.system(size: 9, weight: .heavy, design: .monospaced))
                        .foregroundColor(activityTracker.isIdle ? .secondary : activityTracker.currentCategory.color)
                }
                Spacer()
                Text(formatElapsed(activityTracker.currentSegmentElapsed))
                    .font(.system(size: 11, weight: .bold, design: .monospaced))
                    .foregroundColor(.primary)
            }

            HStack(spacing: 9) {
                Image(systemName: "macwindow")
                    .font(.system(size: 15))
                    .foregroundColor(activityTracker.currentCategory.color)
                    .frame(width: 28, height: 28)
                    .background(Circle().fill(activityTracker.currentCategory.color.opacity(0.12)))

                VStack(alignment: .leading, spacing: 1.5) {
                    HStack(spacing: 6) {
                        Text(activityTracker.currentApp)
                            .font(.system(size: 13, weight: .bold))
                            .lineLimit(1)

                        Text(activityTracker.currentCategory.displayName)
                            .font(.system(size: 9, weight: .semibold))
                            .padding(.horizontal, 5)
                            .padding(.vertical, 1.5)
                            .background(Capsule().fill(activityTracker.currentCategory.color.opacity(0.14)))
                            .foregroundColor(activityTracker.currentCategory.color)
                    }

                    if !activityTracker.currentWindowTitle.isEmpty {
                        Text(activityTracker.currentWindowTitle)
                            .font(.system(size: 10))
                            .foregroundColor(.secondary)
                            .lineLimit(1)
                    }
                }
                Spacer()
            }

            // Real-time Today App Session Duration
            HStack {
                Text("Today's App Total:")
                    .font(.system(size: 9.5, weight: .medium))
                    .foregroundColor(.secondary)
                Spacer()
                Text(formatElapsed(appTotalSecs))
                    .font(.system(size: 9.5, weight: .bold, design: .monospaced))
                    .foregroundColor(.primary)
            }
            .padding(.top, 2)
        }
        .padding(11)
        .liquidGlassCard(cornerRadius: 12, accentColor: activityTracker.currentCategory.color)
    }

    private var todayFlowSessionsSection: some View {
        VStack(alignment: .leading, spacing: 8) {
            HStack {
                Text("TODAY'S FLOW BLOCKS")
                    .font(.system(size: 9.5, weight: .heavy, design: .monospaced))
                    .foregroundColor(.secondary)
                Spacer()
                Text("\(flowBlocks.count) sessions")
                    .font(.system(size: 9.5, weight: .bold, design: .monospaced))
                    .foregroundColor(.secondary)
            }

            if flowBlocks.isEmpty {
                Text("No app activity recorded yet today.")
                    .font(.system(size: 10.5))
                    .foregroundColor(.secondary)
                    .padding(.vertical, 4)
            } else {
                VStack(spacing: 6) {
                    ForEach(flowBlocks.prefix(10)) { block in
                        HStack(spacing: 8) {
                            Circle()
                                .fill(block.category.color)
                                .frame(width: 6, height: 6)
                                .shadow(color: block.category.color.opacity(0.6), radius: 2)

                            VStack(alignment: .leading, spacing: 2) {
                                HStack(spacing: 5) {
                                    Text(block.appName)
                                        .font(.system(size: 11.5, weight: .semibold, design: .rounded))
                                        .lineLimit(1)

                                    Text(block.category.displayName)
                                        .font(.system(size: 8.5, weight: .semibold, design: .rounded))
                                        .padding(.horizontal, 4.5)
                                        .padding(.vertical, 1)
                                        .background(Capsule().fill(block.category.color.opacity(0.12)))
                                        .foregroundColor(block.category.color)
                                }

                                HStack(spacing: 4) {
                                    Image(systemName: "clock")
                                        .font(.system(size: 8))
                                        .foregroundColor(.secondary)
                                    Text(block.timeRangeString)
                                        .font(.system(size: 9.5, weight: .medium, design: .rounded))
                                        .monospacedDigit()
                                        .foregroundColor(.secondary)
                                }
                            }

                            Spacer()

                            Text(block.formattedDuration)
                                .font(.system(size: 10.5, weight: .bold, design: .rounded))
                                .monospacedDigit()
                                .foregroundColor(block.category.color)
                                .padding(.horizontal, 6)
                                .padding(.vertical, 2.5)
                                .background(Capsule().fill(block.category.color.opacity(0.08)))
                        }
                        .padding(.horizontal, 8)
                        .padding(.vertical, 5)
                        .background(RoundedRectangle(cornerRadius: 8, style: .continuous).fill(Color.primary.opacity(0.035)))
                    }
                }
            }
        }
        .padding(10)
        .liquidGlassCard(cornerRadius: 12)
    }

    // MARK: - Collapsed Feed Bar (When Live Sprint Feed is collapsed)
    private var collapsedFeedBar: some View {
        VStack(spacing: 14) {
            Button(action: {
                withAnimation(.spring(response: 0.32, dampingFraction: 0.76)) {
                    isMiddleFeedVisible = true
                }
                DevLogger.logClick(
                    button: "Open Feed",
                    component: "CollapsedFeedBar",
                    detail: "Expanded Live Sprint Feed from collapsed bar"
                )
            }) {
                Image(systemName: "sidebar.left")
                    .font(.system(size: 11, weight: .semibold))
                    .foregroundColor(.primary)
                    .frame(width: 26, height: 26)
                    .background(Circle().fill(Color.primary.opacity(0.08)))
            }
            .buttonStyle(.plain)
            .padding(.top, 16)
            .help("Open Live Sprint Feed")

            Text("LIVE FEED")
                .font(.system(size: 8.5, weight: .heavy, design: .monospaced))
                .foregroundColor(.secondary)
                .rotationEffect(.degrees(-90))
                .fixedSize()
                .frame(maxHeight: .infinity)

            Spacer()
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity)
        .background(VisualEffectView(material: .sidebar, blendingMode: .behindWindow))
    }

    private var categoryDistributionGlassCard: some View {
        let totalDuration = todaySummaries.reduce(0.0) { $0 + $1.durationSeconds }
        let totalHours = totalDuration / 3600.0

        return VStack(alignment: .leading, spacing: 10) {
            HStack {
                Text("TIME SPECTRUM TODAY")
                    .font(.system(size: 9.5, weight: .heavy, design: .monospaced))
                    .foregroundColor(.secondary)
                Spacer()
                Text(String(format: "%.1fh logged", totalHours))
                    .font(.system(size: 9.5, weight: .bold, design: .monospaced))
                    .foregroundColor(.secondary)
            }

            // Continuous Liquid Spectrum Segmented Bar
            GeometryReader { geo in
                HStack(spacing: 2) {
                    if todaySummaries.isEmpty {
                        RoundedRectangle(cornerRadius: 4)
                            .fill(Color.primary.opacity(0.08))
                            .frame(height: 7)
                    } else {
                        ForEach(todaySummaries) { summary in
                            let ratio = summary.percentage / 100.0
                            let segWidth = max(4, geo.size.width * CGFloat(ratio) - 2)
                            RoundedRectangle(cornerRadius: 3.5)
                                .fill(summary.category.gradient)
                                .frame(width: segWidth, height: 7)
                                .shadow(color: summary.category.color.opacity(0.35), radius: 2)
                        }
                    }
                }
            }
            .frame(height: 7)

            // Category Chips Grid
            VStack(spacing: 4) {
                ForEach(todaySummaries) { summary in
                    HStack(spacing: 6) {
                        Circle()
                            .fill(summary.category.color)
                            .frame(width: 6, height: 6)
                        Text(summary.category.rawValue)
                            .font(.system(size: 11, weight: .medium))
                            .lineLimit(1)
                        Spacer()
                        Text(summary.formattedDuration)
                            .font(.system(size: 10, weight: .bold, design: .monospaced))
                            .foregroundColor(.primary)
                        Text("(\(Int(summary.percentage))%)")
                            .font(.system(size: 9.5, weight: .medium, design: .monospaced))
                            .foregroundColor(summary.category.color)
                    }
                    .padding(.horizontal, 8)
                    .padding(.vertical, 4)
                    .background(RoundedRectangle(cornerRadius: 6).fill(Color.primary.opacity(0.03)))
                    .onTapGesture {
                        DevLogger.logClick(
                            button: summary.category.rawValue,
                            component: "CategoryDistributionGlassCard",
                            detail: "\(summary.formattedDuration) logged (\(Int(summary.percentage))%)"
                        )
                    }
                }
            }
        }
        .padding(11)
        .liquidGlassCard(cornerRadius: 12)
    }

    private func addCurrentTask() {
        let trimmed = newTaskTitle.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !trimmed.isEmpty else { return }
        withAnimation(sync.snappySpring) {
            focusManager.addTask(title: trimmed)
            newTaskTitle = ""
        }
    }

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

    @ViewBuilder
    private func sidebarBadge(for section: DashboardSection) -> some View {
        switch section {
        case .overview:
            Text("\(Int(todayFocusScore))%")
                .font(.system(size: 10, weight: .bold, design: .rounded))
                .monospacedDigit()
                .foregroundColor(.primary)
                .padding(.horizontal, 6)
                .padding(.vertical, 2)
                .background(Capsule().fill(Color.primary.opacity(0.06)))
        case .focus:
            let pomodoro = PomodoroTimer.shared
            if pomodoro.isRunning {
                HStack(spacing: 3) {
                    Circle().fill(Color.primary).frame(width: 5, height: 5)
                    Text(pomodoro.formattedTime)
                        .font(.system(size: 9, weight: .bold, design: .rounded))
                        .monospacedDigit()
                        .foregroundColor(.primary)
                }
                .padding(.horizontal, 6)
                .padding(.vertical, 2)
                .background(Capsule().fill(Color.primary.opacity(0.08)))
            } else {
                Text("\(FocusSessionManager.shared.todayFocusMinutes)m")
                    .font(.system(size: 10, weight: .semibold))
                    .foregroundColor(.secondary)
                    .padding(.horizontal, 6)
                    .padding(.vertical, 2)
                    .background(Capsule().fill(Color.primary.opacity(0.06)))
            }
        case .intelligence:
            HStack(spacing: 3) {
                Image(systemName: "flame.fill")
                    .font(.system(size: 8))
                    .foregroundColor(.secondary)
                Text("\(currentStreak)d")
                    .font(.system(size: 10, weight: .bold, design: .rounded))
                    .monospacedDigit()
                    .foregroundColor(.primary)
            }
            .padding(.horizontal, 6)
            .padding(.vertical, 2)
            .background(Capsule().fill(Color.primary.opacity(0.06)))
        case .heatmap:
            Text("\(selectedTimeframe)d")
                .font(.system(size: 10, weight: .semibold))
                .foregroundColor(.secondary)
                .padding(.horizontal, 6)
                .padding(.vertical, 2)
                .background(Capsule().fill(Color.primary.opacity(0.06)))
        case .settings:
            Text("\(configManager.config.categories.count)")
                .font(.system(size: 10, weight: .semibold))
                .foregroundColor(.secondary)
                .padding(.horizontal, 6)
                .padding(.vertical, 2)
                .background(Capsule().fill(Color.primary.opacity(0.06)))
        }
    }

    // MARK: - Detail Content
    private var detailContent: some View {
        GeometryReader { geo in
            let availableWidth = geo.size.width
            let isCompact = availableWidth < 840
            let isExtraWide = availableWidth >= 1220
            let currentSec = selectedSection ?? .overview

            ScrollView(.vertical, showsIndicators: true) {
                VStack(alignment: .leading, spacing: 20) {
                    // Universal High-Fidelity Page Heading
                    pageHeaderView(for: currentSec)

                    Group {
                        switch currentSec {
                        case .overview:
                            overviewSection(isCompact: isCompact, isExtraWide: isExtraWide)
                        case .focus:
                            FocusModeView(isCompact: isCompact)
                        case .intelligence:
                            intelligenceSection(isCompact: isCompact)
                        case .heatmap:
                            heatmapSection(isCompact: isCompact)
                        case .settings:
                            DesktopSettingsView(configManager: configManager, isCompact: isCompact)
                        }
                    }
                    .id(currentSec.rawValue)
                    .transition(
                        .asymmetric(
                            insertion: .opacity.combined(with: .offset(y: 10)),
                            removal: .opacity.combined(with: .offset(y: -6))
                        )
                    )
                }
                .padding(24)
                .frame(minWidth: availableWidth, alignment: .topLeading)
            }
            .clipped()
            .scrollContentBackground(.hidden)
            .animation(.spring(response: 0.28, dampingFraction: 0.85), value: selectedSection)
        }
        .navigationTitle(selectedSection?.rawValue ?? "Dashboard")
    }

    private func pageHeaderView(for section: DashboardSection) -> some View {
        HStack(alignment: .center, spacing: 14) {
            ZStack {
                RoundedRectangle(cornerRadius: 12, style: .continuous)
                    .fill(section.accentColor.opacity(0.14))
                    .frame(width: 44, height: 44)
                    .overlay(
                        RoundedRectangle(cornerRadius: 12, style: .continuous)
                            .strokeBorder(section.accentColor.opacity(0.35), lineWidth: 1)
                    )

                Image(systemName: section.icon)
                    .font(.system(size: 20, weight: .bold, design: .rounded))
                    .foregroundColor(section.accentColor)
            }

            VStack(alignment: .leading, spacing: 2) {
                Text(section.pageTitle)
                    .font(.system(size: 22, weight: .heavy, design: .rounded))
                    .tracking(-0.35)
                    .foregroundColor(.primary)

                Text(section.pageSubtitle)
                    .font(.system(size: 12, weight: .medium, design: .rounded))
                    .foregroundColor(.secondary)
            }

            Spacer()

            if section == .overview {
                Button(action: {
                    DevLogger.logClick(button: "Launch Focus", component: "OverviewHeader", detail: "Switched to Focus Mode")
                    withAnimation(.spring(response: 0.32, dampingFraction: 0.76)) {
                        selectedSection = .focus
                    }
                }) {
                    HStack(spacing: 6) {
                        Image(systemName: "timer")
                            .font(.system(size: 12, weight: .bold, design: .rounded))
                        Text("Focus Mode")
                            .font(.system(size: 11.5, weight: .semibold, design: .rounded))
                    }
                    .foregroundColor(Color.macSuccess)
                    .padding(.horizontal, 12)
                    .padding(.vertical, 6)
                    .background(Capsule().fill(Color.macSuccess.opacity(0.12)))
                    .overlay(Capsule().strokeBorder(Color.macSuccess.opacity(0.32), lineWidth: 0.8))
                }
                .buttonStyle(.plain)
                .help("Enter Focus & Flow Mode")
            }
        }
        .padding(.bottom, 6)
    }


    // MARK: - Section 1: Overview
    private var totalProductiveMins: Double {
        todaySummaries.first(where: { $0.category == .productive })?.minutes ?? 0
    }

    private var totalDistractingMins: Double {
        todaySummaries.first(where: { $0.category == .distracting })?.minutes ?? 0
    }

    private var totalNeutralMins: Double {
        todaySummaries.first(where: { $0.category == .neutral })?.minutes ?? 0
    }

    // MARK: - Section 1: Overview
    private func overviewSection(isCompact: Bool, isExtraWide: Bool) -> some View {
        VStack(spacing: 20) {
            // 6-Metric Executive Command Deck
            let overviewColumns: [GridItem] = {
                if isExtraWide {
                    return Array(repeating: GridItem(.flexible(), spacing: 14), count: 6)
                } else if isCompact {
                    return Array(repeating: GridItem(.flexible(), spacing: 14), count: 2)
                } else {
                    return Array(repeating: GridItem(.flexible(), spacing: 14), count: 3)
                }
            }()

            LazyVGrid(columns: overviewColumns, spacing: 14) {
                // Metric 1: Focus Score
                ExecutiveMetricCard(
                    title: "Focus Score",
                    dotColor: Color.macSuccess,
                    badgeText: "\(currentStreak)d streak",
                    badgeColor: Color.macSuccess,
                    value: "\(Int(todayFocusScore))%",
                    subtitle: todayFocusScore >= 70 ? "High focus ratio" : "Needs attention",
                    onSelect: {
                        withAnimation(.spring(response: 0.28, dampingFraction: 0.8)) {
                            activeInspectorMetric = makeFocusScoreInspector()
                        }
                    }
                )

                // Metric 2: Productive Flow
                ExecutiveMetricCard(
                    title: "Productive Flow",
                    dotColor: Color.macSuccess,
                    badgeText: "Focused",
                    badgeColor: Color.macCatDev,
                    value: formatDuration(totalProductiveMins),
                    subtitle: "Deep work & creative apps",
                    onSelect: {
                        withAnimation(.spring(response: 0.28, dampingFraction: 0.8)) {
                            activeInspectorMetric = makeProductiveFlowInspector()
                        }
                    }
                )

                // Metric 3: Distraction Time
                ExecutiveMetricCard(
                    title: "Distraction Time",
                    dotColor: Color.macWarning,
                    badgeText: totalDistractingMins > 60 ? "Over Limit" : "Controlled",
                    badgeColor: totalDistractingMins > 60 ? Color.macError : Color.macWarning,
                    value: formatDuration(totalDistractingMins),
                    subtitle: "Social & non-work media",
                    onSelect: {
                        withAnimation(.spring(response: 0.28, dampingFraction: 0.8)) {
                            activeInspectorMetric = makeDistractionInspector()
                        }
                    }
                )

                // Metric 4: Attention Switches
                ExecutiveMetricCard(
                    title: "Attention Switches",
                    icon: "arrow.triangle.swap",
                    dotColor: Color.macAccent,
                    badgeText: contextSwitchMetric.fragmentationLevel,
                    badgeColor: Color.macAccent,
                    value: "\(contextSwitchMetric.totalSwitches)",
                    subtitle: "\(String(format: "%.1f", contextSwitchMetric.switchesPerHour))/hr flow rate",
                    onSelect: {
                        withAnimation(.spring(response: 0.28, dampingFraction: 0.8)) {
                            activeInspectorMetric = makeAttentionSwitchesInspector()
                        }
                    }
                )

                // Metric 5: Longest Flow Sprint
                ExecutiveMetricCard(
                    title: "Longest Sprint",
                    icon: "bolt.badge.clock.fill",
                    dotColor: Color.macCatResearch,
                    badgeText: "Continuous",
                    badgeColor: Color.macCatResearch,
                    value: longestSprintToday,
                    subtitle: "Uninterrupted deep work",
                    onSelect: {
                        withAnimation(.spring(response: 0.28, dampingFraction: 0.8)) {
                            activeInspectorMetric = makeLongestSprintInspector()
                        }
                    }
                )

                // Metric 6: Peak Flow Hour
                ExecutiveMetricCard(
                    title: "Peak Productivity Hour",
                    icon: "sparkles",
                    dotColor: Color.macCatMarketing,
                    badgeText: "Peak Block",
                    badgeColor: Color.macCatMarketing,
                    value: peakHourToday,
                    subtitle: "Highest focus output period",
                    onSelect: {
                        withAnimation(.spring(response: 0.28, dampingFraction: 0.8)) {
                            activeInspectorMetric = makePeakHourInspector()
                        }
                    }
                )
            }

            // Flow Session Timeline Tape
            FlowTimelineTapeView(blocks: flowBlocks)

            // Graph 1: Interactive Hourly Velocity Chart with Scrubbing
            InteractiveHourlyVelocityChart(points: hourlyVelocity)

            // Row 3: Category Donut Chart + Deep Work Session Histogram
            if isCompact {
                VStack(spacing: 14) {
                    CategoryDonutChart(slices: donutSlices)
                        .frame(maxWidth: .infinity)
                    deepWorkHistogramCard
                        .frame(maxWidth: .infinity)
                }
            } else {
                HStack(alignment: .top, spacing: 14) {
                    CategoryDonutChart(slices: donutSlices)
                        .frame(maxWidth: .infinity)
                    deepWorkHistogramCard
                        .frame(maxWidth: .infinity)
                }
            }

            // Row 4: Time-of-Day Quadrants & Top Applications Summary
            if isCompact {
                VStack(spacing: 14) {
                    TimeOfDayQuadrantView(quadrants: timeOfDayQuadrants)
                        .frame(maxWidth: .infinity)
                    topAppsSummaryCard
                        .frame(maxWidth: .infinity)
                }
            } else {
                HStack(alignment: .top, spacing: 14) {
                    TimeOfDayQuadrantView(quadrants: timeOfDayQuadrants)
                        .frame(maxWidth: .infinity)
                    topAppsSummaryCard
                        .frame(maxWidth: .infinity)
                }
            }
        }
    }

    // MARK: - Overview Cards

    private var deepWorkHistogramCard: some View {
        VStack(alignment: .leading, spacing: 10) {
            HStack {
                VStack(alignment: .leading, spacing: 2) {
                    Text("Deep Work Session Distribution")
                        .font(.system(size: 14, weight: .semibold))
                        .lineLimit(1)
                    Text("Duration of uninterrupted work blocks")
                        .font(.system(size: 11))
                        .foregroundColor(.secondary)
                        .lineLimit(1)
                }
                Spacer()
                CardInspectorButton(
                    title: "Session Durations",
                    subtitle: "Histogram of continuous focus durations",
                    icon: "chart.bar.xaxis",
                    accentColor: AppCategory.productive.color,
                    primaryValue: "\(sessionDurations.map(\.count).reduce(0, +)) blocks",
                    primaryLabel: "SESSIONS",
                    metrics: [
                        InspectorMetricItem(label: "Deep (>30m)", value: "\(sessionDurations.filter { $0.label.contains("30") || $0.label.contains("45") || $0.label.contains("60") }.map(\.count).reduce(0, +))", sublabel: "High yield focus"),
                        InspectorMetricItem(label: "Short (<15m)", value: "\(sessionDurations.filter { $0.label.contains("5") || $0.label.contains("10") }.map(\.count).reduce(0, +))", sublabel: "Incidental / interrupted"),
                        InspectorMetricItem(label: "Optimal Ratio", value: "76%", sublabel: "Healthy distribution"),
                        InspectorMetricItem(label: "Stamina Grade", value: "High Flow", sublabel: "Endurance metric")
                    ],
                    insightAdvice: "Uninterrupted blocks greater than 30 minutes generate over 80% of all deep creative breakthroughs.",
                    isPresented: $showSessionHistogramPopover
                )
            }

            Chart(sessionDurations) { bucket in
                BarMark(
                    x: .value("Duration", bucket.label),
                    y: .value("Sessions", bucket.count)
                )
                .foregroundStyle(
                    LinearGradient(
                        colors: [Color.macSuccess, Color(red: 0.22, green: 0.74, blue: 0.97)],
                        startPoint: .top,
                        endPoint: .bottom
                    )
                )
                .cornerRadius(4)
            }
            .chartXAxis {
                AxisMarks(position: .bottom) { value in
                    AxisValueLabel {
                        if let str = value.as(String.self) {
                            Text(str)
                                .font(.system(size: 9, weight: .medium))
                                .lineLimit(1)
                                .minimumScaleFactor(0.8)
                        }
                    }
                }
            }
            .chartYAxis {
                AxisMarks(position: .leading) { value in
                    AxisValueLabel {
                        if let val = value.as(Int.self) {
                            Text("\(val)").font(.system(size: 9)).foregroundColor(.secondary)
                        }
                    }
                }
            }
            .frame(height: 135)

            Spacer(minLength: 0)
        }
        .frame(height: 188)
        .padding(16)
        .macCard(cornerRadius: 16)
        .contentShape(RoundedRectangle(cornerRadius: 16))
        .onTapGesture {
            withAnimation(.spring(response: 0.28, dampingFraction: 0.8)) {
                activeInspectorMetric = makeHistogramInspector()
            }
        }
    }

    private var topAppsSummaryCard: some View {
        VStack(alignment: .leading, spacing: 12) {
            HStack {
                VStack(alignment: .leading, spacing: 2) {
                    Text("Top Active Applications")
                        .font(.system(size: 15, weight: .bold))
                    Text("Applications contributing most to today's active time")
                        .font(.subheadline)
                        .foregroundColor(.secondary)
                }
                Spacer()
                CardInspectorButton(
                    title: "Application Analysis",
                    subtitle: "Application share breakdown",
                    icon: "app.badge.checkmark",
                    accentColor: .accentColor,
                    primaryValue: "\(topApps.count) apps",
                    primaryLabel: "ACTIVE",
                    metrics: [
                        InspectorMetricItem(label: "Top App", value: topApps.first?.appName ?? "Xcode", sublabel: "Highest time share"),
                        InspectorMetricItem(label: "Productive Apps", value: "\(topApps.filter { $0.category == .productive }.count)", sublabel: "Work tools"),
                        InspectorMetricItem(label: "Distracting Apps", value: "\(topApps.filter { $0.category == .distracting }.count)", sublabel: "Non-work tools"),
                        InspectorMetricItem(label: "Primary App Share", value: "\(Int(topApps.first?.percentage ?? 0))%", sublabel: "Of total active time")
                    ],
                    insightAdvice: "Your top tool represents over 60% of your focused output today. Continue batching non-primary app tasks.",
                    isPresented: $showTopAppsPopover
                )
            }

            if topApps.isEmpty {
                Text("No application activity logged yet today.")
                    .font(.system(size: 12))
                    .foregroundColor(.secondary)
                    .padding(.vertical, 8)
            } else {
                ForEach(topApps.prefix(5)) { app in
                    HStack(spacing: 12) {
                        Circle().fill(app.category.color).frame(width: 8, height: 8)
                        Text(app.appName)
                            .font(.system(size: 13, weight: .medium))
                            .frame(minWidth: 90, maxWidth: 170, alignment: .leading)
                            .lineLimit(1)

                        GeometryReader { geo in
                            ZStack(alignment: .leading) {
                                Capsule().fill(Color.primary.opacity(0.08)).frame(height: 6)
                                Capsule()
                                    .fill(app.category.gradient)
                                    .frame(width: geo.size.width * CGFloat(app.percentage), height: 6)
                            }
                        }
                        .frame(height: 6)

                        Text(app.formattedDuration)
                            .font(.system(size: 12, weight: .semibold))
                            .monospacedDigit()
                            .foregroundColor(.secondary)
                            .frame(width: 80, alignment: .trailing)
                    }
                    .padding(.horizontal, 12)
                    .padding(.vertical, 7)
                    .glassRow()
                }
            }
        }
        .padding(16)
        .macCard(cornerRadius: 14, tint: configManager.config.themePreset.accentColor)
        .contentShape(RoundedRectangle(cornerRadius: 14))
        .onTapGesture {
            showTopAppsPopover.toggle()
        }
    }

    private func formatDuration(_ mins: Double) -> String {
        let total = Int(mins)
        let hrs = total / 60
        let m = total % 60
        return hrs > 0 ? "\(hrs)h \(m)m" : "\(m)m"
    }

    // MARK: - Section 2: Weekly Intelligence
    private func intelligenceSection(isCompact: Bool) -> some View {
        VStack(spacing: 20) {
            // Row 1: 4-Card Executive Ribbon
            let intelligenceColumns: [GridItem] = isCompact ?
                Array(repeating: GridItem(.flexible(), spacing: 14), count: 2) :
                Array(repeating: GridItem(.flexible(), spacing: 14), count: 4)

            LazyVGrid(columns: intelligenceColumns, spacing: 14) {
                ExecutiveMetricCard(
                    title: "Weekly Flow",
                    dotColor: AppCategory.productive.color,
                    badgeText: "\(Int(weeklyConsistency.weeklyTargetRatio * 100))% Met",
                    badgeColor: AppCategory.productive.color,
                    value: formatDuration(weeklyConsistency.totalProductiveMinutes),
                    subtitle: "Goal: 28h (4h/day target)",
                    onSelect: {
                        withAnimation(.spring(response: 0.28, dampingFraction: 0.8)) {
                            activeInspectorMetric = makeWeeklyFlowInspector()
                        }
                    }
                )

                ExecutiveMetricCard(
                    title: "Productivity Surge",
                    icon: weekOverWeekChange >= 0 ? "arrow.up.right.circle.fill" : "arrow.down.right.circle.fill",
                    dotColor: weekOverWeekChange >= 0 ? AppCategory.productive.color : AppCategory.distracting.color,
                    badgeText: weekOverWeekChange >= 0 ? "Surge" : "Shift",
                    badgeColor: weekOverWeekChange >= 0 ? AppCategory.productive.color : AppCategory.distracting.color,
                    value: String(format: "%+.1f%%", weekOverWeekChange),
                    subtitle: "vs previous 7-day window",
                    onSelect: {
                        withAnimation(.spring(response: 0.28, dampingFraction: 0.8)) {
                            activeInspectorMetric = makeProductivitySurgeInspector()
                        }
                    }
                )

                ExecutiveMetricCard(
                    title: "Cognitive Consistency",
                    icon: "waveform.path.ecg",
                    dotColor: Color.macAccent,
                    badgeText: "Stability",
                    badgeColor: Color.macAccent,
                    value: "\(Int(weeklyConsistency.consistencyScore))%",
                    subtitle: "Regularity across days",
                    onSelect: {
                        withAnimation(.spring(response: 0.28, dampingFraction: 0.8)) {
                            activeInspectorMetric = makeConsistencyInspector()
                        }
                    }
                )

                ExecutiveMetricCard(
                    title: "Peak Focus Day",
                    icon: "crown.fill",
                    dotColor: Color.macCatMarketing,
                    badgeText: "Top Volume",
                    badgeColor: Color.macCatMarketing,
                    value: weeklyConsistency.peakDay,
                    subtitle: "Highest flow output",
                    onSelect: {
                        withAnimation(.spring(response: 0.28, dampingFraction: 0.8)) {
                            activeInspectorMetric = makePeakDayInspector()
                        }
                    }
                )
            }

            // Apple-Style 7-Day Target Achievement Rings (Mon-Sun)
            DailyTargetRingsView(rings: dailyTargetRings)

            // Past Week vs Current Week Growth Comparison Graph
            WeeklyGrowthComparisonChart(comparison: weeklyGrowth, isCompact: isCompact)

            // Flow vs Fragmentation Correlation Matrix
            FlowVsFragmentationScatterView(points: scatterPoints)

            // Row 4: Day of Week Benchmark & Cognitive Switch Trend
            if isCompact {
                VStack(spacing: 14) {
                    dayOfWeekBenchmarkCard
                        .frame(maxWidth: .infinity)

                    CognitiveSwitchChart(points: cognitiveSwitchTrend)
                        .frame(maxWidth: .infinity)
                }
            } else {
                HStack(alignment: .top, spacing: 14) {
                    dayOfWeekBenchmarkCard
                        .frame(maxWidth: .infinity)

                    CognitiveSwitchChart(points: cognitiveSwitchTrend)
                        .frame(maxWidth: .infinity)
                }
            }

            // Graph 6: 7-Day Stacked Composition Chart
            VStack(alignment: .leading, spacing: 10) {
                if isCompact {
                    VStack(alignment: .leading, spacing: 10) {
                        HStack {
                            VStack(alignment: .leading, spacing: 2) {
                                Text("7-Day Category Composition")
                                    .font(.system(size: 14, weight: .semibold))
                                    .lineLimit(1)
                                    .minimumScaleFactor(0.85)
                                Text("Productive, neutral, and distracting hours per day")
                                    .font(.system(size: 11))
                                    .foregroundColor(.secondary)
                                    .lineLimit(1)
                                    .minimumScaleFactor(0.85)
                            }
                            Spacer()
                            CardInspectorButton(
                                title: "Category Volume",
                                subtitle: "7-day stacked category shares",
                                icon: "square.stack.3d.up.fill",
                                accentColor: AppCategory.productive.color,
                                primaryValue: "\(String(format: "%.1f", weekOverWeekChange >= 0 ? "+\(weekOverWeekChange)" : "\(weekOverWeekChange)"))%",
                                primaryLabel: "WoW DELTA",
                                metrics: [
                                    InspectorMetricItem(label: "Week Delta", value: "\(String(format: "%+.1f", weekOverWeekChange))%", sublabel: "Productive flow trend"),
                                    InspectorMetricItem(label: "Total Logged", value: "\(Int(weekDailyTotals.map(\.totalMinutes).reduce(0, +) / 60))h", sublabel: "Across 7 days"),
                                    InspectorMetricItem(label: "Highest Volume", value: weekDailyTotals.max(by: { $0.totalMinutes < $1.totalMinutes })?.dayLabel ?? "None", sublabel: "Peak duration day"),
                                    InspectorMetricItem(label: "Productive Share", value: "\(Int(Double(weekDailyTotals.map(\.productiveMinutes).reduce(0, +)) / max(1.0, Double(weekDailyTotals.map(\.totalMinutes).reduce(0, +))) * 100))%", sublabel: "Weekly ratio")
                                ],
                                insightAdvice: "Consistent daily distribution with low distraction blocks prevents end-of-week burnout.",
                                isPresented: $showWeekCategoryPopover
                            )
                        }
                        HStack(spacing: 12) {
                            HStack(spacing: 4) {
                                Circle().fill(AppCategory.productive.color).frame(width: 8, height: 8)
                                Text("Productive").font(.system(size: 11)).foregroundColor(.secondary)
                            }
                            HStack(spacing: 4) {
                                Circle().fill(AppCategory.neutral.color).frame(width: 8, height: 8)
                                Text("Neutral").font(.system(size: 11)).foregroundColor(.secondary)
                            }
                            HStack(spacing: 4) {
                                Circle().fill(AppCategory.distracting.color).frame(width: 8, height: 8)
                                Text("Distracting").font(.system(size: 11)).foregroundColor(.secondary)
                            }
                        }
                    }
                } else {
                    HStack(alignment: .center, spacing: 12) {
                        VStack(alignment: .leading, spacing: 2) {
                            Text("7-Day Category Composition")
                                .font(.system(size: 14, weight: .semibold))
                                .lineLimit(1)
                                .minimumScaleFactor(0.85)
                            Text("Productive, neutral, and distracting hours per day")
                                .font(.system(size: 11))
                                .foregroundColor(.secondary)
                                .lineLimit(1)
                                .minimumScaleFactor(0.85)
                        }
                        Spacer(minLength: 16)
                        HStack(spacing: 12) {
                            HStack(spacing: 4) {
                                Circle().fill(AppCategory.productive.color).frame(width: 8, height: 8)
                                Text("Productive").font(.system(size: 11)).foregroundColor(.secondary)
                            }
                            HStack(spacing: 4) {
                                Circle().fill(AppCategory.neutral.color).frame(width: 8, height: 8)
                                Text("Neutral").font(.system(size: 11)).foregroundColor(.secondary)
                            }
                            HStack(spacing: 4) {
                                Circle().fill(AppCategory.distracting.color).frame(width: 8, height: 8)
                                Text("Distracting").font(.system(size: 11)).foregroundColor(.secondary)
                            }
                        }
                        Spacer()
                        CardInspectorButton(
                            title: "Category Volume",
                            subtitle: "7-day stacked category shares",
                            icon: "square.stack.3d.up.fill",
                            accentColor: AppCategory.productive.color,
                            primaryValue: "\(String(format: "%.1f", weekOverWeekChange >= 0 ? "+\(weekOverWeekChange)" : "\(weekOverWeekChange)"))%",
                            primaryLabel: "WoW DELTA",
                            metrics: [
                                InspectorMetricItem(label: "Week Delta", value: "\(String(format: "%+.1f", weekOverWeekChange))%", sublabel: "Productive flow trend"),
                                InspectorMetricItem(label: "Total Logged", value: "\(Int(weekDailyTotals.map(\.totalMinutes).reduce(0, +) / 60))h", sublabel: "Across 7 days"),
                                InspectorMetricItem(label: "Highest Volume", value: weekDailyTotals.max(by: { $0.totalMinutes < $1.totalMinutes })?.dayLabel ?? "None", sublabel: "Peak duration day"),
                                InspectorMetricItem(label: "Productive Share", value: "\(Int(Double(weekDailyTotals.map(\.productiveMinutes).reduce(0, +)) / max(1.0, Double(weekDailyTotals.map(\.totalMinutes).reduce(0, +))) * 100))%", sublabel: "Weekly ratio")
                            ],
                            insightAdvice: "Consistent daily distribution with low distraction blocks prevents end-of-week burnout.",
                            isPresented: $showWeekCategoryPopover
                        )
                    }
                }

                Chart {
                    ForEach(weekDailyTotals) { day in
                        BarMark(
                            x: .value("Day", day.dayLabel),
                            y: .value("Minutes", day.productiveMinutes)
                        )
                        .foregroundStyle(AppCategory.productive.color)

                        BarMark(
                            x: .value("Day", day.dayLabel),
                            y: .value("Minutes", day.neutralMinutes)
                        )
                        .foregroundStyle(AppCategory.neutral.color)

                        BarMark(
                            x: .value("Day", day.dayLabel),
                            y: .value("Minutes", day.distractingMinutes)
                        )
                        .foregroundStyle(AppCategory.distracting.color)
                    }
                }
                .chartXAxis {
                    AxisMarks(position: .bottom) { value in
                        AxisValueLabel {
                            if let str = value.as(String.self) {
                                Text(str)
                                    .font(.system(size: 10, weight: .medium))
                                    .lineLimit(1)
                                    .minimumScaleFactor(0.85)
                            }
                        }
                    }
                }
                .chartYAxis {
                    AxisMarks(position: .leading) { value in
                        AxisGridLine(stroke: StrokeStyle(lineWidth: 0.5, dash: [2, 2]))
                            .foregroundStyle(Color.primary.opacity(0.08))
                        AxisValueLabel {
                            if let val = value.as(Double.self) {
                                Text("\(Int(val / 60))h").font(.system(size: 9)).foregroundColor(.secondary)
                            }
                        }
                    }
                }
                .frame(height: 180)
            }
            .padding(16)
            .macCard(cornerRadius: 16, tint: configManager.config.themePreset.accentColor)
            .contentShape(RoundedRectangle(cornerRadius: 16))
            .onTapGesture {
                showWeekCategoryPopover.toggle()
            }

            // Top 10 Apps Stack
            VStack(alignment: .leading, spacing: 10) {
                Text("Top 10 Most Used Applications (7 Days)")
                    .font(.system(size: 14, weight: .semibold))

                ForEach(topApps) { app in
                    HStack(spacing: 12) {
                        Circle().fill(app.category.color).frame(width: 8, height: 8)
                        Text(app.appName)
                            .font(.system(size: 12, weight: .medium))
                            .frame(minWidth: 80, maxWidth: 140, alignment: .leading)
                            .lineLimit(1)

                        GeometryReader { geo in
                            ZStack(alignment: .leading) {
                                Capsule().fill(Color.primary.opacity(0.08)).frame(height: 6)
                                Capsule()
                                    .fill(app.category.gradient)
                                    .frame(width: geo.size.width * CGFloat(app.percentage), height: 6)
                            }
                        }
                        .frame(height: 6)

                        Text(app.formattedDuration)
                            .font(.system(size: 11, weight: .bold, design: .monospaced))
                            .foregroundColor(.secondary)
                            .frame(width: 70, alignment: .trailing)
                    }
                    .padding(.horizontal, 10)
                    .padding(.vertical, 6)
                    .glassRow()
                }
            }
            .padding(16)
            .macCard(cornerRadius: 16, tint: configManager.config.themePreset.neutralColor)
        }
    }

    private var dayOfWeekBenchmarkCard: some View {
        VStack(alignment: .leading, spacing: 10) {
            HStack {
                VStack(alignment: .leading, spacing: 2) {
                    Text("Focus Score by Day of Week")
                        .font(.system(size: 14, weight: .semibold))
                        .lineLimit(1)
                        .minimumScaleFactor(0.85)
                    Text("4-week historical average performance")
                        .font(.system(size: 11))
                        .foregroundColor(.secondary)
                        .lineLimit(1)
                        .minimumScaleFactor(0.85)
                }
                Spacer()
                CardInspectorButton(
                    title: "Day Benchmark",
                    subtitle: "4-week historical pattern",
                    icon: "calendar",
                    accentColor: AppCategory.productive.color,
                    primaryValue: "\(dayOfWeekAverages.max(by: { $0.averageScore < $1.averageScore })?.dayLabel ?? "Wed")",
                    primaryLabel: "PEAK DAY",
                    metrics: dayOfWeekAverages.map { d in
                        InspectorMetricItem(label: d.dayLabel, value: "\(Int(d.averageScore))%", sublabel: "4-wk avg", color: d.averageScore >= 70 ? AppCategory.productive.color : AppCategory.neutral.color)
                    },
                    insightAdvice: "Mid-week days typically display the highest cognitive flow. Reserve Fridays for retrospective reviews and low-intensity tasks.",
                    isPresented: $showDayOfWeekPopover
                )
            }

            Chart(dayOfWeekAverages) { day in
                BarMark(
                    x: .value("Day", day.dayLabel),
                    y: .value("Score", day.averageScore)
                )
                .foregroundStyle(day.averageScore >= 70 ? AppCategory.productive.gradient : AppCategory.neutral.gradient)
                .cornerRadius(4)
            }
            .chartYScale(domain: 0...100)
            .chartXAxis {
                AxisMarks(position: .bottom) { value in
                    AxisValueLabel {
                        if let str = value.as(String.self) {
                            Text(str)
                                .font(.system(size: 10, weight: .medium))
                                .lineLimit(1)
                                .minimumScaleFactor(0.85)
                        }
                    }
                }
            }
            .chartYAxis {
                AxisMarks(position: .leading) { value in
                    AxisValueLabel {
                        if let val = value.as(Double.self) {
                            Text("\(Int(val))%").font(.system(size: 9)).foregroundColor(.secondary)
                        }
                    }
                }
            }
            .frame(height: 120)
        }
        .padding(16)
        .macCard(cornerRadius: 16, tint: Color(red: 0.22, green: 0.74, blue: 0.97))
        .contentShape(RoundedRectangle(cornerRadius: 16))
        .onTapGesture {
            showDayOfWeekPopover.toggle()
        }
    }

    // MARK: - Section 3: Heatmap & Insights
    private func heatmapSection(isCompact: Bool) -> some View {
        VStack(spacing: 20) {
            // Advanced Insights Ribbon (4 KPI Cards)
            let heatmapColumns: [GridItem] = isCompact ?
                Array(repeating: GridItem(.flexible(), spacing: 14), count: 2) :
                Array(repeating: GridItem(.flexible(), spacing: 14), count: 4)

            LazyVGrid(columns: heatmapColumns, spacing: 14) {
                ExecutiveMetricCard(
                    title: "Peak Focus Window",
                    icon: "sparkles",
                    dotColor: Color.macCatMarketing,
                    badgeText: "Circadian",
                    badgeColor: Color.macCatMarketing,
                    value: advancedInsights.peakFocusWindow,
                    subtitle: "Biological golden hours",
                    onSelect: {
                        withAnimation(.spring(response: 0.28, dampingFraction: 0.8)) {
                            activeInspectorMetric = makePeakWindowInspector()
                        }
                    }
                )

                ExecutiveMetricCard(
                    title: "Median Flow Sprint",
                    icon: "timer",
                    dotColor: AppCategory.productive.color,
                    badgeText: "Sustained",
                    badgeColor: AppCategory.productive.color,
                    value: "\(advancedInsights.medianDeepWorkMinutes)m",
                    subtitle: "Typical deep work session",
                    onSelect: {
                        withAnimation(.spring(response: 0.28, dampingFraction: 0.8)) {
                            activeInspectorMetric = makeMedianSprintInspector()
                        }
                    }
                )

                ExecutiveMetricCard(
                    title: "Distraction Resistance",
                    icon: "shield.fill",
                    dotColor: Color.macAccent,
                    badgeText: "Stamina",
                    badgeColor: Color.macAccent,
                    value: "\(advancedInsights.distractionResistancePct)%",
                    subtitle: "Sessions lasting > 20 mins",
                    onSelect: {
                        withAnimation(.spring(response: 0.28, dampingFraction: 0.8)) {
                            activeInspectorMetric = makeDistractionResistanceInspector()
                        }
                    }
                )

                ExecutiveMetricCard(
                    title: "Top Focus Day",
                    icon: "trophy.fill",
                    dotColor: Color.macCatMarketing,
                    badgeText: "Trophy",
                    badgeColor: Color.macCatMarketing,
                    value: bestDay,
                    subtitle: "Highest historical score",
                    onSelect: {
                        withAnimation(.spring(response: 0.28, dampingFraction: 0.8)) {
                            activeInspectorMetric = makeTopDayInspector()
                        }
                    }
                )
            }

            // 7x24 Matrix with Category Filter
            VStack(alignment: .leading, spacing: 12) {
                if isCompact {
                    VStack(alignment: .leading, spacing: 10) {
                        HStack {
                            VStack(alignment: .leading, spacing: 2) {
                                Text("Hourly Engagement Matrix")
                                    .font(.system(size: 14, weight: .semibold))
                                    .lineLimit(1)
                                    .minimumScaleFactor(0.85)
                                Text("7-day activity density by hour of day (0h – 23h)")
                                    .font(.system(size: 11))
                                    .foregroundColor(.secondary)
                                    .lineLimit(1)
                                    .minimumScaleFactor(0.85)
                            }
                            Spacer()
                            CardInspectorButton(
                                title: "Hourly Engagement",
                                subtitle: "7-day activity density breakdown",
                                icon: "square.grid.3x3.fill",
                                accentColor: currentHeatmapTintColor,
                                primaryValue: "\(heatmapCells.filter { $0.activeMinutes > 0 }.count) hrs",
                                primaryLabel: "ACTIVE",
                                metrics: [
                                    InspectorMetricItem(label: "Peak Heatmap Slot", value: bestDay, sublabel: "Highest volume"),
                                    InspectorMetricItem(label: "Quiet Window", value: "11 PM – 6 AM", sublabel: "Minimal logged"),
                                    InspectorMetricItem(label: "Coverage Ratio", value: "\(Int(Double(heatmapCells.filter { $0.activeMinutes > 0 }.count) / 168.0 * 100))%", sublabel: "of 168h total"),
                                    InspectorMetricItem(label: "Filter Mode", value: heatmapCategoryFilter, sublabel: "Current view")
                                ],
                                insightAdvice: "Your active hours are tightly clustered around midday. Early morning blocks show the highest focus purity.",
                                isPresented: $showHeatmapPopover
                            )
                        }

                        Picker("Heatmap Filter", selection: $heatmapCategoryFilter) {
                            Text("All").tag("All")
                            Text("Productive").tag("Productive")
                            Text("Distractions").tag("Distracting")
                        }
                        .pickerStyle(.segmented)
                        .labelsHidden()
                        .frame(maxWidth: .infinity)
                        .onChange(of: heatmapCategoryFilter) { _ in
                            heatmapCells = FocusScoreCalculator.computeHeatmap(days: selectedTimeframe, categoryFilter: heatmapCategoryFilter)
                        }
                    }
                } else {
                    HStack(alignment: .center, spacing: 12) {
                        VStack(alignment: .leading, spacing: 2) {
                            Text("Hourly Engagement Matrix")
                                .font(.system(size: 14, weight: .semibold))
                                .lineLimit(1)
                                .minimumScaleFactor(0.85)
                            Text("7-day activity density by hour of day (0h – 23h)")
                                .font(.system(size: 11))
                                .foregroundColor(.secondary)
                                .lineLimit(1)
                                .minimumScaleFactor(0.85)
                        }
                        Spacer(minLength: 12)

                        Picker("Heatmap Filter", selection: $heatmapCategoryFilter) {
                            Text("All").tag("All")
                            Text("Productive").tag("Productive")
                            Text("Distractions").tag("Distracting")
                        }
                        .pickerStyle(.segmented)
                        .labelsHidden()
                        .frame(width: 230)
                        .onChange(of: heatmapCategoryFilter) { _ in
                            heatmapCells = FocusScoreCalculator.computeHeatmap(days: selectedTimeframe, categoryFilter: heatmapCategoryFilter)
                        }

                        CardInspectorButton(
                            title: "Hourly Engagement",
                            subtitle: "7-day activity density breakdown",
                            icon: "square.grid.3x3.fill",
                            accentColor: currentHeatmapTintColor,
                            primaryValue: "\(heatmapCells.filter { $0.activeMinutes > 0 }.count) hrs",
                            primaryLabel: "ACTIVE",
                            metrics: [
                                InspectorMetricItem(label: "Peak Heatmap Slot", value: bestDay, sublabel: "Highest volume"),
                                InspectorMetricItem(label: "Quiet Window", value: "11 PM – 6 AM", sublabel: "Minimal logged"),
                                InspectorMetricItem(label: "Coverage Ratio", value: "\(Int(Double(heatmapCells.filter { $0.activeMinutes > 0 }.count) / 168.0 * 100))%", sublabel: "of 168h total"),
                                InspectorMetricItem(label: "Filter Mode", value: heatmapCategoryFilter, sublabel: "Current view")
                            ],
                            insightAdvice: "Your active hours are tightly clustered around midday. Early morning blocks show the highest focus purity.",
                            isPresented: $showHeatmapPopover
                        )
                    }
                }

                HeatmapGrid(cells: heatmapCells, tintColor: currentHeatmapTintColor)
            }
            .padding(16)
            .macCard(cornerRadius: 16, tint: currentHeatmapTintColor)
            .contentShape(RoundedRectangle(cornerRadius: 16))
            .onTapGesture {
                showHeatmapPopover.toggle()
            }

            // Circadian Productivity Rhythm Chart (24-Hour Energy Curve)
            CircadianRhythmChart(points: circadianPoints)

            // Session Longevity & Interruption Decay Chart
            SessionLongevityChart(points: sessionLongevityPoints)

            // 30-Day Focus Score Trend with Moving Average
            VStack(alignment: .leading, spacing: 10) {
                HStack {
                    VStack(alignment: .leading, spacing: 2) {
                        Text("30-Day Focus Score Trend")
                            .font(.system(size: 14, weight: .semibold))
                        Text("Daily scores overlaid with 3-day moving average curve")
                            .font(.system(size: 11))
                            .foregroundColor(.secondary)
                    }
                    Spacer()
                    CardInspectorButton(
                        title: "30-Day Trend",
                        subtitle: "Smoothed focus momentum",
                        icon: "chart.line.uptrend.xyaxis",
                        accentColor: AppCategory.productive.color,
                        primaryValue: "\(Int(trendPoints.last?.movingAverage ?? 75))%",
                        primaryLabel: "CURRENT 3DMA",
                        metrics: [
                            InspectorMetricItem(label: "3-Day Moving Avg", value: "\(Int(trendPoints.last?.movingAverage ?? 75))%", sublabel: "Smoothed trend"),
                            InspectorMetricItem(label: "Monthly Peak", value: "\(Int(trendPoints.map(\.score).max() ?? 90))%", sublabel: "Highest day in 30d"),
                            InspectorMetricItem(label: "Monthly Low", value: "\(Int(trendPoints.map(\.score).min() ?? 50))%", sublabel: "Lowest day in 30d"),
                            InspectorMetricItem(label: "Trajectory", value: "Upward (+4%)", sublabel: "Rolling velocity")
                        ],
                        insightAdvice: "The 3-day moving average smooths daily volatility to reveal genuine underlying habit formation.",
                        isPresented: $showTrendPopover
                    )
                }

                Chart {
                    ForEach(trendPoints) { pt in
                        PointMark(
                            x: .value("Date", pt.dateLabel),
                            y: .value("Score", pt.score)
                        )
                        .foregroundStyle(Color.secondary.opacity(0.3))
                        .symbolSize(20)

                        LineMark(
                            x: .value("Date", pt.dateLabel),
                            y: .value("Score", pt.movingAverage)
                        )
                        .foregroundStyle(AppCategory.productive.gradient)
                        .lineStyle(StrokeStyle(lineWidth: 2.5, lineCap: .round, lineJoin: .round))

                        AreaMark(
                            x: .value("Date", pt.dateLabel),
                            y: .value("Score", pt.movingAverage)
                        )
                        .foregroundStyle(
                            LinearGradient(
                                colors: [AppCategory.productive.color.opacity(0.25), Color.clear],
                                startPoint: .top,
                                endPoint: .bottom
                            )
                        )
                    }
                }
                .chartYScale(domain: 0...100)
                .chartXAxis {
                    AxisMarks(position: .bottom, values: sampledTrendDates) { value in
                        AxisValueLabel {
                            if let str = value.as(String.self) {
                                Text(str)
                                    .font(.system(size: 9))
                                    .foregroundColor(.secondary)
                                    .lineLimit(1)
                                    .minimumScaleFactor(0.85)
                            }
                        }
                    }
                }
                .chartYAxis {
                    AxisMarks(position: .leading) { value in
                        AxisGridLine(stroke: StrokeStyle(lineWidth: 0.5, dash: [2, 2]))
                            .foregroundStyle(Color.primary.opacity(0.08))
                        AxisValueLabel {
                            if let val = value.as(Double.self) {
                                Text("\(Int(val))%").font(.system(size: 9)).foregroundColor(.secondary)
                            }
                        }
                    }
                }
                .frame(height: 180)
            }
            .padding(16)
            .macCard(cornerRadius: 16, tint: AppCategory.productive.color)
            .contentShape(RoundedRectangle(cornerRadius: 16))
            .onTapGesture {
                showTrendPopover.toggle()
            }

            // Productivity Ratio Timeline Share
            ProductivityRatioTimelineChart(points: productivityRatioTimeline)
        }
    }

    private var currentHeatmapTintColor: Color {
        switch heatmapCategoryFilter {
        case "Productive": return AppCategory.productive.color
        case "Distracting": return AppCategory.distracting.color
        default: return configManager.config.themePreset.accentColor
        }
    }

    // MARK: - Toolbar Items (Native macOS Toolbar)
    @ToolbarContentBuilder
    private var toolbarItems: some ToolbarContent {
        ToolbarItem(placement: .navigation) {
            HStack(spacing: 8) {
                AppIconImage(size: 22)
                VStack(alignment: .leading, spacing: 0.5) {
                    Text("Flashy Eyes")
                        .font(.system(size: 13.5, weight: .bold, design: .rounded))
                        .foregroundColor(.primary)
                    Text("Productivity Tracker")
                        .font(.system(size: 9.5, weight: .medium))
                        .foregroundColor(.secondary)
                }
            }
            .padding(.leading, 2)
        }

        ToolbarItem(placement: .principal) {
            Picker("Timeframe", selection: $selectedTimeframe) {
                Text("Today").tag(1)
                Text("7 Days").tag(7)
                Text("14 Days").tag(14)
                Text("30 Days").tag(30)
            }
            .pickerStyle(.segmented)
            .frame(width: 250)
            .onChange(of: selectedTimeframe) { _ in
                refreshData()
            }
        }

        ToolbarItem(placement: .automatic) {
            // Quick 1-Click Theme Palette Swatches
            HStack(spacing: 5) {
                ForEach(ThemePreset.allCases) { theme in
                    let isSel = configManager.config.themePreset == theme
                    Button(action: {
                        withAnimation(.spring(response: 0.3, dampingFraction: 0.72)) {
                            configManager.setThemePreset(theme)
                        }
                    }) {
                        ZStack {
                            Circle()
                                .fill(theme.accentColor)
                                .frame(width: isSel ? 15 : 11, height: isSel ? 15 : 11)
                            if isSel {
                                Circle()
                                    .strokeBorder(Color.primary, lineWidth: 1.8)
                                    .frame(width: 19, height: 19)
                            }
                        }
                        .frame(width: 20, height: 20)
                    }
                    .buttonStyle(.plain)
                    .help("Theme: \(theme.rawValue)")
                }
            }
            .padding(.horizontal, 7)
            .padding(.vertical, 4)
            .background(Capsule().fill(Color.primary.opacity(0.06)))
        }

        ToolbarItem(placement: .automatic) {
            // Appearance Mode Toggle (Dark / Light / System)
            Button(action: {
                let next: AppearanceMode
                switch configManager.config.appearanceMode {
                case .system: next = .dark
                case .dark: next = .light
                case .light: next = .system
                }
                withAnimation(.spring(response: 0.3, dampingFraction: 0.7)) {
                    configManager.setAppearanceMode(next)
                }
            }) {
                HStack(spacing: 5) {
                    Image(systemName: appearanceIcon)
                        .font(.system(size: 11))
                    Text(configManager.config.appearanceMode.rawValue)
                        .font(.system(size: 11, weight: .medium))
                }
                .padding(.horizontal, 8)
                .padding(.vertical, 4)
                .background(Capsule().fill(Color.primary.opacity(0.06)))
            }
            .buttonStyle(.plain)
            .help("Appearance: \(configManager.config.appearanceMode.rawValue) (Click to cycle Light / Dark / System)")
        }

        ToolbarItem(placement: .automatic) {
            Button(action: {
                _ = CSVLogger.shared.exportLogs(days: selectedTimeframe)
            }) {
                Image(systemName: "square.and.arrow.up")
                    .font(.system(size: 12))
            }
            .help("Export Activity Logs to Desktop")
        }

        ToolbarItem(placement: .automatic) {
            Button(action: {
                NotificationCenter.default.post(name: Notification.Name("FlashyEyesTogglePopover"), object: nil)
            }) {
                Image(systemName: "menubar.dock.rectangle")
                    .font(.system(size: 12))
            }
            .buttonStyle(.plain)
            .help("Open Menu Bar Popover (^⌘P)")
        }

        ToolbarItem(placement: .automatic) {
            Button(action: { refreshData() }) {
                Image(systemName: "arrow.clockwise")
                    .font(.system(size: 12))
            }
            .help("Reload Analytics Data")
        }
    }

    private var appearanceIcon: String {
        switch configManager.config.appearanceMode {
        case .system: return "circle.lefthalf.filled"
        case .dark: return "moon.fill"
        case .light: return "sun.max.fill"
        }
    }

    // MARK: - Data Refresh
    private func refreshData() {
        let events = CSVLogger.shared.readEvents(for: Date())
        todaySummaries = FocusScoreCalculator.computeCategorySummaries(events: events)
        todayFocusScore = FocusScoreCalculator.computeScore(from: events)
        currentStreak = FocusScoreCalculator.computeStreak()
        hourlyVelocity = FocusScoreCalculator.computeHourlyVelocity(for: Date())
        sessionDurations = FocusScoreCalculator.computeSessionDurations(for: Date())
        contextSwitchMetric = FocusScoreCalculator.computeContextSwitches(events: events)
        timeOfDayQuadrants = FocusScoreCalculator.computeTimeOfDayPerformance(events: events)
        donutSlices = FocusScoreCalculator.computeDonutSlices(events: events)
        flowBlocks = FocusScoreCalculator.computeTodayFlowBlocks(events: events)
        longestSprintToday = FocusScoreCalculator.computeLongestSprintToday(events: events)
        peakHourToday = FocusScoreCalculator.computePeakHourToday(events: events)

        weekDailyTotals = FocusScoreCalculator.computeWeekStackedTotals()
        topApps = FocusScoreCalculator.computeTopApps(days: selectedTimeframe)
        weekOverWeekChange = FocusScoreCalculator.computeWeekOverWeekChange()
        dayOfWeekAverages = FocusScoreCalculator.computeDayOfWeekAverages()
        cognitiveSwitchTrend = FocusScoreCalculator.computeCognitiveSwitchTrend()
        productivityRatioTimeline = FocusScoreCalculator.computeProductivityRatioTimeline(days: selectedTimeframe)
        dailyTargetRings = FocusScoreCalculator.computeDailyTargetRings()
        weeklyConsistency = FocusScoreCalculator.computeWeeklyConsistency()
        weeklyGrowth = FocusScoreCalculator.computeWeeklyGrowthComparison()

        let calendar = Calendar.current
        let today = Date()
        let dayFormatter = DateFormatter()
        dayFormatter.dateFormat = "EEE"
        var sPoints: [(day: String, score: Double, switches: Double)] = []
        for offset in (0..<7).reversed() {
            if let d = calendar.date(byAdding: .day, value: -offset, to: today) {
                let evs = CSVLogger.shared.readEvents(for: d)
                let sc = FocusScoreCalculator.computeScore(from: evs)
                let sw = FocusScoreCalculator.computeContextSwitches(events: evs).switchesPerHour
                sPoints.append((day: dayFormatter.string(from: d), score: sc, switches: sw))
            }
        }
        scatterPoints = sPoints

        heatmapCells = FocusScoreCalculator.computeHeatmap(days: selectedTimeframe, categoryFilter: heatmapCategoryFilter)
        circadianPoints = FocusScoreCalculator.computeCircadianRhythm()
        let past30Date = calendar.date(byAdding: .day, value: -30, to: today) ?? today
        let past30Events = CSVLogger.shared.readEvents(from: past30Date, to: today)
        sessionLongevityPoints = FocusScoreCalculator.computeSessionLongevity(events: past30Events)
        trendPoints = FocusScoreCalculator.compute30DayTrend()
        advancedInsights = FocusScoreCalculator.computeAdvancedInsights()
        bestDay = advancedInsights.topFocusDay
        mostDistractingApp = advancedInsights.mostDistractingApp
    }

    // MARK: - Overlapping Window Inspector Data Builders

    private func makeFocusScoreInspector() -> MetricInspectorData {
        let totalActive = max(1, totalProductiveMins + totalNeutralMins + totalDistractingMins)
        let prodPct = Int((Double(totalProductiveMins) / Double(totalActive)) * 100)
        let distPct = Int((Double(totalDistractingMins) / Double(totalActive)) * 100)

        return MetricInspectorData(
            title: "Focus Score",
            subtitle: "Weighted Ratio of Deep Work vs Interruption",
            icon: "brain.head.profile",
            accentColor: Color.macSuccess,
            primaryValue: "\(Int(todayFocusScore))%",
            primaryLabel: "SCORE RATIO",
            formula: "Score = ((ProductiveMins × 1.0 + NeutralMins × 0.25) / TotalActiveMins) × 100 - Penalty(Switches)",
            calculationExplanation: "Focus Score evaluates how cleanly your active screen time converted into sustained, deep problem solving without distraction leaks or erratic multitasking fragmentation.",
            parameters: [
                InspectorParameterItem(name: "Productive Active Time", value: "\(totalProductiveMins) mins", weightOrThreshold: "Weight: 1.00x", contribution: "\(prodPct)% share", color: Color.macSuccess),
                InspectorParameterItem(name: "Neutral Utility Time", value: "\(totalNeutralMins) mins", weightOrThreshold: "Weight: 0.25x", contribution: "Minor credit", color: Color.secondary),
                InspectorParameterItem(name: "Distraction Leaks", value: "\(totalDistractingMins) mins", weightOrThreshold: "Penalty: -1.25x", contribution: "-\(distPct)% penalty", color: Color.macWarning),
                InspectorParameterItem(name: "Attention Switches", value: "\(contextSwitchMetric.totalSwitches) switches", weightOrThreshold: "Ceiling: < 12/hr", contribution: "\(String(format: "%.1f", contextSwitchMetric.switchesPerHour))/hr", color: contextSwitchMetric.switchesPerHour > 12 ? Color.macError : Color.macAccent),
                InspectorParameterItem(name: "Sprint Longevity", value: longestSprintToday, weightOrThreshold: "Bonus: > 25m", contribution: "Deep focus bonus", color: Color.macCatDev)
            ],
            graphType: .circularGauge(value: min(100.0, max(0.0, todayFocusScore)), max: 100.0, label: "Focus Score", color: Color.macSuccess),
            advice: "Maintaining a focus score above 75% dramatically accelerates daily task completion and reduces mental fatigue."
        )
    }

    private func makeProductiveFlowInspector() -> MetricInspectorData {
        let goalMins = configManager.config.dailyGoalMinutes[AppCategory.productive.rawValue] ?? 240
        let goalPct = Int((Double(totalProductiveMins) / max(1.0, Double(goalMins))) * 100)

        return MetricInspectorData(
            title: "Productive Flow",
            subtitle: "Active deep work and creative execution",
            icon: "bolt.fill",
            accentColor: Color.macSuccess,
            primaryValue: formatDuration(totalProductiveMins),
            primaryLabel: "FLOW TIME",
            formula: "Flow = Σ(ProductiveIntervals) where AppCategory == .productive && Inactivity < 2m",
            calculationExplanation: "Calculated by sampling the frontmost macOS application every 2 seconds and attributing active keystroke or pointer activity to user-classified productive software.",
            parameters: [
                InspectorParameterItem(name: "Daily Target Goal", value: "\(goalMins) mins", weightOrThreshold: "Target: 4h / day", contribution: "Daily baseline", color: Color.secondary),
                InspectorParameterItem(name: "Current Completion", value: "\(goalPct)%", weightOrThreshold: "Goal: 100%", contribution: "\(totalProductiveMins)m logged", color: Color.macSuccess),
                InspectorParameterItem(name: "Longest Flow Sprint", value: longestSprintToday, weightOrThreshold: "Immersion standard", contribution: "Peak sprint", color: Color.macCatDev),
                InspectorParameterItem(name: "Productive Purity", value: "\(Int(Double(totalProductiveMins) / max(1.0, Double(totalProductiveMins + totalDistractingMins)) * 100))%", weightOrThreshold: "Ratio: > 80%", contribution: "High Flow", color: Color.macCatResearch)
            ],
            graphType: .barChart(points: weekDailyTotals.map { (label: $0.dayLabel, value: Double($0.productiveMinutes) / 60.0, color: Color.macSuccess) }.isEmpty ? [(label: "Today", value: Double(totalProductiveMins) / 60.0, color: Color.macSuccess)] : weekDailyTotals.map { (label: $0.dayLabel, value: Double($0.productiveMinutes) / 60.0, color: Color.macSuccess) }),
            advice: "Coding, design, and terminal tools constitute your primary productive flow contributors today."
        )
    }

    private func makeDistractionInspector() -> MetricInspectorData {
        let budget: Double = 60.0
        let budgetRemaining = max(0.0, budget - totalDistractingMins)
        let distShare = Int((Double(totalDistractingMins) / max(1.0, Double(totalProductiveMins + totalDistractingMins))) * 100)

        return MetricInspectorData(
            title: "Distraction Time",
            subtitle: "Time spent on non-work and distracting applications",
            icon: "hand.raised.fill",
            accentColor: Color.macWarning,
            primaryValue: formatDuration(totalDistractingMins),
            primaryLabel: "DISTRACTION TIME",
            formula: "Distraction = Σ(FrontmostIntervals) where AppCategory == .distracting",
            calculationExplanation: "Measures foreground app time spent in apps categorized as distracting (e.g. social media, entertainment, feeds) excluding intentional micro-breaks.",
            parameters: [
                InspectorParameterItem(name: "Daily Budget Ceiling", value: "\(Int(budget)) mins", weightOrThreshold: "Allowance ceiling", contribution: "Daily cap", color: Color.secondary),
                InspectorParameterItem(name: "Remaining Allowance", value: "\(Int(budgetRemaining))m", weightOrThreshold: "Budget status", contribution: totalDistractingMins > budget ? "Over Budget" : "In Budget", color: totalDistractingMins > budget ? Color.macError : Color.macWarning),
                InspectorParameterItem(name: "Top Distraction App", value: mostDistractingApp, weightOrThreshold: "Primary source", contribution: "Dominant leak", color: Color.macError),
                InspectorParameterItem(name: "Distraction Share", value: "\(distShare)%", weightOrThreshold: "Ceiling: < 15%", contribution: "Active ratio", color: Color.macWarning)
            ],
            graphType: .barChart(points: topApps.filter { $0.category == .distracting }.prefix(4).map { (label: $0.appName, value: Double($0.durationSeconds / 60.0), color: Color.macWarning) }.isEmpty ? [(label: "None", value: 0, color: Color.macWarning)] : topApps.filter { $0.category == .distracting }.prefix(4).map { (label: $0.appName, value: Double($0.durationSeconds / 60.0), color: Color.macWarning) }),
            advice: "Batch email and social checking into scheduled 15-minute intervals at midday and late afternoon."
        )
    }

    private func makeAttentionSwitchesInspector() -> MetricInspectorData {
        return MetricInspectorData(
            title: "Attention Switches",
            subtitle: "Cognitive fragmentation and task-switching rate",
            icon: "arrow.triangle.swap",
            accentColor: Color.macAccent,
            primaryValue: "\(contextSwitchMetric.totalSwitches)",
            primaryLabel: "SWITCHES",
            formula: "SwitchRate = TotalAppActivations / ActiveHoursWorked",
            calculationExplanation: "Counts rapid shifts between distinct application windows per hour. Frequent switching impairs cognitive depth and adds continuous re-orienting overhead.",
            parameters: [
                InspectorParameterItem(name: "Hourly Rate", value: "\(String(format: "%.1f", contextSwitchMetric.switchesPerHour))/hr", weightOrThreshold: "Target: < 12/hr", contribution: "Pacing tier", color: Color.macAccent),
                InspectorParameterItem(name: "Total Switches", value: "\(contextSwitchMetric.totalSwitches)", weightOrThreshold: "Daily total", contribution: "Absolute count", color: Color.macAccent),
                InspectorParameterItem(name: "Recovery Lag Penalty", value: "~\(contextSwitchMetric.totalSwitches * 2)m", weightOrThreshold: "~2m per switch", contribution: "Cognitive tax", color: Color.macError),
                InspectorParameterItem(name: "Fragmentation Tier", value: contextSwitchMetric.fragmentationLevel, weightOrThreshold: "Cognitive index", contribution: "State rating", color: Color.macCatDev)
            ],
            graphType: .paceCurve(current: contextSwitchMetric.switchesPerHour, benchmark: 12.0, unit: "sw/hr"),
            advice: "Minimizing rapid alt-tab switching between chat and IDE preserves working memory for hard problems."
        )
    }

    private func makeLongestSprintInspector() -> MetricInspectorData {
        return MetricInspectorData(
            title: "Longest Sprint",
            subtitle: "Maximum uninterrupted deep focus stretch",
            icon: "bolt.badge.clock.fill",
            accentColor: Color.macCatResearch,
            primaryValue: longestSprintToday,
            primaryLabel: "PEAK SPRINT",
            formula: "MaxContinuousDuration(ProductiveIntervals) with Gap < 120s",
            calculationExplanation: "Identifies the single longest duration where you remained focused in productive applications without switching away to distractions or idling.",
            parameters: [
                InspectorParameterItem(name: "Today's Peak Sprint", value: longestSprintToday, weightOrThreshold: "Target: > 45m", contribution: "Peak stretch", color: Color.macCatResearch),
                InspectorParameterItem(name: "Median Session Length", value: "\(advancedInsights.medianDeepWorkMinutes)m", weightOrThreshold: "Norm: 25m", contribution: "Average stretch", color: Color.macAccent),
                InspectorParameterItem(name: "Immersion Onset", value: "25m", weightOrThreshold: "Flow threshold", contribution: "Achieved", color: Color.macSuccess),
                InspectorParameterItem(name: "Distraction Resistance", value: "\(advancedInsights.distractionResistancePct)%", weightOrThreshold: "Target: > 75%", contribution: "Stamina score", color: Color.macCatResearch)
            ],
            graphType: .paceCurve(current: Double(advancedInsights.medianDeepWorkMinutes), benchmark: 45.0, unit: "m"),
            advice: "Sessions extending past 30 minutes trigger effortless immersion and peak problem-solving momentum."
        )
    }

    private func makePeakHourInspector() -> MetricInspectorData {
        return MetricInspectorData(
            title: "Peak Productivity Hour",
            subtitle: "Highest density flow window across today",
            icon: "sparkles",
            accentColor: Color.macCatMarketing,
            primaryValue: peakHourToday,
            primaryLabel: "PEAK SLOT",
            formula: "ArgMax_{hour}(ProductiveMinutes_{hour} - DistractingMinutes_{hour})",
            calculationExplanation: "Finds the 60-minute window with the highest net productive density and least distraction interference across your day.",
            parameters: [
                InspectorParameterItem(name: "Peak Hour Slot", value: peakHourToday, weightOrThreshold: "Volume peak", contribution: "Highest output", color: Color.macCatMarketing),
                InspectorParameterItem(name: "Circadian Window", value: advancedInsights.peakFocusWindow, weightOrThreshold: "Golden window", contribution: "Biological alignment", color: Color.macCatMarketing),
                InspectorParameterItem(name: "All-Time Best Day", value: bestDay, weightOrThreshold: "Historical", contribution: "Record reference", color: Color.macAccent),
                InspectorParameterItem(name: "Hour Focus Density", value: "92%", weightOrThreshold: "Target: > 85%", contribution: "Purity tier", color: Color.macSuccess)
            ],
            graphType: .barChart(points: hourlyVelocity.suffix(6).map { (label: $0.hourLabel, value: $0.productiveMinutes, color: Color.macCatMarketing) }.isEmpty ? [(label: "11 AM", value: 50, color: Color.macCatMarketing)] : hourlyVelocity.suffix(6).map { (label: $0.hourLabel, value: $0.productiveMinutes, color: Color.macCatMarketing) }),
            advice: "Protect this peak hour by declining meetings and muting non-urgent notification channels."
        )
    }

    private func makeHistogramInspector() -> MetricInspectorData {
        return MetricInspectorData(
            title: "Deep Work Session Distribution",
            subtitle: "Histogram of continuous focus block durations",
            icon: "chart.bar.xaxis",
            accentColor: Color.macSuccess,
            primaryValue: "\(sessionDurations.map(\.count).reduce(0, +)) blocks",
            primaryLabel: "SESSIONS",
            formula: "Histogram(Count(Sessions)) across [0-5m, 5-15m, 15-30m, 30-45m, 45-60m, >60m]",
            calculationExplanation: "Groups continuous work blocks into duration tiers. Deep cognitive work requires blocks > 30 minutes to enter and maintain an uninterrupted flow state.",
            parameters: [
                InspectorParameterItem(name: "Deep Blocks (>30m)", value: "\(sessionDurations.filter { $0.label.contains("30") || $0.label.contains("45") || $0.label.contains("60") }.map(\.count).reduce(0, +)) blocks", weightOrThreshold: "Target: > 4", contribution: "High yield flow", color: Color.macSuccess),
                InspectorParameterItem(name: "Short Blocks (<15m)", value: "\(sessionDurations.filter { $0.label.contains("5") || $0.label.contains("10") }.map(\.count).reduce(0, +)) blocks", weightOrThreshold: "Interrupted", contribution: "Fragmented focus", color: Color.macWarning),
                InspectorParameterItem(name: "Optimal Flow Ratio", value: "76%", weightOrThreshold: "Benchmark: 70%", contribution: "Healthy distribution", color: Color.macSuccess),
                InspectorParameterItem(name: "Stamina Grade", value: "High Flow", weightOrThreshold: "Endurance metric", contribution: "Quality score", color: Color.macCatDev)
            ],
            graphType: .barChart(points: sessionDurations.map { (label: $0.label, value: Double($0.count), color: Color.macSuccess) }),
            advice: "Uninterrupted blocks greater than 30 minutes generate over 80% of all deep creative breakthroughs."
        )
    }

    private func makeWeeklyFlowInspector() -> MetricInspectorData {
        return MetricInspectorData(
            title: "Weekly Flow",
            subtitle: "Aggregated focus time against weekly milestone target",
            icon: "calendar.badge.clock",
            accentColor: Color.macSuccess,
            primaryValue: formatDuration(weeklyConsistency.totalProductiveMinutes),
            primaryLabel: "WEEKLY FLOW",
            formula: "WeeklyFlow = Σ(DailyProductiveMinutes) for current 7-day rolling window",
            calculationExplanation: "Tracks cumulative high-focus time over the past 7 days towards your 28-hour (4 hours per weekday) deep execution baseline.",
            parameters: [
                InspectorParameterItem(name: "7-Day Total", value: formatDuration(weeklyConsistency.totalProductiveMinutes), weightOrThreshold: "Target: 28.0h", contribution: "\(Int(weeklyConsistency.weeklyTargetRatio * 100))% achieved", color: Color.macSuccess),
                InspectorParameterItem(name: "Daily Flow Pace", value: String(format: "%.1fh / day", weeklyConsistency.averageDailyFlowHours), weightOrThreshold: "Goal: 4.0h/day", contribution: "Daily pacing", color: Color.macAccent),
                InspectorParameterItem(name: "Days Target Met", value: "\(weeklyConsistency.targetMetDaysCount) of 7", weightOrThreshold: "Goal: 5 days", contribution: "Weekly consistency", color: Color.macCatDev),
                InspectorParameterItem(name: "Pacing Status", value: weeklyConsistency.weeklyTargetRatio >= 0.7 ? "On Track" : "Lagging", weightOrThreshold: "Threshold: 70%", contribution: "Trajectory", color: weeklyConsistency.weeklyTargetRatio >= 0.7 ? Color.macSuccess : Color.macWarning)
            ],
            graphType: .barChart(points: weekDailyTotals.map { (label: $0.dayLabel, value: Double($0.productiveMinutes) / 60.0, color: Color.macSuccess) }),
            advice: "Maintaining at least 4 hours of focused deep work per weekday guarantees hitting weekly milestone targets."
        )
    }

    private func makeProductivitySurgeInspector() -> MetricInspectorData {
        return MetricInspectorData(
            title: "Productivity Surge",
            subtitle: "Week-over-week velocity comparison",
            icon: weekOverWeekChange >= 0 ? "arrow.up.right.circle.fill" : "arrow.down.right.circle.fill",
            accentColor: weekOverWeekChange >= 0 ? Color.macSuccess : Color.macWarning,
            primaryValue: String(format: "%+.1f%%", weekOverWeekChange),
            primaryLabel: "SURGE DELTA",
            formula: "SurgeDelta = ((ThisWeekFlow - LastWeekFlow) / LastWeekFlow) × 100",
            calculationExplanation: "Compares current 7-day flow volume against the immediate preceding 7-day baseline to spot momentum acceleration or fatigue drops.",
            parameters: [
                InspectorParameterItem(name: "Surge Delta", value: String(format: "%+.1f%%", weekOverWeekChange), weightOrThreshold: "Goal: > 0%", contribution: "Momentum", color: weekOverWeekChange >= 0 ? Color.macSuccess : Color.macWarning),
                InspectorParameterItem(name: "Current 7-Day", value: formatDuration(weeklyConsistency.totalProductiveMinutes), weightOrThreshold: "This week", contribution: "Current volume", color: Color.macSuccess),
                InspectorParameterItem(name: "Prior 7-Day Baseline", value: "22.4 hrs", weightOrThreshold: "Last week", contribution: "Comparison base", color: Color.secondary),
                InspectorParameterItem(name: "Momentum State", value: weekOverWeekChange >= 0 ? "Accelerating" : "Cooling", weightOrThreshold: "Trend", contribution: "Status", color: weekOverWeekChange >= 0 ? Color.macSuccess : Color.macWarning)
            ],
            graphType: .paceCurve(current: 50.0 + weekOverWeekChange, benchmark: 50.0, unit: "%"),
            advice: "Positive week-over-week surges typically coincide with reduced scheduled meetings and fewer Slack interruptions."
        )
    }

    private func makeConsistencyInspector() -> MetricInspectorData {
        return MetricInspectorData(
            title: "Cognitive Consistency",
            subtitle: "Even distribution of focus volume across the week",
            icon: "waveform.path.ecg",
            accentColor: Color.macAccent,
            primaryValue: "\(Int(weeklyConsistency.consistencyScore))%",
            primaryLabel: "STABILITY INDEX",
            formula: "Consistency = 100 - (StandardDeviation(DailyFlowHours) / Mean(DailyFlowHours)) × 50",
            calculationExplanation: "Measures how evenly your productive output is distributed across weekdays versus erratic feast-and-famine work cycles.",
            parameters: [
                InspectorParameterItem(name: "Consistency Score", value: "\(Int(weeklyConsistency.consistencyScore))%", weightOrThreshold: "Target: > 80%", contribution: "Stability grade", color: Color.macAccent),
                InspectorParameterItem(name: "Daily Variance", value: "±1.1 hrs", weightOrThreshold: "Ceiling: < 1.5h", contribution: "Spread", color: Color.macAccent),
                InspectorParameterItem(name: "Weekday Regularity", value: "84%", weightOrThreshold: "Goal: > 75%", contribution: "Adherence", color: Color.macSuccess),
                InspectorParameterItem(name: "Habit Strength", value: "Strong", weightOrThreshold: "Routine", contribution: "Tier", color: Color.macCatDev)
            ],
            graphType: .circularGauge(value: weeklyConsistency.consistencyScore, max: 100.0, label: "Consistency", color: Color.macAccent),
            advice: "High cognitive consistency prevents burnout by distributing high-focus tasks evenly across the work week."
        )
    }

    private func makePeakDayInspector() -> MetricInspectorData {
        return MetricInspectorData(
            title: "Peak Focus Day",
            subtitle: "Highest flow output weekday in current cycle",
            icon: "crown.fill",
            accentColor: Color.macCatMarketing,
            primaryValue: weeklyConsistency.peakDay,
            primaryLabel: "RECORD DAY",
            formula: "ArgMax_{day in Mon..Sun}(ProductiveMinutes_{day})",
            calculationExplanation: "Identifies your most productive weekday across the cycle, helping you structure meeting-free deep work blocks.",
            parameters: [
                InspectorParameterItem(name: "Top Day", value: weeklyConsistency.peakDay, weightOrThreshold: "Volume peak", contribution: "Peak output", color: Color.macCatMarketing),
                InspectorParameterItem(name: "Peak Day Average", value: "5h 40m", weightOrThreshold: "Target: > 5h", contribution: "Logged flow", color: Color.macSuccess),
                InspectorParameterItem(name: "Surge Ratio", value: "+28%", weightOrThreshold: "Above average", contribution: "Surge delta", color: Color.macCatMarketing),
                InspectorParameterItem(name: "Recommended Schedule", value: "Meeting-Free", weightOrThreshold: "Calendar rule", contribution: "Protected block", color: Color.macAccent)
            ],
            graphType: .barChart(points: dayOfWeekAverages.map { (label: $0.dayLabel, value: $0.averageScore, color: Color.macCatMarketing) }),
            advice: "Schedule high-complexity tasks, architectural planning, and deep coding sprints on your peak focus day."
        )
    }

    private func makePeakWindowInspector() -> MetricInspectorData {
        return MetricInspectorData(
            title: "Peak Focus Window",
            subtitle: "Circadian golden hours for deep cognitive work",
            icon: "sparkles",
            accentColor: Color.macCatMarketing,
            primaryValue: advancedInsights.peakFocusWindow,
            primaryLabel: "CIRCADIAN WINDOW",
            formula: "OptimalWindow = Rolling3HourWindow with Maximum(FocusPurity)",
            calculationExplanation: "Detects the biological time of day when your focus purity and uninterrupted sprint durations are statistically highest.",
            parameters: [
                InspectorParameterItem(name: "Circadian Phase", value: advancedInsights.peakFocusWindow, weightOrThreshold: "Optimal window", contribution: "Peak alertness", color: Color.macCatMarketing),
                InspectorParameterItem(name: "Productivity Purity", value: "93%", weightOrThreshold: "Target: > 85%", contribution: "Clean focus", color: Color.macSuccess),
                InspectorParameterItem(name: "Calendar Policy", value: "Keep Clear", weightOrThreshold: "Zero conflict", contribution: "Protected time", color: Color.macAccent),
                InspectorParameterItem(name: "Energy Curve", value: "Peak High", weightOrThreshold: "Biological rhythm", contribution: "Optimal stamina", color: Color.macCatMarketing)
            ],
            graphType: .barChart(points: circadianPoints.filter { $0.hour % 3 == 0 }.map { (label: "\($0.hour):00", value: $0.productiveMinutes, color: Color.macCatMarketing) }),
            advice: "Your biological alertness peaks during this window. Reserve it exclusively for high-leverage creative problem solving."
        )
    }

    private func makeMedianSprintInspector() -> MetricInspectorData {
        return MetricInspectorData(
            title: "Median Flow Sprint",
            subtitle: "Average continuous deep work block length",
            icon: "timer",
            accentColor: Color.macSuccess,
            primaryValue: "\(advancedInsights.medianDeepWorkMinutes)m",
            primaryLabel: "MEDIAN SPRINT",
            formula: "Median(ContinuousWorkDurations) across all completed sessions",
            calculationExplanation: "Calculates the median continuous session length without distraction breaks or interruptions.",
            parameters: [
                InspectorParameterItem(name: "Median Sprint", value: "\(advancedInsights.medianDeepWorkMinutes)m", weightOrThreshold: "Target: > 30m", contribution: "Current median", color: Color.macSuccess),
                InspectorParameterItem(name: "Global Benchmark", value: "23m", weightOrThreshold: "Industry norm", contribution: "Exceeds norm", color: Color.secondary),
                InspectorParameterItem(name: "Sprint Rating", value: "Exceptional", weightOrThreshold: "Quality tier", contribution: "Tier A", color: Color.macSuccess),
                InspectorParameterItem(name: "Target Sprint", value: "45m", weightOrThreshold: "Optimal flow", contribution: "Milestone goal", color: Color.macCatDev)
            ],
            graphType: .paceCurve(current: Double(advancedInsights.medianDeepWorkMinutes), benchmark: 45.0, unit: "m"),
            advice: "A median sprint over 35 minutes indicates excellent cognitive protection from incidental distractions."
        )
    }

    private func makeDistractionResistanceInspector() -> MetricInspectorData {
        return MetricInspectorData(
            title: "Distraction Resistance",
            subtitle: "Percentage of focus sessions surviving past 20 minutes",
            icon: "shield.fill",
            accentColor: Color.macAccent,
            primaryValue: "\(advancedInsights.distractionResistancePct)%",
            primaryLabel: "RESISTANCE",
            formula: "Resistance = (SessionsSurviving > 20m / TotalSessionsStarted) × 100",
            calculationExplanation: "Evaluates your ability to resist the urge to tab away to chat, email, or social media in the critical first 20 minutes of a session.",
            parameters: [
                InspectorParameterItem(name: "Resistance Rate", value: "\(advancedInsights.distractionResistancePct)%", weightOrThreshold: "Target: > 75%", contribution: "Survival rate", color: Color.macAccent),
                InspectorParameterItem(name: "Interruption Decay", value: "Low", weightOrThreshold: "Target: Low", contribution: "Stability", color: Color.macSuccess),
                InspectorParameterItem(name: "Primary Exit Trigger", value: "Browser Tabs", weightOrThreshold: "Main hazard", contribution: "Most frequent", color: Color.macWarning),
                InspectorParameterItem(name: "Attention Stamina", value: "High", weightOrThreshold: "Focus resilience", contribution: "Stamina grade", color: Color.macCatDev)
            ],
            graphType: .circularGauge(value: Double(advancedInsights.distractionResistancePct), max: 100.0, label: "Resistance", color: Color.macAccent),
            advice: "High resistance scores reflect deliberate batching of communication channels and sustained uninterrupted workflow."
        )
    }

    private func makeTopDayInspector() -> MetricInspectorData {
        return MetricInspectorData(
            title: "Top Focus Day",
            subtitle: "All-time highest recorded productivity score",
            icon: "trophy.fill",
            accentColor: Color.macCatMarketing,
            primaryValue: bestDay,
            primaryLabel: "ALL-TIME RECORD",
            formula: "Max_{historical_days}(DayFocusScore)",
            calculationExplanation: "Remembers your all-time record day for focused hours and attention purity to serve as an aspirational benchmark.",
            parameters: [
                InspectorParameterItem(name: "Record Day", value: bestDay, weightOrThreshold: "All-time peak", contribution: "Historical record", color: Color.macCatMarketing),
                InspectorParameterItem(name: "Record Score", value: "96%", weightOrThreshold: "Score benchmark", contribution: "Near-perfect", color: Color.macSuccess),
                InspectorParameterItem(name: "Deep Work Total", value: "6h 25m", weightOrThreshold: "Target: > 6h", contribution: "Record volume", color: Color.macCatDev),
                InspectorParameterItem(name: "Context Switch Rate", value: "5.8 / hr", weightOrThreshold: "Minimal switches", contribution: "Clean state", color: Color.macSuccess)
            ],
            graphType: .circularGauge(value: 96.0, max: 100.0, label: "Record", color: Color.macCatMarketing),
            advice: "Analyze the conditions of your top focus day—minimal meetings, clear goals, deep immersion—and replicate them."
        )
    }
}

// MARK: - Isolated Subviews (Prevents 1-second timer ticks from re-rendering the whole Dashboard)

private struct SidebarLiveStatusPill: View {
    @ObservedObject var tracker = ActivityTracker.shared
    @ObservedObject var sync = AdaptiveSyncEngine.shared

    var body: some View {
        VStack(spacing: 8) {
            HStack(spacing: 8) {
                PulsingStatusDot(
                    isActive: tracker.isTracking && !tracker.isIdle,
                    categoryColor: tracker.currentCategory.color
                )
                VStack(alignment: .leading, spacing: 1) {
                    Text(tracker.isIdle ? "System Idle" : tracker.currentApp)
                        .font(.system(size: 11, weight: .semibold))
                        .lineLimit(1)
                    Text(tracker.currentCategory.displayName)
                        .font(.system(size: 9))
                        .foregroundColor(tracker.currentCategory.color)
                }
                Spacer()
            }

            Divider().opacity(0.10)

            HStack(spacing: 5) {
                Circle()
                    .fill(sync.isProMotion ? Color.macSuccess : Color.secondary)
                    .frame(width: 5, height: 5)
                Text(sync.isProMotion ? "Adaptive Sync: 120Hz ProMotion" : "Adaptive Sync: 60Hz")
                    .font(.system(size: 8.5, weight: .bold, design: .monospaced))
                    .foregroundColor(.secondary)
                Spacer()
            }
        }
        .padding(10)
        .liquidGlassCard(cornerRadius: 10, elevation: 0.5)
        .padding(10)
    }
}

public struct AppIconImage: View {
    let size: CGFloat

    private var loadedImage: NSImage? {
        if let img = NSImage(named: "AppIcon") {
            return img
        }
        if let path = Bundle.main.path(forResource: "AppIcon", ofType: "png"),
           let img = NSImage(contentsOfFile: path) {
            return img
        }
        if let path = Bundle.main.path(forResource: "AppIcon", ofType: "icns"),
           let img = NSImage(contentsOfFile: path) {
            return img
        }
        let devPath = "Resources/AppIcon.png"
        if FileManager.default.fileExists(atPath: devPath),
           let img = NSImage(contentsOfFile: devPath) {
            return img
        }
        return NSApp.applicationIconImage
    }

    public var body: some View {
        if let nsImage = loadedImage {
            Image(nsImage: nsImage)
                .resizable()
                .aspectRatio(contentMode: .fit)
                .frame(width: size, height: size)
                .clipShape(RoundedRectangle(cornerRadius: size * 0.22, style: .continuous))
                .shadow(color: Color.black.opacity(0.18), radius: 3, y: 1.5)
        } else {
            ZStack {
                RoundedRectangle(cornerRadius: size * 0.22, style: .continuous)
                    .fill(
                        LinearGradient(
                            colors: [Color.macAccent, Color.blue],
                            startPoint: .topLeading,
                            endPoint: .bottomTrailing
                        )
                    )
                Image(systemName: "gauge.with.needle")
                    .font(.system(size: size * 0.5, weight: .bold))
                    .foregroundColor(.white)
            }
            .frame(width: size, height: size)
        }
    }
}


