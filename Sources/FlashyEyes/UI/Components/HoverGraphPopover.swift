import SwiftUI
import Charts

// MARK: - Mini Graph Type for Hover Popover
public enum PopoverGraphType {
    case circularGauge(value: Double, max: Double, label: String, color: Color)
    case barChart(points: [(label: String, value: Double, color: Color)])
    case stackedBar(segments: [(label: String, value: Double, color: Color)])
    case paceCurve(current: Double, benchmark: Double, unit: String)
}

// MARK: - Reusable Pop-up Window / Popover View with Animated Graphs & Vertical Data
public struct HoverGraphPopoverContent: View {
    public let title: String
    public let subtitle: String
    public let icon: String
    public let accentColor: Color
    public let primaryValue: String
    public let primaryLabel: String
    public let graphType: PopoverGraphType?
    public let metrics: [InspectorMetricItem]
    public let advice: String?

    @State private var animateGraph: Bool = false

    public init(
        title: String,
        subtitle: String,
        icon: String,
        accentColor: Color = .accentColor,
        primaryValue: String,
        primaryLabel: String,
        graphType: PopoverGraphType? = nil,
        metrics: [InspectorMetricItem],
        advice: String? = nil
    ) {
        self.title = title
        self.subtitle = subtitle
        self.icon = icon
        self.accentColor = accentColor
        self.primaryValue = primaryValue
        self.primaryLabel = primaryLabel
        self.graphType = graphType
        self.metrics = metrics
        self.advice = advice
    }

    public var body: some View {
        VStack(alignment: .leading, spacing: 14) {
            // Header
            HStack(spacing: 10) {
                ZStack {
                    Circle()
                        .fill(accentColor.opacity(0.18))
                        .frame(width: 32, height: 32)
                    Image(systemName: icon)
                        .font(.system(size: 14, weight: .bold))
                        .foregroundColor(accentColor)
                }

                VStack(alignment: .leading, spacing: 2) {
                    Text(title)
                        .font(.system(size: 14, weight: .bold, design: .rounded))
                    Text(subtitle)
                        .font(.system(size: 10))
                        .foregroundColor(.secondary)
                }

                Spacer(minLength: 12)

                // Primary Value Badge
                VStack(alignment: .trailing, spacing: 1) {
                    Text(primaryValue)
                        .font(.system(size: 16, weight: .bold, design: .rounded))
                        .monospacedDigit()
                        .foregroundColor(accentColor)
                    Text(primaryLabel)
                        .font(.system(size: 9, weight: .semibold))
                        .foregroundColor(.secondary)
                }
            }

            Divider().opacity(0.12)

            // Animated Mini Graph Section
            if let graph = graphType {
                VStack(alignment: .leading, spacing: 6) {
                    graphView(for: graph)
                }
                .padding(10)
                .background(RoundedRectangle(cornerRadius: 8).fill(Color.primary.opacity(0.03)))
                .overlay(RoundedRectangle(cornerRadius: 8).strokeBorder(Color.primary.opacity(0.06), lineWidth: 0.5))
            }

            // Vertical Structured Data Section
            VStack(alignment: .leading, spacing: 8) {
                Text("KEY METRICS & BENCHMARKS")
                    .font(.system(size: 9, weight: .heavy))
                    .foregroundColor(.secondary.opacity(0.8))
                    .tracking(0.5)

                LazyVGrid(columns: [GridItem(.flexible()), GridItem(.flexible())], spacing: 8) {
                    ForEach(metrics) { item in
                        VStack(alignment: .leading, spacing: 2) {
                            Text(item.label)
                                .font(.system(size: 9, weight: .medium))
                                .foregroundColor(.secondary)
                                .lineLimit(1)
                            Text(item.value)
                                .font(.system(size: 13, weight: .bold, design: .rounded))
                                .foregroundColor(item.color ?? .primary)
                                .monospacedDigit()
                                .lineLimit(1)
                            if let sub = item.sublabel {
                                Text(sub)
                                    .font(.system(size: 8))
                                    .foregroundColor(.secondary.opacity(0.8))
                                    .lineLimit(1)
                            }
                        }
                        .padding(6)
                        .frame(maxWidth: .infinity, alignment: .leading)
                        .background(RoundedRectangle(cornerRadius: 6).fill(Color.primary.opacity(0.04)))
                    }
                }
            }

            // Advice Pill with Sparkle
            if let adv = advice {
                HStack(alignment: .top, spacing: 6) {
                    Image(systemName: "sparkles")
                        .font(.system(size: 10))
                        .foregroundColor(.yellow)
                        .padding(.top, 2)
                    Text(adv)
                        .font(.system(size: 10))
                        .foregroundColor(.secondary)
                        .fixedSize(horizontal: false, vertical: true)
                }
                .padding(8)
                .frame(maxWidth: .infinity, alignment: .leading)
                .background(RoundedRectangle(cornerRadius: 8).fill(Color.yellow.opacity(0.08)))
                .overlay(RoundedRectangle(cornerRadius: 8).strokeBorder(Color.yellow.opacity(0.2), lineWidth: 0.5))
            }
        }
        .padding(16)
        .frame(width: 320)
        .background(VisualEffectView(material: .hudWindow, blendingMode: .behindWindow))
        .onAppear {
            withAnimation(.spring(response: 0.5, dampingFraction: 0.72)) {
                animateGraph = true
            }
        }
    }

