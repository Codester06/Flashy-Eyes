import SwiftUI

// MARK: - Focus Mode — Liquid Glass UI
// All surfaces use frosted glass (ultraThinMaterial + specular edge).
// Color only appears through light, refraction, or motion — neutral at rest.
// The timer hero uses LiquidTimerWave: fluid rising/falling inside a glass capsule.

public struct FocusModeView: View {
    @ObservedObject var pomodoro = PomodoroTimer.shared
    @ObservedObject var focusManager = FocusSessionManager.shared
    @ObservedObject var soundEngine = AmbientSoundEngine.shared
    @ObservedObject var configManager = ConfigManager.shared

    public var isCompact: Bool = false

    @State private var newTaskTitle: String = ""
    @State private var customMinutesSlider: Double = 25
    @Environment(\.colorScheme) private var colorScheme

    public init(isCompact: Bool = false) {
        self.isCompact = isCompact
    }

    // Dynamic fluid color responding to work vs. break session phase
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
                    .transition(.opacity.combined(with: .scale(scale: 0.97)))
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
        .animation(.spring(response: 0.35, dampingFraction: 0.8), value: focusManager.showBreakPrompt)
        .onAppear {
            customMinutesSlider = Double(pomodoro.selectedMinutes)
            focusManager.refreshStats()
        }
    }

    // MARK: - Cyberdeck Tactical Cockpit Layout

    private var standardFocusView: some View {
        ScrollView(.vertical, showsIndicators: false) {
            VStack(spacing: 14) {
                // Top Telemetry Ribbon
                topControlBar

                if isCompact {
                    // Narrow / Compact Stack
                    VStack(spacing: 14) {
                        chronoCommandCenter
                        companionBay
                    }
                } else {
                    // Desktop Asymmetric Cockpit Console (62% Chrono Command / 38% Systems Bay)
                    HStack(alignment: .top, spacing: 14) {
                        chronoCommandCenter
                            .frame(maxWidth: .infinity)

                        VStack(spacing: 14) {
                            flowChecklistAndScratchpadCard
                            ambientSoundCard
                            flowTelemetryCard
                        }
                        .frame(width: 320)
                    }
                }
            }
            .padding(.horizontal, 14)
            .padding(.top, 8)
            .padding(.bottom, 20)
        }
    }

    // MARK: - Top Telemetry Ribbon

    private var topControlBar: some View {
        HStack(spacing: 8) {
            // System Protocol & Status Diode
            HStack(spacing: 6) {
                Circle()
                    .fill(pomodoro.isRunning ? fluidColor : (pomodoro.isPaused ? Color.macWarning : Color.secondary.opacity(0.4)))
                    .frame(width: 6, height: 6)
                    .shadow(color: pomodoro.isRunning ? fluidColor.opacity(0.8) : Color.clear, radius: 4)

                Text("FOCUS_PROTOCOL // MK-V")
                    .font(.system(size: 10, weight: .bold, design: .monospaced))
                    .foregroundColor(pomodoro.isRunning ? fluidColor : .secondary)

                if pomodoro.isRunning {
                    Text("● FLOW LOCKED")
                        .font(.system(size: 8.5, weight: .bold, design: .monospaced))
                        .foregroundColor(fluidColor)
                }
            }
            .padding(.horizontal, 9)
            .padding(.vertical, 6)
            .background(Capsule().fill(Color.primary.opacity(0.04)))
            .overlay(Capsule().strokeBorder(Color.primary.opacity(0.08), lineWidth: 0.5))

            // Terminal-styled Directive Input
            HStack(spacing: 6) {
                Text("> DIRECTIVE:")
                    .font(.system(size: 9.5, weight: .bold, design: .monospaced))
                    .foregroundColor(fluidColor)

                TextField("Define mission objective...", text: $focusManager.sessionGoal)
                    .textFieldStyle(.plain)
                    .font(.system(size: 12, weight: .medium))
                    .foregroundStyle(.primary)

                if !focusManager.sessionGoal.isEmpty {
                    Button(action: { focusManager.sessionGoal = "" }) {
                        Image(systemName: "xmark.circle.fill")
                            .font(.system(size: 10))
                            .foregroundStyle(.secondary.opacity(0.5))
                    }
                    .buttonStyle(.plain)
                }
            }
            .padding(.horizontal, 10)
            .padding(.vertical, 6)
            .background(RoundedRectangle(cornerRadius: 8, style: .continuous).fill(Color.primary.opacity(0.035)))
            .overlay(RoundedRectangle(cornerRadius: 8, style: .continuous).strokeBorder(Color.primary.opacity(0.09), lineWidth: 0.5))

            // Today's Progress Quick Badge
            HStack(spacing: 4) {
                Image(systemName: "flame.fill")
                    .font(.system(size: 10))
                    .foregroundColor(Color.macWarning)
                Text("\(focusManager.todayFocusMinutes)m")
                    .font(.system(size: 10.5, weight: .bold, design: .monospaced))
                    .foregroundColor(.primary)
            }
            .padding(.horizontal, 8)
            .padding(.vertical, 6)
            .background(Capsule().fill(Color.primary.opacity(0.04)))
            .overlay(Capsule().strokeBorder(Color.primary.opacity(0.08), lineWidth: 0.5))

            Spacer(minLength: 2)

            // DND Blocker
            GlassControlPill(
                icon: focusManager.isDistractionBlockerActive ? "bell.slash.fill" : "bell",
                label: focusManager.isDistractionBlockerActive ? "DND On" : "DND",
                tint: Color.macWarning,
                isActive: focusManager.isDistractionBlockerActive,
                action: { focusManager.isDistractionBlockerActive.toggle() }
            )
            .help("Toggle Do Not Disturb")

            // Pop-out window
            GlassControlPill(
                icon: "pip.enter",
                label: "HUD",
                tint: Color.macAccent,
                isActive: FloatingTimerWindowController.shared.isVisible,
                action: { FloatingTimerWindowController.shared.toggle() }
            )
            .help("Open floating mini timer HUD")

            // Zen Mode
            GlassControlPill(
                icon: "arrow.up.left.and.arrow.down.right",
                label: "Zen",
                tint: .primary,
                isActive: false,
                action: { focusManager.toggleZenMode() }
            )
            .help("Enter full-screen Zen Mode")
        }
    }

    // MARK: - Tactical Chrono Command Center

    private var chronoCommandCenter: some View {
        VStack(spacing: 14) {
            // Mode selector pills
            modeSelectorPills

            // Cyberdeck Chrono Matrix (The Centerpiece Instrument)
            cyberdeckChronoMatrix

            // Tactile Precision Frequency Scrubber (Zero native slider mess)
            if pomodoro.mode.isCountDownType {
                TactileCyberScrubber(
                    minutes: Binding<Int>(
                        get: { pomodoro.selectedMinutes },
                        set: { pomodoro.setDuration(minutes: $0) }
                    ),
                    tintColor: fluidColor,
                    isRunning: pomodoro.isRunning
                )
            }

            // Primary action buttons & Cycle Bank
            primaryControls
        }
        .padding(18)
        .liquidGlass(cornerRadius: 18, isActive: pomodoro.isRunning)
    }

    // MARK: - Cyberdeck Chrono Matrix (High-Tech Architectural Housing)

    private var cyberdeckChronoMatrix: some View {
        VStack(spacing: 14) {
            // Top Frame Wireframe Calipers & Telemetry Header
            HStack {
                HStack(spacing: 5) {
                    Text("┌ CHRONO_CORE //")
                        .font(.system(size: 9.5, weight: .bold, design: .monospaced))
                        .foregroundColor(.secondary.opacity(0.7))

                    Text(pomodoro.mode == .pomodoro
                         ? pomodoro.sessionPhase.title.uppercased()
                         : pomodoro.mode.rawValue.uppercased())
                        .font(.system(size: 9.5, weight: .bold, design: .monospaced))
                        .foregroundColor(fluidColor)
                }

                Spacer()

                if pomodoro.mode.isCountDownType {
                    Text("TARGET: \(finishTimeString) ┐")
                        .font(.system(size: 9.5, weight: .semibold, design: .monospaced))
                        .foregroundColor(.secondary.opacity(0.7))
                } else if !pomodoro.laps.isEmpty {
                    Text("\(pomodoro.laps.count) LAPS ┐")
                        .font(.system(size: 9.5, weight: .semibold, design: .monospaced))
                        .foregroundColor(.secondary.opacity(0.7))
                } else {
                    Text("FREE_FLOW ┐")
                        .font(.system(size: 9.5, weight: .semibold, design: .monospaced))
                        .foregroundColor(.secondary.opacity(0.7))
                }
            }

            // Monolithic Chrono Digits with Technical Brackets
            HStack(alignment: .center, spacing: 10) {
                Text("[")
                    .font(.system(size: isCompact ? 36 : 48, weight: .ultraLight, design: .monospaced))
                    .foregroundColor(Color.primary.opacity(0.20))

                Text(pomodoro.formattedTime)
                    .font(.system(size: isCompact ? 44 : 58, weight: .heavy, design: .monospaced))
                    .monospacedDigit()
                    .foregroundStyle(.primary)
                    .contentTransition(.numericText())

                Text("]")
                    .font(.system(size: isCompact ? 36 : 48, weight: .ultraLight, design: .monospaced))
                    .foregroundColor(Color.primary.opacity(0.20))
            }
            .padding(.vertical, 2)

            // Dual-Layer Kinetic Frequency Wave Conduit
            VStack(spacing: 5) {
                // 36 precision linear LED segments
                GeometryReader { geo in
                    let totalSegments = 36
                    let spacing: CGFloat = 2.5
                    let availableWidth = geo.size.width - CGFloat(totalSegments - 1) * spacing
                    let segWidth = max(2, availableWidth / CGFloat(totalSegments))
                    let activeCount = Int(round(pomodoro.progress * Double(totalSegments)))

                    HStack(spacing: spacing) {
                        ForEach(0..<totalSegments, id: \.self) { idx in
                            let isActive = idx < activeCount
                            let isCurrentCursor = idx == activeCount - 1 && pomodoro.isRunning

                            RoundedRectangle(cornerRadius: 1.5, style: .continuous)
                                .fill(
                                    isActive
                                        ? LinearGradient(
                                            colors: [fluidColor, fluidColor.opacity(0.70)],
                                            startPoint: .top,
                                            endPoint: .bottom
                                        )
                                        : LinearGradient(
                                            colors: [Color.primary.opacity(0.08), Color.primary.opacity(0.03)],
                                            startPoint: .top,
                                            endPoint: .bottom
                                        )
                                )
                                .frame(width: segWidth, height: isCurrentCursor ? 18 : 12)
                                .shadow(color: isCurrentCursor ? fluidColor.opacity(0.80) : Color.clear, radius: 4)
                        }
                    }
                    .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .center)
                }
                .frame(height: 18)

                // Sub-scale Calibration Wireframe Markers
                HStack {
                    Text("└ 00:00")
                        .font(.system(size: 8.5, weight: .semibold, design: .monospaced))
                        .foregroundColor(.secondary.opacity(0.6))

                    Spacer()

                    Text("\(Int(pomodoro.progress * 100))% PROGRESS")
                        .font(.system(size: 9, weight: .bold, design: .monospaced))
                        .foregroundColor(fluidColor)

                    Spacer()

                    Text(pomodoro.mode.isCountDownType ? "\(pomodoro.selectedMinutes):00 ┘" : "FLOW ┘")
                        .font(.system(size: 8.5, weight: .semibold, design: .monospaced))
                        .foregroundColor(.secondary.opacity(0.6))
                }
            }
            .padding(.horizontal, 4)
        }
        .padding(14)
        .background(
            RoundedRectangle(cornerRadius: 12, style: .continuous)
                .fill(Color.primary.opacity(0.03))
        )
        .overlay(
            RoundedRectangle(cornerRadius: 12, style: .continuous)
                .strokeBorder(Color.primary.opacity(0.08), lineWidth: 0.6)
        )
    }

    private var finishTimeString: String {
        let finishDate = Date().addingTimeInterval(pomodoro.timeRemaining)
        let formatter = DateFormatter()
        formatter.dateFormat = "h:mm a"
        return formatter.string(from: finishDate)
    }

    // MARK: - Mode Selector Pills

    private var modeSelectorPills: some View {
        HStack(spacing: 4) {
            ForEach(TimerMode.allCases) { m in
                let isSel = pomodoro.mode == m
                Button(action: {
                    withAnimation(.spring(response: 0.25, dampingFraction: 0.75)) {
                        pomodoro.setMode(m)
                    }
                }) {
                    HStack(spacing: 5) {
                        Circle()
                            .fill(isSel ? fluidColor : Color.secondary.opacity(0.3))
                            .frame(width: 4, height: 4)
                        Text(m.rawValue.uppercased())
                            .font(.system(size: 9.5, weight: isSel ? .bold : .medium, design: .monospaced))
                    }
                    .padding(.horizontal, 10)
                    .padding(.vertical, 5)
                    .background(
                        RoundedRectangle(cornerRadius: 6, style: .continuous)
                            .fill(isSel ? fluidColor.opacity(0.18) : Color.clear)
                            .overlay(
                                RoundedRectangle(cornerRadius: 6, style: .continuous)
                                    .strokeBorder(isSel ? fluidColor.opacity(0.40) : Color.clear, lineWidth: 0.5)
                            )
                    )
                    .foregroundColor(isSel ? fluidColor : .secondary)
                }
                .buttonStyle(.plain)
            }
            Spacer()
        }
        .padding(3)
        .background(
            RoundedRectangle(cornerRadius: 8, style: .continuous)
                .fill(Color.primary.opacity(0.03))
        )
    }

    // MARK: - Primary Action Controls & Cycle Bank

    private var primaryControls: some View {
        HStack(spacing: 10) {
            // Master Engage / Hold Flow Button
            Button(action: {
                withAnimation(.spring(response: 0.3, dampingFraction: 0.6)) {
                    pomodoro.toggle()
                }
            }) {
                HStack(spacing: 8) {
                    Image(systemName: pomodoro.isRunning ? "pause.fill" : "play.fill")
                        .font(.system(size: 13, weight: .bold))
                    Text(pomodoro.isRunning ? "HOLD SPRINT" : (pomodoro.isPaused ? "RESUME FLOW" : "ENGAGE FLOW"))
                        .font(.system(size: 12, weight: .heavy, design: .monospaced))
                }
                .foregroundColor(colorScheme == .dark ? .black : .white)
                .padding(.horizontal, 20)
                .frame(height: 40)
                .background(
                    RoundedRectangle(cornerRadius: 8, style: .continuous)
                        .fill(
                            pomodoro.isRunning
                                ? LinearGradient(colors: [Color.macWarning, Color.red.opacity(0.85)], startPoint: .topLeading, endPoint: .bottomTrailing)
                                : LinearGradient(colors: [fluidColor, fluidColor.opacity(0.80)], startPoint: .topLeading, endPoint: .bottomTrailing)
                        )
                )
                .shadow(color: (pomodoro.isRunning ? Color.macWarning : fluidColor).opacity(0.35), radius: 5, y: 2)
            }
            .buttonStyle(.plain)

            // Re-Zero / Reset Button
            Button(action: {
                withAnimation(.spring(response: 0.3, dampingFraction: 0.6)) {
                    pomodoro.reset(durationMinutes: pomodoro.selectedMinutes)
                }
            }) {
                HStack(spacing: 4) {
                    Image(systemName: "arrow.counterclockwise")
                        .font(.system(size: 10, weight: .bold))
                    Text("RE-ZERO")
                        .font(.system(size: 10, weight: .bold, design: .monospaced))
                }
                .foregroundColor(.secondary)
                .padding(.horizontal, 12)
                .frame(height: 40)
                .background(
                    RoundedRectangle(cornerRadius: 8, style: .continuous)
                        .fill(Color.primary.opacity(0.04))
                )
                .overlay(
                    RoundedRectangle(cornerRadius: 8, style: .continuous)
                        .strokeBorder(Color.primary.opacity(0.08), lineWidth: 0.5)
                )
            }
            .buttonStyle(.plain)
            .help("Reset Session")

            // Skip / Advance / Lap Button
            if pomodoro.mode == .pomodoro {
                Button(action: {
                    withAnimation(.spring(response: 0.25, dampingFraction: 0.75)) {
                        pomodoro.skipPhase()
                    }
                }) {
                    HStack(spacing: 4) {
                        Image(systemName: "forward.fill")
                            .font(.system(size: 9, weight: .bold))
                        Text("ADVANCE")
                            .font(.system(size: 10, weight: .bold, design: .monospaced))
                    }
                    .foregroundColor(.secondary)
                    .padding(.horizontal, 12)
                    .frame(height: 40)
                    .background(
                        RoundedRectangle(cornerRadius: 8, style: .continuous)
                            .fill(Color.primary.opacity(0.04))
                    )
                    .overlay(
                        RoundedRectangle(cornerRadius: 8, style: .continuous)
                            .strokeBorder(Color.primary.opacity(0.08), lineWidth: 0.5)
                    )
                }
                .buttonStyle(.plain)
                .help("Skip to Next Phase")
            } else if pomodoro.mode == .stopwatch && pomodoro.isRunning {
                Button(action: {
                    withAnimation(.spring(response: 0.25, dampingFraction: 0.7)) {
                        pomodoro.lap()
                    }
                }) {
                    HStack(spacing: 4) {
                        Image(systemName: "flag.fill")
                            .font(.system(size: 9, weight: .bold))
                        Text("RECORD LAP")
                            .font(.system(size: 10, weight: .bold, design: .monospaced))
                    }
                    .foregroundColor(fluidColor)
                    .padding(.horizontal, 12)
                    .frame(height: 40)
                    .background(
                        RoundedRectangle(cornerRadius: 8, style: .continuous)
                            .fill(fluidColor.opacity(0.12))
                    )
                    .overlay(
                        RoundedRectangle(cornerRadius: 8, style: .continuous)
                            .strokeBorder(fluidColor.opacity(0.30), lineWidth: 0.5)
                    )
                }
                .buttonStyle(.plain)
                .help("Record Lap Split")
            }

            Spacer()

            // Pomodoro 4-Cell Cycle Bank
            if pomodoro.mode == .pomodoro {
                HStack(spacing: 5) {
                    Text("CYCLE")
                        .font(.system(size: 8.5, weight: .bold, design: .monospaced))
                        .foregroundColor(.secondary)

                    HStack(spacing: 3) {
                        ForEach(0..<4, id: \.self) { idx in
                            let isDone = idx < (pomodoro.completedCycles % 4)
                            let isCurrent = idx == (pomodoro.completedCycles % 4)
                            Text("0\(idx + 1)")
                                .font(.system(size: 8.5, weight: .bold, design: .monospaced))
                                .padding(.horizontal, 5)
                                .padding(.vertical, 3)
                                .background(
                                    RoundedRectangle(cornerRadius: 3)
                                        .fill(isDone ? fluidColor.opacity(0.25) : (isCurrent ? fluidColor.opacity(0.12) : Color.primary.opacity(0.03)))
                                )
                                .overlay(
                                    RoundedRectangle(cornerRadius: 3)
                                        .strokeBorder(isCurrent ? fluidColor : Color.clear, lineWidth: 0.8)
                                )
                                .foregroundColor(isDone ? fluidColor : (isCurrent ? fluidColor : .secondary.opacity(0.5)))
                        }
                    }
                }
                .padding(.horizontal, 8)
                .padding(.vertical, 5)
                .background(
                    RoundedRectangle(cornerRadius: 6)
                        .fill(Color.primary.opacity(0.025))
                )
            }
        }
    }

    // MARK: - Spacious Lower 3-Column Companion Bay

    private var companionBay: some View {
        Group {
            if isCompact {
                VStack(spacing: 16) {
                    ambientSoundCard
                    flowChecklistAndScratchpadCard
                    flowTelemetryCard
                }
            } else {
                HStack(alignment: .top, spacing: 16) {
                    ambientSoundCard
                        .frame(maxWidth: .infinity)

                    flowChecklistAndScratchpadCard
                        .frame(maxWidth: .infinity)

                    flowTelemetryCard
                        .frame(maxWidth: .infinity)
                }
            }
        }
    }

    // MARK: - Card 1: Ambient Soundscapes

    private var ambientSoundCard: some View {
        VStack(alignment: .leading, spacing: 12) {
            HStack {
                Label("Ambient Noise", systemImage: soundEngine.currentSound.icon)
                    .font(.system(size: 12, weight: .bold))
                    .foregroundStyle(.primary)

                Spacer()

                if soundEngine.currentSound != .off {
                    Text(soundEngine.currentSound.rawValue)
                        .font(.system(size: 9, weight: .bold))
                        .padding(.horizontal, 6)
                        .padding(.vertical, 2)
                        .background(Capsule().fill(Color.macSuccess.opacity(0.18)))
                        .foregroundColor(Color.macSuccess)
                }
            }

            // 2x3 Grid of Sound Choices
            LazyVGrid(columns: [GridItem(.flexible(), spacing: 6), GridItem(.flexible(), spacing: 6)], spacing: 6) {
                ForEach(AmbientSoundType.allCases) { sound in
                    let isSel = soundEngine.currentSound == sound
                    Button(action: {
                        withAnimation(.spring(response: 0.25, dampingFraction: 0.75)) {
                            soundEngine.selectSound(sound)
                        }
                    }) {
                        HStack(spacing: 6) {
                            Image(systemName: sound.icon)
                                .font(.system(size: 11))
                                .foregroundColor(isSel ? (sound == .off ? .secondary : Color.macSuccess) : .secondary)
                            Text(sound.rawValue)
                                .font(.system(size: 10, weight: isSel ? .bold : .medium))
                                .lineLimit(1)
                            Spacer(minLength: 0)
                        }
                        .padding(.horizontal, 8)
                        .padding(.vertical, 7)
                        .background(
                            RoundedRectangle(cornerRadius: 8, style: .continuous)
                                .fill(isSel ? (sound == .off ? Color.primary.opacity(0.08) : Color.macSuccess.opacity(0.14)) : Color.primary.opacity(0.04))
                                .overlay(
                                    RoundedRectangle(cornerRadius: 8, style: .continuous)
                                        .strokeBorder(isSel ? (sound == .off ? Color.primary.opacity(0.20) : Color.macSuccess.opacity(0.40)) : Color.clear, lineWidth: 0.5)
                                )
                        )
                        .foregroundStyle(isSel ? .primary : .secondary)
                    }
                    .buttonStyle(.plain)
                }
            }

            if soundEngine.currentSound != .off {
                VStack(alignment: .leading, spacing: 4) {
                    HStack(spacing: 8) {
                        Image(systemName: "speaker.fill")
                            .font(.system(size: 9))
                            .foregroundStyle(.secondary)
                        Slider(value: $soundEngine.volume, in: 0...1)
                            .tint(Color.macSuccess)
                        Image(systemName: "speaker.wave.3.fill")
                            .font(.system(size: 9))
                            .foregroundStyle(.secondary)
                    }
                }
                .padding(.top, 2)
            }

            Spacer(minLength: 0)
        }
        .padding(14)
        .frame(minHeight: 230)
        .liquidGlass(cornerRadius: 16, isActive: soundEngine.currentSound != .off)
    }

    // MARK: - Card 2: Flow Tasks & Quick Scratchpad

    private var flowChecklistAndScratchpadCard: some View {
        VStack(alignment: .leading, spacing: 10) {
            HStack {
                Label("Session Tasks", systemImage: "checklist")
                    .font(.system(size: 12, weight: .bold))
                    .foregroundStyle(.primary)
                Spacer()
                if focusManager.tasks.contains(where: { $0.isCompleted }) {
                    Button(action: { focusManager.clearCompletedTasks() }) {
                        Text("Clear Done")
                            .font(.system(size: 9, weight: .medium))
                            .foregroundStyle(.secondary)
                    }
                    .buttonStyle(.plain)
                }
            }

            // Quick Add Input
            HStack(spacing: 6) {
                Image(systemName: "plus.circle")
                    .font(.system(size: 10))
                    .foregroundStyle(.secondary)
                TextField("Add task for this session...", text: $newTaskTitle)
                    .textFieldStyle(.plain)
                    .font(.system(size: 11))
                    .onSubmit {
                        focusManager.addTask(title: newTaskTitle)
                        newTaskTitle = ""
                    }
            }
            .padding(.horizontal, 8)
            .padding(.vertical, 5)
            .background(
                RoundedRectangle(cornerRadius: 7, style: .continuous)
                    .fill(Color.primary.opacity(0.04))
                    .overlay(RoundedRectangle(cornerRadius: 7, style: .continuous)
                        .strokeBorder(Color.white.opacity(0.18), lineWidth: 0.5))
            )

            // Task List
            VStack(spacing: 4) {
                ForEach(focusManager.tasks.prefix(3)) { task in
                    HStack(spacing: 6) {
                        Button(action: { focusManager.toggleTask(id: task.id) }) {
                            Image(systemName: task.isCompleted ? "checkmark.circle.fill" : "circle")
                                .font(.system(size: 12))
                                .foregroundStyle(task.isCompleted ? Color.macSuccess : .secondary)
                        }
                        .buttonStyle(.plain)

                        Text(task.title)
                            .font(.system(size: 11))
                            .strikethrough(task.isCompleted, color: .secondary)
                            .foregroundStyle(task.isCompleted ? .secondary : .primary)
                            .lineLimit(1)

                        Spacer()

                        Button(action: { focusManager.deleteTask(id: task.id) }) {
                            Image(systemName: "xmark")
                                .font(.system(size: 8))
                                .foregroundStyle(.secondary.opacity(0.45))
                        }
                        .buttonStyle(.plain)
                    }
                    .padding(.vertical, 1)
                }
            }

            Divider().opacity(0.1).padding(.vertical, 2)

            // Integrated Scratchpad for Stray Thoughts
            VStack(alignment: .leading, spacing: 3) {
                HStack {
                    Text("STRAY THOUGHTS")
                        .font(.system(size: 8, weight: .bold))
                        .foregroundColor(.secondary)
                    Spacer()
                }
                TextEditor(text: $focusManager.scratchpadNotes)
                    .font(.system(size: 10))
                    .frame(height: 48)
                    .padding(3)
                    .background(
                        RoundedRectangle(cornerRadius: 6)
                            .fill(Color.primary.opacity(0.03))
                            .overlay(RoundedRectangle(cornerRadius: 6).strokeBorder(Color.white.opacity(0.12), lineWidth: 0.5))
                    )
                    .scrollContentBackground(.hidden)
            }

            Spacer(minLength: 0)
        }
        .padding(14)
        .frame(minHeight: 230)
        .liquidGlass(cornerRadius: 16, isActive: false)
    }

    // MARK: - Card 3: Flow Telemetry & Momentum

    private var flowTelemetryCard: some View {
        VStack(alignment: .leading, spacing: 12) {
            HStack {
                Label("Flow Telemetry", systemImage: "flame.fill")
                    .font(.system(size: 12, weight: .bold))
                    .foregroundStyle(.primary)
                Spacer()
                HStack(spacing: 3) {
                    Image(systemName: "flame.fill")
                        .font(.system(size: 9))
                        .foregroundColor(Color.macWarning)
                    Text("\(focusManager.activeStreakDays)d streak")
                        .font(.system(size: 9, weight: .bold))
                        .foregroundColor(Color.macWarning)
                }
                .padding(.horizontal, 6)
                .padding(.vertical, 2)
                .background(Capsule().fill(Color.macWarning.opacity(0.16)))
            }

            // Central Ring & Big Number
            HStack(spacing: 12) {
                ZStack {
                    Circle()
                        .stroke(Color.primary.opacity(0.08), lineWidth: 6)
                        .frame(width: 60, height: 60)
                    Circle()
                        .trim(from: 0, to: min(1.0, Double(focusManager.todayFocusMinutes) / 240.0))
                        .stroke(
                            LinearGradient(
                                colors: [Color.macSuccess, Color(red: 0.22, green: 0.74, blue: 0.97)],
                                startPoint: .topLeading,
                                endPoint: .bottomTrailing
                            ),
                            style: StrokeStyle(lineWidth: 6, lineCap: .round)
                        )
                        .frame(width: 60, height: 60)
                        .rotationEffect(.degrees(-90))

                    VStack(spacing: 0) {
                        Text("\(focusManager.todayFocusMinutes)m")
                            .font(.system(size: 13, weight: .bold, design: .rounded))
                            .monospacedDigit()
                        Text("TODAY")
                            .font(.system(size: 7, weight: .bold))
                            .foregroundColor(.secondary)
                    }
                }

                VStack(alignment: .leading, spacing: 4) {
                    Text("\(Int((Double(focusManager.todayFocusMinutes) / 240.0) * 100))% of Daily Goal")
                        .font(.system(size: 11, weight: .semibold))
                        .foregroundColor(Color.macSuccess)
                    Text("Daily target: 240 mins")
                        .font(.system(size: 10))
                        .foregroundColor(.secondary)
                }
            }
            .padding(.vertical, 2)

            Divider().opacity(0.1)

            // Dual Metric Tiles
            HStack(spacing: 8) {
                VStack(alignment: .leading, spacing: 2) {
                    Text(String(format: "%.1fh", focusManager.weeklyFocusHours))
                        .font(.system(size: 15, weight: .bold, design: .rounded))
                        .monospacedDigit()
                    Text("This Week")
                        .font(.system(size: 9))
                        .foregroundColor(.secondary)
                }
                .frame(maxWidth: .infinity, alignment: .leading)
                .padding(8)
                .background(RoundedRectangle(cornerRadius: 8).fill(Color.primary.opacity(0.03)))

                VStack(alignment: .leading, spacing: 2) {
                    Text("\(pomodoro.completedCycles)")
                        .font(.system(size: 15, weight: .bold, design: .rounded))
                        .monospacedDigit()
                    Text("Sprints Done")
                        .font(.system(size: 9))
                        .foregroundColor(.secondary)
                }
                .frame(maxWidth: .infinity, alignment: .leading)
                .padding(8)
                .background(RoundedRectangle(cornerRadius: 8).fill(Color.primary.opacity(0.03)))
            }

            Spacer(minLength: 0)
        }
        .padding(14)
        .frame(minHeight: 230)
        .liquidGlass(cornerRadius: 16, isActive: false)
    }

    // MARK: - Zen Mode

    private var zenModeView: some View {
        VStack(spacing: 28) {
            // Exit bar
            HStack {
                if !focusManager.sessionGoal.isEmpty {
                    HStack(spacing: 6) {
                        Image(systemName: "flag.fill")
                            .font(.system(size: 11))
                            .foregroundStyle(.secondary)
                        Text(focusManager.sessionGoal)
                            .font(.system(size: 14, weight: .semibold))
                    }
                    .padding(.horizontal, 14)
                    .padding(.vertical, 6)
                    .background(
                        Capsule().fill(.ultraThinMaterial)
                            .overlay(Capsule().strokeBorder(Color.white.opacity(0.22), lineWidth: 0.5))
                    )
                }

                Spacer()

                Button(action: { focusManager.toggleZenMode() }) {
                    HStack(spacing: 5) {
                        Image(systemName: "arrow.down.right.and.arrow.up.left")
                            .font(.system(size: 10, weight: .bold))
                        Text("Exit Zen Mode")
                            .font(.system(size: 12, weight: .bold))
                    }
                    .padding(.horizontal, 14)
                    .padding(.vertical, 7)
                    .background(
                        Capsule().fill(.ultraThinMaterial)
                            .overlay(Capsule().strokeBorder(Color.white.opacity(0.22), lineWidth: 0.5))
                    )
                }
                .buttonStyle(.plain)
            }
            .padding(.horizontal, 24)
            .padding(.top, 16)

            Spacer()

            // Cinematic Zen Horizon Centerpiece (Non-Watch Design)
            VStack(spacing: 24) {
                // Phase Pill
                HStack(spacing: 6) {
                    Circle()
                        .fill(fluidColor)
                        .frame(width: 8, height: 8)
                    Text(pomodoro.sessionPhase.title.uppercased())
                        .font(.system(size: 13, weight: .bold))
                        .foregroundStyle(.primary)

                    if pomodoro.isRunning {
                        Text("• FLOW ACTIVE")
                            .font(.system(size: 10, weight: .bold))
                            .foregroundColor(fluidColor)
                    }
                }
                .padding(.horizontal, 14)
                .padding(.vertical, 6)
                .background(
                    Capsule().fill(Color.primary.opacity(0.08))
                        .overlay(Capsule().strokeBorder(fluidColor.opacity(0.30), lineWidth: 0.8))
                )

                // Giant Architectural Monospaced Chrono Digits
                HStack(alignment: .center, spacing: 18) {
                    Text("[")
                        .font(.system(size: 64, weight: .ultraLight, design: .monospaced))
                        .foregroundColor(Color.primary.opacity(0.25))

                    Text(pomodoro.formattedTime)
                        .font(.system(size: 78, weight: .heavy, design: .monospaced))
                        .monospacedDigit()
                        .foregroundStyle(.primary)
                        .contentTransition(.numericText())

                    Text("]")
                        .font(.system(size: 64, weight: .ultraLight, design: .monospaced))
                        .foregroundColor(Color.primary.opacity(0.25))
                }

                // Wide Zen Horizon Spectrum (48 precision segments)
                VStack(spacing: 8) {
                    GeometryReader { geo in
                        let totalSegments = 48
                        let spacing: CGFloat = 3
                        let availableWidth = geo.size.width - CGFloat(totalSegments - 1) * spacing
                        let segWidth = max(2, availableWidth / CGFloat(totalSegments))
                        let activeCount = Int(round(pomodoro.progress * Double(totalSegments)))

                        HStack(spacing: spacing) {
                            ForEach(0..<totalSegments, id: \.self) { idx in
                                let isActive = idx < activeCount
                                let isCurrentCursor = idx == activeCount - 1 && pomodoro.isRunning

                                RoundedRectangle(cornerRadius: 1.5, style: .continuous)
                                    .fill(
                                        isActive
                                            ? LinearGradient(
                                                colors: [fluidColor, fluidColor.opacity(0.70)],
                                                startPoint: .top,
                                                endPoint: .bottom
                                            )
                                            : LinearGradient(
                                                colors: [Color.primary.opacity(0.08), Color.primary.opacity(0.04)],
                                                startPoint: .top,
                                                endPoint: .bottom
                                            )
                                    )
                                    .frame(width: segWidth, height: isCurrentCursor ? 26 : 18)
                                    .shadow(color: isCurrentCursor ? fluidColor.opacity(0.70) : Color.clear, radius: 6)
                            }
                        }
                        .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .center)
                    }
                    .frame(height: 26)

                    HStack {
                        Text("START")
                            .font(.system(size: 10, weight: .semibold, design: .monospaced))
                            .foregroundColor(.secondary)
                        Spacer()
                        Text("\(Int(pomodoro.progress * 100))% COMPLETED")
                            .font(.system(size: 10, weight: .bold, design: .monospaced))
                            .foregroundColor(fluidColor)
                        Spacer()
                        Text(pomodoro.mode.isCountDownType ? "\(pomodoro.selectedMinutes)m TARGET" : "OPEN FLOW")
                            .font(.system(size: 10, weight: .semibold, design: .monospaced))
                            .foregroundColor(.secondary)
                    }
                }
                .frame(maxWidth: 520)
                .padding(.horizontal, 24)
            }

            // Minimal Zen Controls
            HStack(spacing: 18) {
                GlassCircleButton(icon: "arrow.counterclockwise", tint: .secondary, size: 44, action: { pomodoro.reset() })
                GlassPlayButton(isRunning: pomodoro.isRunning, isPaused: pomodoro.isPaused, tint: fluidColor, height: 48, action: { pomodoro.toggle() })
            }

            Spacer()
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity)
        .background(Color(nsColor: .windowBackgroundColor))
    }

    // MARK: - Break Reminder Overlay

    private var breakReminderOverlay: some View {
        HStack(spacing: 12) {
            Image(systemName: "cup.and.saucer.fill")
                .font(.system(size: 18, weight: .bold))
                .foregroundStyle(.primary)

            VStack(alignment: .leading, spacing: 2) {
                Text(focusManager.breakPromptTitle)
                    .font(.system(size: 13, weight: .bold))
                Text(focusManager.breakPromptMessage)
                    .font(.system(size: 11))
                    .foregroundStyle(.secondary)
            }

            Spacer()

            Button(action: {
                withAnimation(.spring(response: 0.25, dampingFraction: 0.75)) {
                    focusManager.showBreakPrompt = false
                    pomodoro.setMode(.pomodoro)
                    pomodoro.sessionPhase = .shortBreak
                    pomodoro.setDuration(minutes: pomodoro.shortBreakMinutes)
                    pomodoro.start()
                }
            }) {
                Text("Start 5m Break")
                    .font(.system(size: 11, weight: .bold))
                    .foregroundStyle(colorScheme == .dark ? Color.black : Color.white)
                    .padding(.horizontal, 12)
                    .padding(.vertical, 6)
                    .background(Capsule().fill(Color.primary))
            }
            .buttonStyle(.plain)

            Button(action: {
                withAnimation { focusManager.showBreakPrompt = false }
            }) {
                Image(systemName: "xmark")
                    .font(.system(size: 10, weight: .bold))
                    .foregroundStyle(.secondary)
                    .padding(6)
            }
            .buttonStyle(.plain)
        }
        .padding(14)
        .liquidGlass(cornerRadius: 14, isActive: true)
        .padding(.horizontal, 20)
        .padding(.top, 8)
    }
}

