import Foundation
import AppKit
import SwiftUI
import UserNotifications

extension Notification.Name {
    public static let dailyMetricsDidReset = Notification.Name("FlashyEyesDailyMetricsReset")
}

public class ActivityTracker: ObservableObject {
    public static let shared = ActivityTracker()

    @Published public var currentApp: String = "Desktop"
    @Published public var currentWindowTitle: String = ""
    @Published public var currentCategory: AppCategory = .neutral
    @Published public var currentSegmentElapsed: TimeInterval = 0
    @Published public var isIdle: Bool = false
    @Published public var isTracking: Bool = true
    @Published public var activeGoalWarning: GoalWarning? = nil

    /// Per-app accumulated seconds for today's session (in-memory, resets at midnight).
    /// Only the currently active app's counter increments; all others are paused.
    @Published public var appSessionSeconds: [String: TimeInterval] = [:]

    private var segmentStartTime: Date = Date()
    private var lastActivityCheck: Date = Date()
    private var timer: Timer?
    private var warnedCategoriesToday: Set<String> = []
    private var lastCheckedDay: String = CSVLogger.dateFormatter.string(from: Date())
    private var tickCounter: Int = 0
    private var dailyMinutesByCategory: [AppCategory: Double] = [
        .productive: 0,
        .neutral: 0,
        .distracting: 0
    ]
    private var isAccumulatorInitialized = false

    public init() {
        setupInitialApp()
        setupWorkspaceNotifications()
        startHeartbeat()
    }

    private func initializeAccumulatorIfNeeded() {
        guard !isAccumulatorInitialized else { return }
        isAccumulatorInitialized = true
        let todayEvents = CSVLogger.shared.readEvents(for: Date())
        for ev in todayEvents {
            dailyMinutesByCategory[ev.category, default: 0] += ev.durationSeconds / 60.0
        }
    }

    private func setupInitialApp() {
        if let frontApp = NSWorkspace.shared.frontmostApplication {
            let appName = frontApp.localizedName ?? "Unknown"
            self.currentApp = appName
            self.currentCategory = ConfigManager.shared.config.category(for: appName)
            self.segmentStartTime = Date()
            if ConfigManager.shared.config.windowTitleTrackingEnabled {
                self.currentWindowTitle = fetchWindowTitle(for: frontApp)
            }
        }
    }

    private func setupWorkspaceNotifications() {
        NSWorkspace.shared.notificationCenter.addObserver(
            self,
            selector: #selector(handleAppActivation(_:)),
            name: NSWorkspace.didActivateApplicationNotification,
            object: nil
        )

        // Listen for system calendar day rollover (12:00 AM midnight)
        NotificationCenter.default.addObserver(
            self,
            selector: #selector(handleCalendarDayChange),
            name: .NSCalendarDayChanged,
            object: nil
        )

        // Listen for system wake from sleep to catch day transitions while sleeping
        NSWorkspace.shared.notificationCenter.addObserver(
            self,
            selector: #selector(handleSystemWake),
            name: NSWorkspace.didWakeNotification,
            object: nil
        )
    }

    @objc private func handleCalendarDayChange() {
        handleMidnightRollover(now: Date())
    }

    @objc private func handleSystemWake() {
        let now = Date()
        let todayStr = CSVLogger.dateFormatter.string(from: now)
        if todayStr != lastCheckedDay {
            handleMidnightRollover(now: now)
        }
    }

    /// Resets all today-specific metrics when crossing 12:00 AM midnight.
    public func handleMidnightRollover(now: Date = Date()) {
        let calendar = Calendar.current
        let startOfToday = calendar.startOfDay(for: now)

        // 1. Flush any active segment up to the midnight boundary
        if !isIdle && segmentStartTime < startOfToday {
            flushCurrentSegment(endDate: startOfToday)
            segmentStartTime = startOfToday
        } else if !isIdle {
            flushCurrentSegment(endDate: now)
            segmentStartTime = now
        }

        // 2. Reset daily metrics to zero for the fresh day
        warnedCategoriesToday.removeAll()
        activeGoalWarning = nil
        lastCheckedDay = CSVLogger.dateFormatter.string(from: now)
        appSessionSeconds.removeAll()
        currentSegmentElapsed = 0
        dailyMinutesByCategory = [.productive: 0, .neutral: 0, .distracting: 0]
        isAccumulatorInitialized = true

        // 3. Notify all listeners (UI tabs, dashboards, FocusSessionManager)
        DispatchQueue.main.async {
            NotificationCenter.default.post(name: .dailyMetricsDidReset, object: nil)
        }
    }

    @objc private func handleAppActivation(_ notification: Notification) {
        guard let app = notification.userInfo?[NSWorkspace.applicationUserInfoKey] as? NSRunningApplication else {
            return
        }

        let newAppName = app.localizedName ?? "Unknown"
        let now = Date()

        // Flush previous segment if valid
        flushCurrentSegment(endDate: now)

        // Switch to new app
        currentApp = newAppName
        currentCategory = ConfigManager.shared.config.category(for: newAppName)
        segmentStartTime = now
        currentSegmentElapsed = 0

        if ConfigManager.shared.config.windowTitleTrackingEnabled {
            currentWindowTitle = fetchWindowTitle(for: app)
        } else {
            currentWindowTitle = ""
        }
    }

