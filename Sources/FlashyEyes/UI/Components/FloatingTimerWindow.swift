import SwiftUI
import AppKit

// MARK: - Floating Always-on-Top Timer Window Controller
public class FloatingTimerWindowController: ObservableObject {
    public static let shared = FloatingTimerWindowController()

    private var panel: NSPanel?
    @Published public var isVisible: Bool = false

    private init() {
        NotificationCenter.default.addObserver(forName: Notification.Name("PomodoroTimerStarted"), object: nil, queue: .main) { [weak self] _ in
            self?.show()
        }
    }

    public func toggle() {
        if isVisible {
            hide()
        } else {
            show()
        }
    }

    public func show() {
        if panel == nil {
            createPanel()
        }
        panel?.orderFrontRegardless()
        isVisible = true
    }

    public func hide() {
        panel?.orderOut(nil)
        isVisible = false
    }

    public func resizePanel(to size: NSSize, animated: Bool = true) {
        guard let panel = panel else { return }
        let currentFrame = panel.frame
        let newOrigin = NSPoint(x: currentFrame.origin.x, y: currentFrame.origin.y + (currentFrame.height - size.height))
        let newFrame = NSRect(origin: newOrigin, size: size)
        if animated {
            NSAnimationContext.runAnimationGroup { ctx in
                ctx.duration = 0.26
                ctx.timingFunction = CAMediaTimingFunction(name: .easeInEaseOut)
                panel.animator().setFrame(newFrame, display: true)
            }
        } else {
            panel.setFrame(newFrame, display: true)
        }
    }

    private func createPanel() {
        let p = NSPanel(
            contentRect: NSRect(x: 100, y: 100, width: 148, height: 48),
            styleMask: [.nonactivatingPanel, .fullSizeContentView],
            backing: .buffered,
            defer: false
        )
        p.level = .floating
        p.collectionBehavior = [.canJoinAllSpaces, .fullScreenAuxiliary]
        p.isMovableByWindowBackground = true
        p.titleVisibility = .hidden
        p.titlebarAppearsTransparent = true
        p.backgroundColor = .clear
        p.isOpaque = false
        p.hasShadow = true
        p.minSize = NSSize(width: 140, height: 44)
        p.maxSize = NSSize(width: 280, height: 160)

        // Position in top-right corner of main screen with margin
        if let screen = NSScreen.main {
            let visibleFrame = screen.visibleFrame
            let x = visibleFrame.maxX - 240
            let y = visibleFrame.maxY - 80
            p.setFrameOrigin(NSPoint(x: x, y: y))
        }

        let contentView = FloatingTimerHUDView(controller: self)
        p.contentView = NSHostingView(rootView: contentView)
        self.panel = p
    }
}

// MARK: - Futuristic Cyber-Capsule HUD (Cool, Ultra-Compact & Tactical)
public struct FloatingTimerHUDView: View {
    @ObservedObject public var pomodoro = PomodoroTimer.shared
    public var controller: FloatingTimerWindowController

    @State private var isHovered: Bool = false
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

