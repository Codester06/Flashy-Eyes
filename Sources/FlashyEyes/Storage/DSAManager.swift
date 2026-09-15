import Foundation
import SwiftUI

// MARK: - Dedicated DSA Persistence & State Manager

public class DSAManager: ObservableObject {
    public static let shared = DSAManager()

    @Published public var problems: [DSAProblem] = []
    @Published public var dailyGoal: Int = 3

    // LeetCode Integration State
    @Published public var leetcodeUsername: String = ""
    @Published public var lastSyncedAt: Date? = nil
    @Published public var autoSyncEnabled: Bool = true
    @Published public var leetcodeStats: LeetCodeStats? = nil
    @Published public var isSyncingLeetCode: Bool = false
    @Published public var syncStatusMessage: String? = nil

    private let fileManager = FileManager.default
    private let storageURL: URL
    private var autoSyncTimer: Timer? = nil

    private struct DSADataEnvelope: Codable {
        var dailyGoal: Int
        var problems: [DSAProblem]
        var leetcodeUsername: String?
        var lastSyncedAt: Date?
        var autoSyncEnabled: Bool?
        var leetcodeStats: LeetCodeStats?
    }

    public init() {
        let homeDir = fileManager.homeDirectoryForCurrentUser
        let baseDir = homeDir.appendingPathComponent(".flashyeyes", isDirectory: true)
        if !fileManager.fileExists(atPath: baseDir.path) {
            try? fileManager.createDirectory(at: baseDir, withIntermediateDirectories: true)
        }
        self.storageURL = baseDir.appendingPathComponent("dsa_tracker.json")

        load()

        // Seed with standard starter problems if new
        if problems.isEmpty {
            seedInitialProblems()
        }

        // Start background auto-sync timer
        setupAutoSyncTimer()
    }

    deinit {
        autoSyncTimer?.invalidate()
    }

    // MARK: - Persistence
    public func save() {
        let envelope = DSADataEnvelope(
            dailyGoal: dailyGoal,
            problems: problems,
            leetcodeUsername: leetcodeUsername.isEmpty ? nil : leetcodeUsername,
            lastSyncedAt: lastSyncedAt,
            autoSyncEnabled: autoSyncEnabled,
            leetcodeStats: leetcodeStats
        )
        let encoder = JSONEncoder()
        encoder.outputFormatting = [.prettyPrinted, .sortedKeys]
        encoder.dateEncodingStrategy = .iso8601
        if let data = try? encoder.encode(envelope) {
            try? data.write(to: storageURL, options: .atomic)
        }
        objectWillChange.send()
    }

    private func load() {
        guard fileManager.fileExists(atPath: storageURL.path),
              let data = try? Data(contentsOf: storageURL) else { return }

        let decoder = JSONDecoder()
        decoder.dateDecodingStrategy = .iso8601
        if let envelope = try? decoder.decode(DSADataEnvelope.self, from: data) {
            self.dailyGoal = envelope.dailyGoal
            self.problems = envelope.problems
            self.leetcodeUsername = envelope.leetcodeUsername ?? ""
            self.lastSyncedAt = envelope.lastSyncedAt
            self.autoSyncEnabled = envelope.autoSyncEnabled ?? true
            self.leetcodeStats = envelope.leetcodeStats
        }
    }

