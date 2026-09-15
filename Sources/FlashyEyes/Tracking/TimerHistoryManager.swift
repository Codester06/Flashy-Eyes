import Foundation
import SwiftUI

public struct TimerSessionRecord: Identifiable, Codable {
    public let id: UUID
    public let timestamp: Date
    public let mode: String
    public let phase: String
    public let durationMinutes: Double
    public let isCompleted: Bool

    public init(id: UUID = UUID(), timestamp: Date = Date(), mode: String, phase: String, durationMinutes: Double, isCompleted: Bool) {
        self.id = id
        self.timestamp = timestamp
        self.mode = mode
        self.phase = phase
        self.durationMinutes = durationMinutes
        self.isCompleted = isCompleted
    }

    public var formattedDate: String {
        let formatter = DateFormatter()
        formatter.dateStyle = .medium
        formatter.timeStyle = .short
        return formatter.string(from: timestamp)
    }

    public var formattedDuration: String {
        let totalMins = Int(durationMinutes)
        let hours = totalMins / 60
        let mins = totalMins % 60
        if hours > 0 {
            return "\(hours)h \(mins)m"
        } else {
            return "\(max(1, mins))m"
        }
    }
}

public struct DailyTimerProgress: Identifiable {
    public var id: String { dayLabel }
    public let date: Date
    public let dayLabel: String
    public let totalMinutes: Double
    public let completedSessionsCount: Int
}

public class TimerHistoryManager: ObservableObject {
    public static let shared = TimerHistoryManager()

    @Published public var records: [TimerSessionRecord] = []

    private let fileURL: URL

    private init() {
        let homeDir = FileManager.default.homeDirectoryForCurrentUser
        let dir = homeDir.appendingPathComponent(".flashyeyes", isDirectory: true)
        try? FileManager.default.createDirectory(at: dir, withIntermediateDirectories: true)
        self.fileURL = dir.appendingPathComponent("timer_history.json")
        loadRecords()
    }

    public func logSession(mode: String, phase: String, durationMinutes: Double, isCompleted: Bool) {
        guard durationMinutes >= 0.5 else { return }
        let record = TimerSessionRecord(
            timestamp: Date(),
            mode: mode,
            phase: phase,
            durationMinutes: durationMinutes,
            isCompleted: isCompleted
        )
        records.insert(record, at: 0)
        saveRecords()
    }

    public func dailyProgress(days: Int = 7) -> [DailyTimerProgress] {
        let calendar = Calendar.current
        let today = Date()
        let dayFormatter = DateFormatter()
        dayFormatter.dateFormat = "EEE"

        var progress: [DailyTimerProgress] = []
        for offset in (0..<days).reversed() {
            guard let date = calendar.date(byAdding: .day, value: -offset, to: today) else { continue }
            let dayRecords = records.filter { calendar.isDate($0.timestamp, inSameDayAs: date) }
            let totalMins = dayRecords.reduce(0.0) { $0 + $1.durationMinutes }
            let completedCount = dayRecords.filter { $0.isCompleted }.count
            let label = dayFormatter.string(from: date)

            progress.append(DailyTimerProgress(
                date: date,
                dayLabel: label,
                totalMinutes: totalMins,
                completedSessionsCount: completedCount
            ))
        }
        return progress
    }

    public var totalTimerMinutes: Double {
        records.reduce(0.0) { $0 + $1.durationMinutes }
    }

    public var completedSessionsCount: Int {
        records.filter { $0.isCompleted }.count
    }

    public var todayTimerMinutes: Double {
        let calendar = Calendar.current
        let today = Date()
        return records.filter { calendar.isDate($0.timestamp, inSameDayAs: today) }.reduce(0.0) { $0 + $1.durationMinutes }
    }

    public var currentStreakDays: Int {
        let calendar = Calendar.current
        var streak = 0
        var checkDate = Date()

        while true {
            let hasSession = records.contains { calendar.isDate($0.timestamp, inSameDayAs: checkDate) && $0.durationMinutes >= 10 }
            if hasSession {
                streak += 1
                guard let prev = calendar.date(byAdding: .day, value: -1, to: checkDate) else { break }
                checkDate = prev
            } else {
                if streak == 0 {
                    guard let yesterday = calendar.date(byAdding: .day, value: -1, to: checkDate) else { break }
                    let yesterdayHas = records.contains { calendar.isDate($0.timestamp, inSameDayAs: yesterday) && $0.durationMinutes >= 10 }
                    if yesterdayHas {
                        checkDate = yesterday
                        continue
                    }
                }
                break
            }
        }
        return streak
    }

    private func loadRecords() {
        guard FileManager.default.fileExists(atPath: fileURL.path),
              let data = try? Data(contentsOf: fileURL),
              let loaded = try? JSONDecoder().decode([TimerSessionRecord].self, from: data) else {
            seedFromCSV()
            return
        }
        self.records = loaded.sorted { $0.timestamp > $1.timestamp }
    }

    private func seedFromCSV() {
        let calendar = Calendar.current
        let today = Date()
        var seeded: [TimerSessionRecord] = []

        for offset in 0..<30 {
            guard let date = calendar.date(byAdding: .day, value: -offset, to: today) else { continue }
            let events = CSVLogger.shared.readEvents(for: date)
            for ev in events where ev.appName.contains("Focus") || ev.appName.contains("Pomodoro") {
                let mins = ev.durationSeconds / 60.0
                if mins >= 1.0 {
                    seeded.append(TimerSessionRecord(
                        timestamp: ev.timestamp,
                        mode: "Pomodoro",
                        phase: "Focus",
                        durationMinutes: mins,
                        isCompleted: true
                    ))
                }
            }
        }

        if !seeded.isEmpty {
            self.records = seeded.sorted { $0.timestamp > $1.timestamp }
            saveRecords()
        }
    }

    private func saveRecords() {
        if let data = try? JSONEncoder().encode(records) {
            try? data.write(to: fileURL)
        }
    }
}
