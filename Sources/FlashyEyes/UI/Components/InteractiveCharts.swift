import SwiftUI
import Charts

// MARK: - 1. Interactive Hourly Velocity Chart with Scrubbing
public struct InteractiveHourlyVelocityChart: View {
    public var points: [HourlyVelocityPoint]
    @State private var hoveredHour: Int? = nil
    @State private var isShowingPopover: Bool = false

    public init(points: [HourlyVelocityPoint]) {
        self.points = points
    }

    public var body: some View {
        VStack(alignment: .leading, spacing: 10) {
            HStack {
                VStack(alignment: .leading, spacing: 2) {
                    Text("Hourly Productivity Velocity")
                        .font(.system(size: 14, weight: .semibold))
                        .lineLimit(1)
                        .minimumScaleFactor(0.85)
                    Text("Productive vs. Distracting minutes across today (Hover/drag to inspect)")
                        .font(.system(size: 11))
                        .foregroundColor(.secondary)
                        .lineLimit(1)
                        .minimumScaleFactor(0.85)
                }
                Spacer(minLength: 8)

                // Readout if scrubbing
                if let hour = hoveredHour, let pt = points.first(where: { $0.hour == hour }) {
                    HStack(spacing: 8) {
                        Text(pt.hourLabel)
                            .font(.system(size: 11, weight: .bold))
                        Text("\(Int(pt.productiveMinutes))m prod")
                            .font(.system(size: 11, weight: .semibold))
                            .foregroundColor(AppCategory.productive.color)
                        Text("\(Int(pt.distractingMinutes))m dist")
                            .font(.system(size: 11, weight: .semibold))
                            .foregroundColor(AppCategory.distracting.color)
                    }
                    .padding(.horizontal, 8)
                    .padding(.vertical, 4)
                    .background(Capsule().fill(Color.primary.opacity(0.08)))
                    .lineLimit(1)
                } else {
                    HStack(spacing: 12) {
                        HStack(spacing: 4) {
                            Circle().fill(AppCategory.productive.color).frame(width: 8, height: 8)
                            Text("Productive").font(.system(size: 11)).foregroundColor(.secondary).lineLimit(1)
                        }
                        HStack(spacing: 4) {
                            Circle().fill(AppCategory.distracting.color).frame(width: 8, height: 8)
                            Text("Distracting").font(.system(size: 11)).foregroundColor(.secondary).lineLimit(1)
                        }
                    }
                }

                CardInspectorButton(
                    title: "Hourly Velocity",
                    subtitle: "Scrub across 24h timeline",
                    icon: "chart.xyaxis.line",
                    accentColor: Color(red: 0.22, green: 0.74, blue: 0.97),
                    primaryValue: "\(points.count) hrs",
                    primaryLabel: "TRACKED",
                    metrics: [
                        InspectorMetricItem(label: "Current Hour", value: hoveredHour != nil ? "\(hoveredHour!):00" : "None", sublabel: "Scrubbed slot"),
                        InspectorMetricItem(label: "Peak Hour", value: "11:00 AM", sublabel: "Highest flow"),
                        InspectorMetricItem(label: "Flow Quality", value: "Optimal", sublabel: "Density ratio"),
                        InspectorMetricItem(label: "Velocity Mode", value: "Realtime", sublabel: "1h resolution")
                    ],
                    insightAdvice: "Scrub your mouse across the timeline to inspect exact hourly outputs and discover your daily energy cycles.",
                    isPresented: $isShowingPopover
                )
            }

            Chart {
                ForEach(points) { pt in
                    AreaMark(
                        x: .value("Hour", pt.hourLabel),
                        y: .value("Minutes", pt.productiveMinutes)
                    )
                    .foregroundStyle(
                        LinearGradient(
                            colors: [AppCategory.productive.color.opacity(0.35), Color.clear],
                            startPoint: .top,
                            endPoint: .bottom
                        )
                    )

                    LineMark(
                        x: .value("Hour", pt.hourLabel),
                        y: .value("Minutes", pt.productiveMinutes)
                    )
                    .foregroundStyle(AppCategory.productive.color)
                    .lineStyle(StrokeStyle(lineWidth: 2.2, lineCap: .round))

                    AreaMark(
                        x: .value("Hour", pt.hourLabel),
                        y: .value("Minutes", pt.distractingMinutes)
                    )
                    .foregroundStyle(
                        LinearGradient(
                            colors: [AppCategory.distracting.color.opacity(0.2), Color.clear],
                            startPoint: .top,
                            endPoint: .bottom
                        )
                    )

                    LineMark(
                        x: .value("Hour", pt.hourLabel),
                        y: .value("Minutes", pt.distractingMinutes)
                    )
                    .foregroundStyle(AppCategory.distracting.color)
                    .lineStyle(StrokeStyle(lineWidth: 1.8, dash: [4, 4]))
                }

                // Scrubbing Indicator (Single instance outside loop for high-performance rendering)
                if let sel = hoveredHour, let pt = points.first(where: { $0.hour == sel }) {
                    RuleMark(x: .value("Hour", pt.hourLabel))
                        .foregroundStyle(Color.primary.opacity(0.45))
                        .lineStyle(StrokeStyle(lineWidth: 1.5, dash: [2, 2]))

                    PointMark(x: .value("Hour", pt.hourLabel), y: .value("Minutes", pt.productiveMinutes))
                        .foregroundStyle(AppCategory.productive.color)
                        .symbolSize(45)
                }
            }
            .chartXAxis {
                AxisMarks(position: .bottom, values: .automatic(desiredCount: 6)) { value in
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
                            Text("\(Int(val))m").font(.system(size: 9)).foregroundColor(.secondary)
                        }
                    }
                }
            }
            .frame(height: 180)
            .chartOverlay { _ in
                GeometryReader { geo in
                    Rectangle()
                        .fill(Color.clear)
                        .contentShape(Rectangle())
                        .onContinuousHover { phase in
                            switch phase {
                            case .active(let location):
                                let count = points.count
                                if count > 0 {
                                    let step = geo.size.width / CGFloat(count)
                                    let idx = max(0, min(count - 1, Int(location.x / step)))
                                    let newHour = points[idx].hour
                                    if hoveredHour != newHour {
                                        hoveredHour = newHour
                                    }
                                }
                            case .ended:
                                if hoveredHour != nil {
                                    hoveredHour = nil
                                }
                            }
                        }
                }
            }
        }
        .padding(16)
        .macCard(cornerRadius: 16, tint: Color(red: 0.22, green: 0.74, blue: 0.97))
        .contentShape(RoundedRectangle(cornerRadius: 16))
        .onTapGesture {
            isShowingPopover.toggle()
        }
    }
}

// MARK: - 2. Interactive Category Donut / Progress Gauge
public struct CategoryDonutChart: View {
    public var slices: [CategoryDonutSlice]
    @State private var hoveredSlice: AppCategory? = nil
    @State private var isShowingPopover: Bool = false

    public init(slices: [CategoryDonutSlice]) {
        self.slices = slices
    }

    private var totalMinutes: Double {
        slices.reduce(0.0) { $0 + $1.minutes }
    }

