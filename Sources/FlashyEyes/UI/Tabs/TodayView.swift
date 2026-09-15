import SwiftUI
import Charts

public struct TodayView: View {
    public var summaries: [CategorySummary]
    public var focusScore: Double
    public var streak: Int
    public var hourlyVelocity: [HourlyVelocityPoint] = []

    @State private var selectedCategoryFilter: AppCategory? = nil
    @State private var hoveredCategory: AppCategory? = nil
    @State private var isChartLoaded: Bool = false
    @State private var hoveredHour: Int? = nil

    public var body: some View {
        VStack(alignment: .leading, spacing: 24) {
            // Major Section 1: Today's Focus
            VStack(alignment: .leading, spacing: 12) {
                VStack(alignment: .leading, spacing: 2) {
                    Text("Today's Focus")
                        .font(.system(size: 16, weight: .bold))
                    Text("Real-time focus rating and consecutive streak")
                        .font(.subheadline)
                        .foregroundColor(.secondary)
                }

                FocusScoreRing(score: focusScore, streak: streak)
            }

            // Major Section 2: Pomodoro Focus Timer (isolated)
            VStack(alignment: .leading, spacing: 12) {
                VStack(alignment: .leading, spacing: 2) {
                    Text("Focus Session")
                        .font(.system(size: 16, weight: .bold))
                    Text("Interval timer for sustained uninterrupted work")
                        .font(.subheadline)
                        .foregroundColor(.secondary)
                }

                TodayPomodoroCard()
            }

            // Major Section 3: Category Distribution & Breakdown
            VStack(alignment: .leading, spacing: 12) {
                HStack {
                    VStack(alignment: .leading, spacing: 2) {
                        Text("Time Distribution")
                            .font(.system(size: 16, weight: .bold))
                        Text("Time spent across application categories")
                            .font(.subheadline)
                            .foregroundColor(.secondary)
                    }
                    Spacer()
                    if selectedCategoryFilter != nil {
                        Button("Clear filter") {
                            withAnimation(.spring(response: 0.3, dampingFraction: 0.7)) {
                                selectedCategoryFilter = nil
                            }
                        }
                        .font(.system(size: 12, weight: .medium))
                        .buttonStyle(.plain)
                        .foregroundColor(.accentColor)
                    }
                }

                categoryChartCard

                breakdownCard
            }
        }
        .padding(.vertical, 4)
        .onAppear {
            withAnimation(.easeOut(duration: 0.5)) {
                isChartLoaded = true
            }
        }
    }