    private func seedInitialProblems() {
        let calendar = Calendar.current
        let today = Date()
        let yesterday = calendar.date(byAdding: .day, value: -1, to: today) ?? today
        let twoDaysAgo = calendar.date(byAdding: .day, value: -2, to: today) ?? today

        self.problems = [
            DSAProblem(
                title: "Two Sum",
                problemNumber: "1",
                platform: .leetcode,
                difficulty: .easy,
                topic: .arrays,
                dateSolved: twoDaysAgo,
                timeSpentMinutes: 12,
                approachNotes: "Single-pass hash table storing element value to index mapping.",
                timeComplexity: "O(n)",
                spaceComplexity: "O(n)",
                needsReview: false
            ),
            DSAProblem(
                title: "Valid Parentheses",
                problemNumber: "20",
                platform: .leetcode,
                difficulty: .easy,
                topic: .stackQueue,
                dateSolved: twoDaysAgo,
                timeSpentMinutes: 10,
                approachNotes: "LIFO stack verifying matching opening/closing brackets.",
                timeComplexity: "O(n)",
                spaceComplexity: "O(n)",
                needsReview: false
            ),
            DSAProblem(
                title: "3Sum",
                problemNumber: "15",
                platform: .leetcode,
                difficulty: .medium,
                topic: .twoPointers,
                dateSolved: yesterday,
                timeSpentMinutes: 28,
                approachNotes: "Sort array first, fix one element, use two pointers for the remaining pair. Skip duplicates.",
                timeComplexity: "O(n²)",
                spaceComplexity: "O(1)",
                needsReview: true
            ),
            DSAProblem(
                title: "Number of Islands",
                problemNumber: "200",
                platform: .leetcode,
                difficulty: .medium,
                topic: .graphs,
                dateSolved: yesterday,
                timeSpentMinutes: 24,
                approachNotes: "Grid traversal with DFS marking visited land '0' in-place.",
                timeComplexity: "O(m × n)",
                spaceComplexity: "O(m × n)",
                needsReview: false
            ),
            DSAProblem(
                title: "Coin Change",
                problemNumber: "322",
                platform: .leetcode,
                difficulty: .medium,
                topic: .dynamicProgramming,
                dateSolved: today,
                timeSpentMinutes: 32,
                approachNotes: "Bottom-up 1D DP array. dp[i] = min(dp[i], dp[i - coin] + 1).",
                timeComplexity: "O(amount × coins)",
                spaceComplexity: "O(amount)",
                needsReview: true
            ),
            DSAProblem(
                title: "LRU Cache",
                problemNumber: "146",
                platform: .leetcode,
                difficulty: .medium,
                topic: .linkedList,
                dateSolved: today,
                timeSpentMinutes: 40,
                approachNotes: "Doubly linked list combined with hash map for O(1) get and put.",
                timeComplexity: "O(1)",
                spaceComplexity: "O(capacity)",
                needsReview: false
            )
        ]
        save()
    }

    // MARK: - Problem Management Actions
    public func addProblem(_ problem: DSAProblem) {
        problems.insert(problem, at: 0)
        save()
    }

    public func updateProblem(_ problem: DSAProblem) {
        if let idx = problems.firstIndex(where: { $0.id == problem.id }) {
            problems[idx] = problem
            save()
        }
    }

    public func deleteProblem(id: UUID) {
        problems.removeAll { $0.id == id }
        save()
    }

    public func toggleNeedsReview(id: UUID) {
        if let idx = problems.firstIndex(where: { $0.id == id }) {
            problems[idx].needsReview.toggle()
            save()
        }
    }

    public func setDailyGoal(_ count: Int) {
        dailyGoal = max(1, count)
        save()
    }

    // MARK: - Live Computed Analytics
    public var todaySolvedCount: Int {
        let calendar = Calendar.current
        return problems.filter { calendar.isDateInToday($0.dateSolved) }.count
    }

    public var totalSolvedCount: Int {
        problems.count
    }

    public var easyCount: Int {
        problems.filter { $0.difficulty == .easy }.count
    }

    public var mediumCount: Int {
        problems.filter { $0.difficulty == .medium }.count
    }

    public var hardCount: Int {
        problems.filter { $0.difficulty == .hard }.count
    }

    public var reviewCount: Int {
        problems.filter { $0.needsReview }.count
    }

    public var averageTimeMinutes: Int {
        guard !problems.isEmpty else { return 0 }
        let total = problems.reduce(0) { $0 + $1.timeSpentMinutes }
        return total / problems.count
    }

    public var streakDays: Int {
        let calendar = Calendar.current
        let today = calendar.startOfDay(for: Date())

        // Collect unique days with solved problems
        let daysWithSolves = Set(problems.map { calendar.startOfDay(for: $0.dateSolved) })

        var streak = 0
        var currentDay = today

        // If today has no problem yet, check from yesterday so streak doesn't immediately break in the morning
        if !daysWithSolves.contains(today) {
            guard let yesterday = calendar.date(byAdding: .day, value: -1, to: today),
                  daysWithSolves.contains(yesterday) else {
                return 0
            }
            currentDay = yesterday
        }

        while daysWithSolves.contains(currentDay) {
            streak += 1
            guard let previous = calendar.date(byAdding: .day, value: -1, to: currentDay) else { break }
            currentDay = previous
        }

        return streak
    }