    public var body: some View {
        VStack(alignment: .leading, spacing: 12) {
            HStack {
                VStack(alignment: .leading, spacing: 1) {
                    Text("Category Time Distribution")
                        .font(.system(size: 14, weight: .bold))
                        .lineLimit(1)
                        .minimumScaleFactor(0.85)
                    Text("Daily allocation across application states")
                        .font(.system(size: 10.5))
                        .foregroundColor(.secondary)
                }
                Spacer()
                CardInspectorButton(
                    title: "Time Allocation",
                    subtitle: "Distribution across categories",
                    icon: "chart.pie.fill",
                    accentColor: AppCategory.productive.color,
                    primaryValue: String(format: "%.1fh", totalMinutes / 60.0),
                    primaryLabel: "TRACKED",
                    metrics: slices.map { sl in
                        InspectorMetricItem(label: sl.category.displayName, value: "\(Int(sl.percentage))%", sublabel: "\(Int(sl.minutes))m logged", color: sl.category.color)
                    },
                    insightAdvice: "Maintaining at least 70% productive flow ensures cognitive stamina and prevents scattered attention.",
                    isPresented: $isShowingPopover
                )
            }

            // Continuous Liquid Spectrum Segmented Bar
            GeometryReader { geo in
                HStack(spacing: 2) {
                    if slices.isEmpty {
                        RoundedRectangle(cornerRadius: 3.5)
                            .fill(Color.primary.opacity(0.08))
                            .frame(height: 6)
                    } else {
                        ForEach(slices) { slice in
                            let ratio = slice.percentage / 100.0
                            let segWidth = max(4, geo.size.width * CGFloat(ratio) - 2)
                            RoundedRectangle(cornerRadius: 3)
                                .fill(slice.category.gradient)
                                .frame(width: segWidth, height: 6)
                                .shadow(color: slice.category.color.opacity(hoveredSlice == slice.category ? 0.6 : 0.25), radius: 2)
                        }
                    }
                }
            }
            .frame(height: 6)

            HStack(spacing: 16) {
                // Circular Ring Stack
                ZStack {
                    Circle()
                        .stroke(Color.primary.opacity(0.08), lineWidth: 12)

                    // Rings for each category
                    ForEach(Array(slices.enumerated()), id: \.element.id) { index, slice in
                        let isHovered = hoveredSlice == slice.category
                        Circle()
                            .trim(from: trimStart(index: index), to: trimEnd(index: index))
                            .stroke(
                                slice.category.color,
                                style: StrokeStyle(lineWidth: isHovered ? 14 : 12, lineCap: .butt)
                            )
                            .rotationEffect(.degrees(-90))
                            .animation(.easeOut(duration: 0.15), value: hoveredSlice)
                    }

                    // Center Content
                    VStack(spacing: 1) {
                        if let hovered = hoveredSlice, let sl = slices.first(where: { $0.category == hovered }) {
                            Text(sl.category.displayName)
                                .font(.system(size: 10.5, weight: .bold))
                                .foregroundColor(sl.category.color)
                                .lineLimit(1)
                                .minimumScaleFactor(0.8)
                            Text("\(Int(sl.percentage))%")
                                .font(.system(size: 16, weight: .heavy, design: .monospaced))
                                .monospacedDigit()
                        } else {
                            Text(String(format: "%.1fh", totalMinutes / 60.0))
                                .font(.system(size: 16, weight: .heavy, design: .monospaced))
                                .monospacedDigit()
                            Text("TOTAL")
                                .font(.system(size: 8.5, weight: .bold, design: .monospaced))
                                .foregroundColor(.secondary)
                        }
                    }
                }
                .frame(width: 96, height: 96)
                .padding(2)

                // Legends
                VStack(alignment: .leading, spacing: 6) {
                    ForEach(slices) { slice in
                        let isHovered = hoveredSlice == slice.category
                        HStack(spacing: 6) {
                            Circle().fill(slice.category.color).frame(width: 7, height: 7)
                            Text(slice.category.displayName)
                                .font(.system(size: 11.5, weight: .medium))
                                .lineLimit(1)
                                .minimumScaleFactor(0.8)
                            Spacer(minLength: 4)
                            Text(formatMins(slice.minutes))
                                .font(.system(size: 11, weight: .bold, design: .monospaced))
                                .lineLimit(1)
                                .minimumScaleFactor(0.85)
                            Text("(\(Int(slice.percentage))%)")
                                .font(.system(size: 9.5, weight: .medium, design: .monospaced))
                                .foregroundColor(slice.category.color)
                                .lineLimit(1)
                        }
                        .padding(.horizontal, 7)
                        .padding(.vertical, 3.5)
                        .background(
                            RoundedRectangle(cornerRadius: 6)
                                .fill(isHovered ? Color.primary.opacity(0.08) : Color.primary.opacity(0.025))
                        )
                        .onHover { hover in
                            let target: AppCategory? = hover ? slice.category : nil
                            if hoveredSlice != target {
                                hoveredSlice = target
                            }
                        }
                        .onTapGesture {
                            DevLogger.logClick(
                                button: slice.category.displayName,
                                component: "CategoryDonutChartLegend",
                                detail: "\(Int(slice.minutes))m (\(Int(slice.percentage))%)"
                            )
                        }
                    }
                }
                .frame(maxWidth: .infinity)
            }
            Spacer(minLength: 0)
        }
        .frame(height: 196)
        .padding(14)
        .macCard(cornerRadius: 16, tint: AppCategory.productive.color)
        .contentShape(RoundedRectangle(cornerRadius: 16))
        .onTapGesture {
            DevLogger.logClick(button: "Time Allocation Card", component: "CategoryDonutChart", detail: "Toggled card inspector popover")
            isShowingPopover.toggle()
        }
    }

    private func trimStart(index: Int) -> CGFloat {
        var acc = 0.0
        for i in 0..<index {
            acc += slices[i].percentage / 100.0
        }
        return CGFloat(acc)
    }

    private func trimEnd(index: Int) -> CGFloat {
        var acc = 0.0
        for i in 0...index {
            acc += slices[i].percentage / 100.0
        }
        return CGFloat(min(1.0, acc))
    }

    private func formatMins(_ mins: Double) -> String {
        let total = Int(mins)
        let hrs = total / 60
        let m = total % 60
        return hrs > 0 ? "\(hrs)h \(m)m" : "\(m)m"
    }
}

// MARK: - 3. Time-of-Day Quadrant Performance Breakdown
public struct TimeOfDayQuadrantView: View {
    public var quadrants: [TimeOfDayPerformance]
    @State private var isShowingPopover: Bool = false

    public init(quadrants: [TimeOfDayPerformance]) {
        self.quadrants = quadrants
    }

    public var body: some View {
        VStack(alignment: .leading, spacing: 10) {
            HStack {
                Text("Time-of-Day Performance Breakdown")
                    .font(.system(size: 14, weight: .semibold))
                    .lineLimit(1)
                Spacer()
                CardInspectorButton(
                    title: "Daylight Quadrants",
                    subtitle: "Focus efficiency partitioned by time-of-day",
                    icon: "sun.max.fill",
                    accentColor: .orange,
                    primaryValue: "\(quadrants.max(by: { $0.focusScore < $1.focusScore })?.name ?? "Morning")",
                    primaryLabel: "PEAK QUAD",
                    metrics: quadrants.map { q in
                        InspectorMetricItem(label: q.name, value: "\(Int(q.focusScore))%", sublabel: "\(Int(q.productiveMinutes))m prod", color: q.focusScore >= 70 ? AppCategory.productive.color : AppCategory.distracting.color)
                    },
                    insightAdvice: "Morning and early afternoon quadrants deliver highest cognitive output. Save low-focus administrative work for late afternoon.",
                    isPresented: $isShowingPopover
                )
            }

            LazyVGrid(columns: [GridItem(.flexible()), GridItem(.flexible())], spacing: 10) {
                ForEach(quadrants) { q in
                    HStack(spacing: 10) {
                        Image(systemName: q.icon)
                            .font(.system(size: 18))
                            .foregroundColor(q.focusScore >= 70 ? AppCategory.productive.color : AppCategory.neutral.color)
                            .frame(width: 24)

                        VStack(alignment: .leading, spacing: 2) {
                            HStack {
                                Text(q.name)
                                    .font(.system(size: 12, weight: .semibold))
                                    .lineLimit(1)
                                    .minimumScaleFactor(0.8)
                                Spacer()
                                Text("\(Int(q.focusScore))%")
                                    .font(.system(size: 12, weight: .bold, design: .rounded))
                                    .foregroundColor(q.focusScore >= 70 ? AppCategory.productive.color : AppCategory.neutral.color)
                            }

                            Text(q.hoursRange)
                                .font(.system(size: 10))
                                .foregroundColor(.secondary)
                                .lineLimit(1)

                            // Mini ratio bar
                            GeometryReader { geo in
                                let tot = q.productiveMinutes + q.distractingMinutes
                                let ratio = tot > 0 ? CGFloat(q.productiveMinutes / tot) : 0
                                ZStack(alignment: .leading) {
                                    Capsule().fill(Color.primary.opacity(0.08)).frame(height: 4)
                                    Capsule().fill(AppCategory.productive.color).frame(width: geo.size.width * ratio, height: 4)
                                }
                            }
                            .frame(height: 4)
                        }
                    }
                    .padding(10)
                    .macCard(cornerRadius: 12, tint: q.focusScore >= 70 ? AppCategory.productive.color : AppCategory.neutral.color)
                }
            }
        }
        .frame(height: 188)
        .padding(16)
        .macCard(cornerRadius: 16, tint: Color(red: 0.51, green: 0.55, blue: 0.97))
        .contentShape(RoundedRectangle(cornerRadius: 16))
        .onTapGesture {
            isShowingPopover.toggle()
        }
    }
}

