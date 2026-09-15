import SwiftUI
import Charts

// MARK: - Calculation Parameter Model
public struct InspectorParameterItem: Identifiable {
    public let id = UUID()
    public let name: String
    public let value: String
    public let weightOrThreshold: String
    public let contribution: String
    public let color: Color?

    public init(name: String, value: String, weightOrThreshold: String, contribution: String, color: Color? = nil) {
        self.name = name
        self.value = value
        self.weightOrThreshold = weightOrThreshold
        self.contribution = contribution
        self.color = color
    }
}

// MARK: - Complete Metric Inspector Data
public struct MetricInspectorData: Identifiable {
    public let id = UUID()
    public let title: String
    public let subtitle: String
    public let icon: String
    public let accentColor: Color
    public let primaryValue: String
    public let primaryLabel: String
    public let formula: String
    public let calculationExplanation: String
    public let parameters: [InspectorParameterItem]
    public let graphType: PopoverGraphType
    public let advice: String

    public init(
        title: String,
        subtitle: String,
        icon: String,
        accentColor: Color,
        primaryValue: String,
        primaryLabel: String,
        formula: String,
        calculationExplanation: String,
        parameters: [InspectorParameterItem],
        graphType: PopoverGraphType,
        advice: String
    ) {
        self.title = title
        self.subtitle = subtitle
        self.icon = icon
        self.accentColor = accentColor
        self.primaryValue = primaryValue
        self.primaryLabel = primaryLabel
        self.formula = formula
        self.calculationExplanation = calculationExplanation
        self.parameters = parameters
        self.graphType = graphType
        self.advice = advice
    }
}

// MARK: - Overlapping Window / Modal Inspector View
public struct CardInspectorModalView: View {
    public let data: MetricInspectorData
    public let onDismiss: () -> Void

    @State private var animateGraph: Bool = false
    @Environment(\.colorScheme) private var colorScheme

    public init(data: MetricInspectorData, onDismiss: @escaping () -> Void) {
        self.data = data
        self.onDismiss = onDismiss
    }

