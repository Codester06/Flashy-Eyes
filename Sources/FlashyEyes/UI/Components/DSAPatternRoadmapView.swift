import SwiftUI

// MARK: - Responsive Algorithmic Pattern Roadmap & Mastery Grid
public struct DSAPatternRoadmapView: View {
    @ObservedObject var dsaManager = DSAManager.shared
    @Binding var selectedPattern: DSAPattern?

    @State private var isCollapsed: Bool = false

    public init(selectedPattern: Binding<DSAPattern?>) {
        self._selectedPattern = selectedPattern
    }

    public var body: some View {
        VStack(alignment: .leading, spacing: 12) {
            // Header
            HStack {
                HStack(spacing: 8) {
                    Image(systemName: "map.fill")
                        .font(.system(size: 13, weight: .bold))
                        .foregroundColor(.teal)
                    Text("Algorithmic Patterns Roadmap (NeetCode 150 / Blind 75)")
                        .font(.system(size: 13, weight: .bold))

                    let totalSolvedPatterns = dsaManager.patternStats.filter { $0.solvedCount >= $0.benchmarkCount }.count
                    Text("\(totalSolvedPatterns)/\(DSAPattern.allCases.count) Mastered")
                        .font(.system(size: 10, weight: .bold, design: .rounded))
                        .foregroundColor(.teal)
                        .padding(.horizontal, 6)
                        .padding(.vertical, 2)
                        .background(Capsule().fill(Color.teal.opacity(0.12)))
                }

                Spacer()

                if selectedPattern != nil {
                    Button(action: {
                        withAnimation(.spring(response: 0.25, dampingFraction: 0.75)) {
                            selectedPattern = nil
                        }
                    }) {
                        Text("Clear Pattern Filter")
                            .font(.system(size: 11, weight: .semibold))
                            .foregroundColor(.secondary)
                    }
                    .buttonStyle(.plain)
                }

                Button(action: {
                    withAnimation(.spring(response: 0.28, dampingFraction: 0.8)) {
                        isCollapsed.toggle()
                    }
                }) {
                    Image(systemName: isCollapsed ? "chevron.down" : "chevron.up")
                        .font(.system(size: 11, weight: .semibold))
                        .foregroundColor(.secondary)
                        .padding(4)
                }
                .buttonStyle(.plain)
            }

            if !isCollapsed {
                // Adaptive Grid for all window widths
                LazyVGrid(columns: [GridItem(.adaptive(minimum: 170, maximum: 280), spacing: 10)], spacing: 10) {
                    ForEach(dsaManager.patternStats) { stat in
                        PatternRoadmapCard(
                            stat: stat,
                            isSelected: selectedPattern == stat.pattern,
                            onSelect: {
                                withAnimation(.spring(response: 0.25, dampingFraction: 0.75)) {
                                    if selectedPattern == stat.pattern {
                                        selectedPattern = nil
                                    } else {
                                        selectedPattern = stat.pattern
                                    }
                                }
                            }
                        )
                    }
                }
            }
        }
        .padding(14)
        .macCard(cornerRadius: 14, tint: Color.teal.opacity(0.2))
    }
}

// MARK: - Single Pattern Roadmap Card with Animated Hover Popover
public struct PatternRoadmapCard: View {
    public let stat: DSAManager.PatternStat
    public let isSelected: Bool
    public let onSelect: () -> Void

    @State private var isHovered: Bool = false
    @State private var isPopoverShowing: Bool = false

    public var body: some View {
        Button(action: onSelect) {
            VStack(alignment: .leading, spacing: 6) {
                HStack(spacing: 6) {
                    Image(systemName: stat.pattern.systemIcon)
                        .font(.system(size: 11, weight: .semibold))
                        .foregroundColor(stat.percentage >= 1.0 ? .green : (isSelected ? .white : .teal))
                        .frame(width: 18)

                    Text(stat.pattern.rawValue)
                        .font(.system(size: 11, weight: isSelected ? .bold : .medium))
                        .foregroundColor(isSelected ? .white : .primary)
                        .lineLimit(1)

                    Spacer(minLength: 2)

                    Text("\(stat.solvedCount)/\(stat.benchmarkCount)")
                        .font(.system(size: 10, weight: .bold, design: .rounded))
                        .monospacedDigit()
                        .foregroundColor(stat.percentage >= 1.0 ? .green : (isSelected ? .white.opacity(0.9) : .secondary))
                }

                // Progress track
                GeometryReader { geo in
                    ZStack(alignment: .leading) {
                        Capsule()
                            .fill(isSelected ? Color.white.opacity(0.2) : Color.primary.opacity(0.08))
                            .frame(height: 4)

                        Capsule()
                            .fill(stat.percentage >= 1.0 ? Color.green : (isSelected ? Color.white : Color.teal))
                            .frame(width: geo.size.width * CGFloat(stat.percentage), height: 4)
                    }
                }
                .frame(height: 4)

                // Subtitle
                Text(stat.percentage >= 1.0 ? "Pattern Mastered 🏆" : "\(Int(stat.percentage * 100))% completed")
                    .font(.system(size: 9))
                    .foregroundColor(isSelected ? .white.opacity(0.8) : .secondary)
                    .lineLimit(1)
            }
            .padding(10)
            .background(
                RoundedRectangle(cornerRadius: 10, style: .continuous)
                    .fill(isSelected ? Color.teal : (isHovered ? Color.primary.opacity(0.06) : Color.primary.opacity(0.03)))
            )
            .overlay(
                RoundedRectangle(cornerRadius: 10, style: .continuous)
                    .strokeBorder(isSelected ? Color.teal : (isHovered ? Color.teal.opacity(0.4) : Color.primary.opacity(0.06)), lineWidth: 1)
            )
        }
        .buttonStyle(.plain)
        .onTapGesture {
            isPopoverShowing.toggle()
        }
        .popover(isPresented: $isPopoverShowing, arrowEdge: .top) {
            HoverGraphPopoverContent(
                title: stat.pattern.rawValue,
                subtitle: "Pattern Benchmark: \(stat.benchmarkCount) problems",
                icon: stat.pattern.systemIcon,
                accentColor: .teal,
                primaryValue: "\(stat.solvedCount)/\(stat.benchmarkCount)",
                primaryLabel: "\(Int(stat.percentage * 100))% MET",
                graphType: .circularGauge(
                    value: Double(stat.solvedCount),
                    max: Double(stat.benchmarkCount),
                    label: "Pattern Mastery",
                    color: stat.percentage >= 1.0 ? .green : .teal
                ),
                metrics: [
                    InspectorMetricItem(label: "Solved", value: "\(stat.solvedCount)", sublabel: "Logged problems"),
                    InspectorMetricItem(label: "Target", value: "\(stat.benchmarkCount)", sublabel: "Sheet benchmark"),
                    InspectorMetricItem(label: "Completion", value: "\(Int(stat.percentage * 100))%", sublabel: "Pattern mastery"),
                    InspectorMetricItem(label: "Status", value: stat.percentage >= 1.0 ? "Mastered" : "Practicing", sublabel: "Tier rating")
                ],
                advice: stat.pattern.coreIntuition
            )
        }
    }
}
