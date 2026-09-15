import SwiftUI

// MARK: - Responsive DSA Speedrun & Interview Solve Timer Tool
public struct DSASpeedrunTimerView: View {
    public var onLogProblemWithTime: (Int) -> Void

    @State private var selectedPresetMinutes: Int = 35
    @State private var timeRemainingSeconds: Int = 35 * 60
    @State private var isRunning: Bool = false
    @State private var isStopwatchMode: Bool = false
    @State private var elapsedSeconds: Int = 0
    @State private var timer: Timer? = nil
    @State private var isHovered: Bool = false

    public init(onLogProblemWithTime: @escaping (Int) -> Void) {
        self.onLogProblemWithTime = onLogProblemWithTime
    }

    private var displayTimeString: String {
        let total = isStopwatchMode ? elapsedSeconds : timeRemainingSeconds
        let mins = total / 60
        let secs = total % 60
        return String(format: "%02d:%02d", mins, secs)
    }

    private var progressRatio: Double {
        if isStopwatchMode {
            return min(1.0, Double(elapsedSeconds) / 3600.0)
        }
        let total = Double(selectedPresetMinutes * 60)
        return max(0.0, min(1.0, Double(timeRemainingSeconds) / max(1.0, total)))
    }

    private var isUrgent: Bool {
        !isStopwatchMode && isRunning && timeRemainingSeconds <= 300 // < 5 mins
    }

    public var body: some View {
        ViewThatFits(in: .horizontal) {
            wideLayout
            compactLayout
        }
        .padding(12)
        .macCard(cornerRadius: 12, tint: isUrgent ? Color.red : Color.orange.opacity(0.18))
        .onHover { hov in
            isHovered = hov
        }
    }

    // Wide Layout: Single Row
    private var wideLayout: some View {
        HStack(spacing: 16) {
            timerRingWithTime
            Spacer(minLength: 8)
            presetButtons
            actionButtons
        }
    }

    // Compact Layout: Reflowed into two rows
    private var compactLayout: some View {
        VStack(alignment: .leading, spacing: 10) {
            HStack(spacing: 12) {
                timerRingWithTime
                Spacer()
                presetButtons
            }

            HStack {
                Spacer()
                actionButtons
            }
        }
    }

    private var timerRingWithTime: some View {
        HStack(spacing: 12) {
            ZStack {
                Circle()
                    .stroke(Color.primary.opacity(0.08), lineWidth: 3.5)
                    .frame(width: 44, height: 44)

                Circle()
                    .trim(from: 0, to: CGFloat(progressRatio))
                    .stroke(
                        isUrgent ? Color.red : (isRunning ? Color.orange : Color.secondary),
                        style: StrokeStyle(lineWidth: 3.5, lineCap: .round)
                    )
                    .frame(width: 44, height: 44)
                    .rotationEffect(.degrees(-90))
                    .animation(.linear(duration: 1.0), value: progressRatio)

                Image(systemName: isRunning ? "timer" : "play.fill")
                    .font(.system(size: 13, weight: .bold))
                    .foregroundColor(isUrgent ? .red : (isRunning ? .orange : .secondary))
            }

            VStack(alignment: .leading, spacing: 2) {
                HStack(spacing: 6) {
                    Text(displayTimeString)
                        .font(.system(size: 22, weight: .bold, design: .monospaced))
                        .foregroundColor(isUrgent ? .red : .primary)

                    if isUrgent {
                        Text("FINAL 5M")
                            .font(.system(size: 8, weight: .heavy))
                            .foregroundColor(.red)
                            .padding(.horizontal, 5)
                            .padding(.vertical, 2)
                            .background(Capsule().fill(Color.red.opacity(0.15)))
                    }
                }

                Text(isStopwatchMode ? "Stopwatch Mode • Elapsed Time" : "Target: \(selectedPresetMinutes)m (\(presetLabel(for: selectedPresetMinutes)))")
                    .font(.system(size: 10))
                    .foregroundColor(.secondary)
            }
        }
    }