    public var body: some View {
        ZStack {
            // Background Dimmed Scrim
            Color.black.opacity(colorScheme == .dark ? 0.55 : 0.35)
                .ignoresSafeArea()
                .onTapGesture {
                    onDismiss()
                }

            // Elevated Overlapping Modal Panel
            VStack(spacing: 0) {
                // Header Bar
                HStack(spacing: 12) {
                    ZStack {
                        Circle()
                            .fill(data.accentColor.opacity(0.18))
                            .frame(width: 38, height: 38)
                        Image(systemName: data.icon)
                            .font(.system(size: 16, weight: .bold))
                            .foregroundColor(data.accentColor)
                    }

                    VStack(alignment: .leading, spacing: 2) {
                        Text(data.title)
                            .font(.system(size: 16, weight: .bold, design: .rounded))
                            .foregroundColor(.primary)
                        Text(data.subtitle)
                            .font(.system(size: 11))
                            .foregroundColor(.secondary)
                    }

                    Spacer()

                    // Primary Highlight Badge
                    VStack(alignment: .trailing, spacing: 1) {
                        Text(data.primaryValue)
                            .font(.system(size: 20, weight: .bold, design: .rounded))
                            .monospacedDigit()
                            .foregroundColor(data.accentColor)
                        Text(data.primaryLabel.uppercased())
                            .font(.system(size: 9, weight: .bold))
                            .foregroundColor(.secondary)
                    }
                    .padding(.horizontal, 10)
                    .padding(.vertical, 4)
                    .background(
                        RoundedRectangle(cornerRadius: 8, style: .continuous)
                            .fill(data.accentColor.opacity(0.10))
                    )

                    // Close Button
                    Button(action: onDismiss) {
                        Image(systemName: "xmark")
                            .font(.system(size: 10, weight: .bold))
                            .foregroundColor(.secondary)
                            .frame(width: 24, height: 24)
                            .background(Circle().fill(Color.primary.opacity(0.08)))
                    }
                    .buttonStyle(.plain)
                    .keyboardShortcut(.cancelAction)
                    .help("Close inspector (Esc)")
                }
                .padding(.horizontal, 16)
                .padding(.vertical, 14)
                .background(Color.primary.opacity(0.02))

                Divider().opacity(0.12)

                // Modal Content Body
                ScrollView(.vertical, showsIndicators: true) {
                    VStack(alignment: .leading, spacing: 20) {
                        // Section 1: Related Graph with Rich Colors
                        VStack(alignment: .leading, spacing: 10) {
                            HStack {
                                Image(systemName: "chart.line.uptrend.xyaxis")
                                    .font(.system(size: 11, weight: .bold))
                                    .foregroundColor(data.accentColor)
                                Text("INTERACTIVE TELEMETRY GRAPH")
                                    .font(.system(size: 10, weight: .bold))
                                    .foregroundColor(.secondary)
                                Spacer()
                            }

                            modalGraphView(for: data.graphType)
                                .padding(14)
                                .background(
                                    RoundedRectangle(cornerRadius: 12, style: .continuous)
                                        .fill(Color.primary.opacity(0.025))
                                )
                                .overlay(
                                    RoundedRectangle(cornerRadius: 12, style: .continuous)
                                        .strokeBorder(Color.primary.opacity(0.06), lineWidth: 0.5)
                                )
                        }

                        // Section 2: Mathematical Formula & Calculation Logic
                        VStack(alignment: .leading, spacing: 10) {
                            HStack {
                                Image(systemName: "function")
                                    .font(.system(size: 11, weight: .bold))
                                    .foregroundColor(data.accentColor)
                                Text("CALCULATION FORMULA")
                                    .font(.system(size: 10, weight: .bold))
                                    .foregroundColor(.secondary)
                            }

                            VStack(alignment: .leading, spacing: 8) {
                                Text(data.formula)
                                    .font(.system(size: 12, weight: .semibold, design: .monospaced))
                                    .foregroundColor(.primary)
                                    .padding(.horizontal, 12)
                                    .padding(.vertical, 8)
                                    .frame(maxWidth: .infinity, alignment: .leading)
                                    .background(
                                        RoundedRectangle(cornerRadius: 8, style: .continuous)
                                            .fill(data.accentColor.opacity(0.08))
                                    )
                                    .overlay(
                                        RoundedRectangle(cornerRadius: 8, style: .continuous)
                                            .strokeBorder(data.accentColor.opacity(0.20), lineWidth: 0.5)
                                    )

                                Text(data.calculationExplanation)
                                    .font(.system(size: 11))
                                    .foregroundColor(.secondary)
                                    .lineSpacing(2)
                            }
                        }

                        // Section 3: Parameters & Contribution Breakdown Table
                        VStack(alignment: .leading, spacing: 10) {
                            HStack {
                                Image(systemName: "slider.horizontal.3")
                                    .font(.system(size: 11, weight: .bold))
                                    .foregroundColor(data.accentColor)
                                Text("CALCULATION PARAMETERS & BENCHMARKS")
                                    .font(.system(size: 10, weight: .bold))
                                    .foregroundColor(.secondary)
                            }

                            VStack(spacing: 0) {
                                // Table Header
                                HStack {
                                    Text("PARAMETER")
                                        .font(.system(size: 9, weight: .bold))
                                        .foregroundColor(.secondary)
                                        .frame(width: 140, alignment: .leading)
                                    Text("CURRENT")
                                        .font(.system(size: 9, weight: .bold))
                                        .foregroundColor(.secondary)
                                        .frame(width: 80, alignment: .leading)
                                    Text("WEIGHT / TARGET")
                                        .font(.system(size: 9, weight: .bold))
                                        .foregroundColor(.secondary)
                                        .frame(maxWidth: .infinity, alignment: .leading)
                                    Text("STATUS")
                                        .font(.system(size: 9, weight: .bold))
                                        .foregroundColor(.secondary)
                                        .frame(width: 80, alignment: .trailing)
                                }
                                .padding(.horizontal, 12)
                                .padding(.vertical, 8)
                                .background(Color.primary.opacity(0.04))

                                Divider().opacity(0.1)

                                // Table Rows
                                ForEach(Array(data.parameters.enumerated()), id: \.offset) { idx, param in
                                    HStack {
                                        Text(param.name)
                                            .font(.system(size: 11, weight: .medium))
                                            .foregroundColor(.primary)
                                            .frame(width: 140, alignment: .leading)
                                        Text(param.value)
                                            .font(.system(size: 11, weight: .bold, design: .rounded))
                                            .monospacedDigit()
                                            .foregroundColor(param.color ?? .primary)
                                            .frame(width: 80, alignment: .leading)
                                        Text(param.weightOrThreshold)
                                            .font(.system(size: 10))
                                            .foregroundColor(.secondary)
                                            .frame(maxWidth: .infinity, alignment: .leading)
                                        Text(param.contribution)
                                            .font(.system(size: 10, weight: .semibold))
                                            .foregroundColor(param.color ?? data.accentColor)
                                            .frame(width: 80, alignment: .trailing)
                                    }
                                    .padding(.horizontal, 12)
                                    .padding(.vertical, 8)
                                    .background(idx % 2 == 1 ? Color.primary.opacity(0.018) : Color.clear)

                                    if idx < data.parameters.count - 1 {
                                        Divider().opacity(0.06)
                                    }
                                }
                            }
                            .clipShape(RoundedRectangle(cornerRadius: 10, style: .continuous))
                            .overlay(
                                RoundedRectangle(cornerRadius: 10, style: .continuous)
                                    .strokeBorder(Color.primary.opacity(0.08), lineWidth: 0.5)
                            )
                        }

                        // Section 4: Coaching & Advice Box
                        HStack(alignment: .top, spacing: 10) {
                            Image(systemName: "lightbulb.fill")
                                .font(.system(size: 14, weight: .bold))
                                .foregroundColor(data.accentColor)
                                .padding(.top, 2)

                            VStack(alignment: .leading, spacing: 3) {
                                Text("HOW TO OPTIMIZE THIS METRIC")
                                    .font(.system(size: 9, weight: .bold))
                                    .foregroundColor(data.accentColor)
                                Text(data.advice)
                                    .font(.system(size: 11))
                                    .foregroundColor(.primary.opacity(0.85))
                                    .lineSpacing(2)
                            }
                        }
                        .padding(14)
                        .frame(maxWidth: .infinity, alignment: .leading)
                        .background(data.accentColor.opacity(0.08))
                        .clipShape(RoundedRectangle(cornerRadius: 10, style: .continuous))
                        .overlay(
                            RoundedRectangle(cornerRadius: 10, style: .continuous)
                                .strokeBorder(data.accentColor.opacity(0.20), lineWidth: 0.5)
                        )
                    }
                    .padding(16)
                }

                Divider().opacity(0.12)

                // Footer with Done Button
                HStack {
                    Spacer()
                    Button(action: onDismiss) {
                        Text("Done")
                            .font(.system(size: 11, weight: .semibold))
                            .foregroundColor(colorScheme == .dark ? .black : .white)
                            .padding(.horizontal, 20)
                            .padding(.vertical, 6)
                            .background(Capsule().fill(Color.primary))
                    }
                    .buttonStyle(.plain)
                    .keyboardShortcut(.defaultAction)
                }
                .padding(.horizontal, 16)
                .padding(.vertical, 12)
                .background(Color.primary.opacity(0.02))
            }
            .frame(width: 460, height: 485)
            .background(
                Color(nsColor: .windowBackgroundColor)
            )
            .clipShape(RoundedRectangle(cornerRadius: 14, style: .continuous))
            .overlay(
                RoundedRectangle(cornerRadius: 14, style: .continuous)
                    .strokeBorder(Color.primary.opacity(0.12), lineWidth: 1)
            )
            .shadow(color: Color.black.opacity(0.40), radius: 24, x: 0, y: 10)
            .transition(.scale(scale: 0.95).combined(with: .opacity))
            .onExitCommand(perform: onDismiss)
        }
        .onAppear {
            withAnimation(.spring(response: 0.45, dampingFraction: 0.72)) {
                animateGraph = true
            }
        }
    }

