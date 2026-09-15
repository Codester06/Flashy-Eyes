import Foundation

public class CSVLogger {
    public static let shared = CSVLogger()

    private let fileManager = FileManager.default
    private let logsDirectory: URL
    private let diskQueue = DispatchQueue(label: "com.flashyeyes.csvlogger.disk", qos: .utility)
    private let cacheLock = NSLock()

    // In-memory cache keyed by date string (YYYY-MM-DD)
    private var memoryCache: [String: [ActivityEvent]] = [:]

    public static let dateFormatter: DateFormatter = {
        let formatter = DateFormatter()
        formatter.dateFormat = "yyyy-MM-dd"
        formatter.timeZone = TimeZone.current
        return formatter
    }()

    private let csvHeader = "timestamp,appName,windowTitle,category,durationSeconds\n"

    public init() {
        let homeDir = fileManager.homeDirectoryForCurrentUser
        let baseDir = homeDir.appendingPathComponent(".flashyeyes", isDirectory: true)
        self.logsDirectory = baseDir.appendingPathComponent("logs", isDirectory: true)

        if !fileManager.fileExists(atPath: logsDirectory.path) {
            try? fileManager.createDirectory(at: logsDirectory, withIntermediateDirectories: true)
        }

        // Preload today and past 7 days into memory cache in background
        diskQueue.async { [weak self] in
            guard let self = self else { return }
            let calendar = Calendar.current
            let today = Date()
            for offset in 0..<30 {
                if let d = calendar.date(byAdding: .day, value: -offset, to: today) {
                    _ = self.loadFromDiskIntoCache(for: d)
                }
            }
        }
    }

    private func fileURL(for date: Date) -> URL {
        let filename = Self.dateFormatter.string(from: date) + ".csv"
        return logsDirectory.appendingPathComponent(filename)
    }

    public func log(event: ActivityEvent) {
        let dateKey = Self.dateFormatter.string(from: event.timestamp)

        // 1. Immediately store in memory cache (thread-safe, 0ms latency)
        cacheLock.lock()
        var events = memoryCache[dateKey] ?? []
        events.append(event)
        memoryCache[dateKey] = events
        cacheLock.unlock()

        // 2. Asynchronously persist to disk without blocking UI
        diskQueue.async { [weak self] in
            guard let self = self else { return }
            let url = self.fileURL(for: event.timestamp)
            let row = event.toCSVRow()

            if !self.fileManager.fileExists(atPath: url.path) {
                let initialContent = self.csvHeader + row
                try? initialContent.write(to: url, atomically: true, encoding: .utf8)
            } else {
                if let fileHandle = try? FileHandle(forWritingTo: url) {
                    fileHandle.seekToEndOfFile()
                    if let data = row.data(using: .utf8) {
                        fileHandle.write(data)
                    }
                    try? fileHandle.close()
                }
            }
        }
    }

    public func readEvents(for date: Date) -> [ActivityEvent] {
        let dateKey = Self.dateFormatter.string(from: date)

        cacheLock.lock()
        if let cached = memoryCache[dateKey] {
            cacheLock.unlock()
            return cached
        }
        cacheLock.unlock()

        // Cache miss: load from disk
        return loadFromDiskIntoCache(for: date)
    }

    @discardableResult
    private func loadFromDiskIntoCache(for date: Date) -> [ActivityEvent] {
        let dateKey = Self.dateFormatter.string(from: date)
        let url = fileURL(for: date)

        guard fileManager.fileExists(atPath: url.path),
              let content = try? String(contentsOf: url, encoding: .utf8) else {
            cacheLock.lock()
            memoryCache[dateKey] = []
            cacheLock.unlock()
            return []
        }

        var events: [ActivityEvent] = []
        let lines = content.components(separatedBy: .newlines)
        for (index, line) in lines.enumerated() {
            let trimmed = line.trimmingCharacters(in: .whitespacesAndNewlines)
            if index == 0 && trimmed.starts(with: "timestamp") {
                continue
            }
            if trimmed.isEmpty { continue }
            if let event = ActivityEvent.fromCSVRow(trimmed) {
                events.append(event)
            }
        }

        cacheLock.lock()
        memoryCache[dateKey] = events
        cacheLock.unlock()

        return events
    }

    public func readEvents(from startDate: Date, to endDate: Date) -> [ActivityEvent] {
        var allEvents: [ActivityEvent] = []
        let calendar = Calendar.current
        var current = calendar.startOfDay(for: startDate)
        let end = calendar.startOfDay(for: endDate)

        while current <= end {
            allEvents.append(contentsOf: readEvents(for: current))
            guard let next = calendar.date(byAdding: .day, value: 1, to: current) else { break }
            current = next
        }

        return allEvents
    }

    public func exportLogs(days: Int = 7) -> Result<URL, Error> {
        let homeDir = fileManager.homeDirectoryForCurrentUser
        let exportDir = homeDir.appendingPathComponent("Desktop/FlashyEyes Export", isDirectory: true)

        do {
            if !fileManager.fileExists(atPath: exportDir.path) {
                try fileManager.createDirectory(at: exportDir, withIntermediateDirectories: true)
            }

            let calendar = Calendar.current
            let today = Date()
            var copiedCount = 0

            for dayOffset in 0..<days {
                guard let targetDate = calendar.date(byAdding: .day, value: -dayOffset, to: today) else { continue }
                let sourceFile = fileURL(for: targetDate)
                if fileManager.fileExists(atPath: sourceFile.path) {
                    let destFile = exportDir.appendingPathComponent(sourceFile.lastPathComponent)
                    if fileManager.fileExists(atPath: destFile.path) {
                        try? fileManager.removeItem(at: destFile)
                    }
                    try fileManager.copyItem(at: sourceFile, to: destFile)
                    copiedCount += 1
                }
            }

            return .success(exportDir)
        } catch {
            return .failure(error)
        }
    }
}