    private var presetButtons: some View {
        HStack(spacing: 4) {
            ForEach([20, 35, 45], id: \.self) { mins in
                let isSel = !isStopwatchMode && selectedPresetMinutes == mins
                Button(action: {
                    setPreset(mins)
                }) {
                    Text("\(mins)m")
                        .font(.system(size: 11, weight: isSel ? .bold : .medium))
                        .padding(.horizontal, 8)
                        .padding(.vertical, 4)
                        .background(Capsule().fill(isSel ? Color.orange.opacity(0.2) : Color.primary.opacity(0.04)))
                        .overlay(Capsule().strokeBorder(isSel ? Color.orange : Color.clear, lineWidth: 1))
                        .foregroundColor(isSel ? .orange : .secondary)
                }
                .buttonStyle(.plain)
                .help("\(mins)m preset (\(presetLabel(for: mins)))")
            }

            Button(action: {
                toggleStopwatchMode()
            }) {
                Image(systemName: "stopwatch")
                    .font(.system(size: 11, weight: isStopwatchMode ? .bold : .medium))
                    .padding(.horizontal, 8)
                    .padding(.vertical, 4)
                    .background(Capsule().fill(isStopwatchMode ? Color.macAccent.opacity(0.2) : Color.primary.opacity(0.04)))
                    .overlay(Capsule().strokeBorder(isStopwatchMode ? Color.macAccent : Color.clear, lineWidth: 1))
                    .foregroundColor(isStopwatchMode ? Color.macAccent : .secondary)
            }
            .buttonStyle(.plain)
            .help("Switch to Count-Up Stopwatch")
        }
    }

    private var actionButtons: some View {
        HStack(spacing: 6) {
            Button(action: toggleTimer) {
                HStack(spacing: 4) {
                    Image(systemName: isRunning ? "pause.fill" : "play.fill")
                        .font(.system(size: 11, weight: .bold))
                    Text(isRunning ? "Pause" : "Start")
                        .font(.system(size: 12, weight: .semibold))
                }
                .padding(.horizontal, 12)
                .padding(.vertical, 6)
                .background(RoundedRectangle(cornerRadius: 8).fill(isRunning ? Color.orange.opacity(0.18) : Color.orange))
                .foregroundColor(isRunning ? .orange : .white)
            }
            .buttonStyle(.plain)

            Button(action: resetTimer) {
                Image(systemName: "arrow.counterclockwise")
                    .font(.system(size: 11, weight: .semibold))
                    .foregroundColor(.secondary)
                    .frame(width: 28, height: 28)
                    .background(RoundedRectangle(cornerRadius: 8).fill(Color.primary.opacity(0.05)))
            }
            .buttonStyle(.plain)
            .help("Reset timer")

            Button(action: {
                let recordedMinutes = max(1, (isStopwatchMode ? elapsedSeconds : (selectedPresetMinutes * 60 - timeRemainingSeconds)) / 60)
                onLogProblemWithTime(recordedMinutes)
            }) {
                HStack(spacing: 4) {
                    Image(systemName: "square.and.pencil")
                        .font(.system(size: 11, weight: .bold))
                    Text("Log Problem")
                        .font(.system(size: 12, weight: .semibold))
                }
                .padding(.horizontal, 10)
                .padding(.vertical, 6)
                .background(RoundedRectangle(cornerRadius: 8).fill(Color.primary.opacity(0.07)))
                .foregroundColor(.primary)
            }
            .buttonStyle(.plain)
            .help("Open problem logger with this timer's elapsed minutes pre-filled")
        }
    }

    private func presetLabel(for mins: Int) -> String {
        switch mins {
        case 20: return "Easy"
        case 35: return "Medium"
        case 45: return "Hard"
        default: return "Custom"
        }
    }

    private func setPreset(_ mins: Int) {
        timer?.invalidate()
        isRunning = false
        isStopwatchMode = false
        selectedPresetMinutes = mins
        timeRemainingSeconds = mins * 60
        elapsedSeconds = 0
    }

    private func toggleStopwatchMode() {
        timer?.invalidate()
        isRunning = false
        isStopwatchMode.toggle()
        elapsedSeconds = 0
        timeRemainingSeconds = selectedPresetMinutes * 60
    }

    private func toggleTimer() {
        if isRunning {
            timer?.invalidate()
            isRunning = false
        } else {
            isRunning = true
            timer = Timer.scheduledTimer(withTimeInterval: 1.0, repeats: true) { _ in
                if isStopwatchMode {
                    elapsedSeconds += 1
                } else {
                    if timeRemainingSeconds > 0 {
                        timeRemainingSeconds -= 1
                        elapsedSeconds += 1
                    } else {
                        timer?.invalidate()
                        isRunning = false
                        NSSound.beep()
                    }
                }
            }
        }
    }

    private func resetTimer() {
        timer?.invalidate()
        isRunning = false
        elapsedSeconds = 0
        timeRemainingSeconds = selectedPresetMinutes * 60
    }
}
