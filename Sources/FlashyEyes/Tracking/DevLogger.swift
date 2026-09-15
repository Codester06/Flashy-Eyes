import Foundation

/// Centralized development logger for Flashy Eyes.
/// Outputs formatted, timestamped interaction logs directly to the Xcode Debug Console.
public struct DevLogger {
    private static let timeFormatter: DateFormatter = {
        let f = DateFormatter()
        f.dateFormat = "HH:mm:ss.SSS"
        return f
    }()

    public static func logClick(button: String, component: String = "UI", detail: String? = nil) {
        let timestamp = timeFormatter.string(from: Date())
        var message = "⚡ [FlashyEyes DevLog \(timestamp)] Clicked [\(component)]: \"\(button)\""
        if let detail = detail, !detail.isEmpty {
            message += " — \(detail)"
        }
        print(message)
    }

    public static func logAction(action: String, component: String = "App", detail: String? = nil) {
        let timestamp = timeFormatter.string(from: Date())
        var message = "⚡ [FlashyEyes DevLog \(timestamp)] Action [\(component)]: \"\(action)\""
        if let detail = detail, !detail.isEmpty {
            message += " — \(detail)"
        }
        print(message)
    }
}