    @ViewBuilder
    private func graphView(for graph: PopoverGraphType) -> some View {
        switch graph {
        case .circularGauge(let value, let maxVal, let label, let color):
            let ratio = CGFloat(min(1.0, value / max(1.0, maxVal)))
            HStack(spacing: 14) {
                ZStack {
                    Circle()
                        .stroke(Color.primary.opacity(0.08), lineWidth: 5)
                        .frame(width: 52, height: 52)
                    Circle()
                        .trim(from: 0, to: animateGraph ? ratio : 0)
                        .stroke(color, style: StrokeStyle(lineWidth: 5, lineCap: .round))
                        .frame(width: 52, height: 52)
                        .rotationEffect(.degrees(-90))

                    Text("\(Int(ratio * 100))%")
                        .font(.system(size: 11, weight: .bold, design: .rounded))
                }

                VStack(alignment: .leading, spacing: 2) {
                    Text(label)
                        .font(.system(size: 11, weight: .bold))
                    Text("\(Int(value)) of \(Int(maxVal)) target units achieved")
                        .font(.system(size: 9))
                        .foregroundColor(.secondary)
                }
            }
            .frame(maxWidth: .infinity, alignment: .leading)

        case .barChart(let points):
            VStack(alignment: .leading, spacing: 4) {
                HStack(alignment: .bottom, spacing: 6) {
                    ForEach(points.indices, id: \.self) { idx in
                        let pt = points[idx]
                        let maxVal = max(1.0, points.map { $0.value }.max() ?? 1.0)
                        let heightRatio = CGFloat(pt.value / maxVal)

                        VStack(spacing: 3) {
                            ZStack(alignment: .bottom) {
                                Capsule()
                                    .fill(Color.primary.opacity(0.06))
                                    .frame(width: 16, height: 42)
                                Capsule()
                                    .fill(pt.color)
                                    .frame(width: 16, height: animateGraph ? max(4, 42 * heightRatio) : 4)
                            }
                            Text(pt.label)
                                .font(.system(size: 8, weight: .semibold))
                                .foregroundColor(.secondary)
                        }
                    }
                }
                .frame(maxWidth: .infinity, alignment: .center)
            }

        case .stackedBar(let segments):
            let total = max(1.0, segments.reduce(0.0) { $0 + $1.value })
            VStack(alignment: .leading, spacing: 6) {
                GeometryReader { geo in
                    HStack(spacing: 2) {
                        ForEach(segments.indices, id: \.self) { idx in
                            let seg = segments[idx]
                            let width = geo.size.width * CGFloat(seg.value / total)
                            RoundedRectangle(cornerRadius: 3)
                                .fill(seg.color)
                                .frame(width: animateGraph ? max(4, width) : 4, height: 12)
                        }
                    }
                }
                .frame(height: 12)

                HStack(spacing: 10) {
                    ForEach(segments.indices, id: \.self) { idx in
                        let seg = segments[idx]
                        HStack(spacing: 3) {
                            Circle().fill(seg.color).frame(width: 6, height: 6)
                            Text("\(seg.label): \(Int(seg.value))")
                                .font(.system(size: 9, weight: .semibold))
                                .foregroundColor(.secondary)
                        }
                    }
                }
            }

        case .paceCurve(let current, let benchmark, let unit):
            VStack(alignment: .leading, spacing: 6) {
                HStack {
                    Text("Pace Comparison:")
                        .font(.system(size: 10, weight: .semibold))
                        .foregroundColor(.secondary)
                    Spacer()
                    Text(current <= benchmark ? "Within Benchmark ✓" : "Above Benchmark")
                        .font(.system(size: 9, weight: .bold))
                        .foregroundColor(current <= benchmark ? .green : .orange)
                }

                GeometryReader { geo in
                    let maxPace = max(benchmark * 1.5, current * 1.2)
                    let currentW = geo.size.width * CGFloat(min(1.0, current / maxPace))
                    let benchmarkW = geo.size.width * CGFloat(min(1.0, benchmark / maxPace))

                    ZStack(alignment: .leading) {
                        Capsule().fill(Color.primary.opacity(0.08)).frame(height: 6)
                        Capsule()
                            .fill(current <= benchmark ? Color.green : Color.orange)
                            .frame(width: animateGraph ? currentW : 0, height: 6)

                        // Benchmark line indicator
                        Rectangle()
                            .fill(Color.primary.opacity(0.6))
                            .frame(width: 2, height: 12)
                            .offset(x: benchmarkW)
                    }
                }
                .frame(height: 12)

                HStack {
                    Text("Your Pace: \(Int(current))\(unit)")
                        .font(.system(size: 9, weight: .bold))
                    Spacer()
                    Text("Target: \(Int(benchmark))\(unit)")
                        .font(.system(size: 9))
                        .foregroundColor(.secondary)
                }
            }
        }
    }
}
