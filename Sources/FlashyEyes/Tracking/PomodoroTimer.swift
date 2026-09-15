import Foundation
import SwiftUI
import AppKit
import UserNotifications

public enum FocusSessionPhase: String, CaseIterable, Codable {
    case work = "Focus"
    case shortBreak = "Short Break"
    case longBreak = "Long Break"

    public var title: String { rawValue }

    public var icon: String {
        switch self {
        case .work: return "bolt.fill"
        case .shortBreak: return "cup.and.saucer.fill"
        case .longBreak: return "figure.walk"
        }
    }

    public var color: Color {
        switch self {
        case .work: return Color.macSuccess
        case .shortBreak: return Color.macAccent
        case .longBreak: return Color.teal
        }
    }
}

public enum TimerMode: String, CaseIterable, Codable, Identifiable {
    case pomodoro = "Pomodoro"
    case countdown = "Countdown"
    case stopwatch = "Stopwatch"
    case custom = "Custom"

    public var id: String { rawValue }

    public var icon: String {
        switch self {
        case .pomodoro: return "brain.head.profile"
        case .countdown: return "timer"
        case .stopwatch: return "stopwatch"
        case .custom: return "slider.horizontal.3"
        }
    }

    public var isCountDownType: Bool {
        return self != .stopwatch
    }
}

public class PomodoroTimer: ObservableObject {
    public static let shared = PomodoroTimer()

    @Published public var mode: TimerMode = .pomodoro
    @Published public var sessionPhase: FocusSessionPhase = .work
    @Published public var completedCycles: Int = 0

    @Published public var isRunning: Bool = false
    @Published public var isPaused: Bool = false

    // Interval durations
    @Published public var workMinutes: Int = 25
    @Published public var shortBreakMinutes: Int = 5
    @Published public var longBreakMinutes: Int = 15

    // Countdown / Active session state
    @Published public var selectedMinutes: Int = 25
    @Published public var timeRemaining: TimeInterval = 25 * 60
    @Published public var totalSessionDuration: TimeInterval = 25 * 60

    // Stopwatch state
    @Published public var stopwatchElapsed: TimeInterval = 0
    @Published public var laps: [TimeInterval] = []

    @Published public var sessionStartTime: Date? = nil
    private var timer: Timer?

    public func setMode(_ newMode: TimerMode) {
        guard mode != newMode else { return }
        if isRunning {
            pause()
        }
        mode = newMode
        isPaused = false

        switch newMode {
        case .pomodoro:
            sessionPhase = .work
            setDuration(minutes: workMinutes)
        case .countdown:
            setDuration(minutes: selectedMinutes)
        case .stopwatch:
            stopwatchElapsed = 0
            laps.removeAll()
        case .custom:
            setDuration(minutes: selectedMinutes)
        }
    }

    public func setDuration(minutes: Int) {
        selectedMinutes = max(1, min(180, minutes))
        totalSessionDuration = TimeInterval(selectedMinutes * 60)
        if !isRunning && mode.isCountDownType {
            timeRemaining = totalSessionDuration
            isPaused = false
            sessionStartTime = nil
        }
    }

    public func skipPhase() {
        pause()
        if mode == .pomodoro {
            transitionPomodoroPhase()
        }
    }

    public var progress: Double {
        switch mode {
        case .stopwatch:
            // 60-second cycling progress ring for stopwatch
            let secInMinute = stopwatchElapsed.truncatingRemainder(dividingBy: 60)
            return secInMinute / 60.0
        case .pomodoro, .countdown, .custom:
            guard totalSessionDuration > 0 else { return 0 }
            let elapsed = totalSessionDuration - timeRemaining
            return min(1.0, max(0.0, elapsed / totalSessionDuration))
        }
    }

    public var formattedTime: String {
        switch mode {
        case .stopwatch:
            let totalSecs = Int(stopwatchElapsed)
            let hours = totalSecs / 3600
            let mins = (totalSecs % 3600) / 60
            let secs = totalSecs % 60
            if hours > 0 {
                return String(format: "%02d:%02d:%02d", hours, mins, secs)
            } else {
                return String(format: "%02d:%02d", mins, secs)
            }
        case .pomodoro, .countdown, .custom:
            let totalSecs = Int(ceil(timeRemaining))
            let mins = totalSecs / 60
            let secs = totalSecs % 60
            return String(format: "%02d:%02d", mins, secs)
        }
    }

    public func toggle() {
        if isRunning {
            pause()
        } else {
            start()
        }
    }