    // MARK: - Hourly Velocity Mini Chart
    private var hourlyVelocityCard: some View {
        VStack(alignment: .leading, spacing: 12) {
            let peakPoint = hourlyVelocity.max(by: { $0.productiveMinutes < $1.productiveMinutes })
            let totalProdMinutes = hourlyVelocity.reduce(0) { $0 + $1.productiveMinutes }
            let activePoint = hoveredHour != nil ? hourlyVelocity.first(where: { $0.hour == hoveredHour }) : nil

            // High-Tech Telemetry HUD Header
            VStack(alignment: .leading, spacing: 6) {
                HStack(alignment: .center) {
                    if let pt = activePoint {
                        // Hovered state telemetry
                        HStack(spacing: 6) {
                            Text(pt.hourLabel)
                                .font(.system(size: 11, weight: .heavy, design: .monospaced))
                                .foregroundColor(.primary)

                            Text("•")
                                .font(.system(size: 8))
                                .foregroundColor(.secondary)

                            HStack(spacing: 3) {
                                Circle().fill(Color.macSuccess).frame(width: 5, height: 5)
                                Text("\(Int(pt.productiveMinutes))m")
                                    .font(.system(size: 10, weight: .bold, design: .monospaced))
                                    .foregroundColor(Color.macSuccess)
                            }

                            if pt.distractingMinutes > 0 {
                                HStack(spacing: 3) {
                                    Circle().fill(Color.macDestructive).frame(width: 5, height: 5)
                                    Text("\(Int(pt.distractingMinutes))m")
                                        .font(.system(size: 10, weight: .bold, design: .monospaced))
                                        .foregroundColor(Color.macDestructive)
                                }
                            }
                        }
                        .padding(.horizontal, 8)
                        .padding(.vertical, 3.5)
                        .background(Capsule().fill(Color.primary.opacity(0.06)))
                    } else {
                        // Default state telemetry badges
                        HStack(spacing: 6) {
                            if let peak = peakPoint, peak.productiveMinutes > 0 {
                                HStack(spacing: 3) {
                                    Image(systemName: "bolt.fill")
                                        .font(.system(size: 8.5))
                                        .foregroundColor(Color.macWarning)
                                    Text("PEAK: \(peak.hourLabel)")
                                        .font(.system(size: 9.5, weight: .bold, design: .monospaced))
                                        .foregroundColor(.primary)
                                }
                                .padding(.horizontal, 7)
                                .padding(.vertical, 3.5)
                                .background(Capsule().fill(Color.macWarning.opacity(0.12)))
                            }

                            let hours = Int(totalProdMinutes) / 60
                            let mins = Int(totalProdMinutes) % 60
                            HStack(spacing: 3) {
                                Circle()
                                    .fill(Color.macSuccess)
                                    .frame(width: 5, height: 5)
                                Text("\(hours > 0 ? "\(hours)h " : "")\(mins)m FOCUS")
                                    .font(.system(size: 9.5, weight: .bold, design: .monospaced))
                                    .foregroundColor(Color.macSuccess)
                            }
                            .padding(.horizontal, 7)
                            .padding(.vertical, 3.5)
                            .background(Capsule().fill(Color.macSuccess.opacity(0.12)))
                        }
                    }

                    Spacer()

                    // Minimalist Legend
                    HStack(spacing: 10) {
                        HStack(spacing: 3) {
                            Circle().fill(Color.macSuccess).frame(width: 5, height: 5)
                            Text("Focus").font(.system(size: 9.5, weight: .medium)).foregroundColor(.secondary)
                        }
                        HStack(spacing: 3) {
                            Circle().fill(Color.macDestructive.opacity(0.85)).frame(width: 5, height: 5)
                            Text("Distract").font(.system(size: 9.5, weight: .medium)).foregroundColor(.secondary)
                        }
                    }
                }
            }

            // High-Definition Aesthetic Horizon Spark-Chart
            ZStack(alignment: .topTrailing) {
                Chart {
                    ForEach(hourlyVelocity) { pt in
                        AreaMark(
                            x: .value("Hour", pt.hour),
                            y: .value("Mins", pt.productiveMinutes)
                        )
                        .foregroundStyle(
                            LinearGradient(
                                colors: [Color.macSuccess.opacity(0.28), Color.macSuccess.opacity(0.01)],
                                startPoint: .top,
                                endPoint: .bottom
                            )
                        )
                        .interpolationMethod(.monotone)

                        LineMark(
                            x: .value("Hour", pt.hour),
                            y: .value("Mins", pt.productiveMinutes)
                        )
                        .foregroundStyle(Color.macSuccess)
                        .lineStyle(StrokeStyle(lineWidth: 2, lineCap: .round))
                        .interpolationMethod(.monotone)

                        if pt.distractingMinutes > 0 {
                            LineMark(
                                x: .value("Hour", pt.hour),
                                y: .value("Mins", pt.distractingMinutes)
                            )
                            .foregroundStyle(Color.macDestructive.opacity(0.75))
                            .lineStyle(StrokeStyle(lineWidth: 1.2, dash: [2.5, 2.5]))
                            .interpolationMethod(.monotone)
                        }

                        // Cursor highlight on hover
                        if hoveredHour == pt.hour {
                            RuleMark(x: .value("Hour", pt.hour))
                                .foregroundStyle(Color.primary.opacity(0.25))
                                .lineStyle(StrokeStyle(lineWidth: 1, dash: [2, 2]))

                            PointMark(
                                x: .value("Hour", pt.hour),
                                y: .value("Mins", pt.productiveMinutes)
                            )
                            .foregroundStyle(Color.macSuccess)
                            .symbolSize(36)
                        }
                    }
                }
                .chartXScale(domain: 0...23)
                .chartYScale(domain: 0...60)
                .chartYAxis(.hidden)
                .chartXAxis {
                    AxisMarks(values: [0, 6, 12, 18, 23]) { value in
                        AxisGridLine(stroke: StrokeStyle(lineWidth: 0.5))
                            .foregroundStyle(Color.primary.opacity(0.04))
                        AxisValueLabel {
                            if let hr = value.as(Int.self) {
                                let label: String = {
                                    switch hr {
                                    case 0: return "12 AM"
                                    case 6: return "6 AM"
                                    case 12: return "12 PM"
                                    case 18: return "6 PM"
                                    default: return "11 PM"
                                    }
                                }()
                                Text(label)
                                    .font(.system(size: 8.5, weight: .medium, design: .monospaced))
                                    .foregroundColor(.secondary.opacity(0.8))
                            }
                        }
                    }
                }
                .chartOverlay { proxy in
                    GeometryReader { geo in
                        Rectangle()
                            .fill(Color.clear)
                            .contentShape(Rectangle())
                            .onContinuousHover { phase in
                                switch phase {
                                case .active(let location):
                                    if let hr: Int = proxy.value(atX: location.x) {
                                        hoveredHour = max(0, min(23, hr))
                                    }
                                case .ended:
                                    hoveredHour = nil
                                }
                            }
                    }
                }
                .frame(height: 96)

                // Benchmark micro badge in top-right
                Text("60m MAX")
                    .font(.system(size: 7.5, weight: .bold, design: .monospaced))
                    .foregroundColor(.secondary.opacity(0.4))
                    .padding(.top, 2)
                    .padding(.trailing, 2)
            }
        }
        .padding(14)
        .glassCard(material: .ultraThinMaterial, cornerRadius: 14)
    }

