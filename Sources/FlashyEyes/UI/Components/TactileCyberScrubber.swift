import SwiftUI

// MARK: - Tactile Cyber Scrubber Component
// High-precision custom frequency scrubber with etched micro-ticks, laser caliper cursor,
// milestone keys, and steppers. Completely eliminates the native macOS slider text-overlap mess.

public struct TactileCyberScrubber: View {
    @Binding public var minutes: Int
    public var minMinutes: Int = 1
    public var maxMinutes: Int = 120
    public var tintColor: Color = Color.macSuccess
    public var isRunning: Bool = false
    public var onCommit: ((Int) -> Void)? = nil

    @State private var isDragging: Bool = false
    @State private var isHoveringTrack: Bool = false

    private let milestones: [Int] = [1, 2, 3, 5, 15, 25, 45, 60, 90, 120]

    public init(
        minutes: Binding<Int>,
        minMinutes: Int = 1,
        maxMinutes: Int = 120,
        tintColor: Color = Color.macSuccess,
        isRunning: Bool = false,
        onCommit: ((Int) -> Void)? = nil
    ) {
        self._minutes = minutes
        self.minMinutes = minMinutes
        self.maxMinutes = maxMinutes
        self.tintColor = tintColor
        self.isRunning = isRunning
        self.onCommit = onCommit
    }

    private var formattedDurationText: String {
        if minutes >= 60 {
            let h = minutes / 60
            let m = minutes % 60
            return m > 0 ? "\(h)h \(m)m" : "\(h)h"
        } else {
            return "\(minutes)m"
        }
    }

    private var fraction: CGFloat {
        let totalRange = CGFloat(maxMinutes - minMinutes)
        guard totalRange > 0 else { return 0 }
        let clamped = CGFloat(min(max(minutes, minMinutes), maxMinutes))
        return (clamped - CGFloat(minMinutes)) / totalRange
    }