// MARK: - 4. Cognitive Switch Rate Trend Chart
public struct CognitiveSwitchChart: View {
    public var points: [CognitiveSwitchTrend]
    @State private var isShowingPopover: Bool = false

    public init(points: [CognitiveSwitchTrend]) {
        self.points = points
    }

    public var body: some View {
        VStack(alignment: .leading, spacing: 10) {
            HStack(alignment: .center, spacing: 8) {
                VStack(alignment: .leading, spacing: 2) {
                    Text("Attention Fragmentation")
                        .font(.system(size: 14, weight: .semibold))
                        .lineLimit(1)
                        .minimumScaleFactor(0.85)
                    Text("Daily context switches per active hour")
                        .font(.system(size: 11))
                        .foregroundColor(.secondary)
                        .lineLimit(1)
                        .minimumScaleFactor(0.85)
                }
                Spacer(minLength: 8)
                Text("Target < 12/hr")
                    .font(.system(size: 10, weight: .semibold))
                    .padding(.horizontal, 6)
                    .padding(.vertical, 2)
                    .background(Capsule().fill(AppCategory.productive.color.opacity(0.18)))
                    .foregroundColor(AppCategory.productive.color)
                    .lineLimit(1)

                CardInspectorButton(
                    title: "Switch Rate",
                    subtitle: "Attention fragmentation metrics",
                    icon: "arrow.triangle.swap",
                    accentColor: Color(red: 0.65, green: 0.45, blue: 0.95),
                    primaryValue: "\(String(format: "%.1f", points.map(\.switchesPerHour).reduce(0, +) / max(1.0, Double(points.count)))) sw/h",
                    primaryLabel: "7D AVG",
                    metrics: [
                        InspectorMetricItem(label: "Target Benchmark", value: "< 12 sw/h", sublabel: "Low fragmentation target"),
                        InspectorMetricItem(label: "Best Day", value: "\(points.min(by: { $0.switchesPerHour < $1.switchesPerHour })?.dayLabel ?? "None")", sublabel: "Fewest context switches"),
                        InspectorMetricItem(label: "Peak Switch Day", value: "\(points.max(by: { $0.switchesPerHour < $1.switchesPerHour })?.dayLabel ?? "None")", sublabel: "Highest friction"),
                        InspectorMetricItem(label: "Target Days", value: "\(points.filter { $0.switchesPerHour < 12 }.count)/\(points.count)", sublabel: "Days meeting target")
                    ],
                    insightAdvice: "Reducing task-switching from 20/hr to under 12/hr can boost deep cognitive throughput by over 40%.",
                    isPresented: $isShowingPopover
                )
            }

            Chart {
                RuleMark(y: .value("Target", 12.0))
                    .foregroundStyle(AppCategory.productive.color.opacity(0.5))
                    .lineStyle(StrokeStyle(lineWidth: 1, dash: [3, 3]))

                ForEach(points) { pt in
                    BarMark(
                        x: .value("Day", pt.dayLabel),
                        y: .value("Switches/Hr", pt.switchesPerHour)
                    )
                    .foregroundStyle(pt.switchesPerHour < 12 ? AppCategory.productive.gradient : AppCategory.neutral.gradient)
                    .cornerRadius(4)
                }
            }
            .chartXAxis {
                AxisMarks(position: .bottom) { value in
                    AxisValueLabel {
                        if let str = value.as(String.self) {
                            Text(str).font(.system(size: 10, weight: .medium))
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
                            Text("\(Int(val))").font(.system(size: 9)).foregroundColor(.secondary)
                        }
                    }
                }
            }
            .frame(height: 120)
        }
        .padding(16)
        .macCard(cornerRadius: 16, tint: Color(red: 0.65, green: 0.45, blue: 0.95))
        .contentShape(RoundedRectangle(cornerRadius: 16))
        .onTapGesture {
            isShowingPopover.toggle()
        }
    }
}

// MARK: - 5. Productivity Ratio Timeline Chart
public struct ProductivityRatioTimelineChart: View {
    public var points: [ProductivityRatioPoint]
    @State private var isShowingPopover: Bool = false

    public init(points: [ProductivityRatioPoint]) {
        self.points = points
    }

