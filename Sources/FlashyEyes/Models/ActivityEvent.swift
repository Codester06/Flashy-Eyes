import Foundation

public struct ActivityEvent: Identifiable, Codable {
    public var id: UUID
    public var timestamp: Date
    public var appName: String
    public var windowTitle: String
    public var category: AppCategory
    public var durationSeconds: TimeInterval

    public init(
        id: UUID = UUID(),
        timestamp: Date,
        appName: String,
        windowTitle: String = "",
        category: AppCategory,
        durationSeconds: TimeInterval
    ) {
        self.id = id
        self.timestamp = timestamp
        self.appName = appName
        self.windowTitle = windowTitle
        self.category = category
        self.durationSeconds = durationSeconds
    }

    public static let isoDateFormatter: ISO8601DateFormatter = {
        let formatter = ISO8601DateFormatter()
        formatter.formatOptions = [.withInternetDateTime, .withFractionalSeconds]
        return formatter
    }()

    public static let fallbackDateFormatter: ISO8601DateFormatter = {
        let formatter = ISO8601DateFormatter()
        formatter.formatOptions = [.withInternetDateTime]
        return formatter
    }()

    public static func parseDate(_ string: String) -> Date? {
        if let date = isoDateFormatter.date(from: string) {
            return date
        }
        return fallbackDateFormatter.date(from: string)
    }

    /// Serializes event into CSV row: timestamp,appName,windowTitle,category,durationSeconds
    public func toCSVRow() -> String {
        let dateStr = ActivityEvent.isoDateFormatter.string(from: timestamp)
        let escapedApp = escapeCSV(appName)
        let escapedTitle = escapeCSV(windowTitle)
        let categoryStr = category.rawValue
        let durationStr = String(format: "%.1f", durationSeconds)
        return "\(dateStr),\(escapedApp),\(escapedTitle),\(categoryStr),\(durationStr)\n"
    }

    public static func fromCSVRow(_ row: String) -> ActivityEvent? {
        let columns = parseCSVRow(row)
        guard columns.count >= 5 else { return nil }

        guard let date = parseDate(columns[0]) else { return nil }
        let app = columns[1]
        let title = columns[2]
        let category = AppCategory(rawValue: columns[3]) ?? .neutral
        let duration = Double(columns[4]) ?? 0.0

        return ActivityEvent(
            timestamp: date,
            appName: app,
            windowTitle: title,
            category: category,
            durationSeconds: duration
        )
    }

    private func escapeCSV(_ text: String) -> String {
        if text.contains(",") || text.contains("\"") || text.contains("\n") {
            let escaped = text.replacingOccurrences(of: "\"", with: "\"\"")
            return "\"\(escaped)\""
        }
        return text
    }

    private static func parseCSVRow(_ line: String) -> [String] {
        var results = [String]()
        var current = ""
        var insideQuotes = false
        var iterator = line.makeIterator()

        while let char = iterator.next() {
            if char == "\"" {
                insideQuotes.toggle()
            } else if char == "," && !insideQuotes {
                results.append(current.trimmingCharacters(in: .whitespacesAndNewlines))
                current = ""
            } else {
                current.append(char)
            }
        }
        results.append(current.trimmingCharacters(in: .whitespacesAndNewlines))
        return results
    }
}