    public var body: some View {
        VStack(spacing: 9) {
            // Header: Telemetry Tag & Digital Readout
            HStack(alignment: .firstTextBaseline) {
                HStack(spacing: 5) {
                    Circle()
                        .fill(isRunning ? tintColor : Color.secondary.opacity(0.4))
                        .frame(width: 5, height: 5)
                    Text("CADENCE FREQUENCY")
                        .font(.system(size: 9, weight: .bold, design: .monospaced))
                        .foregroundColor(.secondary)
                }

                Spacer()

                HStack(spacing: 6) {
                    Text("[ \(formattedDurationText) ]")
                        .font(.system(size: 11.5, weight: .heavy, design: .monospaced))
                        .foregroundColor(tintColor)

                    Text("(\(minutes * 60)s)")
                        .font(.system(size: 9.5, weight: .medium, design: .monospaced))
                        .foregroundColor(.secondary.opacity(0.7))
                }
            }

            // Interactive Precision Frequency Ruler Track
            GeometryReader { geo in
                let trackWidth = geo.size.width
                let thumbX = trackWidth * fraction

                ZStack(alignment: .leading) {
                    // Base background groove
                    RoundedRectangle(cornerRadius: 3, style: .continuous)
                        .fill(Color.primary.opacity(0.06))
                        .frame(height: 18)
                        .overlay(
                            RoundedRectangle(cornerRadius: 3, style: .continuous)
                                .strokeBorder(Color.primary.opacity(0.12), lineWidth: 0.5)
                        )

                    // Etched Micro-Notch Frequency Ruler Lines (Pure Tech Instrument Styling)
                    HStack(spacing: 0) {
                        let notchCount = 48
                        ForEach(0..<notchCount, id: \.self) { idx in
                            let isMajor = idx % 6 == 0
                            let isMedium = idx % 3 == 0
                            Rectangle()
                                .fill(isMajor ? Color.primary.opacity(0.35) : (isMedium ? Color.primary.opacity(0.18) : Color.primary.opacity(0.08)))
                                .frame(width: 1, height: isMajor ? 12 : (isMedium ? 8 : 5))
                                .frame(maxWidth: .infinity)
                        }
                    }
                    .padding(.horizontal, 6)
                    .allowsHitTesting(false)

                    // Active Illuminated Progress Bar
                    RoundedRectangle(cornerRadius: 3, style: .continuous)
                        .fill(
                            LinearGradient(
                                colors: [tintColor.opacity(0.20), tintColor.opacity(0.40)],
                                startPoint: .leading,
                                endPoint: .trailing
                            )
                        )
                        .frame(width: max(4, thumbX), height: 18)
                        .allowsHitTesting(false)

                    // Laser Caliper Thumb Cursor
                    HStack(spacing: 0) {
                        ZStack {
                            // Thumb glow
                            RoundedRectangle(cornerRadius: 2, style: .continuous)
                                .fill(tintColor)
                                .frame(width: 8, height: 22)
                                .shadow(color: tintColor.opacity(0.7), radius: isDragging ? 5 : 3)

                            // Inner laser line
                            Rectangle()
                                .fill(Color.white)
                                .frame(width: 1.5, height: 16)
                        }
                    }
                    .offset(x: max(0, min(trackWidth - 8, thumbX - 4)))
                    .animation(.easeOut(duration: isDragging ? 0.04 : 0.2), value: thumbX)
                }
                .contentShape(Rectangle())
                .gesture(
                    DragGesture(minimumDistance: 0)
                        .onChanged { value in
                            guard !isRunning else { return }
                            isDragging = true
                            let clampedX = max(0, min(trackWidth, value.location.x))
                            let newFraction = clampedX / trackWidth
                            let calculatedMins = Int(round(CGFloat(minMinutes) + newFraction * CGFloat(maxMinutes - minMinutes)))
                            let snappedMins = max(minMinutes, min(maxMinutes, calculatedMins))
                            if snappedMins != minutes {
                                minutes = snappedMins
                            }
                        }
                        .onEnded { _ in
                            isDragging = false
                            onCommit?(minutes)
                        }
                )
                .onHover { hov in
                    isHoveringTrack = hov
                }
            }
            .frame(height: 22)

            // Lower Scale Markers (1m ... 2h)
            HStack {
                Text("1m")
                    .font(.system(size: 8.5, weight: .bold, design: .monospaced))
                    .foregroundColor(.secondary.opacity(0.6))
                Spacer()
                Text("15m")
                    .font(.system(size: 8, weight: .medium, design: .monospaced))
                    .foregroundColor(.secondary.opacity(0.4))
                Spacer()
                Text("45m")
                    .font(.system(size: 8, weight: .medium, design: .monospaced))
                    .foregroundColor(.secondary.opacity(0.4))
                Spacer()
                Text("1h")
                    .font(.system(size: 8, weight: .medium, design: .monospaced))
                    .foregroundColor(.secondary.opacity(0.4))
                Spacer()
                Text("2h")
                    .font(.system(size: 8.5, weight: .bold, design: .monospaced))
                    .foregroundColor(.secondary.opacity(0.6))
            }
            .padding(.horizontal, 2)

            // Milestone Keycaps Matrix & Steppers (Tactile Mechanical Buttons)
            HStack(spacing: 3) {
                ForEach(milestones, id: \.self) { m in
                    let isSel = minutes == m
                    let label = m == 120 ? "2h" : (m == 60 ? "1h" : "\(m)m")
                    Button(action: {
                        withAnimation(.spring(response: 0.25, dampingFraction: 0.75)) {
                            minutes = m
                            onCommit?(m)
                        }
                    }) {
                        Text(label)
                            .font(.system(size: 9, weight: isSel ? .bold : .medium, design: .monospaced))
                            .frame(maxWidth: .infinity)
                            .padding(.vertical, 4)
                            .background(
                                RoundedRectangle(cornerRadius: 4, style: .continuous)
                                    .fill(isSel ? tintColor.opacity(0.22) : Color.primary.opacity(0.04))
                            )
                            .overlay(
                                RoundedRectangle(cornerRadius: 4, style: .continuous)
                                    .strokeBorder(isSel ? tintColor.opacity(0.55) : Color.primary.opacity(0.08), lineWidth: 0.6)
                            )
                            .foregroundColor(isSel ? tintColor : .primary.opacity(0.85))
                    }
                    .buttonStyle(.plain)
                    .disabled(isRunning)
                }

                // Quick -5m Stepper
                Button(action: {
                    withAnimation(.spring(response: 0.25, dampingFraction: 0.75)) {
                        let newMin = max(minMinutes, minutes - 5)
                        minutes = newMin
                        onCommit?(newMin)
                    }
                }) {
                    Text("-5")
                        .font(.system(size: 8.5, weight: .bold, design: .monospaced))
                        .padding(.horizontal, 5)
                        .padding(.vertical, 4)
                        .background(
                            RoundedRectangle(cornerRadius: 4, style: .continuous)
                                .fill(Color.primary.opacity(0.05))
                        )
                        .overlay(
                            RoundedRectangle(cornerRadius: 4, style: .continuous)
                                .strokeBorder(Color.primary.opacity(0.08), lineWidth: 0.6)
                        )
                        .foregroundColor(.secondary)
                }
                .buttonStyle(.plain)
                .disabled(isRunning)
                .help("Minus 5 minutes")

                // Quick +5m Stepper
                Button(action: {
                    withAnimation(.spring(response: 0.25, dampingFraction: 0.75)) {
                        let newMin = min(maxMinutes, minutes + 5)
                        minutes = newMin
                        onCommit?(newMin)
                    }
                }) {
                    Text("+5")
                        .font(.system(size: 8.5, weight: .bold, design: .monospaced))
                        .padding(.horizontal, 5)
                        .padding(.vertical, 4)
                        .background(
                            RoundedRectangle(cornerRadius: 4, style: .continuous)
                                .fill(Color.primary.opacity(0.05))
                        )
                        .overlay(
                            RoundedRectangle(cornerRadius: 4, style: .continuous)
                                .strokeBorder(Color.primary.opacity(0.08), lineWidth: 0.6)
                        )
                        .foregroundColor(.secondary)
                }
                .buttonStyle(.plain)
                .disabled(isRunning)
                .help("Add 5 minutes")
            }
        }
        .padding(10)
        .background(
            RoundedRectangle(cornerRadius: 8, style: .continuous)
                .fill(Color.primary.opacity(0.025))
        )
        .overlay(
            RoundedRectangle(cornerRadius: 8, style: .continuous)
                .strokeBorder(Color.primary.opacity(0.08), lineWidth: 0.5)
        )
    }
}