    public var body: some View {
        VStack(spacing: 0) {
            if pomodoro.isRunning {
                // MARK: - Running State: Stealth Cyber Pulse Capsule
                VStack(spacing: 5) {
                    HStack(spacing: 8) {
                        // Kinetic Audio/Cadence Triple-Equalizer Pins
                        HStack(spacing: 2) {
                            ForEach(0..<3, id: \.self) { barIdx in
                                RoundedRectangle(cornerRadius: 1)
                                    .fill(fluidColor)
                                    .frame(width: 2.5, height: barIdx == 1 ? 14 : 9)
                                    .shadow(color: fluidColor.opacity(0.8), radius: 3)
                            }
                        }

                        // Monolithic Digits
                        HStack(spacing: 2) {
                            Text("[")
                                .font(.system(size: 13, weight: .ultraLight, design: .monospaced))
                                .foregroundColor(Color.primary.opacity(0.30))

                            Text(pomodoro.formattedTime)
                                .font(.system(size: 16.5, weight: .heavy, design: .monospaced))
                                .monospacedDigit()
                                .foregroundColor(.primary)

                            Text("]")
                                .font(.system(size: 13, weight: .ultraLight, design: .monospaced))
                                .foregroundColor(Color.primary.opacity(0.30))
                        }

                        Spacer(minLength: 4)

                        // Percentage Badge or Flow Tag
                        if pomodoro.mode.isCountDownType {
                            Text("\(Int(pomodoro.progress * 100))%")
                                .font(.system(size: 9.5, weight: .heavy, design: .monospaced))
                                .foregroundColor(fluidColor)
                                .padding(.horizontal, 5.5)
                                .padding(.vertical, 2.5)
                                .background(
                                    Capsule()
                                        .fill(fluidColor.opacity(0.18))
                                        .overlay(Capsule().strokeBorder(fluidColor.opacity(0.40), lineWidth: 0.5))
                                )
                        } else {
                            Text("FLOW")
                                .font(.system(size: 8.5, weight: .heavy, design: .monospaced))
                                .foregroundColor(fluidColor)
                                .padding(.horizontal, 5)
                                .padding(.vertical, 2)
                                .background(Capsule().fill(fluidColor.opacity(0.14)))
                        }
                    }
                    .padding(.horizontal, 10)
                    .padding(.top, 6)

                    // Kinetic Micro-Wave Conduit (Focus Horizon Wave)
                    HStack(spacing: 2) {
                        let totalSegments = 22
                        let activeCount = Int(round(pomodoro.progress * Double(totalSegments)))
                        ForEach(0..<totalSegments, id: \.self) { idx in
                            let isActive = idx < activeCount
                            let isCursor = idx == activeCount - 1 && pomodoro.isRunning

                            RoundedRectangle(cornerRadius: 1, style: .continuous)
                                .fill(
                                    isActive
                                        ? LinearGradient(colors: [fluidColor, fluidColor.opacity(0.65)], startPoint: .top, endPoint: .bottom)
                                        : LinearGradient(colors: [Color.primary.opacity(0.12), Color.primary.opacity(0.04)], startPoint: .top, endPoint: .bottom)
                                )
                                .frame(maxWidth: .infinity)
                                .frame(height: isCursor ? 7 : (isActive ? 4 : 2.5))
                                .shadow(color: isCursor ? fluidColor.opacity(0.85) : Color.clear, radius: 2)
                        }
                    }
                    .padding(.horizontal, 10)
                    .padding(.bottom, 6)
                }
            } else {
                // MARK: - Paused State: Cyberdeck Command Pod
                VStack(spacing: 8) {
                    // Top Telemetry Bar
                    HStack(spacing: 6) {
                        HStack(spacing: 4) {
                            Circle()
                                .fill(Color.macWarning)
                                .frame(width: 5, height: 5)
                                .shadow(color: Color.macWarning.opacity(0.8), radius: 3)
                            Text("HOLD")
                                .font(.system(size: 8.5, weight: .bold, design: .monospaced))
                                .foregroundColor(.secondary)
                        }

                        Spacer()

                        // Monospaced Digits
                        HStack(spacing: 3) {
                            Text("[")
                                .font(.system(size: 12, weight: .ultraLight, design: .monospaced))
                                .foregroundColor(Color.primary.opacity(0.28))
                            Text(pomodoro.formattedTime)
                                .font(.system(size: 16, weight: .heavy, design: .monospaced))
                                .monospacedDigit()
                                .foregroundColor(.primary)
                            Text("]")
                                .font(.system(size: 12, weight: .ultraLight, design: .monospaced))
                                .foregroundColor(Color.primary.opacity(0.28))
                        }

                        Spacer()

                        // Tactile Resume Pill
                        Button(action: {
                            withAnimation(.spring(response: 0.3, dampingFraction: 0.65)) {
                                pomodoro.toggle()
                            }
                        }) {
                            HStack(spacing: 3) {
                                Image(systemName: "play.fill")
                                    .font(.system(size: 8, weight: .bold))
                                Text("RESUME")
                                    .font(.system(size: 8.5, weight: .heavy, design: .monospaced))
                            }
                            .foregroundColor(colorScheme == .dark ? .black : .white)
                            .padding(.horizontal, 8)
                            .padding(.vertical, 4)
                            .background(
                                Capsule()
                                    .fill(fluidColor)
                                    .shadow(color: fluidColor.opacity(0.4), radius: 4)
                            )
                        }
                        .buttonStyle(.plain)

                        // Close button
                        Button(action: { controller.hide() }) {
                            Image(systemName: "xmark")
                                .font(.system(size: 7.5, weight: .bold))
                                .foregroundColor(.secondary)
                                .frame(width: 18, height: 18)
                                .background(Circle().fill(Color.primary.opacity(0.06)))
                        }
                        .buttonStyle(.plain)
                    }

                    // Hairline laser divider
                    Rectangle()
                        .fill(Color.primary.opacity(0.08))
                        .frame(height: 0.5)

                    // Bottom: Backlit Synthesizer Cadence Chiclets
                    HStack(spacing: 2.5) {
                        ForEach([1, 2, 3, 5, 15, 25, 45, 60], id: \.self) { m in
                            let isSel = pomodoro.selectedMinutes == m
                            let label = m == 60 ? "1h" : "\(m)m"
                            Button(action: {
                                withAnimation(.spring(response: 0.25, dampingFraction: 0.75)) {
                                    pomodoro.setDuration(minutes: m)
                                }
                            }) {
                                Text(label)
                                    .font(.system(size: 8, weight: isSel ? .bold : .medium, design: .monospaced))
                                    .frame(maxWidth: .infinity)
                                    .padding(.vertical, 3.5)
                                    .background(
                                        RoundedRectangle(cornerRadius: 3.5, style: .continuous)
                                            .fill(isSel ? fluidColor.opacity(0.24) : Color.primary.opacity(0.04))
                                    )
                                    .overlay(
                                        RoundedRectangle(cornerRadius: 3.5, style: .continuous)
                                            .strokeBorder(isSel ? fluidColor.opacity(0.60) : Color.primary.opacity(0.08), lineWidth: 0.5)
                                    )
                                    .foregroundColor(isSel ? fluidColor : .secondary)
                            }
                            .buttonStyle(.plain)
                        }

                        // Stepper -5
                        Button(action: {
                            withAnimation(.spring(response: 0.25, dampingFraction: 0.75)) {
                                pomodoro.setDuration(minutes: max(1, pomodoro.selectedMinutes - 5))
                            }
                        }) {
                            Text("-5")
                                .font(.system(size: 8, weight: .bold, design: .monospaced))
                                .padding(.horizontal, 4)
                                .padding(.vertical, 3.5)
                                .background(RoundedRectangle(cornerRadius: 3.5).fill(Color.primary.opacity(0.05)))
                                .foregroundColor(.secondary)
                        }
                        .buttonStyle(.plain)

                        // Stepper +5
                        Button(action: {
                            withAnimation(.spring(response: 0.25, dampingFraction: 0.75)) {
                                pomodoro.setDuration(minutes: min(120, pomodoro.selectedMinutes + 5))
                            }
                        }) {
                            Text("+5")
                                .font(.system(size: 8, weight: .bold, design: .monospaced))
                                .padding(.horizontal, 4)
                                .padding(.vertical, 3.5)
                                .background(RoundedRectangle(cornerRadius: 3.5).fill(Color.primary.opacity(0.05)))
                                .foregroundColor(.secondary)
                        }
                        .buttonStyle(.plain)
                    }
                }
                .padding(10)
            }
        }
        .frame(
            minWidth: pomodoro.isRunning ? 198 : 260,
            maxWidth: pomodoro.isRunning ? 212 : 276,
            minHeight: pomodoro.isRunning ? 46 : 88,
            maxHeight: pomodoro.isRunning ? 52 : 98
        )
        .background(
            ZStack {
                VisualEffectView(material: .hudWindow, blendingMode: .behindWindow)
                RoundedRectangle(cornerRadius: 13, style: .continuous)
                    .fill(Color.primary.opacity(0.03))
                RoundedRectangle(cornerRadius: 13, style: .continuous)
                    .strokeBorder(
                        LinearGradient(
                            colors: [fluidColor.opacity(0.40), Color.white.opacity(0.18)],
                            startPoint: .topLeading,
                            endPoint: .bottomTrailing
                        ),
                        lineWidth: 0.6
                    )
            }
        )
        .clipShape(RoundedRectangle(cornerRadius: 13, style: .continuous))
        .shadow(color: Color.black.opacity(0.38), radius: 10, x: 0, y: 4)
        .contentShape(Rectangle())
        .onTapGesture {
            if pomodoro.isRunning {
                withAnimation(.spring(response: 0.32, dampingFraction: 0.76)) {
                    pomodoro.toggle()
                }
            }
        }
        .onHover { hov in
            withAnimation(.easeInOut(duration: 0.15)) {
                isHovered = hov
            }
        }
        .onAppear {
            if pomodoro.isRunning {
                controller.resizePanel(to: NSSize(width: 204, height: 48), animated: false)
            } else {
                controller.resizePanel(to: NSSize(width: 268, height: 92), animated: false)
            }
        }
        .onChange(of: pomodoro.isRunning) { running in
            withAnimation(.spring(response: 0.32, dampingFraction: 0.76)) {
                if running {
                    controller.resizePanel(to: NSSize(width: 204, height: 48))
                } else {
                    controller.resizePanel(to: NSSize(width: 268, height: 92))
                }
            }
        }
    }
}