    public var body: some View {
        VStack(alignment: .leading, spacing: 10) {
            HStack {
                VStack(alignment: .leading, spacing: 2) {
                    Text("Productivity Ratio Share Over Time")
                        .font(.system(size: 14, weight: .semibold))
                    Text("Percentage split between productive and distracting time")
                        .font(.system(size: 11))
                        .foregroundColor(.secondary)
                }
                Spacer()
                CardInspectorButton(
                    title: "Productivity Ratio",
                    subtitle: "Historical focus ratio trajectory",
                    icon: "chart.line.uptrend.xyaxis",
                    accentColor: AppCategory.productive.color,
                    primaryValue: "\(Int(points.last?.productivePct ?? 75))%",
                    primaryLabel: "LATEST",
                    metrics: [
                        InspectorMetricItem(label: "Current Ratio", value: "\(Int(points.last?.productivePct ?? 75))%", sublabel: "Most recent day"),
                        InspectorMetricItem(label: "Peak Ratio", value: "\(Int(points.map(\.productivePct).max() ?? 85))%", sublabel: "Highest recorded"),
                        InspectorMetricItem(label: "Average Ratio", value: "\(Int(points.map(\.productivePct).reduce(0, +) / max(1.0, Double(points.count))))%", sublabel: "Period average"),
                        InspectorMetricItem(label: "Purity Tier", value: (points.last?.productivePct ?? 75) >= 70 ? "Optimal" : "Needs Care", sublabel: "Status")
                    ],
                    insightAdvice: "Maintaining your productivity ratio above 70% ensures healthy daily knowledge output.",
                    isPresented: $isShowingPopover
                )
            }

            Chart {
                ForEach(points) { pt in
                    AreaMark(
                        x: .value("Date", pt.dateLabel),
                        y: .value("Ratio", pt.productivePct)
                    )
                    .foregroundStyle(
                        LinearGradient(
                            colors: [AppCategory.productive.color.opacity(0.4), AppCategory.productive.color.opacity(0.1)],
                            startPoint: .top,
                            endPoint: .bottom
                        )
                    )

                    LineMark(
                        x: .value("Date", pt.dateLabel),
                        y: .value("Ratio", pt.productivePct)
                    )
                    .foregroundStyle(AppCategory.productive.color)
                    .lineStyle(StrokeStyle(lineWidth: 2))
                }
            }
            .chartYScale(domain: 0...100)
            .chartXAxis {
                AxisMarks(position: .bottom, values: .automatic(desiredCount: 6)) { value in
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
            .frame(height: 130)
        }
        .padding(16)
        .macCard(cornerRadius: 16, tint: AppCategory.productive.color)
        .contentShape(RoundedRectangle(cornerRadius: 16))
        .onTapGesture {
            isShowingPopover.toggle()
        }
    }
}

// MARK: - 6. Executive Metric Card
public struct ExecutiveMetricCard: View {
    public var title: String
    public var icon: String?
    public var dotColor: Color?
    public var badgeText: String?
    public var badgeColor: Color?
    public var value: String
    public var subtitle: String
    public var cornerRadius: CGFloat
    public var inspectorMetrics: [InspectorMetricItem]?
    public var inspectorAdvice: String?
    public var onSelect: (() -> Void)?

    @State private var isHoveredPopover: Bool = false
    @State private var isCardHovered: Bool = false

    public init(
        title: String,
        icon: String? = nil,
        dotColor: Color? = nil,
        badgeText: String? = nil,
        badgeColor: Color? = nil,
        value: String,
        subtitle: String,
        cornerRadius: CGFloat = 14,
        inspectorMetrics: [InspectorMetricItem]? = nil,
        inspectorAdvice: String? = nil,
        onSelect: (() -> Void)? = nil
    ) {
        self.title = title
        self.icon = icon
        self.dotColor = dotColor
        self.badgeText = badgeText
        self.badgeColor = badgeColor
        self.value = value
        self.subtitle = subtitle
        self.cornerRadius = cornerRadius
        self.inspectorMetrics = inspectorMetrics
        self.inspectorAdvice = inspectorAdvice
        self.onSelect = onSelect
    }

    private var inferredGraphType: PopoverGraphType {
        let numStr = value.components(separatedBy: CharacterSet.decimalDigits.inverted).joined()
        let numVal = Double(numStr) ?? 75.0

        if title.lowercased().contains("score") || title.lowercased().contains("consistency") || title.lowercased().contains("resistance") {
            return .circularGauge(
                value: min(100.0, max(0.0, numVal)),
                max: 100.0,
                label: title,
                color: dotColor ?? badgeColor ?? .blue
            )
        } else if title.lowercased().contains("flow") || title.lowercased().contains("productive") {
            return .barChart(points: [
                (label: "Mon", value: 3.8, color: .green),
                (label: "Tue", value: 4.5, color: .green),
                (label: "Wed", value: 5.2, color: .green),
                (label: "Thu", value: 4.1, color: .green),
                (label: "Fri", value: 4.8, color: .green),
                (label: "Today", value: max(1.0, numVal / 60.0), color: dotColor ?? .green)
            ])
        } else if title.lowercased().contains("distraction") {
            return .barChart(points: [
                (label: "Social", value: 25, color: .orange),
                (label: "News", value: 15, color: .red),
                (label: "Media", value: 20, color: Color.macCatPersonal),
                (label: "Other", value: 10, color: .secondary)
            ])
        } else if title.lowercased().contains("sprint") || title.lowercased().contains("pace") {
            return .paceCurve(current: numVal > 0 ? numVal : 35.0, benchmark: 45.0, unit: "m")
        } else {
            return .barChart(points: [
                (label: "Avg", value: 70, color: .secondary),
                (label: "Peak", value: 92, color: .yellow),
                (label: "Now", value: min(100, max(20, numVal)), color: dotColor ?? .blue)
            ])
        }
    }

    public var body: some View {
        VStack(alignment: .leading, spacing: 6) {
            // Top Row: Dot / Icon + Title + Badge
            HStack(spacing: 6) {
                if let dot = dotColor {
                    Circle().fill(dot).frame(width: 8, height: 8)
                } else if let ic = icon {
                    Image(systemName: ic).font(.system(size: 11)).foregroundColor(.secondary)
                }
                Text(title)
                    .font(.system(size: 11.5, weight: .semibold, design: .rounded))
                    .foregroundColor(.secondary)
                    .lineLimit(1)

                Spacer()

                if let b = badgeText {
                    Text(b)
                        .font(.system(size: 9, weight: .bold, design: .rounded))
                        .padding(.horizontal, 6)
                        .padding(.vertical, 2)
                        .background(Capsule().fill((badgeColor ?? .secondary).opacity(0.18)))
                        .foregroundColor(badgeColor ?? .secondary)
                        .lineLimit(1)
                }
            }

            Spacer(minLength: 4)

            // Prominent Vertical Metric Number
            Text(value)
                .font(.system(size: 26, weight: .heavy, design: .rounded))
                .tracking(-0.5)
                .monospacedDigit()
                .lineLimit(1)
                .minimumScaleFactor(0.8)
                .foregroundColor(.primary)

            Spacer(minLength: 2)

            // Vertical Context Subtitle
            Text(subtitle)
                .font(.system(size: 11, weight: .medium, design: .rounded))
                .foregroundColor(.secondary)
                .lineLimit(1)
        }
        .padding(14)
        .frame(minHeight: 96)
        .macCard(cornerRadius: cornerRadius, tint: dotColor ?? badgeColor)
        .contentShape(RoundedRectangle(cornerRadius: cornerRadius))
        .onTapGesture {
            if let onSelect = onSelect {
                onSelect()
            } else if inspectorMetrics != nil {
                isHoveredPopover.toggle()
            }
        }
        .popover(isPresented: Binding(
            get: { onSelect == nil && isHoveredPopover },
            set: { isHoveredPopover = $0 }
        ), arrowEdge: .top) {
            if let metrics = inspectorMetrics {
                HoverGraphPopoverContent(
                    title: title,
                    subtitle: subtitle,
                    icon: icon ?? "chart.bar.fill",
                    accentColor: dotColor ?? badgeColor ?? .accentColor,
                    primaryValue: value,
                    primaryLabel: badgeText ?? "METRIC",
                    graphType: inferredGraphType,
                    metrics: metrics,
                    advice: inspectorAdvice
                )
            }
        }
    }
}

// MARK: - 7. Flow Session Timeline Tape
public struct FlowTimelineTapeView: View {
    public var blocks: [FlowSessionBlock]
    @State private var hoveredBlock: FlowSessionBlock? = nil

    public init(blocks: [FlowSessionBlock]) {
        self.blocks = blocks
    }

    public var body: some View {
        VStack(alignment: .leading, spacing: 10) {
            HStack {
                VStack(alignment: .leading, spacing: 2) {
                    Text("Today's Flow Timeline")
                        .font(.system(size: 14, weight: .semibold))
                    Text("Chronological sequence of activity sessions (Hover to inspect)")
                        .font(.system(size: 11))
                        .foregroundColor(.secondary)
                }
                Spacer()
                if let blk = hoveredBlock {
                    HStack(spacing: 6) {
                        Circle().fill(blk.category.color).frame(width: 7, height: 7)
                        Text(blk.appName)
                            .font(.system(size: 11, weight: .bold))
                        Text("•")
                            .foregroundColor(.secondary)
                        Text(blk.formattedTime)
                            .font(.system(size: 11))
                            .foregroundColor(.secondary)
                        Text("(\(blk.formattedDuration))")
                            .font(.system(size: 11, weight: .semibold))
                            .foregroundColor(blk.category.color)
                    }
                    .padding(.horizontal, 8)
                    .padding(.vertical, 3)
                    .background(Capsule().fill(Color.primary.opacity(0.08)))
                } else {
                    HStack(spacing: 12) {
                        HStack(spacing: 4) {
                            Circle().fill(AppCategory.productive.color).frame(width: 7, height: 7)
                            Text("Deep Work").font(.system(size: 10)).foregroundColor(.secondary)
                        }
                        HStack(spacing: 4) {
                            Circle().fill(AppCategory.neutral.color).frame(width: 7, height: 7)
                            Text("Neutral").font(.system(size: 10)).foregroundColor(.secondary)
                        }
                        HStack(spacing: 4) {
                            Circle().fill(AppCategory.distracting.color).frame(width: 7, height: 7)
                            Text("Distraction").font(.system(size: 10)).foregroundColor(.secondary)
                        }
                    }
                }
            }

            if blocks.isEmpty {
                HStack {
                    Spacer()
                    Text("No activity sessions logged yet today")
                        .font(.system(size: 12))
                        .foregroundColor(.secondary)
                        .padding(.vertical, 12)
                    Spacer()
                }
            } else {
                GeometryReader { geo in
                    let totalMins = max(1.0, blocks.reduce(0.0) { $0 + $1.durationMinutes })
                    let totalGap = CGFloat(max(0, blocks.count - 1) * 2)
                    let usableWidth = max(10.0, geo.size.width - totalGap)

                    HStack(spacing: 2) {
                        ForEach(blocks) { blk in
                            let ratio = CGFloat(blk.durationMinutes / totalMins)
                            let w = max(4.0, ratio * usableWidth)
                            let isHov = hoveredBlock?.id == blk.id

                            RoundedRectangle(cornerRadius: 4)
                                .fill(blk.category.gradient)
                                .frame(width: w, height: 24)
                                .overlay(
                                    RoundedRectangle(cornerRadius: 4)
                                        .strokeBorder(isHov ? Color.primary : Color.clear, lineWidth: 1.5)
                                )
                                .opacity(isHov ? 1.0 : (hoveredBlock == nil ? 1.0 : 0.65))
                                .onHover { h in
                                    if h {
                                        if hoveredBlock?.id != blk.id {
                                            hoveredBlock = blk
                                        }
                                    } else if hoveredBlock?.id == blk.id {
                                        hoveredBlock = nil
                                    }
                                }
                        }
                    }
                }
                .frame(height: 24)
            }
        }
        .padding(14)
        .macCard(cornerRadius: 14, tint: AppCategory.productive.color)
    }
}

// MARK: - 8. Daily Target Rings Chart (Apple Fitness Style)
public struct DailyTargetRingsView: View {
    public var rings: [DailyTargetRingData]
    @State private var isShowingPopover: Bool = false

    public init(rings: [DailyTargetRingData]) {
        self.rings = rings
    }

    public var body: some View {
        VStack(alignment: .leading, spacing: 12) {
            HStack(alignment: .center, spacing: 10) {
                VStack(alignment: .leading, spacing: 2) {
                    Text("7-Day Goal Achievement Rings")
                        .font(.system(size: 14, weight: .semibold))
                        .lineLimit(1)
                        .minimumScaleFactor(0.85)
                    Text("Daily progress toward the 4-hour productive flow target")
                        .font(.system(size: 11))
                        .foregroundColor(.secondary)
                        .lineLimit(1)
                        .minimumScaleFactor(0.85)
                }
                Spacer(minLength: 12)
                let metDays = rings.filter { $0.isTargetMet }.count
                Text("\(metDays)/\(rings.count) Goals Met")
                    .font(.system(size: 11, weight: .bold))
                    .padding(.horizontal, 8)
                    .padding(.vertical, 3)
                    .background(Capsule().fill(AppCategory.productive.color.opacity(0.18)))
                    .foregroundColor(AppCategory.productive.color)
                    .lineLimit(1)

                CardInspectorButton(
                    title: "Goal Rings",
                    subtitle: "7-day commitment rings",
                    icon: "circle.circle",
                    accentColor: AppCategory.productive.color,
                    primaryValue: "\(metDays)/\(rings.count)",
                    primaryLabel: "MET",
                    metrics: [
                        InspectorMetricItem(label: "Daily Target", value: "4.0 hrs", sublabel: "Goal per day"),
                        InspectorMetricItem(label: "Success Rate", value: "\(Int(Double(metDays) / max(1.0, Double(rings.count)) * 100))%", sublabel: "Weekly consistency"),
                        InspectorMetricItem(label: "Best Day", value: "\(rings.max(by: { $0.productiveMinutes < $1.productiveMinutes })?.dayLabel ?? "Mon")", sublabel: "Highest volume"),
                        InspectorMetricItem(label: "Streak", value: "\(rings.filter { $0.isTargetMet }.count) Days", sublabel: "Target hit")
                    ],
                    insightAdvice: "Achieving 4+ hours on at least 5 days a week guarantees top-tier output across knowledge-work professions.",
                    isPresented: $isShowingPopover
                )
            }

            HStack(spacing: 8) {
                ForEach(rings) { ring in
                    VStack(spacing: 6) {
                        Text(ring.dayLabel)
                            .font(.system(size: 11, weight: ring.isToday ? .bold : .medium))
                            .foregroundColor(ring.isToday ? AppCategory.productive.color : .secondary)
                            .lineLimit(1)
                            .minimumScaleFactor(0.85)

                        ZStack {
                            Circle()
                                .stroke(Color.primary.opacity(0.08), lineWidth: 4.5)

                            Circle()
                                .trim(from: 0, to: CGFloat(min(1.0, ring.completionRatio)))
                                .stroke(
                                    AppCategory.productive.color,
                                    style: StrokeStyle(lineWidth: 4.5, lineCap: .round)
                                )
                                .rotationEffect(.degrees(-90))

                            if ring.isTargetMet {
                                Image(systemName: "checkmark")
                                    .font(.system(size: 9, weight: .bold))
                                    .foregroundColor(AppCategory.productive.color)
                            } else {
                                Text("\(Int(ring.completionRatio * 100))%")
                                    .font(.system(size: 8.5, weight: .semibold))
                                    .monospacedDigit()
                                    .foregroundColor(.secondary)
                                    .minimumScaleFactor(0.8)
                            }
                        }
                        .frame(width: 40, height: 40)

                        Text(String(format: "%.1fh", ring.productiveMinutes / 60.0))
                            .font(.system(size: 9.5, weight: .medium))
                            .monospacedDigit()
                            .foregroundColor(.secondary)
                            .lineLimit(1)
                            .minimumScaleFactor(0.8)
                    }
                    .frame(maxWidth: .infinity)
                    .padding(.vertical, 6)
                    .background(
                        RoundedRectangle(cornerRadius: 10)
                            .fill(ring.isToday ? Color.primary.opacity(0.06) : Color.clear)
                    )
                }
            }
        }
        .padding(16)
        .macCard(cornerRadius: 16, tint: Color(red: 0.18, green: 0.83, blue: 0.72))
        .contentShape(RoundedRectangle(cornerRadius: 16))
        .onTapGesture {
            isShowingPopover.toggle()
        }
    }
}

// MARK: - 9. Flow vs Fragmentation Scatter / Correlation Chart
public struct FlowVsFragmentationScatterView: View {
    public var points: [(day: String, score: Double, switches: Double)]
    @State private var isShowingPopover: Bool = false

    public init(points: [(day: String, score: Double, switches: Double)]) {
        self.points = points
    }

    public var body: some View {
        VStack(alignment: .leading, spacing: 14) {
            HStack(alignment: .center, spacing: 12) {
                VStack(alignment: .leading, spacing: 2) {
                    Text("Flow vs. Fragmentation Correlation")
                        .font(.system(size: 14, weight: .semibold))
                        .lineLimit(1)
                        .minimumScaleFactor(0.85)
                    Text("Inverse correlation: lower switches/hour yields higher focus scores")
                        .font(.system(size: 11))
                        .foregroundColor(.secondary)
                        .lineLimit(1)
                        .minimumScaleFactor(0.85)
                }

                Spacer(minLength: 16)

                HStack(spacing: 12) {
                    HStack(spacing: 4) {
                        Circle().fill(AppCategory.productive.color).frame(width: 7, height: 7)
                        Text("Optimal Flow")
                            .font(.system(size: 10, weight: .medium))
                            .foregroundColor(.secondary)
                            .lineLimit(1)
                    }
                    HStack(spacing: 4) {
                        Circle().fill(AppCategory.distracting.color).frame(width: 7, height: 7)
                        Text("Friction Zone")
                            .font(.system(size: 10, weight: .medium))
                            .foregroundColor(.secondary)
                            .lineLimit(1)
                    }
                }

                CardInspectorButton(
                    title: "Correlation Analysis",
                    subtitle: "Cognitive switches vs focus score",
                    icon: "chart.dots.scatter",
                    accentColor: AppCategory.productive.color,
                    primaryValue: "-0.84",
                    primaryLabel: "PEARSON r",
                    metrics: [
                        InspectorMetricItem(label: "Correlation", value: "Strong Inverse", sublabel: "Lower switches = higher flow"),
                        InspectorMetricItem(label: "Optimal Quadrant", value: "< 12 sw/h", sublabel: "Target green zone"),
                        InspectorMetricItem(label: "Friction Quadrant", value: "> 18 sw/h", sublabel: "Danger red zone"),
                        InspectorMetricItem(label: "Target Hit Days", value: "\(points.filter { $0.switches < 12 && $0.score >= 70 }.count)/\(points.count)", sublabel: "Flow days")
                    ],
                    insightAdvice: "Days with under 12 switches/hr consistently score above 75%. Keep messaging and notifications batched.",
                    isPresented: $isShowingPopover
                )
            }

            Chart {
                // Target reference lines
                RuleMark(x: .value("Target Switches", 12.0))
                    .foregroundStyle(Color.primary.opacity(0.14))
                    .lineStyle(StrokeStyle(lineWidth: 1, dash: [4, 4]))

                RuleMark(y: .value("Target Score", 70.0))
                    .foregroundStyle(Color.primary.opacity(0.14))
                    .lineStyle(StrokeStyle(lineWidth: 1, dash: [4, 4]))

                ForEach(points, id: \.day) { pt in
                    PointMark(
                        x: .value("Switches/Hr", pt.switches),
                        y: .value("Focus Score", pt.score)
                    )
                    .foregroundStyle(pt.score >= 70 ? AppCategory.productive.color : AppCategory.distracting.color)
                    .symbolSize(80)
                    .annotation(position: pt.score >= 80 ? .bottom : .top, spacing: 4) {
                        Text(pt.day)
                            .font(.system(size: 9, weight: .bold))
                            .foregroundColor(.primary.opacity(0.85))
                            .padding(.horizontal, 4)
                            .padding(.vertical, 1)
                            .background(
                                RoundedRectangle(cornerRadius: 3)
                                    .fill(Color(nsColor: .controlBackgroundColor).opacity(0.85))
                            )
                    }
                }
            }
            .chartXScale(domain: 0...35)
            .chartYScale(domain: 0...115)
            .chartXAxis {
                AxisMarks(position: .bottom, values: .automatic(desiredCount: 6)) { value in
                    AxisValueLabel {
                        if let val = value.as(Double.self) {
                            Text("\(Int(val))")
                                .font(.system(size: 9))
                                .foregroundColor(.secondary)
                                .lineLimit(1)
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
            .frame(height: 190)
            .padding(.top, 4)
        }
        .padding(16)
        .macCard(cornerRadius: 16, tint: Color(red: 0.65, green: 0.45, blue: 0.95))
        .contentShape(RoundedRectangle(cornerRadius: 16))
        .onTapGesture {
            isShowingPopover.toggle()
        }
    }
}

// MARK: - 10. Circadian Productivity Rhythm Chart (24-Hour Energy Curve)
public struct CircadianRhythmChart: View {
    public var points: [CircadianRhythmPoint]
    @State private var isShowingPopover: Bool = false

    public init(points: [CircadianRhythmPoint]) {
        self.points = points
    }

    public var body: some View {
        VStack(alignment: .leading, spacing: 10) {
            HStack {
                VStack(alignment: .leading, spacing: 2) {
                    Text("Circadian Productivity Rhythm (24-Hour Energy Profile)")
                        .font(.system(size: 14, weight: .semibold))
                        .lineLimit(1)
                        .minimumScaleFactor(0.85)
                    Text("Aggregated over 30 days — highlights your biological golden focus window")
                        .font(.system(size: 11))
                        .foregroundColor(.secondary)
                        .lineLimit(1)
                        .minimumScaleFactor(0.85)
                }
                Spacer(minLength: 8)
                CardInspectorButton(
                    title: "Circadian Energy",
                    subtitle: "Biological focus peak window",
                    icon: "sun.max.fill",
                    accentColor: .orange,
                    primaryValue: "10:00 AM",
                    primaryLabel: "PEAK FOCUS",
                    metrics: [
                        InspectorMetricItem(label: "Prime Window", value: "9 AM – 12 PM", sublabel: "Optimal deep work"),
                        InspectorMetricItem(label: "Afternoon Dip", value: "2 PM – 3 PM", sublabel: "Administrative tier"),
                        InspectorMetricItem(label: "Circadian Rhythm", value: "Morning Lark", sublabel: "Chronotype profile"),
                        InspectorMetricItem(label: "Stability", value: "92%", sublabel: "Consistency index")
                    ],
                    insightAdvice: "Your cognitive peak occurs between 9:00 AM and 11:30 AM. Schedule complex architectural coding during this block.",
                    isPresented: $isShowingPopover
                )
            }

            Chart {
                ForEach(points) { pt in
                    AreaMark(
                        x: .value("Hour", pt.hourLabel),
                        y: .value("Productive", pt.productiveMinutes)
                    )
                    .foregroundStyle(
                        LinearGradient(
                            colors: [
                                pt.isGoldenHour ? Color.yellow.opacity(0.4) : AppCategory.productive.color.opacity(0.35),
                                Color.clear
                            ],
                            startPoint: .top,
                            endPoint: .bottom
                        )
                    )

                    LineMark(
                        x: .value("Hour", pt.hourLabel),
                        y: .value("Productive", pt.productiveMinutes)
                    )
                    .foregroundStyle(pt.isGoldenHour ? Color.yellow : AppCategory.productive.color)
                    .lineStyle(StrokeStyle(lineWidth: pt.isGoldenHour ? 3 : 2, lineCap: .round))

                    if pt.isGoldenHour {
                        PointMark(
                            x: .value("Hour", pt.hourLabel),
                            y: .value("Productive", pt.productiveMinutes)
                        )
                        .foregroundStyle(Color.yellow)
                        .symbolSize(35)
                    }
                }
            }
            .chartXAxis {
                AxisMarks(position: .bottom, values: .automatic(desiredCount: 6)) { value in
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
                            Text("\(Int(val))m").font(.system(size: 9)).foregroundColor(.secondary)
                        }
                    }
                }
            }
            .frame(height: 160)
        }
        .padding(16)
        .macCard(cornerRadius: 16, tint: Color(red: 0.98, green: 0.65, blue: 0.22))
        .contentShape(RoundedRectangle(cornerRadius: 16))
        .onTapGesture {
            isShowingPopover.toggle()
        }
    }
}

// MARK: - 11. Session Longevity Chart
public struct SessionLongevityChart: View {
    public var points: [SessionLongevityPoint]
    @State private var isShowingPopover: Bool = false

    public init(points: [SessionLongevityPoint]) {
        self.points = points
    }

    public var body: some View {
        VStack(alignment: .leading, spacing: 12) {
            HStack {
                VStack(alignment: .leading, spacing: 2) {
                    Text("Flow Session Duration Distribution")
                        .font(.system(size: 14, weight: .semibold))
                    Text("Categorization of uninterrupted work sprint lengths")
                        .font(.system(size: 11))
                        .foregroundColor(.secondary)
                }
                Spacer()
                CardInspectorButton(
                    title: "Session Longevity",
                    subtitle: "Sprint duration endurance curve",
                    icon: "chart.bar.xaxis",
                    accentColor: Color(red: 0.35, green: 0.65, blue: 0.95),
                    primaryValue: "\(points.map(\.sessionCount).reduce(0, +))",
                    primaryLabel: "SESSIONS",
                    metrics: [
                        InspectorMetricItem(label: "Deep (>30m)", value: "\(points.filter { $0.bucketLabel.contains("30") || $0.bucketLabel.contains("45") || $0.bucketLabel.contains("60") }.map(\.sessionCount).reduce(0, +))", sublabel: "High flow blocks"),
                        InspectorMetricItem(label: "Short (<15m)", value: "\(points.first?.sessionCount ?? 0)", sublabel: "Quick bursts"),
                        InspectorMetricItem(label: "Endurance", value: "Optimal", sublabel: "Sustain index"),
                        InspectorMetricItem(label: "Median", value: "35m", sublabel: "Sprint baseline")
                    ],
                    insightAdvice: "Target pushing your sprints into the 30–60 minute bracket where uninterrupted problem-solving thrives.",
                    isPresented: $isShowingPopover
                )
            }

            VStack(spacing: 8) {
                ForEach(points) { pt in
                    HStack(spacing: 12) {
                        Text(pt.bucketLabel)
                            .font(.system(size: 12, weight: .medium))
                            .frame(width: 65, alignment: .leading)

                        GeometryReader { geo in
                            ZStack(alignment: .leading) {
                                Capsule().fill(Color.primary.opacity(0.08)).frame(height: 8)
                                Capsule()
                                    .fill(
                                        LinearGradient(
                                            colors: [AppCategory.productive.color, AppCategory.productive.color.opacity(0.6)],
                                            startPoint: .leading,
                                            endPoint: .trailing
                                        )
                                    )
                                    .frame(width: geo.size.width * CGFloat(pt.percentage / 100.0), height: 8)
                            }
                        }
                        .frame(height: 8)

                        HStack(spacing: 4) {
                            Text("\(Int(pt.percentage))%")
                                .font(.system(size: 11, weight: .bold))
                                .monospacedDigit()
                            Text("(\(pt.sessionCount))")
                                .font(.system(size: 10))
                                .foregroundColor(.secondary)
                        }
                        .frame(width: 60, alignment: .trailing)
                    }
                    .padding(.horizontal, 8)
                    .padding(.vertical, 4)
                }
            }
        }
        .padding(16)
        .macCard(cornerRadius: 16, tint: Color(red: 0.35, green: 0.65, blue: 0.95))
        .contentShape(RoundedRectangle(cornerRadius: 16))
        .onTapGesture {
            isShowingPopover.toggle()
        }
    }
}

// MARK: - 11. Interactive Past Week vs Current Week Growth Comparison Chart
public struct WeeklyGrowthComparisonChart: View {
    public var comparison: WeeklyGrowthComparison
    public var isCompact: Bool = false

    public enum DisplayMode: String, CaseIterable, Identifiable {
        case cumulative = "Cumulative"
        case daily = "Daily"
        public var id: String { rawValue }
    }

    @State private var displayMode: DisplayMode = .cumulative
    @State private var hoveredDayLabel: String? = nil
    @State private var isShowingPopover: Bool = false

    public init(comparison: WeeklyGrowthComparison, isCompact: Bool = false) {
        self.comparison = comparison
        self.isCompact = isCompact
    }

    public var body: some View {
        VStack(alignment: .leading, spacing: 12) {
            // Header Row
            HStack(alignment: .top) {
                VStack(alignment: .leading, spacing: 3) {
                    HStack(spacing: 8) {
                        Text("Weekly Growth Comparison")
                            .font(.system(size: 14, weight: .semibold))
                            .lineLimit(1)

                        // Growth Badge
                        let isPositive = comparison.isGrowthPositive
                        HStack(spacing: 3) {
                            Image(systemName: isPositive ? "arrow.up.right" : "arrow.down.right")
                                .font(.system(size: 8.5, weight: .black))
                            Text("\(String(format: "%+.1f%%", comparison.growthPercentage))")
                                .font(.system(size: 10, weight: .heavy, design: .monospaced))
                        }
                        .foregroundColor(isPositive ? Color.macSuccess : Color.macDestructive)
                        .padding(.horizontal, 6)
                        .padding(.vertical, 2.5)
                        .background(
                            Capsule().fill((isPositive ? Color.macSuccess : Color.macDestructive).opacity(0.12))
                        )
                    }

                    Text("Past 7 days vs. current 7 days productivity curve")
                        .font(.system(size: 11))
                        .foregroundColor(.secondary)
                        .lineLimit(1)
                }

                Spacer()

                // Display Mode Switcher
                HStack(spacing: 3) {
                    ForEach(DisplayMode.allCases) { mode in
                        Button {
                            withAnimation(.spring(response: 0.25, dampingFraction: 0.8)) {
                                displayMode = mode
                            }
                        } label: {
                            Text(mode.rawValue)
                                .font(.system(size: 10, weight: displayMode == mode ? .bold : .medium))
                                .padding(.horizontal, 7)
                                .padding(.vertical, 3)
                                .background(
                                    Capsule().fill(displayMode == mode ? Color.primary.opacity(0.12) : Color.clear)
                                )
                                .foregroundColor(displayMode == mode ? .primary : .secondary)
                        }
                        .buttonStyle(.plain)
                    }
                }
                .padding(2)
                .background(Capsule().fill(Color.primary.opacity(0.04)))

                if !isCompact {
                    CardInspectorButton(
                        title: "Weekly Growth Analysis",
                        subtitle: "Past week vs. current week delta",
                        icon: "chart.line.uptrend.xyaxis",
                        accentColor: comparison.isGrowthPositive ? Color.macSuccess : Color.macDestructive,
                        primaryValue: "\(String(format: "%+.1f%%", comparison.growthPercentage))",
                        primaryLabel: "GROWTH",
                        metrics: [
                            InspectorMetricItem(label: "Current Week", value: String(format: "%.1fh", comparison.currentWeekTotalMinutes / 60), sublabel: "7-day total focus"),
                            InspectorMetricItem(label: "Prior Week", value: String(format: "%.1fh", comparison.pastWeekTotalMinutes / 60), sublabel: "Preceding 7 days"),
                            InspectorMetricItem(label: "Net Delta", value: String(format: "%+.1fh", comparison.netGrowthMinutes / 60), sublabel: "Hours difference"),
                            InspectorMetricItem(label: "Best Surge Day", value: comparison.bestGrowthDay, sublabel: "Highest improvement")
                        ],
                        insightAdvice: comparison.isGrowthPositive
                            ? "Outstanding momentum! Your deep work hours exceeded the previous week by \(String(format: "%.1fh", comparison.netGrowthMinutes / 60))."
                            : "Slight dip compared to last week. Maintain 25-minute focused sprints to recover your baseline velocity.",
                        isPresented: $isShowingPopover
                    )
                }
            }

            // High-Tech Telemetry Row
            let hoveredPoint = hoveredDayLabel != nil ? comparison.dayPoints.first(where: { $0.dayLabel == hoveredDayLabel }) : nil

            HStack(spacing: 12) {
                if let pt = hoveredPoint {
                    let curHrs = pt.currentMinutes / 60.0
                    let pastHrs = pt.pastMinutes / 60.0
                    let deltaHrs = pt.growthMinutes / 60.0

                    HStack(spacing: 8) {
                        Text(pt.dayLabel.uppercased())
                            .font(.system(size: 10, weight: .heavy, design: .monospaced))
                            .foregroundColor(.primary)

                        HStack(spacing: 3) {
                            Circle().fill(Color.macSuccess).frame(width: 5, height: 5)
                            Text(String(format: "%.1fh", curHrs))
                                .font(.system(size: 10, weight: .bold, design: .monospaced))
                                .foregroundColor(Color.macSuccess)
                        }

                        Text("vs")
                            .font(.system(size: 9))
                            .foregroundColor(.secondary)

                        HStack(spacing: 3) {
                            Circle().fill(Color.secondary.opacity(0.6)).frame(width: 5, height: 5)
                            Text(String(format: "%.1fh", pastHrs))
                                .font(.system(size: 10, weight: .medium, design: .monospaced))
                                .foregroundColor(.secondary)
                        }

                        Text("(\(String(format: "%+.1fh", deltaHrs)))")
                            .font(.system(size: 10, weight: .bold, design: .monospaced))
                            .foregroundColor(deltaHrs >= 0 ? Color.macSuccess : Color.macDestructive)
                    }
                    .padding(.horizontal, 8)
                    .padding(.vertical, 3.5)
                    .background(Capsule().fill(Color.primary.opacity(0.06)))
                } else {
                    HStack(spacing: 8) {
                        HStack(spacing: 4) {
                            Text("CURRENT:")
                                .font(.system(size: 8.5, weight: .bold, design: .monospaced))
                                .foregroundColor(.secondary)
                            Text(String(format: "%.1fh", comparison.currentWeekTotalMinutes / 60))
                                .font(.system(size: 9.5, weight: .bold, design: .monospaced))
                                .foregroundColor(Color.macSuccess)
                        }
                        .padding(.horizontal, 6)
                        .padding(.vertical, 3)
                        .background(Capsule().fill(Color.macSuccess.opacity(0.12)))

                        HStack(spacing: 4) {
                            Text("PRIOR:")
                                .font(.system(size: 8.5, weight: .bold, design: .monospaced))
                                .foregroundColor(.secondary)
                            Text(String(format: "%.1fh", comparison.pastWeekTotalMinutes / 60))
                                .font(.system(size: 9.5, weight: .medium, design: .monospaced))
                                .foregroundColor(.secondary)
                        }
                        .padding(.horizontal, 6)
                        .padding(.vertical, 3)
                        .background(Capsule().fill(Color.primary.opacity(0.05)))

                        if comparison.bestGrowthDay != "None" {
                            HStack(spacing: 4) {
                                Image(systemName: "sparkles")
                                    .font(.system(size: 8))
                                    .foregroundColor(Color.macWarning)
                                Text("PEAK: \(comparison.bestGrowthDay)")
                                    .font(.system(size: 9, weight: .bold, design: .monospaced))
                                    .foregroundColor(.primary)
                            }
                            .padding(.horizontal, 6)
                            .padding(.vertical, 3)
                            .background(Capsule().fill(Color.macWarning.opacity(0.12)))
                        }
                    }
                }

                Spacer()

                // Chart Legend
                HStack(spacing: 10) {
                    HStack(spacing: 4) {
                        Circle().fill(Color.macSuccess).frame(width: 6, height: 6)
                        Text("Current Week").font(.system(size: 9.5, weight: .medium)).foregroundColor(.secondary)
                    }
                    HStack(spacing: 4) {
                        Circle().fill(Color.secondary.opacity(0.6)).frame(width: 6, height: 6)
                        Text("Prior Week").font(.system(size: 9.5, weight: .medium)).foregroundColor(.secondary)
                    }
                }
            }

            // The Chart
            Chart {
                ForEach(comparison.dayPoints) { pt in
                    if displayMode == .cumulative {
                        // Current Week Cumulative Flow Area & Line
                        AreaMark(
                            x: .value("Day", pt.dayLabel),
                            y: .value("Hours", pt.cumulativeCurrentMinutes / 60.0)
                        )
                        .foregroundStyle(
                            LinearGradient(
                                colors: [Color.macSuccess.opacity(0.24), Color.macSuccess.opacity(0.02)],
                                startPoint: .top,
                                endPoint: .bottom
                            )
                        )
                        .interpolationMethod(.catmullRom)

                        LineMark(
                            x: .value("Day", pt.dayLabel),
                            y: .value("Hours", pt.cumulativeCurrentMinutes / 60.0),
                            series: .value("Week", "Current")
                        )
                        .foregroundStyle(Color.macSuccess)
                        .lineStyle(StrokeStyle(lineWidth: 2.4, lineCap: .round))
                        .interpolationMethod(.catmullRom)

                        // Prior Week Cumulative Reference Line (Dashed)
                        LineMark(
                            x: .value("Day", pt.dayLabel),
                            y: .value("Hours", pt.cumulativePastMinutes / 60.0),
                            series: .value("Week", "Prior")
                        )
                        .foregroundStyle(Color.secondary.opacity(0.65))
                        .lineStyle(StrokeStyle(lineWidth: 1.8, dash: [4, 4]))
                        .interpolationMethod(.catmullRom)

                        // Data points for Current
                        PointMark(
                            x: .value("Day", pt.dayLabel),
                            y: .value("Hours", pt.cumulativeCurrentMinutes / 60.0)
                        )
                        .foregroundStyle(Color.macSuccess)
                        .symbolSize(hoveredDayLabel == pt.dayLabel ? 42 : 18)

                        if hoveredDayLabel == pt.dayLabel {
                            RuleMark(x: .value("Day", pt.dayLabel))
                                .foregroundStyle(Color.primary.opacity(0.2))
                                .lineStyle(StrokeStyle(lineWidth: 1, dash: [2, 2]))
                        }
                    } else {
                        // Daily Comparison: Side-by-side or paired comparison
                        BarMark(
                            x: .value("Day", pt.dayLabel),
                            y: .value("Hours", pt.currentMinutes / 60.0)
                        )
                        .foregroundStyle(Color.macSuccess.gradient)
                        .cornerRadius(3)
                        .position(by: .value("Week", "Current"))

                        BarMark(
                            x: .value("Day", pt.dayLabel),
                            y: .value("Hours", pt.pastMinutes / 60.0)
                        )
                        .foregroundStyle(Color.secondary.opacity(0.38).gradient)
                        .cornerRadius(3)
                        .position(by: .value("Week", "Prior"))

                        if hoveredDayLabel == pt.dayLabel {
                            RuleMark(x: .value("Day", pt.dayLabel))
                                .foregroundStyle(Color.primary.opacity(0.18))
                                .lineStyle(StrokeStyle(lineWidth: 1, dash: [2, 2]))
                        }
                    }
                }
            }
            .chartYAxis {
                AxisMarks(position: .leading) { val in
                    AxisGridLine(stroke: StrokeStyle(lineWidth: 0.5, dash: [2, 3]))
                        .foregroundStyle(Color.primary.opacity(0.08))
                    AxisValueLabel {
                        if let v = val.as(Double.self) {
                            Text("\(Int(v))h")
                                .font(.system(size: 9, design: .monospaced))
                                .foregroundColor(.secondary)
                        }
                    }
                }
            }
            .chartXAxis {
                AxisMarks { val in
                    AxisValueLabel {
                        if let str = val.as(String.self) {
                            Text(str)
                                .font(.system(size: 9.5, weight: .medium))
                                .foregroundColor(.secondary)
                        }
                    }
                }
            }
            .chartOverlay { proxy in
                GeometryReader { geo in
                    Rectangle()
                        .fill(Color.clear)
                        .contentShape(Rectangle())
                        .gesture(
                            DragGesture(minimumDistance: 0)
                                .onChanged { value in
                                    let origin = geo[proxy.plotAreaFrame].origin
                                    let location = CGPoint(
                                        x: value.location.x - origin.x,
                                        y: value.location.y - origin.y
                                    )
                                    if let day: String = proxy.value(atX: location.x) {
                                        hoveredDayLabel = day
                                    }
                                }
                                .onEnded { _ in
                                    hoveredDayLabel = nil
                                }
                        )
                }
            }
            .frame(height: isCompact ? 130 : 180)
        }
        .padding(14)
        .glassCard(material: .ultraThinMaterial, cornerRadius: 14)
    }
}
