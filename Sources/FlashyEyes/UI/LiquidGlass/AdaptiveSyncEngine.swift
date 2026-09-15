import AppKit
import SwiftUI
import Combine

/// Adaptive Sync Engine dynamically reads the hardware display refresh rate
/// (e.g., 60Hz vs 120Hz ProMotion) and scales all layout spring curves,
/// view dampening matrices, and micro-interaction timing.
public class AdaptiveSyncEngine: ObservableObject {
    public static let shared = AdaptiveSyncEngine()

    @Published public private(set) var refreshRate: Double = 60.0
    @Published public private(set) var isProMotion: Bool = false
    @Published public private(set) var frameBudgetMs: Double = 16.67

    private var cancellables = Set<AnyCancellable>()

    private init() {
        updateRefreshRate()

        // Observe screen configuration or parameter changes (e.g. dragging between 120Hz built-in & 60Hz external display)
        NotificationCenter.default.publisher(for: NSApplication.didChangeScreenParametersNotification)
            .receive(on: RunLoop.main)
            .sink { [weak self] _ in
                self?.updateRefreshRate()
            }
            .store(in: &cancellables)
    }

    public func updateRefreshRate() {
        let currentScreen = NSScreen.main
        var detectedRate: Double = 60.0

        if #available(macOS 12.0, *), let maxFps = currentScreen?.maximumFramesPerSecond, maxFps > 0 {
            detectedRate = Double(maxFps)
        } else if let screen = currentScreen,
                  let screenNumber = screen.deviceDescription[NSDeviceDescriptionKey("NSScreenNumber")] as? CGDirectDisplayID {
            if let mode = CGDisplayCopyDisplayMode(screenNumber) {
                let rate = mode.refreshRate
                if rate > 0 {
                    detectedRate = rate
                }
            }
        }

        self.refreshRate = detectedRate
        self.isProMotion = detectedRate >= 100.0
        self.frameBudgetMs = 1000.0 / max(30.0, detectedRate)
    }

    // MARK: - Scaled Spring Physics Curves

    /// Fluid structural spring for pane layout shifts & matched geometry transitions
    public var fluidSpring: Animation {
        if isProMotion {
            return .spring(response: 0.28, dampingFraction: 0.82, blendDuration: 0.08)
        } else {
            return .spring(response: 0.36, dampingFraction: 0.86, blendDuration: 0.12)
        }
    }

    /// Snappy responsive spring for navigation pills, buttons, and mode switches
    public var snappySpring: Animation {
        if isProMotion {
            return .spring(response: 0.22, dampingFraction: 0.78, blendDuration: 0.05)
        } else {
            return .spring(response: 0.28, dampingFraction: 0.82, blendDuration: 0.08)
        }
    }

    /// Bouncy tactile spring for task completion checkboxes & metric punch pops
    public var popSpring: Animation {
        if isProMotion {
            return .spring(response: 0.30, dampingFraction: 0.62, blendDuration: 0.06)
        } else {
            return .spring(response: 0.36, dampingFraction: 0.68, blendDuration: 0.10)
        }
    }

    /// Micro-spring for cursor hover highlights and specular glints
    public var hoverSpring: Animation {
        if isProMotion {
            return .spring(response: 0.18, dampingFraction: 0.80)
        } else {
            return .spring(response: 0.24, dampingFraction: 0.84)
        }
    }
}

// MARK: - SwiftUI Environment Integration

private struct AdaptiveSyncKey: EnvironmentKey {
    static let defaultValue: AdaptiveSyncEngine = .shared
}

extension EnvironmentValues {
    public var adaptiveSync: AdaptiveSyncEngine {
        get { self[AdaptiveSyncKey.self] }
        set { self[AdaptiveSyncKey.self] = newValue }
    }
}