// MARK: - Reusable Custom Timer Popover View
public struct CustomTimerPopoverView: View {
    public let currentMinutes: Int
    public let onSelect: (Int) -> Void

    @State private var minutes: Int

    public init(currentMinutes: Int, onSelect: @escaping (Int) -> Void) {
        self.currentMinutes = currentMinutes
        self.onSelect = onSelect
        self._minutes = State(initialValue: currentMinutes)
    }

    public var body: some View {
        VStack(alignment: .leading, spacing: 12) {
            HStack {
                Label("Focus Duration", systemImage: "timer")
                    .font(.system(size: 12, weight: .bold, design: .monospaced))
                Spacer()
                Text("CADENCE")
                    .font(.system(size: 9.5, weight: .bold, design: .monospaced))
                    .foregroundColor(.secondary)
            }

            TactileCyberScrubber(
                minutes: $minutes,
                tintColor: AppCategory.productive.color,
                isRunning: false
            )

            // Set Button
            Button(action: {
                onSelect(minutes)
            }) {
                HStack(spacing: 6) {
                    Image(systemName: "checkmark.circle.fill")
                        .font(.system(size: 11, weight: .bold))
                    Text("APPLY \(minutes)m CADENCE")
                        .font(.system(size: 11, weight: .heavy, design: .monospaced))
                }
                .foregroundColor(.white)
                .frame(maxWidth: .infinity)
                .padding(.vertical, 7)
                .background(
                    RoundedRectangle(cornerRadius: 7)
                        .fill(AppCategory.productive.color)
                )
            }
            .buttonStyle(.plain)
        }
        .padding(14)
        .frame(width: 290)
    }
}