    public func start() {
        if sessionStartTime == nil {
            sessionStartTime = Date()
        }
        isRunning = true
        isPaused = false

        NotificationCenter.default.post(name: Notification.Name("PomodoroTimerStarted"), object: nil)

        timer?.invalidate()
        timer = Timer.scheduledTimer(withTimeInterval: 1.0, repeats: true) { [weak self] _ in
            guard let self = self else { return }
            switch self.mode {
            case .stopwatch:
                self.stopwatchElapsed += 1
            case .pomodoro, .countdown, .custom:
                if self.timeRemaining > 1 {
                    self.timeRemaining -= 1
                } else {
                    self.timeRemaining = 0
                    self.finishCountdownSession()
                }
            }
        }
    }

    public func pause() {
        isRunning = false
        isPaused = true
        timer?.invalidate()
        timer = nil
    }

    public func lap() {
        guard mode == .stopwatch && isRunning else { return }
        laps.insert(stopwatchElapsed, at: 0)
    }

    public func reset(durationMinutes: Int? = nil) {
        pause()
        if let start = sessionStartTime {
            let elapsed = mode.isCountDownType ? (totalSessionDuration - timeRemaining) : stopwatchElapsed
            if elapsed >= 60 {
                // Log productive focus block
                let event = ActivityEvent(
                    timestamp: start,
                    appName: "Focus Session",
                    windowTitle: mode == .pomodoro ? "Pomodoro (\(sessionPhase.title))" : (mode == .stopwatch ? "Stopwatch Focus" : "Focus Sprint"),
                    category: .productive,
                    durationSeconds: elapsed
                )
                CSVLogger.shared.log(event: event)
                TimerHistoryManager.shared.logSession(
                    mode: mode.rawValue,
                    phase: sessionPhase.title,
                    durationMinutes: elapsed / 60.0,
                    isCompleted: false
                )
            }
        }

        let targetMins = durationMinutes ?? (mode == .pomodoro ? (sessionPhase == .work ? workMinutes : shortBreakMinutes) : selectedMinutes)
        totalSessionDuration = TimeInterval(targetMins * 60)
        timeRemaining = totalSessionDuration
        stopwatchElapsed = 0
        laps.removeAll()
        isPaused = false
        sessionStartTime = nil
    }

    private func finishCountdownSession() {
        pause()
        if let start = sessionStartTime {
            let event = ActivityEvent(
                timestamp: start,
                appName: "Focus Session",
                windowTitle: mode == .pomodoro ? "Pomodoro Finished (\(sessionPhase.title))" : "Sprint Completed",
                category: .productive,
                durationSeconds: totalSessionDuration
            )
            CSVLogger.shared.log(event: event)
            TimerHistoryManager.shared.logSession(
                mode: mode.rawValue,
                phase: sessionPhase.title,
                durationMinutes: totalSessionDuration / 60.0,
                isCompleted: true
            )
        }
        sessionStartTime = nil

        // Play audible completion chime
        DispatchQueue.main.async {
            if let sound = NSSound(named: "Glass") ?? NSSound(named: "Hero") ?? NSSound(named: "Ping") {
                sound.play()
            } else {
                NSSound.beep()
            }

            // Post modern UNUserNotification notification
            let content = UNMutableNotificationContent()
            content.title = self.mode == .pomodoro ? "\(self.sessionPhase.title) Complete!" : "Focus Sprint Complete! 🎉"
            content.subtitle = "\(self.selectedMinutes)-Minute Interval Finished"
            content.body = self.sessionPhase == .work
                ? "Excellent work! Time to step away, stretch, and take a restful break."
                : "Break finished. Ready to jump into your next focus block?"
            content.sound = .default

            let request = UNNotificationRequest(identifier: UUID().uuidString, content: content, trigger: nil)
            UNUserNotificationCenter.current().add(request, withCompletionHandler: nil)

            NotificationCenter.default.post(name: Notification.Name("PomodoroTimerFinished"), object: nil)
        }

        if mode == .pomodoro {
            transitionPomodoroPhase()
        } else {
            timeRemaining = totalSessionDuration
            isPaused = false
        }
    }

    private func transitionPomodoroPhase() {
        if sessionPhase == .work {
            completedCycles += 1
            if completedCycles % 4 == 0 {
                sessionPhase = .longBreak
                setDuration(minutes: longBreakMinutes)
            } else {
                sessionPhase = .shortBreak
                setDuration(minutes: shortBreakMinutes)
            }
        } else {
            sessionPhase = .work
            setDuration(minutes: workMinutes)
        }
        timeRemaining = totalSessionDuration
        isPaused = false
    }
}