    private func startHeartbeat() {
        // Run every 1 second for live timer and idle check
        timer = Timer.scheduledTimer(withTimeInterval: 1.0, repeats: true) { [weak self] _ in
            self?.tick()
        }
    }

    private func tick() {
        let now = Date()
        let idleSec = getSystemIdleTime()
        let idleLimit = ConfigManager.shared.config.idleThresholdSeconds

        // Reset warned goals + per-app timers at midnight (12:00 AM)
        let todayStr = CSVLogger.dateFormatter.string(from: now)
        if todayStr != lastCheckedDay {
            handleMidnightRollover(now: now)
        }

        if idleSec >= idleLimit {
            if !isIdle {
                // User just went idle: flush segment up to the start of idle
                let activeUntil = now.addingTimeInterval(-idleSec)
                flushCurrentSegment(endDate: activeUntil)
                isIdle = true
                isTracking = false
                currentSegmentElapsed = 0
            }
            // While idle → do NOT increment any app timer
        } else {
            if isIdle {
                // User returned from idle: start fresh segment
                isIdle = false
                isTracking = true
                segmentStartTime = now
                currentSegmentElapsed = 0
            } else {
                // Ongoing active segment — increment elapsed and per-app counter
                currentSegmentElapsed = max(0, now.timeIntervalSince(segmentStartTime))
                appSessionSeconds[currentApp, default: 0] += 1
            }
        }

        tickCounter += 1
        if tickCounter % 30 == 0 {
            checkDailyGoals()
        }
    }

    private func getSystemIdleTime() -> TimeInterval {
        if let anyEvent = CGEventType(rawValue: ~0) {
            let sec = CGEventSource.secondsSinceLastEventType(.combinedSessionState, eventType: anyEvent)
            if sec >= 0 && sec < 86400 * 7 {
                return sec
            }
        }
        let mouse = CGEventSource.secondsSinceLastEventType(.combinedSessionState, eventType: .mouseMoved)
        let key = CGEventSource.secondsSinceLastEventType(.combinedSessionState, eventType: .keyDown)
        return min(max(0, mouse), max(0, key))
    }

    public func flushCurrentSegment(endDate: Date = Date()) {
        guard !isIdle else { return }
        let duration = endDate.timeIntervalSince(segmentStartTime)
        if duration >= 1.0 {
            let event = ActivityEvent(
                timestamp: segmentStartTime,
                appName: currentApp,
                windowTitle: currentWindowTitle,
                category: currentCategory,
                durationSeconds: duration
            )
            CSVLogger.shared.log(event: event)
            dailyMinutesByCategory[currentCategory, default: 0] += duration / 60.0
        }
        segmentStartTime = endDate
    }

    private func checkDailyGoals() {
        initializeAccumulatorIfNeeded()
        let config = ConfigManager.shared.config

        var minutes = dailyMinutesByCategory
        // Add in-flight segment
        if !isIdle {
            minutes[currentCategory, default: 0] += currentSegmentElapsed / 60.0
        }

        for category in AppCategory.allCases {
            guard let limit = config.dailyGoalMinutes[category.rawValue], limit > 0 else { continue }
            let total = Int(minutes[category, default: 0])

            if total >= limit && !warnedCategoriesToday.contains(category.rawValue) {
                warnedCategoriesToday.insert(category.rawValue)
                let warning = GoalWarning(category: category, currentMinutes: total, goalMinutes: limit)
                DispatchQueue.main.async {
                    self.activeGoalWarning = warning
                    self.sendGoalNotification(warning)
                }
            }
        }
    }

    private func sendGoalNotification(_ warning: GoalWarning) {
        let center = UNUserNotificationCenter.current()
        let content = UNMutableNotificationContent()
        content.title = "Flashy Eyes Goal Alert"
        content.body = warning.message
        content.sound = .default

        let request = UNNotificationRequest(
            identifier: "FlashyEyesGoal-\(warning.category.rawValue)",
            content: content,
            trigger: nil // deliver immediately
        )
        center.add(request)
    }

    public func dismissGoalWarning() {
        activeGoalWarning = nil
    }

    private func fetchWindowTitle(for app: NSRunningApplication) -> String {
        let pid = app.processIdentifier
        let axApp = AXUIElementCreateApplication(pid)
        var windowVal: AnyObject?
        let result = AXUIElementCopyAttributeValue(axApp, kAXFocusedWindowAttribute as CFString, &windowVal)
        if result == .success, let window = windowVal {
            var titleVal: AnyObject?
            if AXUIElementCopyAttributeValue(window as! AXUIElement, kAXTitleAttribute as CFString, &titleVal) == .success,
               let title = titleVal as? String {
                return title
            }
        }
        return ""
    }

    deinit {
        timer?.invalidate()
        flushCurrentSegment()
    }
}
