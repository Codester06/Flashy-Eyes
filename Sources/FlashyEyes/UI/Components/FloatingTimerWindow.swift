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
            contentRect: NSRect(x: 100, y: 100, width: 120, height: 38),
            styleMask: [.nonactivatingPanel, .fullSizeContentView, .resizable],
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
        p.minSize = NSSize(width: 100, height: 34)
        p.maxSize = NSSize(width: 320, height: 120)

        // Position in top-right corner of main screen with margin
        if let screen = NSScreen.main {
            let visibleFrame = screen.visibleFrame
            let x = visibleFrame.maxX - 160
            let y = visibleFrame.maxY - 60
            p.setFrameOrigin(NSPoint(x: x, y: y))
        }

        let contentView = FloatingTimerHUDView(controller: self)
        p.contentView = NSHostingView(rootView: contentView)
        self.panel = p
    }
}

// MARK: - Minimalist Resizable Floating Timer HUD
public struct FloatingTimerHUDView: View {
    @ObservedObject public var pomodoro = PomodoroTimer.shared
    public var controller: FloatingTimerWindowController

    @State private var isHovered: Bool = false
    @State private var pulseAnimation: Bool = false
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
        GeometryReader { geo in
            let w = geo.size.width
            let h = geo.size.height
            let fontSize = max(13, min(24, h * 0.44))

            ZStack {
                if pomodoro.isRunning {
                    // Running State: ONLY the aesthetic monospaced timer digits with subtle pulsing ambient
                    HStack(spacing: 5) {
                        Circle()
                            .fill(fluidColor)
                            .frame(width: max(4, fontSize * 0.32), height: max(4, fontSize * 0.32))
                            .scaleEffect(pulseAnimation ? 1.25 : 0.85)
                            .opacity(pulseAnimation ? 1.0 : 0.6)

                        Text(pomodoro.formattedTime)
                            .font(.system(size: fontSize, weight: .bold, design: .monospaced))
                            .monospacedDigit()
                            .foregroundColor(.primary)
                    }
                    .frame(maxWidth: .infinity, maxHeight: .infinity)
                    .contentShape(Rectangle())
                    .onTapGesture {
                        DevLogger.logClick(button: "Pause", component: "FloatingTimerHUD", detail: "Timer paused at \(pomodoro.formattedTime)")
                        withAnimation(.spring(response: 0.28, dampingFraction: 0.72)) {
                            pomodoro.toggle()
                        }
                    }
                } else {
                    // Paused State: ONLY the aesthetic Resume button
                    Button(action: {
                        DevLogger.logClick(button: "Resume", component: "FloatingTimerHUD", detail: "Timer resumed at \(pomodoro.formattedTime)")
                        withAnimation(.spring(response: 0.28, dampingFraction: 0.72)) {
                            pomodoro.toggle()
                        }
                    }) {
                        HStack(spacing: 6) {
                            Image(systemName: "play.fill")
                                .font(.system(size: max(8, fontSize * 0.48), weight: .bold))
                            Text("Resume")
                                .font(.system(size: max(11, fontSize * 0.78), weight: .bold, design: .rounded))
                        }
                        .foregroundColor(fluidColor)
                        .frame(maxWidth: .infinity, maxHeight: .infinity)
                    }
                    .buttonStyle(.plain)
                }
            }
            .frame(width: w, height: h)
            .background(
                ZStack {
                    VisualEffectView(material: .hudWindow, blendingMode: .behindWindow)
                    RoundedRectangle(cornerRadius: h * 0.48, style: .continuous)
                        .fill(isHovered ? Color.primary.opacity(0.06) : Color.primary.opacity(0.03))

                    // Fluid Progress Halo Border
                    RoundedRectangle(cornerRadius: h * 0.48, style: .continuous)
                        .strokeBorder(
                            LinearGradient(
                                colors: [
                                    fluidColor.opacity(pulseAnimation ? 0.65 : 0.35),
                                    Color.white.opacity(0.18)
                                ],
                                startPoint: .topLeading,
                                endPoint: .bottomTrailing
                            ),
                            lineWidth: pomodoro.isRunning ? 1.2 : 0.8
                        )
                }
            )
            .clipShape(RoundedRectangle(cornerRadius: h * 0.48, style: .continuous))
            .shadow(color: pomodoro.isRunning ? fluidColor.opacity(0.25) : Color.black.opacity(0.2), radius: 8, x: 0, y: 3)
        }
        .onHover { hov in
            withAnimation(.easeInOut(duration: 0.15)) {
                isHovered = hov
            }
        }
        .onAppear {
            withAnimation(.easeInOut(duration: 1.6).repeatForever(autoreverses: true)) {
                pulseAnimation = true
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