    public var topicCounts: [(topic: DSATopic, count: Int)] {
        var dict: [DSATopic: Int] = [:]
        for p in problems {
            dict[p.topic, default: 0] += 1
        }
        return dict.map { (topic: $0.key, count: $0.value) }
            .sorted { $0.count > $1.count }
    }

    // MARK: - Spaced Repetition (SRS) Engine
    public var problemsDueForReview: [DSAProblem] {
        problems.filter { $0.isDueForReview }
    }

    public func recordRecallResult(problemId: UUID, rating: RecallRating) {
        guard let idx = problems.firstIndex(where: { $0.id == problemId }) else { return }
        let now = Date()
        let nextIntervalDays = rating.nextReviewDays
        let nextDate = Calendar.current.date(byAdding: .day, value: nextIntervalDays, to: now)

        problems[idx].nextReviewDate = nextDate
        problems[idx].reviewRepetitions += 1

        if rating == .easy && problems[idx].reviewRepetitions >= 3 {
            // Mastered!
            problems[idx].needsReview = false
        } else {
            problems[idx].needsReview = true
        }
        save()
    }

    // MARK: - Pattern Roadmap Analytics
    public struct PatternStat: Identifiable {
        public var id: String { pattern.rawValue }
        public let pattern: DSAPattern
        public let solvedCount: Int
        public let benchmarkCount: Int
        public var percentage: Double {
            min(1.0, Double(solvedCount) / max(1.0, Double(benchmarkCount)))
        }
    }

    public var patternStats: [PatternStat] {
        var patternCounts: [DSAPattern: Int] = [:]
        for p in problems {
            if let pat = p.algorithmPattern {
                patternCounts[pat, default: 0] += 1
            } else {
                // Infer pattern from topic or title
                if let inferred = inferPattern(from: p) {
                    patternCounts[inferred, default: 0] += 1
                }
            }
        }
        return DSAPattern.allCases.map { pat in
            PatternStat(
                pattern: pat,
                solvedCount: patternCounts[pat] ?? 0,
                benchmarkCount: pat.targetBenchmark
            )
        }
    }

    private func inferPattern(from problem: DSAProblem) -> DSAPattern? {
        let text = "\(problem.title) \(problem.approachNotes) \(problem.topic.rawValue)".lowercased()
        if text.contains("window") || problem.topic == .slidingWindow { return .slidingWindow }
        if text.contains("two pointer") || problem.topic == .twoPointers { return .twoPointers }
        if text.contains("monotonic") { return .monotonicStack }
        if text.contains("binary search") || problem.topic == .binarySearch { return .binarySearch }
        if text.contains("slow") || text.contains("cycle") || text.contains("tortoise") { return .fastSlowPointers }
        if text.contains("tree") || text.contains("bfs") || text.contains("dfs") || problem.topic == .trees { return .treesBfsDfs }
        if text.contains("heap") || text.contains("priority") || text.contains("top k") || problem.topic == .heap { return .heapTopK }
        if text.contains("backtrack") || text.contains("permutation") || text.contains("subset") || problem.topic == .backtracking { return .backtracking }
        if text.contains("2d") || text.contains("grid") || text.contains("lcs") || text.contains("knapsack") { return .dynamicProg2D }
        if text.contains("dp") || text.contains("dynamic") || problem.topic == .dynamicProgramming { return .dynamicProg1D }
        if text.contains("graph") || text.contains("union") || text.contains("topological") || problem.topic == .graphs { return .graphsUnionFind }
        if text.contains("greedy") || text.contains("interval") || problem.topic == .greedy || problem.topic == .intervals { return .greedyIntervals }
        return nil
    }

