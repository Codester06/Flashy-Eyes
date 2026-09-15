import AppKit
import SwiftUI

public class WindowManager: NSObject, NSWindowDelegate {
    public static let shared = WindowManager()

    private var dashboardWindow: NSWindow?
    private var timerHistoryWindow: NSWindow?

    public func showDashboard(section: DashboardSection = .overview) {
        // Promote to regular application while window is visible so it has a standard macOS menu & Dock presence
        NSApplication.shared.setActivationPolicy(.regular)
        setupMainMenuIfNeeded()

        if let window = dashboardWindow {
            window.makeKeyAndOrderFront(nil)
            NSApplication.shared.activate(ignoringOtherApps: true)
            NotificationCenter.default.post(name: Notification.Name("FlashyEyesNavigateToDashboardSection"), object: section)
            return
        }

        let window = NSWindow(
            contentRect: NSRect(x: 0, y: 0, width: 1260, height: 800),
            styleMask: [.titled, .closable, .miniaturizable, .resizable, .fullSizeContentView],
            backing: .buffered,
            defer: false
        )

        window.title = "Flashy Eyes"
        window.titlebarAppearsTransparent = true
        window.titleVisibility = .hidden
        window.toolbarStyle = .unifiedCompact
        window.minSize = NSSize(width: 1260, height: 800)
        window.setContentSize(NSSize(width: 1260, height: 800))
        window.isOpaque = false
        window.backgroundColor = .clear
        window.hasShadow = true
        window.collectionBehavior = [.fullScreenPrimary, .fullScreenAllowsTiling]
        window.isReleasedWhenClosed = false
        window.center()
        window.delegate = self

        let hostingController = NSHostingController(rootView: DashboardView(initialSection: section))
        window.contentViewController = hostingController

        self.dashboardWindow = window
        window.makeKeyAndOrderFront(nil)
        NSApplication.shared.activate(ignoringOtherApps: true)
    }

    public func showTimerHistory() {
        if let window = timerHistoryWindow {
            window.makeKeyAndOrderFront(nil)
            NSApplication.shared.activate(ignoringOtherApps: true)
            return
        }

        let window = NSWindow(
            contentRect: NSRect(x: 0, y: 0, width: 720, height: 640),
            styleMask: [.titled, .closable, .miniaturizable, .resizable, .fullSizeContentView],
            backing: .buffered,
            defer: false
        )
        window.title = "Timer Progress & History"
        window.titlebarAppearsTransparent = true
        window.titleVisibility = .hidden
        window.minSize = NSSize(width: 660, height: 560)
        window.isOpaque = false
        window.backgroundColor = .clear
        window.hasShadow = true
        window.isReleasedWhenClosed = false
        window.center()

        let hostingController = NSHostingController(rootView: TimerHistoryView())
        window.contentViewController = hostingController
        self.timerHistoryWindow = window
        window.makeKeyAndOrderFront(nil)
        NSApplication.shared.activate(ignoringOtherApps: true)
    }

    public func windowWillClose(_ notification: Notification) {
        // Demote back to menu bar accessory when dashboard window is closed
        NSApplication.shared.setActivationPolicy(.accessory)
    }

    // MARK: - Fullscreen Presentation & Titlebar Management
    // Ensures the menu bar auto-hides in fullscreen and slides down on hover at the top edge of any display.
    public func window(_ window: NSWindow, willUseFullScreenPresentationOptions proposedOptions: NSApplication.PresentationOptions) -> NSApplication.PresentationOptions {
        return proposedOptions.union([.autoHideMenuBar, .autoHideDock])
    }

    public func windowWillEnterFullScreen(_ notification: Notification) {
        // Setting titleVisibility to .visible is essential so AppKit registers the top-edge hover tracking area in fullscreen
        dashboardWindow?.titleVisibility = .visible
        NSApp.presentationOptions = [.autoHideMenuBar, .autoHideDock]
    }

    public func windowDidEnterFullScreen(_ notification: Notification) {
        NSApp.presentationOptions = [.autoHideMenuBar, .autoHideDock]
    }

