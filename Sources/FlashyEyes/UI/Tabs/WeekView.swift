import SwiftUI
import Charts

public struct WeekView: View {
    public var hourlyVelocity: [HourlyVelocityPoint]
    public var dailyTotals: [DailyStackedSummary]
    public var topApps: [AppUsageSummary]
    public var weekOverWeekChange: Double
    public var weeklyGrowth: WeeklyGrowthComparison

    @State private var hoveredDay: DailyStackedSummary? = nil
    @State private var hoveredHour: Int? = nil
    @State private var isLoaded: Bool = false

    public init(
        hourlyVelocity: [HourlyVelocityPoint] = [],
        dailyTotals: [DailyStackedSummary],
        topApps: [AppUsageSummary],
        weekOverWeekChange: Double,
        weeklyGrowth: WeeklyGrowthComparison = WeeklyGrowthComparison()
    ) {
        self.hourlyVelocity = hourlyVelocity
        self.dailyTotals = dailyTotals
        self.topApps = topApps
        self.weekOverWeekChange = weekOverWeekChange
        self.weeklyGrowth = weeklyGrowth
    }

    public var body: some View {
        VStack(alignment: .leading, spacing: 20) {
            // Section 1: Hourly Productivity Velocity
            if !hourlyVelocity.isEmpty {
                VStack(alignment: .leading, spacing: 10) {
                    VStack(alignment: .leading, spacing: 2) {
                        Text("Hourly Focus Velocity")
                            .font(.system(size: 15, weight: .bold))
                        Text("Productive vs. distracting minutes today")
                            .font(.subheadline)
                            .foregroundColor(.secondary)
                    }

                    hourlyVelocityCard
                }
            }

            // Section 2: 7-day Stacked Bar Chart Card
            VStack(alignment: .leading, spacing: 10) {
                HStack {
                    VStack(alignment: .leading, spacing: 2) {
                        Text("Past 7 Days")
                            .font(.system(size: 15, weight: .bold))
                        Text("Daily breakdown across focus categories")
                            .font(.subheadline)
                            .foregroundColor(.secondary)
                    }
                    Spacer()

                    // Tooltip readout if hovered
                    if let day = hoveredDay {
                        Text("\(day.dayLabel): \(Int(day.totalMinutes))m (\(Int(day.productiveMinutes))m focus)")
                            .font(.system(size: 11, weight: .bold, design: .monospaced))
                            .foregroundColor(.primary)
                    } else {
                        // Legend
                        HStack(spacing: 8) {
                            legendItem(color: Color.macSuccess, label: "Focus")
                            legendItem(color: Color.macWarning, label: "Neutral")
                            legendItem(color: Color.macDestructive, label: "Distract")
                        }
                    }
                }

                stackedChartCard
            }

            // Section 3: Past Week vs Current Week Growth Comparison
            VStack(alignment: .leading, spacing: 10) {
                VStack(alignment: .leading, spacing: 2) {
                    Text("Week-over-Week Growth")
                        .font(.system(size: 15, weight: .bold))
                    Text("Comparison between prior week and current week performance")
                        .font(.subheadline)
                        .foregroundColor(.secondary)
                }

                WeeklyGrowthComparisonChart(comparison: weeklyGrowth, isCompact: true)
            }

            // Section 4: Top Apps Card
            VStack(alignment: .leading, spacing: 10) {
                VStack(alignment: .leading, spacing: 2) {
                    Text("Top Applications")
                        .font(.system(size: 15, weight: .bold))
                    Text("Most active software in the past 7 days")
                        .font(.subheadline)
                        .foregroundColor(.secondary)
                }

                topAppsCard
            }
        }
        .padding(.vertical, 4)
        .onAppear {
            withAnimation(.easeOut(duration: 0.5)) {
                isLoaded = true
            }
        }
    }

    // MARK: - Hourly Velocity Card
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