// MARK: - Reusable Glass Control Pill

private struct GlassControlPill: View {
    let icon: String
    let label: String
    let tint: Color
    let isActive: Bool
    let action: () -> Void

    var body: some View {
        Button(action: action) {
            HStack(spacing: 4) {
                Image(systemName: icon)
                    .font(.system(size: 10, weight: .bold))
                Text(label)
                    .font(.system(size: 11, weight: .medium))
            }
            .padding(.horizontal, 10)
            .padding(.vertical, 7)
            .foregroundStyle(isActive ? .primary : .secondary)
            .background(
                Capsule()
                    .fill(isActive ? Color.primary.opacity(0.12) : Color.primary.opacity(0.04))
                    .overlay(
                        Capsule().strokeBorder(
                            isActive ? Color.primary.opacity(0.24) : Color.white.opacity(0.16),
                            lineWidth: 0.5
                        )
                    )
            )
        }
        .buttonStyle(.plain)
    }
}

// MARK: - Reusable Glass Circle Button

private struct GlassCircleButton: View {
    let icon: String
    let tint: Color
    var size: CGFloat = 40
    let action: () -> Void

    var body: some View {
        Button(action: action) {
            Image(systemName: icon)
                .font(.system(size: size * 0.35, weight: .semibold))
                .foregroundStyle(.primary)
                .frame(width: size, height: size)
                .background(
                    Circle()
                        .fill(.ultraThinMaterial)
                        .overlay(Circle().strokeBorder(Color.white.opacity(0.20), lineWidth: 0.5))
                )
        }
        .buttonStyle(.plain)
    }
}