    // MARK: - Category Spectrum Chart Card
    private var categoryChartCard: some View {
        let totalMins = summaries.reduce(0.0) { $0 + $1.minutes }
        return VStack(alignment: .leading, spacing: 10) {
            HStack {
                Text("DISTRIBUTION SPECTRUM")
                    .font(.system(size: 10, weight: .heavy, design: .monospaced))
                    .foregroundColor(.secondary)
                Spacer()
                Text(String(format: "%.1fh Total", totalMins / 60.0))
                    .font(.system(size: 10, weight: .bold, design: .monospaced))
                    .foregroundColor(.secondary)
            }

            // Continuous Liquid Spectrum Segmented Bar
            GeometryReader { geo in
                HStack(spacing: 2.5) {
                    if summaries.isEmpty {
                        RoundedRectangle(cornerRadius: 4)
                            .fill(Color.primary.opacity(0.08))
                            .frame(height: 8)
                    } else {
                        ForEach(summaries) { item in
                            let ratio = totalMins > 0 ? (item.minutes / totalMins) : 0
                            let segWidth = max(4, geo.size.width * CGFloat(ratio) - 2.5)
                            let isFiltered = selectedCategoryFilter == nil || selectedCategoryFilter == item.category
                            RoundedRectangle(cornerRadius: 4)
                                .fill(item.category.gradient)
                                .frame(width: isChartLoaded ? segWidth : 0, height: 8)
                                .opacity(isFiltered ? 1.0 : 0.25)
                                .shadow(color: item.category.color.opacity(isFiltered ? 0.4 : 0.0), radius: 3)
                        }
                    }
                }
            }
            .frame(height: 8)

            // Category Mini Indicators
            HStack(spacing: 8) {
                ForEach(summaries) { item in
                    let isSelected = selectedCategoryFilter == item.category
                    Button(action: {
                        DevLogger.logClick(
                            button: item.category.displayName,
                            component: "TodayViewCategorySpectrum",
                            detail: "Selected category \(item.category.displayName)"
                        )
                        withAnimation(.spring(response: 0.25, dampingFraction: 0.75)) {
                            if selectedCategoryFilter == item.category {
                                selectedCategoryFilter = nil
                            } else {
                                selectedCategoryFilter = item.category
                            }
                        }
                    }) {
                        HStack(spacing: 5) {
                            Circle().fill(item.category.color).frame(width: 6, height: 6)
                            Text(item.category.displayName)
                                .font(.system(size: 10.5, weight: isSelected ? .bold : .medium))
                            Text("\(Int(item.percentage))%")
                                .font(.system(size: 9.5, weight: .bold, design: .monospaced))
                                .foregroundColor(item.category.color)
                        }
                        .padding(.horizontal, 7)
                        .padding(.vertical, 3.5)
                        .background(
                            RoundedRectangle(cornerRadius: 6)
                                .fill(isSelected ? item.category.color.opacity(0.18) : Color.primary.opacity(0.04))
                        )
                        .overlay(
                            RoundedRectangle(cornerRadius: 6)
                                .strokeBorder(isSelected ? item.category.color.opacity(0.5) : Color.clear, lineWidth: 0.8)
                        )
                        .foregroundColor(isSelected ? .primary : .secondary)
                    }
                    .buttonStyle(.plain)
                }
                Spacer(minLength: 0)
            }
        }
        .padding(14)
        .glassCard(material: .ultraThinMaterial, cornerRadius: 14)
    }