    // MARK: - Colorized Interactive Graph Renderer
    @ViewBuilder
    private func modalGraphView(for graph: PopoverGraphType) -> some View {
        switch graph {
        case .circularGauge(let val, let maxVal, let label, let color):
            let ratio = CGFloat(min(1.0, max(0.0, val / max(1.0, maxVal))))
            HStack(spacing: 24) {
                ZStack {
                    Circle()
                        .stroke(Color.primary.opacity(0.08), lineWidth: 10)
                        .frame(width: 90, height: 90)
                    Circle()
                        .trim(from: 0, to: animateGraph ? ratio : 0)
                        .stroke(
                            LinearGradient(
                                colors: [color, color.opacity(0.70)],
                                startPoint: .topLeading,
                                endPoint: .bottomTrailing
                            ),
                            style: StrokeStyle(lineWidth: 10, lineCap: .round)
                        )
                        .frame(width: 90, height: 90)
                        .rotationEffect(.degrees(-90))

                    VStack(spacing: 1) {
                        Text("\(Int(val))%")
                            .font(.system(size: 20, weight: .bold, design: .rounded))
                            .monospacedDigit()
                        Text("PURITY")
                            .font(.system(size: 8, weight: .bold))
                            .foregroundColor(.secondary)
                    }
                }

                VStack(alignment: .leading, spacing: 6) {
                    Text(label)
                        .font(.system(size: 13, weight: .bold))
                    Text("Daily Target Benchmark: \(Int(maxVal))%")
                        .font(.system(size: 11))
                        .foregroundColor(.secondary)

                    // Linear benchmark progress bar
                    GeometryReader { g in
                        ZStack(alignment: .leading) {
                            Capsule().fill(Color.primary.opacity(0.08))
                            Capsule()
                                .fill(color)
                                .frame(width: animateGraph ? g.size.width * ratio : 0)
                        }
                    }
                    .frame(height: 6)

                    HStack {
                        Text("0%").font(.system(size: 9)).foregroundColor(.secondary)
                        Spacer()
                        Text("Threshold: 70%").font(.system(size: 9, weight: .medium)).foregroundColor(.secondary)
                        Spacer()
                        Text("100%").font(.system(size: 9)).foregroundColor(.secondary)
                    }
                }
            }
            .frame(height: 100)

        case .barChart(let points):
            VStack(alignment: .leading, spacing: 8) {
                HStack(alignment: .bottom, spacing: 10) {
                    ForEach(Array(points.enumerated()), id: \.offset) { idx, pt in
                        VStack(spacing: 5) {
                            let maxV = max(1.0, (points.map(\.value).max() ?? 1.0))
                            let heightRatio = CGFloat(pt.value / maxV)

                            ZStack(alignment: .bottom) {
                                RoundedRectangle(cornerRadius: 5, style: .continuous)
                                    .fill(Color.primary.opacity(0.06))
                                    .frame(height: 80)

                                RoundedRectangle(cornerRadius: 5, style: .continuous)
                                    .fill(
                                        LinearGradient(
                                            colors: [pt.color, pt.color.opacity(0.65)],
                                            startPoint: .top,
                                            endPoint: .bottom
                                        )
                                    )
                                    .frame(height: animateGraph ? max(6, 80 * heightRatio) : 0)
                            }
                            .frame(maxWidth: .infinity)

                            Text(pt.label)
                                .font(.system(size: 10, weight: .medium))
                                .foregroundColor(.secondary)
                                .lineLimit(1)

                            Text(String(format: "%.1f", pt.value))
                                .font(.system(size: 9, weight: .bold, design: .rounded))
                                .monospacedDigit()
                                .foregroundColor(pt.color)
                        }
                    }
                }
                .frame(height: 120)
            }

        case .stackedBar(let segments):
            VStack(alignment: .leading, spacing: 10) {
                let total = max(1.0, segments.map(\.value).reduce(0, +))
                GeometryReader { g in
                    HStack(spacing: 3) {
                        ForEach(Array(segments.enumerated()), id: \.offset) { _, seg in
                            let segWidth = CGFloat(seg.value / total) * g.size.width
                            RoundedRectangle(cornerRadius: 4, style: .continuous)
                                .fill(seg.color)
                                .frame(width: animateGraph ? max(4, segWidth) : 0, height: 22)
                        }
                    }
                }
                .frame(height: 22)

                HStack(spacing: 12) {
                    ForEach(Array(segments.enumerated()), id: \.offset) { _, seg in
                        HStack(spacing: 4) {
                            Circle().fill(seg.color).frame(width: 7, height: 7)
                            Text(seg.label).font(.system(size: 10, weight: .medium)).foregroundColor(.secondary)
                            Text("\(Int(seg.value))").font(.system(size: 10, weight: .bold)).monospacedDigit()
                        }
                    }
                }
            }

        case .paceCurve(let current, let benchmark, let unit):
            VStack(alignment: .leading, spacing: 8) {
                HStack {
                    VStack(alignment: .leading, spacing: 2) {
                        Text("Current: \(Int(current))\(unit)")
                            .font(.system(size: 14, weight: .bold, design: .rounded))
                            .foregroundColor(data.accentColor)
                        Text("Standard Benchmark: \(Int(benchmark))\(unit)")
                            .font(.system(size: 10))
                            .foregroundColor(.secondary)
                    }
                    Spacer()
                    Text(current >= benchmark ? "Optimal Endurance" : "Accelerating Pace")
                        .font(.system(size: 10, weight: .bold))
                        .foregroundColor(current >= benchmark ? Color.green : Color.orange)
                        .padding(.horizontal, 8)
                        .padding(.vertical, 3)
                        .background(Capsule().fill((current >= benchmark ? Color.green : Color.orange).opacity(0.12)))
                }

                GeometryReader { g in
                    let ratio = CGFloat(min(1.0, current / max(1.0, benchmark * 1.5)))
                    ZStack(alignment: .leading) {
                        Capsule().fill(Color.primary.opacity(0.08))
                        Capsule()
                            .fill(
                                LinearGradient(
                                    colors: [data.accentColor, data.accentColor.opacity(0.65)],
                                    startPoint: .leading,
                                    endPoint: .trailing
                                )
                            )
                            .frame(width: animateGraph ? g.size.width * ratio : 0)

                        // Benchmark tick marker
                        let benchX = (CGFloat(benchmark) / (benchmark * 1.5)) * g.size.width
                        Rectangle()
                            .fill(Color.primary)
                            .frame(width: 2, height: 16)
                            .offset(x: benchX)
                    }
                }
                .frame(height: 12)
            }
        }
    }
}
