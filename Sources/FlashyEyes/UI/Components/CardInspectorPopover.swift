import SwiftUI

// MARK: - Reusable Card Metric Detail Model
public struct InspectorMetricItem: Identifiable {
    public let id = UUID()
    public let label: String
    public let value: String
    public let sublabel: String?
    public let color: Color?

    public init(label: String, value: String, sublabel: String? = nil, color: Color? = nil) {
        self.label = label
        self.value = value
        self.sublabel = sublabel
        self.color = color
    }
}

// MARK: - Card Inspector Popover Content View
public struct CardInspectorContent: View {
    public let title: String
    public let subtitle: String
    public let icon: String
    public let accentColor: Color
    public let primaryValue: String
    public let primaryLabel: String
    public let metrics: [InspectorMetricItem]
    public let insightAdvice: String

    public init(
        title: String,
        subtitle: String,
        icon: String,
        accentColor: Color = .accentColor,
        primaryValue: String,
        primaryLabel: String,
        metrics: [InspectorMetricItem],
        insightAdvice: String
    ) {
        self.title = title
        self.subtitle = subtitle
        self.icon = icon
        self.accentColor = accentColor
        self.primaryValue = primaryValue
        self.primaryLabel = primaryLabel
        self.metrics = metrics
        self.insightAdvice = insightAdvice
    }

    public var body: some View {
        VStack(alignment: .leading, spacing: 12) {
            // Header
            HStack(spacing: 8) {
                Image(systemName: icon)
                    .font(.system(size: 13, weight: .bold))
                    .foregroundColor(accentColor)
                    .frame(width: 26, height: 26)
                    .background(Circle().fill(accentColor.opacity(0.14)))

                VStack(alignment: .leading, spacing: 1) {
                    Text(title)
                        .font(.system(size: 13, weight: .bold))
                        .lineLimit(1)
                    Text(subtitle)
                        .font(.system(size: 10))
                        .foregroundColor(.secondary)
                        .lineLimit(1)
                }

                Spacer(minLength: 8)

                // Primary Value Badge
                VStack(alignment: .trailing, spacing: 1) {
                    Text(primaryValue)
                        .font(.system(size: 15, weight: .bold, design: .rounded))
                        .foregroundColor(accentColor)
                        .monospacedDigit()
                    Text(primaryLabel)
                        .font(.system(size: 9))
                        .foregroundColor(.secondary)
                }
            }

            Divider().opacity(0.2)

            // Secondary Metrics Grid (2 columns)
            LazyVGrid(columns: [GridItem(.flexible()), GridItem(.flexible())], spacing: 8) {
                ForEach(metrics) { item in
                    VStack(alignment: .leading, spacing: 2) {
                        Text(item.label)
                            .font(.system(size: 9, weight: .medium))
                            .foregroundColor(.secondary)
                            .lineLimit(1)
                        Text(item.value)
                            .font(.system(size: 12, weight: .bold, design: .rounded))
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

            // Insight / Recommendation Note
            HStack(alignment: .top, spacing: 6) {
                Image(systemName: "sparkles")
                    .font(.system(size: 10))
                    .foregroundColor(.yellow)
                    .padding(.top, 1)

                Text(insightAdvice)
                    .font(.system(size: 10))
                    .foregroundColor(.secondary)
                    .lineLimit(3)
                    .fixedSize(horizontal: false, vertical: true)
            }
            .padding(8)
            .background(RoundedRectangle(cornerRadius: 8).fill(Color.yellow.opacity(0.08)))
        }
        .padding(14)
        .frame(width: 280)
    }
}

// MARK: - Interactive Info / Inspection Trigger Button
public struct CardInspectorButton: View {
    public let title: String
    public let subtitle: String
    public let icon: String
    public var accentColor: Color = .accentColor
    public let primaryValue: String
    public let primaryLabel: String
    public let metrics: [InspectorMetricItem]
    public let insightAdvice: String

    public var isPresented: Binding<Bool>? = nil

    @State private var internalIsShowing: Bool = false

    private var activeBinding: Binding<Bool> {
        isPresented ?? $internalIsShowing
    }

    public init(
        title: String,
        subtitle: String,
        icon: String,
        accentColor: Color = .accentColor,
        primaryValue: String,
        primaryLabel: String,
        metrics: [InspectorMetricItem],
        insightAdvice: String,
        isPresented: Binding<Bool>? = nil
    ) {
        self.title = title
        self.subtitle = subtitle
        self.icon = icon
        self.accentColor = accentColor
        self.primaryValue = primaryValue
        self.primaryLabel = primaryLabel
        self.metrics = metrics
        self.insightAdvice = insightAdvice
        self.isPresented = isPresented
    }

    public var body: some View {
        Button(action: { activeBinding.wrappedValue.toggle() }) {
            Image(systemName: "info.circle")
                .font(.system(size: 11))
                .foregroundColor(.secondary.opacity(0.7))
                .padding(3)
                .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
        .popover(isPresented: activeBinding, arrowEdge: .bottom) {
            CardInspectorContent(
                title: title,
                subtitle: subtitle,
                icon: icon,
                accentColor: accentColor,
                primaryValue: primaryValue,
                primaryLabel: primaryLabel,
                metrics: metrics,
                insightAdvice: insightAdvice
            )
        }
        .help("Inspect \(title) deep metrics")
    }
}
