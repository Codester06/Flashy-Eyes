import SwiftUI
import Charts

public struct InsightsView: View {
    public var heatmapCells: [HeatmapCell]
    public var trendPoints: [TrendPoint]
    public var bestDay: String
    public var mostDistractingApp: String

    @State private var isLoaded: Bool = false

    public var body: some View {
        VStack(alignment: .leading, spacing: 24) {
            // Major Section 1: Focus Highlights
            VStack(alignment: .leading, spacing: 12) {
                VStack(alignment: .leading, spacing: 2) {
                    Text("Focus Insights")
                        .font(.system(size: 16, weight: .bold))
                    Text("Top drivers of your focus and distraction")
                        .font(.subheadline)
                        .foregroundColor(.secondary)
                }

                calloutsRow
            }

            // Major Section 2: Hourly Heatmap Card
            VStack(alignment: .leading, spacing: 12) {
                VStack(alignment: .leading, spacing: 2) {
                    Text("Activity Heatmap")
                        .font(.system(size: 16, weight: .bold))
                    Text("7-day hour-by-hour activity concentration")
                        .font(.subheadline)
                        .foregroundColor(.secondary)
                }

                heatmapCard
            }

            // Major Section 3: 30-Day Focus Trend Line Card
            VStack(alignment: .leading, spacing: 12) {
                HStack {
                    VStack(alignment: .leading, spacing: 2) {
                        Text("30-Day Trend")
                            .font(.system(size: 16, weight: .bold))
                        Text("Daily score with 3-day smoothed moving average")
                            .font(.subheadline)
                            .foregroundColor(.secondary)
                    }
                    Spacer()
                }

                trendCard
            }
        }
        .padding(.vertical, 4)
        .onAppear {
            withAnimation(.easeOut(duration: 0.5)) {
                isLoaded = true
            }
        }
    }

    // MARK: - Callout Cards
    private var calloutsRow: some View {
        HStack(spacing: 12) {
            // Best Day Card
            VStack(alignment: .leading, spacing: 6) {
                HStack(spacing: 6) {
                    Image(systemName: "trophy.fill")
                        .foregroundColor(.yellow)
                        .font(.system(size: 14))
                    Text("Best Day")
                        .font(.system(size: 12, weight: .semibold))
                        .foregroundColor(.secondary)
                }
                Text(bestDay)
                    .font(.system(size: 15, weight: .bold))
                    .lineLimit(1)
                Text("Peak focus ratio")
                    .font(.system(size: 10))
                    .foregroundColor(.secondary)
            }
            .padding(14)
            .frame(maxWidth: .infinity, alignment: .leading)
            .glassCard(material: .ultraThinMaterial, cornerRadius: 14)

            // Most Distracting App Card
            VStack(alignment: .leading, spacing: 6) {
                HStack(spacing: 6) {
                    Image(systemName: "hand.raised.slash.fill")
                        .foregroundColor(.red)
                        .font(.system(size: 14))
                    Text("Top Distraction")
                        .font(.system(size: 12, weight: .semibold))
                        .foregroundColor(.secondary)
                }
                Text(mostDistractingApp)
                    .font(.system(size: 15, weight: .bold))
                    .lineLimit(1)
                Text("Last 30 days total")
                    .font(.system(size: 10))
                    .foregroundColor(.secondary)
            }
            .padding(14)
            .frame(maxWidth: .infinity, alignment: .leading)
            .glassCard(material: .ultraThinMaterial, cornerRadius: 14)
        }
    }

    // MARK: - Heatmap Card
    private var heatmapCard: some View {
        VStack(alignment: .leading, spacing: 8) {
            HeatmapGrid(cells: heatmapCells)
        }
        .padding(14)
        .glassCard(material: .ultraThinMaterial, cornerRadius: 14)
    }

    private var sampledTrendDates: [String] {
        guard !trendPoints.isEmpty else { return [] }
        let step = max(1, trendPoints.count / 5)
        var dates = stride(from: 0, to: trendPoints.count, by: step).map { trendPoints[$0].dateLabel }
        if let last = trendPoints.last?.dateLabel, !dates.contains(last) {
            dates.append(last)
        }
        return dates
    }

    // MARK: - 30-Day Trend Card
    private var trendCard: some View {
        VStack(alignment: .leading, spacing: 8) {
            Chart {
                ForEach(trendPoints) { pt in
                    // Raw daily dots
                    PointMark(
                        x: .value("Date", pt.dateLabel),
                        y: .value("Score", isLoaded ? pt.score : 0)
                    )
                    .foregroundStyle(Color.secondary.opacity(0.35))
                    .symbolSize(18)

                    // Smoothed line
                    LineMark(
                        x: .value("Date", pt.dateLabel),
                        y: .value("Score", isLoaded ? pt.movingAverage : 0)
                    )
                    .foregroundStyle(Color.accentColor.gradient)
                    .lineStyle(StrokeStyle(lineWidth: 2.5, lineCap: .round, lineJoin: .round))

                    // Area fill under line
                    AreaMark(
                        x: .value("Date", pt.dateLabel),
                        y: .value("Score", isLoaded ? pt.movingAverage : 0)
                    )
                    .foregroundStyle(
                        LinearGradient(
                            colors: [Color.accentColor.opacity(0.22), Color.clear],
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
                            Text("\(Int(val))%")
                                .font(.system(size: 9))
                                .monospacedDigit()
                                .foregroundColor(.secondary)
                        }
                    }
                }
            }
            .frame(height: 130)
        }
        .padding(14)
        .glassCard(material: .ultraThinMaterial, cornerRadius: 14)
    }
}
