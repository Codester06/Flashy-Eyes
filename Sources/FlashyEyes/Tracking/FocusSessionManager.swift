import Foundation
import SwiftUI
import Combine

public struct FocusTask: Identifiable, Codable, Equatable {
    public var id: UUID
    public var title: String
    public var isCompleted: Bool

    public init(id: UUID = UUID(), title: String, isCompleted: Bool = false) {
        self.id = id
        self.title = title
        self.isCompleted = isCompleted
    }
}

public class FocusSessionManager: ObservableObject {
    public static let shared = FocusSessionManager()

    // MARK: - Published Properties
    @Published public var sessionGoal: String {
        didSet {
            UserDefaults.standard.set(sessionGoal, forKey: "FocusModeSessionGoal")
        }
    }

    @Published public var tasks: [FocusTask] {
        didSet {
            saveTasks()
        }
    }

    @Published public var scratchpadNotes: String {
        didSet {
            UserDefaults.standard.set(scratchpadNotes, forKey: "FocusModeScratchpadNotes")
        }
    }

    @Published public var isDistractionBlockerActive: Bool {
        didSet {
            UserDefaults.standard.set(isDistractionBlockerActive, forKey: "FocusModeDNDActive")
        }
    }

    @Published public var isZenMode: Bool = false
    @Published public var showBreakPrompt: Bool = false
    @Published public var breakPromptTitle: String = "Time for a Rejuvenating Break!"
    @Published public var breakPromptMessage: String = "Take a breath, stretch your spine, and hydrate before your next sprint."

    // Session stats
    @Published public var todayFocusMinutes: Int = 0
    @Published public var activeStreakDays: Int = 1
    @Published public var weeklyFocusHours: Double = 0.0

    private var cancellables = Set<AnyCancellable>()

    private init() {
        self.sessionGoal = UserDefaults.standard.string(forKey: "FocusModeSessionGoal") ?? ""
        self.scratchpadNotes = UserDefaults.standard.string(forKey: "FocusModeScratchpadNotes") ?? ""
        self.isDistractionBlockerActive = UserDefaults.standard.bool(forKey: "FocusModeDNDActive")

        if let data = UserDefaults.standard.data(forKey: "FocusModeTasks"),
           let decoded = try? JSONDecoder().decode([FocusTask].self, from: data) {
            self.tasks = decoded
        } else {
            self.tasks = [
                FocusTask(title: "Define today's core objective", isCompleted: true),
                FocusTask(title: "Eliminate immediate distractions", isCompleted: false)
            ]
        }

        refreshStats()

        // Observe Pomodoro completion notifications to trigger break reminder prompts
        NotificationCenter.default.publisher(for: Notification.Name("PomodoroTimerFinished"))
            .receive(on: RunLoop.main)
            .sink { [weak self] _ in
                self?.handleSessionFinished()
            }
            .store(in: &cancellables)

        // Observe 12:00 AM midnight reset notification
        NotificationCenter.default.publisher(for: .dailyMetricsDidReset)
            .receive(on: RunLoop.main)
            .sink { [weak self] _ in
                self?.refreshStats()
            }
            .store(in: &cancellables)
    }

    private func saveTasks() {
        if let encoded = try? JSONEncoder().encode(tasks) {
            UserDefaults.standard.set(encoded, forKey: "FocusModeTasks")
        }
    }

    public func addTask(title: String) {
        let trimmed = title.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !trimmed.isEmpty else { return }
        tasks.append(FocusTask(title: trimmed, isCompleted: false))
    }

    public func toggleTask(id: UUID) {
        if let idx = tasks.firstIndex(where: { $0.id == id }) {
            tasks[idx].isCompleted.toggle()
        }
    }

    public func deleteTask(id: UUID) {
        tasks.removeAll(where: { $0.id == id })
    }

    public func clearCompletedTasks() {
        tasks.removeAll(where: { $0.isCompleted })
    }

    public func toggleZenMode() {
        withAnimation(.spring(response: 0.35, dampingFraction: 0.8)) {
            isZenMode.toggle()
        }
    }

    private func handleSessionFinished() {
        refreshStats()
        breakPromptTitle = "Focus Sprint Complete! 🎉"
        breakPromptMessage = "You've successfully finished your session. Step away from the screen, hydrate, and enjoy a well-deserved 5-minute break."
        withAnimation(.spring(response: 0.35, dampingFraction: 0.8)) {
            showBreakPrompt = true
        }
    }

    public func refreshStats() {
        let events = CSVLogger.shared.readEvents(for: Date())
        let prodSeconds = events.filter { $0.category == .productive }.reduce(0.0) { $0 + $1.durationSeconds }
        todayFocusMinutes = Int(prodSeconds / 60)

        let cal = Calendar.current
        let weekAgo = cal.date(byAdding: .day, value: -7, to: Date()) ?? Date()
        let weekEvents = CSVLogger.shared.readEvents(from: weekAgo, to: Date())
        let weekProdSeconds = weekEvents.filter { $0.category == .productive }.reduce(0.0) { $0 + $1.durationSeconds }
        weeklyFocusHours = (weekProdSeconds / 3600.0 * 10).rounded() / 10

        // Streak calculation (days with >= 15 mins of productive work)
        var streak = 0
        for dayOffset in 0..<30 {
            guard let checkDate = cal.date(byAdding: .day, value: -dayOffset, to: Date()) else { break }
            let dayEvents = CSVLogger.shared.readEvents(for: checkDate)
            let prodMins = dayEvents.filter { $0.category == .productive }.reduce(0.0) { $0 + $1.durationSeconds } / 60
            if prodMins >= 15 || dayOffset == 0 {
                if prodMins >= 15 { streak += 1 }
            } else {
                break
            }
        }
        activeStreakDays = max(1, streak)
    }
}