// MARK: - Reusable Glass Play/Pause Button

private struct GlassPlayButton: View {
    let isRunning: Bool
    let isPaused: Bool
    let tint: Color
    var height: CGFloat = 46
    let action: () -> Void

    @Environment(\.colorScheme) private var colorScheme

    var body: some View {
        Button(action: action) {
            HStack(spacing: 8) {
                Image(systemName: isRunning ? "pause.fill" : "play.fill")
                    .font(.system(size: height * 0.30, weight: .bold))
                Text(isRunning ? "Pause" : (isPaused ? "Resume" : "Start"))
                    .font(.system(size: height * 0.28, weight: .bold))
            }
            .foregroundStyle(isRunning ? Color.primary : (colorScheme == .dark ? Color.black : Color.white))
            .padding(.horizontal, height * 0.52)
            .frame(height: height)
            .background(
                Capsule()
                    .fill(
                        isRunning
                            ? Color.primary.opacity(0.12)
                            : (colorScheme == .dark ? Color.white : Color.black)
                    )
            )
            .overlay(
                Capsule()
                    .strokeBorder(
                        isRunning
                            ? Color.primary.opacity(0.25)
                            : Color.white.opacity(0.20),
                        lineWidth: 0.5
                    )
            )
        }
        .buttonStyle(.plain)
    }
}