    // MARK: - Category Breakdown List Card
    private var breakdownCard: some View {
        VStack(spacing: 8) {
            ForEach(filteredSummaries) { summary in
                CategoryRow(
                    summary: summary,
                    isHovered: hoveredCategory == summary.category,
                    isSelected: selectedCategoryFilter == summary.category
                )
                .onHover { hover in
                    withAnimation(.spring(response: 0.2, dampingFraction: 0.75)) {
                        hoveredCategory = hover ? summary.category : nil
                    }
                }
                .onTapGesture {
                    DevLogger.logClick(
                        button: summary.category.displayName,
                        component: "TodayViewCategoryRow",
                        detail: "Toggled category row \(summary.category.displayName)"
                    )
                    withAnimation(.spring(response: 0.25, dampingFraction: 0.75)) {
                        if selectedCategoryFilter == summary.category {
                            selectedCategoryFilter = nil
                        } else {
                            selectedCategoryFilter = summary.category
                        }
                    }
                }
            }
        }
    }

    private var filteredSummaries: [CategorySummary] {
        if let filter = selectedCategoryFilter {
            return summaries.filter { $0.category == filter }
        }
        return summaries
    }
}

public struct CategoryRow: View {
    public let summary: CategorySummary
    public let isHovered: Bool
    public let isSelected: Bool

    public var body: some View {
        HStack(spacing: 12) {
            Circle()
                .fill(summary.category.color)
                .frame(width: 8, height: 8)

            Text(summary.category.displayName)
                .font(.system(size: 13, weight: .medium))

            Spacer()

            Text(summary.formattedDuration)
                .font(.system(size: 12, weight: .semibold))
                .monospacedDigit()
                .contentTransition(.numericText())

            Text(String(format: "%.0f%%", summary.percentage))
                .font(.system(size: 11))
                .monospacedDigit()
                .foregroundColor(.secondary)
                .frame(width: 36, alignment: .trailing)
                .contentTransition(.numericText())
        }
        .padding(.horizontal, 14)
        .padding(.vertical, 9)
        .glassRow(isHovered: isHovered || isSelected)
    }
}

// MARK: - Isolated Subviews for 1-Second Timer Ticks

private struct TodayPomodoroCard: View {
    @ObservedObject var pomodoro = PomodoroTimer.shared
    @State private var showCustomDurationPopover: Bool = false
    @Environment(\.colorScheme) private var colorScheme

    private var fluidColor: Color {
        if pomodoro.mode == .stopwatch {
            return Color.macAccent
        }
        switch pomodoro.sessionPhase {
        case .work:
            return Color.macSuccess
        case .shortBreak:
            return Color.macCatDesign
        case .longBreak:
            return Color.macCatPersonal
        }
    }

