import AppKit
import SwiftUI
import UserNotifications
import Combine

public class AppDelegate: NSObject, NSApplicationDelegate, NSPopoverDelegate {
    private var statusItem: NSStatusItem?
    private var popover: NSPopover?
    private var cancellables = Set<AnyCancellable>()
    private var eventMonitor: Any?

    public func applicationDidFinishLaunching(_ notification: Notification) {
        setupAppIcon()
        requestNotificationPermissions()
        setupStatusItem()
        setupPopover()
        observeTrackingState()

        NotificationCenter.default.addObserver(forName: Notification.Name("FlashyEyesTogglePopover"), object: nil, queue: .main) { [weak self] _ in
            self?.togglePopover(nil)
        }

        if CommandLine.arguments.contains("--dsa") {
            DispatchQueue.main.asyncAfter(deadline: .now() + 0.3) {
                WindowManager.shared.showDashboard(section: .dsa)
            }
        } else if CommandLine.arguments.contains("--dashboard") {
            DispatchQueue.main.asyncAfter(deadline: .now() + 0.3) {
                WindowManager.shared.showDashboard(section: .overview)
            }
        }
    }

    private func setupAppIcon() {
        if let iconPath = Bundle.main.path(forResource: "AppIcon", ofType: "png") ?? Bundle.main.path(forResource: "dart", ofType: "png"),
           let iconImage = NSImage(contentsOfFile: iconPath) {
            NSApplication.shared.applicationIconImage = iconImage
        } else if let appIcon = NSImage(named: "AppIcon") {
            NSApplication.shared.applicationIconImage = appIcon
        }
    }

    private func requestNotificationPermissions() {
        UNUserNotificationCenter.current().requestAuthorization(options: [.alert, .sound]) { granted, error in
            if let error = error {
                print("Notification auth error: \(error)")
            }
        }
    }

    private func setupStatusItem() {
        statusItem = NSStatusBar.system.statusItem(withLength: NSStatusItem.variableLength)

        guard let button = statusItem?.button else { return }
        let iconName = ConfigManager.shared.config.menuBarIcon.systemName
        button.image = NSImage(systemSymbolName: iconName, accessibilityDescription: "Flashy Eyes")
        button.imagePosition = .imageOnly
        button.toolTip = "Flashy Eyes — Productivity Tracker"
        button.target = self
        button.action = #selector(togglePopover(_:))
    }

    private func setupPopover() {
        let popover = NSPopover()
        popover.contentSize = NSSize(width: 380, height: 540)
        popover.behavior = .transient
        popover.animates = true
        popover.delegate = self
        self.popover = popover
    }

    private func observeTrackingState() {
        ActivityTracker.shared.$isIdle
            .receive(on: RunLoop.main)
            .sink { [weak self] isIdle in
                guard let button = self?.statusItem?.button else { return }
                if isIdle {
                    button.alphaValue = 0.55
                } else {
                    button.alphaValue = 1.0
                }
            }
            .store(in: &cancellables)

        NotificationCenter.default.publisher(for: Notification.Name("FlashyEyesMenuBarIconChanged"))
            .receive(on: RunLoop.main)
            .sink { [weak self] notif in
                guard let button = self?.statusItem?.button else { return }
                let style = (notif.object as? MenuBarIconStyle) ?? ConfigManager.shared.config.menuBarIcon
                button.image = NSImage(systemSymbolName: style.systemName, accessibilityDescription: "Flashy Eyes")
            }
            .store(in: &cancellables)

        // Live timer / stopwatch readout in the macOS menu bar
        PomodoroTimer.shared.objectWillChange
            .receive(on: RunLoop.main)
            .sink { [weak self] in
                DispatchQueue.main.async {
                    self?.updateMenuBarTimerDisplay()
                }
            }
            .store(in: &cancellables)
    }

    private func updateMenuBarTimerDisplay() {
        guard let button = statusItem?.button else { return }
        let pomodoro = PomodoroTimer.shared
        if pomodoro.isRunning {
            button.image = NSImage(systemSymbolName: pomodoro.mode == .stopwatch ? "stopwatch.fill" : "timer", accessibilityDescription: "Timer")
            button.title = " \(pomodoro.formattedTime)"
            button.imagePosition = .imageLeading
        } else if pomodoro.isPaused && (pomodoro.mode == .stopwatch ? pomodoro.stopwatchElapsed > 0 : pomodoro.timeRemaining < pomodoro.totalSessionDuration) {
            button.image = NSImage(systemSymbolName: pomodoro.mode == .stopwatch ? "stopwatch" : "timer", accessibilityDescription: "Timer")
            button.title = " \(pomodoro.formattedTime) ⏸"
            button.imagePosition = .imageLeading
        } else {
            let defaultIcon = ConfigManager.shared.config.menuBarIcon.systemName
            button.image = NSImage(systemSymbolName: defaultIcon, accessibilityDescription: "Flashy Eyes")
            button.title = ""
            button.imagePosition = .imageOnly
        }
    }

    @objc private func togglePopover(_ sender: AnyObject?) {
        guard let popover = self.popover, let button = statusItem?.button else { return }

        if popover.isShown {
            closePopover(sender)
        } else {
            showPopover(button)
        }
    }

    private func showPopover(_ button: NSStatusBarButton) {
        guard let popover = self.popover else { return }

        // Lazily mount SwiftUI hierarchy only when opening
        if popover.contentViewController == nil {
            popover.contentViewController = NSHostingController(rootView: ContentView())
        }

        popover.show(relativeTo: button.bounds, of: button, preferredEdge: .minY)
        popover.contentViewController?.view.window?.makeKey()

        // Monitor clicks outside to close
        if eventMonitor == nil {
            eventMonitor = NSEvent.addGlobalMonitorForEvents(matching: [.leftMouseDown, .rightMouseDown]) { [weak self] event in
                self?.closePopover(event)
            }
        }
    }

    private func closePopover(_ sender: Any?) {
        popover?.performClose(sender)
        if let monitor = eventMonitor {
            NSEvent.removeMonitor(monitor)
            eventMonitor = nil
        }
    }

    public func popoverDidClose(_ notification: Notification) {
        // Tear down the SwiftUI view hierarchy completely to stop all display links,
        // animations, and ViewGraph evaluations while the popover is closed
        popover?.contentViewController = nil
        if let monitor = eventMonitor {
            NSEvent.removeMonitor(monitor)
            eventMonitor = nil
        }
    }

    public func applicationWillTerminate(_ notification: Notification) {
        ActivityTracker.shared.flushCurrentSegment()
        
    }
}
