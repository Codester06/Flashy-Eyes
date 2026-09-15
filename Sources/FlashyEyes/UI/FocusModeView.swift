import SwiftUI

// MARK: - Focus Mode — Pure Aesthetic Timer & Flow Center
// Exclusively for Timer, Cadence & Interval Tools (Zero Task/Todo Clutter, Zero Noise Engine)
public struct FocusModeView: View {
    @ObservedObject var pomodoro = PomodoroTimer.shared
    @ObservedObject var focusManager = FocusSessionManager.shared
    @ObservedObject var configManager = ConfigManager.shared
    @ObservedObject var historyManager = TimerHistoryManager.shared

    public var isCompact: Bool = false

    @State private var customMinutesSlider: Double = 25
    @State private var breathingPulse: Bool = false
    @Environment(\.colorScheme) private var colorScheme

    public init(isCompact: Bool = false) {
        self.isCompact = isCompact
    }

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
        ZStack {
            if focusManager.isZenMode {
                zenModeView
                    .transition(.opacity.combined(with: .scale(scale: 0.98)))
            } else {
                standardFocusView
                    .transition(.opacity)
            }

            if focusManager.showBreakPrompt {
                breakReminderOverlay
                    .transition(.move(edge: .top).combined(with: .opacity))
                    .zIndex(100)
            }
        }
        .animation(.spring(response: 0.38, dampingFraction: 0.82), value: focusManager.isZenMode)
        .animation(.spring(response: 0.35, dampingFraction: 0.8), value: pomodoro.sessionPhase)
        .onAppear {
            customMinutesSlider = Double(pomodoro.selectedMinutes)
            withAnimation(.easeInOut(duration: 2.2).repeatForever(autoreverses: true)) {
                breathingPulse = true
            }
        }
    }

    // MARK: - Standard View
    private var standardFocusView: some View {
        ScrollView(.vertical, showsIndicators: false) {
            VStack(spacing: 20) {
                // Top Control Bar
                topControlBar

                // Centerpiece: Aesthetic Fluid Timer Instrument
                aestheticHeroTimerCard

                // Lower Bay: Interval Cadence Matrix & Timer Presets
                timerCadenceAndPresetsBay
            }
            .padding(.horizontal, 16)
            .padding(.top, 4)
            .padding(.bottom, 24)
        }
    }

    // MARK: - Top Control Bar
    private var topControlBar: some View {
        HStack(spacing: 8) {
            // Mode Indicator Diode
            HStack(spacing: 6) {
                Circle()
                    .fill(pomodoro.isRunning ? fluidColor : (pomodoro.isPaused ? Color.macWarning : Color.secondary.opacity(0.4)))
                    .frame(width: 7, height: 7)
                    .shadow(color: pomodoro.isRunning ? fluidColor.opacity(0.8) : Color.clear, radius: 4)

                Text(pomodoro.mode == .pomodoro ? pomodoro.sessionPhase.title.uppercased() : pomodoro.mode.rawValue.uppercased())
                    .font(.system(size: 10, weight: .bold, design: .monospaced))
                    .foregroundColor(pomodoro.isRunning ? fluidColor : .secondary)

                if pomodoro.isRunning {
                    Text("• ACTIVE")
                        .font(.system(size: 9, weight: .heavy, design: .monospaced))
                        .foregroundColor(fluidColor)
                }
            }
            .padding(.horizontal, 10)
            .padding(.vertical, 6)
            .background(Capsule().fill(Color.primary.opacity(0.04)))
            .overlay(Capsule().strokeBorder(Color.primary.opacity(0.08), lineWidth: 0.5))

            Spacer()

            // History & Progress Graph Button (Opens dedicated window)
            Button(action: {
                DevLogger.logClick(button: "Open Timer History", component: "FocusModeTopBar", detail: "Opened Timer Progress Window")
                WindowManager.shared.showTimerHistory()
            }) {
                HStack(spacing: 5) {
                    Image(systemName: "chart.xyaxis.line")
                        .font(.system(size: 11, weight: .bold))
                    Text("History & Graph")
                        .font(.system(size: 11, weight: .semibold))
                }
                .foregroundColor(Color.macSuccess)
                .padding(.horizontal, 11)
                .padding(.vertical, 6)
                .background(
                    Capsule().fill(Color.macSuccess.opacity(0.12))
                )
                .overlay(
                    Capsule().strokeBorder(Color.macSuccess.opacity(0.28), lineWidth: 0.8)
                )
            }
            .buttonStyle(.plain)
            .help("Open Timer History & Progress Graph in a separate window")

            // Floating Mini HUD Button
            Button(action: {
                DevLogger.logClick(button: "Toggle Floating HUD", component: "FocusModeTopBar", detail: "Toggled mini HUD")
                FloatingTimerWindowController.shared.toggle()
            }) {
                HStack(spacing: 5) {
                    Image(systemName: "pip.enter")
                        .font(.system(size: 11, weight: .bold))
                    Text("Mini HUD")
                        .font(.system(size: 11, weight: .medium))
                }
                .foregroundColor(FloatingTimerWindowController.shared.isVisible ? Color.macAccent : .secondary)
                .padding(.horizontal, 10)
                .padding(.vertical, 6)
                .background(Capsule().fill(Color.primary.opacity(0.04)))
                .overlay(Capsule().strokeBorder(Color.primary.opacity(0.08), lineWidth: 0.5))
            }
            .buttonStyle(.plain)
            .help("Toggle floating always-on-top Mini Timer HUD")

            // Zen Mode Button
            Button(action: {
                DevLogger.logClick(button: "Zen Mode", component: "FocusModeTopBar", detail: "Entered Zen Mode")
                focusManager.toggleZenMode()
            }) {
                HStack(spacing: 5) {
                    Image(systemName: "arrow.up.left.and.arrow.down.right")
                        .font(.system(size: 10, weight: .bold))
                    Text("Zen")
                        .font(.system(size: 11, weight: .medium))
                }
                .foregroundColor(.secondary)
                .padding(.horizontal, 10)
                .padding(.vertical, 6)
                .background(Capsule().fill(Color.primary.opacity(0.04)))
                .overlay(Capsule().strokeBorder(Color.primary.opacity(0.08), lineWidth: 0.5))
            }
            .buttonStyle(.plain)
            .help("Enter full-screen Zen Mode")
        }
    }

    // MARK: - Aesthetic Hero Timer Canvas
    private var aestheticHeroTimerCard: some View {
        VStack(spacing: 20) {
            // Mode Switcher Pills
            modeSelectorPills

            // Unique Soft Fluid Chrono Display
            ZStack {
                // Soft Ambient Glow Background
                Circle()
                    .fill(
                        RadialGradient(
                            colors: [
                                fluidColor.opacity(pomodoro.isRunning ? (breathingPulse ? 0.22 : 0.12) : 0.06),
                                Color.clear
                            ],
                            center: .center,
                            startRadius: 40,
                            endRadius: 180
                        )
                    )
                    .frame(width: 320, height: 320)

                // Outer Soft Track Ring
                Circle()
                    .stroke(
                        Color.primary.opacity(0.05),
                        style: StrokeStyle(lineWidth: 12, lineCap: .round)
                    )
                    .frame(width: 250, height: 250)

                // Active Progress Ring with Gradient Glow
                Circle()
                    .trim(from: 0.0, to: CGFloat(pomodoro.progress))
                    .stroke(
                        AngularGradient(
                            gradient: Gradient(colors: [fluidColor.opacity(0.7), fluidColor, Color.macAccent]),
                            center: .center,
                            startAngle: .degrees(-90),
                            endAngle: .degrees(270)
                        ),
                        style: StrokeStyle(lineWidth: 12, lineCap: .round)
                    )
                    .rotationEffect(.degrees(-90))
                    .frame(width: 250, height: 250)
                    .shadow(color: pomodoro.isRunning ? fluidColor.opacity(0.6) : Color.clear, radius: 8)
                    .animation(.spring(response: 0.4, dampingFraction: 0.8), value: pomodoro.progress)

                // Central Readout Cluster
                VStack(spacing: 6) {
                    // Session Phase Tag
                    Text(pomodoro.mode == .pomodoro
                         ? pomodoro.sessionPhase.title.uppercased()
                         : pomodoro.mode.rawValue.uppercased())
                        .font(.system(size: 11, weight: .heavy, design: .monospaced))
                        .foregroundColor(fluidColor)
                        .padding(.horizontal, 10)
                        .padding(.vertical, 3)
                        .background(Capsule().fill(fluidColor.opacity(0.12)))

                    // Huge Elegant Time Digits
                    Text(pomodoro.formattedTime)
                        .font(.system(size: 52, weight: .bold, design: .rounded).monospacedDigit())
                        .foregroundColor(.primary)
                        .contentTransition(.numericText())

                    // Target / Finish Time Subtitle
                    if pomodoro.mode.isCountDownType {
                        Text("Target: \(finishTimeString)")
                            .font(.system(size: 11, weight: .medium, design: .monospaced))
                            .foregroundColor(.secondary)
                    } else {
                        Text("\(pomodoro.laps.count) Laps Recorded")
                            .font(.system(size: 11, weight: .medium, design: .monospaced))
                            .foregroundColor(.secondary)
                    }
                }
            }
            .frame(height: 290)

            // Primary Interactive Controls Bar
            primaryControls

            // Pomodoro 4-Cycle Dots
            if pomodoro.mode == .pomodoro {
                HStack(spacing: 6) {
                    Text("CYCLE PROGRESS")
                        .font(.system(size: 9.5, weight: .heavy, design: .monospaced))
                        .foregroundColor(.secondary)

                    HStack(spacing: 4) {
                        ForEach(0..<4, id: \.self) { idx in
                            let isDone = idx < (pomodoro.completedCycles % 4)
                            let isCurrent = idx == (pomodoro.completedCycles % 4)
                            Capsule()
                                .fill(isDone ? fluidColor : (isCurrent ? fluidColor.opacity(0.4) : Color.primary.opacity(0.08)))
                                .frame(width: 18, height: 5)
                        }
                    }
                }
                .padding(.top, 4)
            }
        }
        .padding(22)
        .liquidGlassCard(cornerRadius: 20, accentColor: fluidColor)
    }

    // MARK: - Mode Switcher Pills
    private var modeSelectorPills: some View {
        HStack(spacing: 6) {
            ForEach(TimerMode.allCases) { m in
                let isSel = pomodoro.mode == m
                Button(action: {
                    DevLogger.logClick(button: m.rawValue, component: "FocusModeTimerMode", detail: "Switched to \(m.rawValue)")
                    withAnimation(.spring(response: 0.28, dampingFraction: 0.72)) {
                        pomodoro.setMode(m)
                    }
                }) {
                    HStack(spacing: 5) {
                        Image(systemName: m.icon)
                            .font(.system(size: 11, weight: .bold))
                        Text(m.rawValue)
                            .font(.system(size: 11, weight: isSel ? .bold : .medium))
                    }
                    .foregroundColor(isSel ? (colorScheme == .dark ? .black : .white) : .secondary)
                    .padding(.horizontal, 12)
                    .padding(.vertical, 6)
                    .background(
                        Capsule().fill(isSel ? Color.primary : Color.primary.opacity(0.04))
                    )
                }
                .buttonStyle(.plain)
            }
        }
    }

    // MARK: - Primary Action Controls
    private var primaryControls: some View {
        HStack(spacing: 12) {
            // Re-Zero / Reset Button
            Button(action: {
                DevLogger.logClick(button: "Reset Timer", component: "FocusModeControls", detail: "Reset session")
                withAnimation(.spring(response: 0.28, dampingFraction: 0.65)) {
                    pomodoro.reset(durationMinutes: pomodoro.selectedMinutes)
                }
            }) {
                Image(systemName: "arrow.counterclockwise")
                    .font(.system(size: 13, weight: .bold))
                    .foregroundColor(.secondary)
                    .frame(width: 44, height: 44)
                    .background(Circle().fill(Color.primary.opacity(0.05)))
                    .overlay(Circle().strokeBorder(Color.primary.opacity(0.08), lineWidth: 0.8))
            }
            .buttonStyle(.plain)
            .help("Reset Timer")

            // Main Play / Pause Button
            Button(action: {
                let btnName = pomodoro.isRunning ? "Pause" : "Start"
                DevLogger.logClick(button: btnName, component: "FocusModeControls", detail: "Toggled timer")
                withAnimation(.spring(response: 0.28, dampingFraction: 0.65)) {
                    pomodoro.toggle()
                }
            }) {
                HStack(spacing: 8) {
                    Image(systemName: pomodoro.isRunning ? "pause.fill" : "play.fill")
                        .font(.system(size: 16, weight: .bold))
                    Text(pomodoro.isRunning ? "PAUSE" : (pomodoro.isPaused ? "RESUME" : "START"))
                        .font(.system(size: 14, weight: .heavy, design: .monospaced))
                }
                .foregroundColor(colorScheme == .dark ? .black : .white)
                .padding(.horizontal, 32)
                .frame(height: 48)
                .background(
                    Capsule().fill(
                        pomodoro.isRunning
                            ? LinearGradient(colors: [Color.macWarning, Color.orange], startPoint: .leading, endPoint: .trailing)
                            : LinearGradient(colors: [fluidColor, Color.macAccent], startPoint: .leading, endPoint: .trailing)
                    )
                )
                .shadow(color: (pomodoro.isRunning ? Color.macWarning : fluidColor).opacity(0.4), radius: 8, y: 3)
            }
            .buttonStyle(.plain)

            // Advance Phase / Lap Button
            if pomodoro.mode == .pomodoro {
                Button(action: {
                    DevLogger.logClick(button: "Skip Phase", component: "FocusModeControls", detail: "Advanced phase")
                    withAnimation(.spring(response: 0.28, dampingFraction: 0.65)) {
                        pomodoro.skipPhase()
                    }
                }) {
                    Image(systemName: "forward.fill")
                        .font(.system(size: 13, weight: .bold))
                        .foregroundColor(.secondary)
                        .frame(width: 44, height: 44)
                        .background(Circle().fill(Color.primary.opacity(0.05)))
                        .overlay(Circle().strokeBorder(Color.primary.opacity(0.08), lineWidth: 0.8))
                }
                .buttonStyle(.plain)
                .help("Skip to next phase")
            } else if pomodoro.mode == .stopwatch && pomodoro.isRunning {
                Button(action: {
                    DevLogger.logClick(button: "Record Lap", component: "FocusModeControls", detail: "Recorded stopwatch lap")
                    withAnimation(.spring(response: 0.25, dampingFraction: 0.7)) {
                        pomodoro.lap()
                    }
                }) {
                    Image(systemName: "flag.fill")
                        .font(.system(size: 13, weight: .bold))
                        .foregroundColor(fluidColor)
                        .frame(width: 44, height: 44)
                        .background(Circle().fill(fluidColor.opacity(0.12)))
                        .overlay(Circle().strokeBorder(fluidColor.opacity(0.3), lineWidth: 0.8))
                }
                .buttonStyle(.plain)
                .help("Record Lap Split")
            }
        }
    }

    // MARK: - Lower Bay: Cadence Matrix & Presets
    private var timerCadenceAndPresetsBay: some View {
        HStack(alignment: .top, spacing: 14) {
            // Card 1: Quick Duration Presets & Duration Adjuster
            VStack(alignment: .leading, spacing: 12) {
                HStack {
                    Text("DURATION PRESETS")
                        .font(.system(size: 10, weight: .heavy, design: .monospaced))
                        .foregroundColor(.secondary)
                    Spacer()
                    Text("\(pomodoro.selectedMinutes) minutes")
                        .font(.system(size: 11, weight: .bold, design: .monospaced))
                        .foregroundColor(fluidColor)
                }

                HStack(spacing: 8) {
                    ForEach([15, 25, 45, 50, 60, 90], id: \.self) { mins in
                        let isSelected = pomodoro.selectedMinutes == mins
                        Button(action: {
                            DevLogger.logClick(button: "\(mins)m", component: "FocusDurationPresets", detail: "Selected \(mins)m duration")
                            withAnimation(.spring(response: 0.28, dampingFraction: 0.72)) {
                                pomodoro.setDuration(minutes: mins)
                            }
                        }) {
                            Text("\(mins)m")
                                .font(.system(size: 11, weight: isSelected ? .bold : .medium))
                                .padding(.horizontal, 10)
                                .padding(.vertical, 6)
                                .background(
                                    RoundedRectangle(cornerRadius: 8)
                                        .fill(isSelected ? fluidColor.opacity(0.18) : Color.primary.opacity(0.04))
                                )
                                .overlay(
                                    RoundedRectangle(cornerRadius: 8)
                                        .strokeBorder(isSelected ? fluidColor.opacity(0.5) : Color.clear, lineWidth: 1)
                                )
                                .foregroundColor(isSelected ? fluidColor : .primary)
                        }
                        .buttonStyle(.plain)
                    }
                }

                // Custom Slider
                VStack(alignment: .leading, spacing: 4) {
                    HStack {
                        Text("Custom Length:")
                            .font(.system(size: 11, weight: .medium))
                            .foregroundColor(.secondary)
                        Spacer()
                        Text("\(Int(customMinutesSlider))m")
                            .font(.system(size: 11, weight: .bold, design: .monospaced))
                    }

                    Slider(value: $customMinutesSlider, in: 1...120, step: 1) { editing in
                        if !editing {
                            pomodoro.setDuration(minutes: Int(customMinutesSlider))
                        }
                    }
                    .tint(fluidColor)
                }
                .padding(.top, 4)
            }
            .padding(16)
            .liquidGlassCard(cornerRadius: 16)
            .frame(maxWidth: .infinity)

            // Card 2: Interval Cadence & Today's Timer Stats
            VStack(alignment: .leading, spacing: 12) {
                HStack {
                    Text("TIMER TELEMETRY")
                        .font(.system(size: 10, weight: .heavy, design: .monospaced))
                        .foregroundColor(.secondary)
                    Spacer()
                }

                HStack(spacing: 12) {
                    VStack(alignment: .leading, spacing: 2) {
                        Text(String(format: "%dm", Int(historyManager.todayTimerMinutes)))
                            .font(.system(size: 20, weight: .heavy, design: .rounded))
                            .foregroundColor(.primary)
                        Text("Today's Timer Time")
                            .font(.system(size: 10))
                            .foregroundColor(.secondary)
                    }

                    Spacer()

                    VStack(alignment: .leading, spacing: 2) {
                        Text("\(historyManager.completedSessionsCount)")
                            .font(.system(size: 20, weight: .heavy, design: .rounded))
                            .foregroundColor(Color.macSuccess)
                        Text("Completed Cycles")
                            .font(.system(size: 10))
                            .foregroundColor(.secondary)
                    }

                    Spacer()

                    VStack(alignment: .leading, spacing: 2) {
                        Text("\(historyManager.currentStreakDays)d")
                            .font(.system(size: 20, weight: .heavy, design: .rounded))
                            .foregroundColor(Color.orange)
                        Text("Current Streak")
                            .font(.system(size: 10))
                            .foregroundColor(.secondary)
                    }
                }
                .padding(.vertical, 4)

                // Quick Launch to History Window
                Button(action: {
                    WindowManager.shared.showTimerHistory()
                }) {
                    HStack {
                        Image(systemName: "chart.bar.fill")
                            .font(.system(size: 10, weight: .bold))
                        Text("View Complete History & Progress Graph")
                            .font(.system(size: 11, weight: .semibold))
                        Spacer()
                        Image(systemName: "chevron.right")
                            .font(.system(size: 9, weight: .bold))
                    }
                    .foregroundColor(.secondary)
                    .padding(.horizontal, 10)
                    .padding(.vertical, 6)
                    .background(RoundedRectangle(cornerRadius: 8).fill(Color.primary.opacity(0.04)))
                }
                .buttonStyle(.plain)
            }
            .padding(16)
            .liquidGlassCard(cornerRadius: 16)
            .frame(maxWidth: .infinity)
        }
    }

    private var finishTimeString: String {
        let finishDate = Date().addingTimeInterval(pomodoro.timeRemaining)
        let formatter = DateFormatter()
        formatter.dateFormat = "h:mm a"
        return formatter.string(from: finishDate)
    }

    // MARK: - Zen Mode View
    private var zenModeView: some View {
        ZStack {
            VisualEffectView(material: .fullScreenUI, blendingMode: .behindWindow)
                .ignoresSafeArea()

            VStack(spacing: 28) {
                HStack {
                    Spacer()
                    Button(action: {
                        withAnimation(.spring(response: 0.35, dampingFraction: 0.8)) {
                            focusManager.isZenMode = false
                        }
                    }) {
                        Image(systemName: "xmark.circle.fill")
                            .font(.system(size: 22))
                            .foregroundColor(.secondary)
                    }
                    .buttonStyle(.plain)
                    .padding(24)
                }

                Spacer()

                VStack(spacing: 12) {
                    Text(pomodoro.mode == .pomodoro ? pomodoro.sessionPhase.title.uppercased() : pomodoro.mode.rawValue.uppercased())
                        .font(.system(size: 14, weight: .heavy, design: .monospaced))
                        .foregroundColor(fluidColor)

                    Text(pomodoro.formattedTime)
                        .font(.system(size: 96, weight: .bold, design: .rounded).monospacedDigit())
                        .foregroundColor(.primary)

                    Text("Target: \(finishTimeString)")
                        .font(.system(size: 14, weight: .medium, design: .monospaced))
                        .foregroundColor(.secondary)
                }

                primaryControls
                    .padding(.top, 10)

                Spacer()
            }
        }
    }

    // MARK: - Break Reminder Overlay
    private var breakReminderOverlay: some View {
        VStack(spacing: 8) {
            HStack(spacing: 10) {
                Image(systemName: "sparkles")
                    .font(.system(size: 16, weight: .bold))
                    .foregroundColor(Color.macSuccess)

                VStack(alignment: .leading, spacing: 2) {
                    Text("Focus Interval Complete!")
                        .font(.system(size: 13, weight: .bold))
                    Text("Take a relaxing 5-minute break to recharge.")
                        .font(.system(size: 11))
                        .foregroundColor(.secondary)
                }

                Spacer()

                Button(action: {
                    withAnimation(AdaptiveSyncEngine.shared.snappySpring) {
                        focusManager.showBreakPrompt = false
                    }
                }) {
                    Text("Dismiss")
                        .font(.system(size: 11, weight: .semibold))
                        .padding(.horizontal, 10)
                        .padding(.vertical, 4)
                        .background(Capsule().fill(Color.primary.opacity(0.1)))
                }
                .buttonStyle(.plain)
            }
            .padding(14)
            .liquidGlassCard(cornerRadius: 14, accentColor: Color.macSuccess)
        }
        .padding(16)
    }
}