    public func windowDidExitFullScreen(_ notification: Notification) {
        // Restore borderless/hidden titlebar when returning to windowed mode
        dashboardWindow?.titleVisibility = .hidden
        NSApp.presentationOptions = []
    }

    private func setupMainMenuIfNeeded() {
        guard NSApplication.shared.mainMenu == nil else { return }

        let mainMenu = NSMenu()

        // App Menu
        let appMenuItem = NSMenuItem()
        let appMenu = NSMenu(title: "Flashy Eyes")
        appMenu.addItem(withTitle: "About Flashy Eyes", action: nil, keyEquivalent: "")
        appMenu.addItem(NSMenuItem.separator())
        appMenu.addItem(withTitle: "Hide Flashy Eyes", action: #selector(NSApplication.hide(_:)), keyEquivalent: "h")
        appMenu.addItem(withTitle: "Hide Others", action: #selector(NSApplication.hideOtherApplications(_:)), keyEquivalent: "h")
        appMenu.addItem(NSMenuItem.separator())
        appMenu.addItem(withTitle: "Quit Flashy Eyes", action: #selector(NSApplication.terminate(_:)), keyEquivalent: "q")
        appMenuItem.submenu = appMenu
        mainMenu.addItem(appMenuItem)

        // View Menu (with Full Screen command)
        let viewMenuItem = NSMenuItem()
        let viewMenu = NSMenu(title: "View")
        let fullScreenItem = NSMenuItem(
            title: "Toggle Full Screen",
            action: #selector(NSWindow.toggleFullScreen(_:)),
            keyEquivalent: "f"
        )
        fullScreenItem.keyEquivalentModifierMask = [.control, .command]
        viewMenu.addItem(fullScreenItem)
        viewMenuItem.submenu = viewMenu
        mainMenu.addItem(viewMenuItem)

        // Tools Menu
        let toolsMenuItem = NSMenuItem()
        let toolsMenu = NSMenu(title: "Tools")

        let popoverItem = NSMenuItem(title: "Toggle Menu Bar Popover", action: #selector(toggleMenuBarPopoverAction), keyEquivalent: "p")
        popoverItem.keyEquivalentModifierMask = [.control, .command]
        popoverItem.target = self
        toolsMenu.addItem(popoverItem)

        let timerItem = NSMenuItem(title: "Toggle Timer / Stopwatch", action: #selector(toggleTimerAction), keyEquivalent: "t")
        timerItem.keyEquivalentModifierMask = [.control, .command]
        timerItem.target = self
        toolsMenu.addItem(timerItem)

        let overviewItem = NSMenuItem(title: "Productivity Overview", action: #selector(openOverviewAction), keyEquivalent: "1")
        overviewItem.target = self
        toolsMenu.addItem(overviewItem)

        let focusItem = NSMenuItem(title: "Focus Mode", action: #selector(openFocusAction), keyEquivalent: "2")
        focusItem.target = self
        toolsMenu.addItem(focusItem)

        toolsMenuItem.submenu = toolsMenu
        mainMenu.addItem(toolsMenuItem)

        // Window Menu
        let windowMenuItem = NSMenuItem()
        let windowMenu = NSMenu(title: "Window")
        windowMenu.addItem(withTitle: "Close Window", action: #selector(NSWindow.performClose(_:)), keyEquivalent: "w")
        windowMenu.addItem(withTitle: "Minimize", action: #selector(NSWindow.performMiniaturize(_:)), keyEquivalent: "m")
        windowMenu.addItem(withTitle: "Zoom", action: #selector(NSWindow.performZoom(_:)), keyEquivalent: "")
        windowMenuItem.submenu = windowMenu
        mainMenu.addItem(windowMenuItem)

        NSApplication.shared.mainMenu = mainMenu
    }

    @objc private func toggleMenuBarPopoverAction() {
        NotificationCenter.default.post(name: Notification.Name("FlashyEyesTogglePopover"), object: nil)
    }

    @objc private func toggleTimerAction() {
        PomodoroTimer.shared.toggle()
    }

    @objc private func openOverviewAction() {
        showDashboard(section: .overview)
    }

    @objc private func openFocusAction() {
        showDashboard(section: .focus)
    }
}