    // MARK: - Export Utilities
    public func exportMarkdown() -> String {
        var md = "# Flashy Eyes - DSA Solved Problem Log\n\n"
        md += "Generated on: \(Date().formatted())\n"
        md += "Total Solved: \(totalSolvedCount) | Daily Goal: \(dailyGoal) | Streak: \(streakDays) days\n\n"
        md += "| # | Title | Platform | Difficulty | Topic | Time Spent | Complexities | Notes |\n"
        md += "|---|-------|----------|------------|-------|------------|--------------|-------|\n"

        for p in problems {
            let comp = "T: \(p.timeComplexity) / S: \(p.spaceComplexity)"
            let notes = p.approachNotes.replacingOccurrences(of: "|", with: "/")
            md += "| \(p.problemNumber.isEmpty ? "-" : p.problemNumber) | \(p.title) | \(p.platform.rawValue) | \(p.difficulty.rawValue) | \(p.topic.rawValue) | \(p.timeSpentMinutes)m | \(comp) | \(notes) |\n"
        }
        return md
    }

    // MARK: - LeetCode Integration Actions

    private func setupAutoSyncTimer() {
        autoSyncTimer?.invalidate()
        // Check every 15 minutes (900 seconds)
        autoSyncTimer = Timer.scheduledTimer(withTimeInterval: 900, repeats: true) { [weak self] _ in
            guard let self = self, self.autoSyncEnabled, !self.leetcodeUsername.isEmpty else { return }
            Task { @MainActor in
                _ = await self.syncLeetCodeNow()
            }
        }
    }

    @MainActor
    public func connectLeetCode(username: String) async -> (success: Bool, message: String) {
        let cleanUsername = username.trimmingCharacters(in: .whitespacesAndNewlines).replacingOccurrences(of: "@", with: "")
        guard !cleanUsername.isEmpty else {
            return (false, "Please enter a valid LeetCode username.")
        }

        self.isSyncingLeetCode = true
        self.syncStatusMessage = "Connecting to LeetCode @\(cleanUsername)..."

        do {
            let (newProblems, stats) = try await LeetCodeSyncService.shared.syncLeetCodeSubmissions(
                username: cleanUsername,
                existingProblems: self.problems
            )

            self.leetcodeUsername = cleanUsername
            self.leetcodeStats = stats
            self.lastSyncedAt = Date()

            if !newProblems.isEmpty {
                self.problems.insert(contentsOf: newProblems, at: 0)
                self.syncStatusMessage = "Connected! Imported \(newProblems.count) recent problem\(newProblems.count == 1 ? "" : "s")."
            } else {
                self.syncStatusMessage = "Connected to @\(cleanUsername)! Profile synced."
            }

            self.save()
            self.isSyncingLeetCode = false
            return (true, self.syncStatusMessage ?? "Connected successfully!")
        } catch {
            self.isSyncingLeetCode = false
            self.syncStatusMessage = error.localizedDescription
            return (false, error.localizedDescription)
        }
    }

    @MainActor
    public func syncLeetCodeNow() async -> (success: Bool, message: String) {
        guard !leetcodeUsername.isEmpty else {
            return (false, "No LeetCode account connected.")
        }

        self.isSyncingLeetCode = true
        self.syncStatusMessage = "Syncing with LeetCode..."

        do {
            let (newProblems, stats) = try await LeetCodeSyncService.shared.syncLeetCodeSubmissions(
                username: self.leetcodeUsername,
                existingProblems: self.problems
            )

            self.leetcodeStats = stats
            self.lastSyncedAt = Date()

            let msg: String
            if !newProblems.isEmpty {
                self.problems.insert(contentsOf: newProblems, at: 0)
                msg = "Synced \(newProblems.count) new problem\(newProblems.count == 1 ? "" : "s") from LeetCode!"
            } else {
                msg = "Already up to date with LeetCode."
            }

            self.syncStatusMessage = msg
            self.save()
            self.isSyncingLeetCode = false
            return (true, msg)
        } catch {
            self.isSyncingLeetCode = false
            self.syncStatusMessage = "Sync failed: \(error.localizedDescription)"
            return (false, error.localizedDescription)
        }
    }

    @MainActor
    public func disconnectLeetCode() {
        self.leetcodeUsername = ""
        self.leetcodeStats = nil
        self.lastSyncedAt = nil
        self.syncStatusMessage = nil
        self.save()
    }

    public func toggleAutoSync() {
        self.autoSyncEnabled.toggle()
        self.save()
    }
}