    var body: some View {
        VStack(spacing: 12) {
            // Header Row: Mode Segment Switcher & Status Badge & Floating HUD Trigger
            HStack(spacing: 6) {
                // Segmented Mode Capsule
                HStack(spacing: 2) {
                    ForEach([TimerMode.pomodoro, TimerMode.countdown, TimerMode.stopwatch], id: \.self) { m in
                        let isSel = pomodoro.mode == m
                        Button(action: {
                            withAnimation(.spring(response: 0.25, dampingFraction: 0.75)) {
                                pomodoro.setMode(m)
                            }
                        }) {
                            HStack(spacing: 4) {
                                Image(systemName: m.icon)
                                    .font(.system(size: 9, weight: .bold))
                                Text(m.rawValue)
                                    .font(.system(size: 10, weight: isSel ? .bold : .medium))
                            }
                            .padding(.horizontal, 8)
                            .padding(.vertical, 3.5)
                            .background(
                                Capsule().fill(isSel ? fluidColor.opacity(0.18) : Color.clear)
                            )
                            .overlay(
                                Capsule().strokeBorder(isSel ? fluidColor.opacity(0.35) : Color.clear, lineWidth: 0.5)
                            )
                            .foregroundColor(isSel ? fluidColor : .macLabelSecondary)
                        }
                        .buttonStyle(.plain)
                    }
                }
                .padding(2)
                .background(Capsule().fill(Color.primary.opacity(0.04)))

                Spacer()

                // Floating HUD shortcut button
                Button(action: { FloatingTimerWindowController.shared.toggle() }) {
                    HStack(spacing: 3) {
                        Image(systemName: "pip.enter")
                            .font(.system(size: 9, weight: .semibold))
                        Text("HUD")
                            .font(.system(size: 9, weight: .bold))
                    }
                    .padding(.horizontal, 7)
                    .padding(.vertical, 3.5)
                    .background(Capsule().fill(Color.primary.opacity(0.05)))
                    .foregroundColor(.macLabelSecondary)
                }
                .buttonStyle(.plain)
                .help("Toggle Always-On-Top Floating Timer Window")
            }

            // Technical Wireframe Calipers Header
            HStack {
                Text("┌ CHRONO_CORE //")
                    .font(.system(size: 8.5, weight: .bold, design: .monospaced))
                    .foregroundColor(.secondary.opacity(0.7))

                Text(pomodoro.mode.rawValue.uppercased())
                    .font(.system(size: 8.5, weight: .bold, design: .monospaced))
                    .foregroundColor(fluidColor)

                Spacer()

                Text("CADENCE: \(pomodoro.selectedMinutes)m ┐")
                    .font(.system(size: 8.5, weight: .semibold, design: .monospaced))
                    .foregroundColor(.secondary.opacity(0.7))
            }

            // Hero Row: Architectural Bracketed Digits + Telemetry + Controls
            HStack(alignment: .center, spacing: 10) {
                // Bracketed Monolithic Digits Display
                HStack(spacing: 4) {
                    Text("[")
                        .font(.system(size: 20, weight: .ultraLight, design: .monospaced))
                        .foregroundColor(Color.primary.opacity(0.25))

                    Text(pomodoro.formattedTime)
                        .font(.system(size: 26, weight: .heavy, design: .monospaced))
                        .monospacedDigit()
                        .foregroundColor(pomodoro.isRunning ? fluidColor : .primary)
                        .contentTransition(.numericText())

                    Text("]")
                        .font(.system(size: 20, weight: .ultraLight, design: .monospaced))
                        .foregroundColor(Color.primary.opacity(0.25))
                }

                // Live Percentage or Status Pill
                HStack(spacing: 4) {
                    Circle()
                        .fill(pomodoro.isRunning ? fluidColor : (pomodoro.isPaused ? Color.macWarning : Color.secondary.opacity(0.4)))
                        .frame(width: 5, height: 5)
                    Text(
                        pomodoro.isRunning
                            ? (pomodoro.mode.isCountDownType ? "\(Int(pomodoro.progress * 100))%" : "FLOW")
                            : (pomodoro.isPaused ? "PAUSED" : "READY")
                    )
                    .font(.system(size: 9.5, weight: .bold, design: .monospaced))
                    .foregroundColor(pomodoro.isRunning ? fluidColor : .secondary)
                }
                .padding(.horizontal, 6)
                .padding(.vertical, 3.5)
                .background(
                    Capsule().fill(pomodoro.isRunning ? fluidColor.opacity(0.12) : Color.primary.opacity(0.04))
                )

                Spacer(minLength: 4)

                // Controls: Lap, Play/Pause, Reset
                HStack(spacing: 6) {
                    // Lap Button (Stopwatch mode running)
                    if pomodoro.mode == .stopwatch && pomodoro.isRunning {
                        Button(action: {
                            withAnimation(.spring(response: 0.25, dampingFraction: 0.7)) {
                                pomodoro.lap()
                            }
                        }) {
                            HStack(spacing: 2) {
                                Image(systemName: "flag.fill")
                                    .font(.system(size: 8, weight: .bold))
                                Text("Lap")
                                    .font(.system(size: 9, weight: .bold))
                            }
                            .padding(.horizontal, 7)
                            .padding(.vertical, 4)
                            .background(Capsule().fill(Color.macAccent.opacity(0.15)))
                            .foregroundColor(.macAccent)
                        }
                        .buttonStyle(.plain)
                        .help("Record Lap Split")
                    }

                    // Play / Pause Circle Button
                    Button(action: {
                        withAnimation(.spring(response: 0.3, dampingFraction: 0.6)) {
                            pomodoro.toggle()
                        }
                    }) {
                        Image(systemName: pomodoro.isRunning ? "pause.fill" : "play.fill")
                            .font(.system(size: 11, weight: .bold))
                            .foregroundColor(colorScheme == .dark ? .black : .white)
                            .frame(width: 28, height: 28)
                            .background(
                                Circle().fill(
                                    pomodoro.isRunning
                                        ? LinearGradient(colors: [Color.macWarning, Color.red.opacity(0.85)], startPoint: .top, endPoint: .bottom)
                                        : LinearGradient(colors: [fluidColor, fluidColor.opacity(0.85)], startPoint: .top, endPoint: .bottom)
                                )
                            )
                            .shadow(color: (pomodoro.isRunning ? Color.macWarning : fluidColor).opacity(0.3), radius: 3, x: 0, y: 1.5)
                    }
                    .buttonStyle(.plain)

                    // Reset Button
                    Button(action: {
                        withAnimation(.spring(response: 0.3, dampingFraction: 0.6)) {
                            pomodoro.reset(durationMinutes: pomodoro.selectedMinutes)
                        }
                    }) {
                        Image(systemName: "arrow.counterclockwise")
                            .font(.system(size: 10, weight: .semibold))
                            .foregroundColor(.secondary)
                            .frame(width: 26, height: 26)
                            .background(Circle().fill(Color.primary.opacity(0.04)))
                    }
                    .buttonStyle(.plain)
                    .help("Reset")
                }
            }

            // Focus Horizon Linear Wave Conduit (26 precision micro-segments)
            VStack(spacing: 4) {
                GeometryReader { geo in
                    let totalSegments = 26
                    let spacing: CGFloat = 2.5
                    let availableWidth = geo.size.width - CGFloat(totalSegments - 1) * spacing
                    let segWidth = max(2, availableWidth / CGFloat(totalSegments))
                    let activeCount = Int(round(pomodoro.progress * Double(totalSegments)))

                    HStack(spacing: spacing) {
                        ForEach(0..<totalSegments, id: \.self) { idx in
                            let isActive = idx < activeCount
                            let isCurrentCursor = idx == activeCount - 1 && pomodoro.isRunning

                            RoundedRectangle(cornerRadius: 1.5, style: .continuous)
                                .fill(
                                    isActive
                                        ? LinearGradient(
                                            colors: [fluidColor, fluidColor.opacity(0.70)],
                                            startPoint: .top,
                                            endPoint: .bottom
                                        )
                                        : LinearGradient(
                                            colors: [Color.primary.opacity(0.10), Color.primary.opacity(0.04)],
                                            startPoint: .top,
                                            endPoint: .bottom
                                        )
                                )
                                .frame(width: segWidth, height: isCurrentCursor ? 12 : 6)
                                .shadow(color: isCurrentCursor ? fluidColor.opacity(0.70) : Color.clear, radius: 3)
                        }
                    }
                    .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .center)
                }
                .frame(height: 12)

                // Sub-scale Telemetry Markers
                HStack {
                    Text("START 00:00")
                        .font(.system(size: 8, weight: .semibold, design: .monospaced))
                        .foregroundColor(.secondary.opacity(0.6))

                    Spacer()

                    if pomodoro.mode.isCountDownType {
                        let remainingMins = Int(ceil(pomodoro.timeRemaining / 60))
                        Text("\(remainingMins)m REMAINING")
                            .font(.system(size: 8, weight: .bold, design: .monospaced))
                            .foregroundColor(fluidColor)
                    } else {
                        Text("OPEN FLOW")
                            .font(.system(size: 8, weight: .bold, design: .monospaced))
                            .foregroundColor(fluidColor)
                    }

                    Spacer()

                    Text(pomodoro.mode.isCountDownType ? "\(pomodoro.selectedMinutes):00 TARGET" : "OPEN")
                        .font(.system(size: 8, weight: .semibold, design: .monospaced))
                        .foregroundColor(.secondary.opacity(0.6))
                }
            }

            // Milestone Duration Keycaps (Mechanical Tactile Buttons)
            if pomodoro.mode.isCountDownType {
                HStack(spacing: 3) {
                    ForEach([1, 2, 3, 5, 15, 25, 45, 60], id: \.self) { mins in
                        let isSel = pomodoro.selectedMinutes == mins
                        let label: String = (mins == 60 ? "1h" : "\(mins)m")
                        Button(action: {
                            withAnimation(.spring(response: 0.25, dampingFraction: 0.75)) {
                                pomodoro.setDuration(minutes: mins)
                            }
                        }) {
                            Text(label)
                                .font(.system(size: 8.5, weight: isSel ? .bold : .medium, design: .monospaced))
                                .frame(maxWidth: .infinity)
                                .padding(.vertical, 3.5)
                                .background(
                                    RoundedRectangle(cornerRadius: 4, style: .continuous)
                                        .fill(isSel ? fluidColor.opacity(0.20) : Color.primary.opacity(0.04))
                                )
                                .overlay(
                                    RoundedRectangle(cornerRadius: 4, style: .continuous)
                                        .strokeBorder(isSel ? fluidColor.opacity(0.45) : Color.primary.opacity(0.08), lineWidth: 0.6)
                                )
                                .foregroundColor(isSel ? fluidColor : .macLabelSecondary)
                        }
                        .buttonStyle(.plain)
                        .disabled(pomodoro.isRunning)
                    }

                    Button(action: { showCustomDurationPopover.toggle() }) {
                        Image(systemName: "slider.horizontal.3")
                            .font(.system(size: 8.5, weight: .bold))
                            .padding(.horizontal, 6)
                            .padding(.vertical, 3.5)
                            .background(
                                RoundedRectangle(cornerRadius: 4, style: .continuous)
                                    .fill(Color.primary.opacity(0.04))
                            )
                            .overlay(
                                RoundedRectangle(cornerRadius: 4, style: .continuous)
                                    .strokeBorder(Color.primary.opacity(0.08), lineWidth: 0.6)
                            )
                            .foregroundColor(.macLabelSecondary)
                    }
                    .buttonStyle(.plain)
                    .disabled(pomodoro.isRunning)
                    .popover(isPresented: $showCustomDurationPopover, arrowEdge: .bottom) {
                        CustomTimerPopoverView(
                            currentMinutes: pomodoro.selectedMinutes,
                            onSelect: { mins in
                                pomodoro.setDuration(minutes: mins)
                                showCustomDurationPopover = false
                            }
                        )
                    }
                    .help("Custom Duration (1m to 2h)")

                    Spacer(minLength: 0)
                }
            }

            // Pomodoro Mode Cycle Indicator
            if pomodoro.mode == .pomodoro {
                HStack(spacing: 6) {
                    Text("CYCLE")
                        .font(.system(size: 8.5, weight: .bold))
                        .foregroundColor(.secondary)

                    HStack(spacing: 3) {
                        ForEach(0..<4, id: \.self) { idx in
                            RoundedRectangle(cornerRadius: 1.5)
                                .fill(idx < (pomodoro.completedCycles % 4)
                                      ? fluidColor
                                      : Color.primary.opacity(0.10))
                                .frame(width: 14, height: 4)
                        }
                    }

                    Text("\((pomodoro.completedCycles % 4) + 1)/4")
                        .font(.system(size: 9, weight: .semibold, design: .monospaced))
                        .foregroundColor(.secondary)

                    Spacer()

                    Text(pomodoro.sessionPhase.title.uppercased())
                        .font(.system(size: 8.5, weight: .bold, design: .monospaced))
                        .foregroundColor(fluidColor)
                }
                .padding(.horizontal, 8)
                .padding(.vertical, 3)
                .background(RoundedRectangle(cornerRadius: 6).fill(Color.primary.opacity(0.03)))
            }

            // Lap splits list if any
            if pomodoro.mode == .stopwatch && !pomodoro.laps.isEmpty {
                ScrollView(.horizontal, showsIndicators: false) {
                    HStack(spacing: 5) {
                        ForEach(Array(pomodoro.laps.enumerated().reversed()), id: \.offset) { idx, lapTime in
                            let mins = Int(lapTime) / 60
                            let secs = Int(lapTime) % 60
                            HStack(spacing: 2) {
                                Text("L\(idx + 1):")
                                    .font(.system(size: 8, weight: .bold))
                                    .foregroundColor(.macLabelSecondary)
                                Text(String(format: "%02d:%02d", mins, secs))
                                    .font(.system(size: 8, weight: .bold, design: .monospaced))
                                    .foregroundColor(.macAccent)
                            }
                            .padding(.horizontal, 5)
                            .padding(.vertical, 2)
                            .background(Capsule().fill(Color.primary.opacity(0.04)))
                        }
                    }
                }
            }
        }
        .padding(.horizontal, 14)
        .padding(.vertical, 12)
        .macCard(cornerRadius: 14, tint: fluidColor, showAccentBar: pomodoro.isRunning)
    }
}