    // MARK: - Week Comparison Delta Card
    private var weekComparisonCard: some View {
        HStack(spacing: 14) {
            ZStack {
                Circle()
                    .fill((weekOverWeekChange >= 0 ? Color.macSuccess : Color.macDestructive).opacity(0.18))
                    .frame(width: 36, height: 36)

                Image(systemName: weekOverWeekChange >= 0 ? "arrow.up.right" : "arrow.down.right")
                    .font(.system(size: 15, weight: .bold))
                    .foregroundColor(weekOverWeekChange >= 0 ? Color.macSuccess : Color.macDestructive)
            }

            VStack(alignment: .leading, spacing: 2) {
                Text(weekOverWeekChange >= 0 ? "Productivity Boost" : "Productivity Dip")
                    .font(.system(size: 14, weight: .semibold))

                Text("\(String(format: "%+.1f%%", weekOverWeekChange)) productive hours vs last week")
                    .font(.system(size: 12))
                    .monospacedDigit()
                    .foregroundColor(.secondary)
            }

            Spacer()
        }
        .padding(14)
        .glassCard(material: .ultraThinMaterial, cornerRadius: 14)
    }

    // MARK: - 7-Day Stacked Chart Card
    private var stackedChartCard: some View {
        VStack(alignment: .leading, spacing: 10) {
            // Header row with stats & legend
            HStack {
                if let day = hoveredDay {
                    HStack(spacing: 5) {
                        Text(day.dayLabel.uppercased())
                            .font(.system(size: 9.5, weight: .heavy, design: .monospaced))
                            .foregroundColor(.primary)
                        Text("•")
                            .font(.system(size: 8))
                            .foregroundColor(.secondary)
                        Text("\(Int(day.totalMinutes))m total")
                            .font(.system(size: 9.5, weight: .medium, design: .monospaced))
                            .foregroundColor(.secondary)
                        Text("(\(Int(day.productiveMinutes))m focus)")
                            .font(.system(size: 9.5, weight: .bold, design: .monospaced))
                            .foregroundColor(Color.macSuccess)
                    }
                    .padding(.horizontal, 7)
                    .padding(.vertical, 3)
                    .background(Capsule().fill(Color.primary.opacity(0.06)))
                } else {
                    let totalWeekProd = dailyTotals.reduce(0) { $0 + $1.productiveMinutes }
                    let avgDailyProd = dailyTotals.isEmpty ? 0 : totalWeekProd / Double(dailyTotals.count)
                    HStack(spacing: 6) {
                        HStack(spacing: 3) {
                            Text("7D FOCUS:")
                                .font(.system(size: 8.5, weight: .bold, design: .monospaced))
                                .foregroundColor(.secondary)
                            Text(String(format: "%.1fh", totalWeekProd / 60))
                                .font(.system(size: 9.5, weight: .bold, design: .monospaced))
                                .foregroundColor(Color.macSuccess)
                        }
                        .padding(.horizontal, 6)
                        .padding(.vertical, 3)
                        .background(Capsule().fill(Color.macSuccess.opacity(0.12)))

                        HStack(spacing: 3) {
                            Text("AVG:")
                                .font(.system(size: 8.5, weight: .bold, design: .monospaced))
                                .foregroundColor(.secondary)
                            Text(String(format: "%.1fh/d", avgDailyProd / 60))
                                .font(.system(size: 9.5, weight: .medium, design: .monospaced))
                                .foregroundColor(.secondary)
                        }
                        .padding(.horizontal, 6)
                        .padding(.vertical, 3)
                        .background(Capsule().fill(Color.primary.opacity(0.05)))
                    }
                }

                Spacer()

                HStack(spacing: 8) {
                    legendItem(color: Color.macSuccess, label: "Focus")
                    legendItem(color: Color.macWarning, label: "Neutral")
                    legendItem(color: Color.macDestructive, label: "Distract")
                }
            }

            // Stacked Bar Chart without trailing Y-axis squeeze
            ZStack(alignment: .topTrailing) {
                Chart {
                    ForEach(dailyTotals) { day in
                        BarMark(
                            x: .value("Day", day.dayLabel),
                            y: .value("Minutes", isLoaded ? day.productiveMinutes : 0)
                        )
                        .foregroundStyle(Color.macSuccess.gradient)
                        .cornerRadius(3.5)

                        BarMark(
                            x: .value("Day", day.dayLabel),
                            y: .value("Minutes", isLoaded ? day.neutralMinutes : 0)
                        )
                        .foregroundStyle(Color.macWarning.gradient)
                        .cornerRadius(3.5)

                        BarMark(
                            x: .value("Day", day.dayLabel),
                            y: .value("Minutes", isLoaded ? day.distractingMinutes : 0)
                        )
                        .foregroundStyle(Color.macDestructive.gradient)
                        .cornerRadius(3.5)
                    }

                    // 4h Daily Goal Reference Line
                    RuleMark(y: .value("Goal", 240))
                        .foregroundStyle(Color.primary.opacity(0.12))
                        .lineStyle(StrokeStyle(lineWidth: 0.8, dash: [3, 3]))
                }
                .chartLegend(.hidden)
                .chartYAxis(.hidden)
                .chartXAxis {
                    AxisMarks(position: .bottom) { value in
                        AxisValueLabel {
                            if let str = value.as(String.self) {
                                Text(str)
                                    .font(.system(size: 9.5, weight: .bold, design: .monospaced))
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
                            .onContinuousHover { phase in
                                switch phase {
                                case .active(let location):
                                    if let dayStr: String = proxy.value(atX: location.x) {
                                        hoveredDay = dailyTotals.first(where: { $0.dayLabel == dayStr })
                                    }
                                case .ended:
                                    hoveredDay = nil
                                }
                            }
                    }
                }
                .frame(height: 110)

                // Benchmark 4h target pill
                Text("4h GOAL")
                    .font(.system(size: 7.5, weight: .bold, design: .monospaced))
                    .foregroundColor(.secondary.opacity(0.4))
                    .padding(.top, 2)
                    .padding(.trailing, 2)
            }
        }
        .padding(14)
        .glassCard(material: .ultraThinMaterial, cornerRadius: 14)
    }

    private func legendItem(color: Color, label: String) -> some View {
        HStack(spacing: 4) {
            Circle().fill(color).frame(width: 6, height: 6)
            Text(label).font(.system(size: 10)).foregroundColor(.secondary)
        }
    }

    // MARK: - Top 5 Apps Card
    private var topAppsCard: some View {
        VStack(alignment: .leading, spacing: 12) {
            if topApps.isEmpty {
                Text("No app activity logged yet.")
                    .font(.system(size: 12))
                    .foregroundColor(.secondary)
                    .padding(.vertical, 8)
            } else {
                ForEach(topApps) { app in
                    VStack(alignment: .leading, spacing: 5) {
                        HStack {
                            Circle()
                                .fill(app.category.color)
                                .frame(width: 8, height: 8)

                            Text(app.appName)
                                .font(.system(size: 13, weight: .medium))
                                .lineLimit(1)

                            Spacer()

                            Text(app.formattedDuration)
                                .font(.system(size: 12, weight: .semibold))
                                .monospacedDigit()
                                .foregroundColor(.secondary)
                        }

                        // Mini progress bar
                        GeometryReader { geo in
                            ZStack(alignment: .leading) {
                                Capsule()
                                    .fill(Color.primary.opacity(0.08))
                                    .frame(height: 4)

                                Capsule()
                                    .fill(app.category.color)
                                    .frame(width: isLoaded ? geo.size.width * CGFloat(app.percentage) : 0, height: 4)
                            }
                        }
                        .frame(height: 4)
                    }
                    .padding(.vertical, 2)
                }
            }
        }
        .padding(14)
        .glassCard(material: .ultraThinMaterial, cornerRadius: 14)
    }
}
