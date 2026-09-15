import Foundation
import SwiftUI

// MARK: - DSA Difficulty
public enum DSADifficulty: String, CaseIterable, Codable, Identifiable {
    case easy = "Easy"
    case medium = "Medium"
    case hard = "Hard"

    public var id: String { rawValue }

    public var color: Color {
        switch self {
        case .easy:
            return Color(red: 0.18, green: 0.80, blue: 0.44) // Vibrant Green
        case .medium:
            return Color(red: 0.98, green: 0.65, blue: 0.15) // Golden Amber
        case .hard:
            return Color(red: 0.95, green: 0.32, blue: 0.32) // Crisp Coral Red
        }
    }
}

// MARK: - DSA Platform
public enum DSAPlatform: String, CaseIterable, Codable, Identifiable {
    case leetcode = "LeetCode"
    case neetcode = "NeetCode"
    case codeforces = "Codeforces"
    case gfg = "GeeksforGeeks"
    case hackerrank = "HackerRank"
    case other = "Other"

    public var id: String { rawValue }

    public var icon: String {
        switch self {
        case .leetcode: return "chevron.left.forwardslash.chevron.right"
        case .neetcode: return "flame.fill"
        case .codeforces: return "chart.bar.xaxis"
        case .gfg: return "book.fill"
        case .hackerrank: return "terminal.fill"
        case .other: return "link"
        }
    }
}

// MARK: - DSA Topic / Category
public enum DSATopic: String, CaseIterable, Codable, Identifiable {
    case arrays = "Arrays & Hashing"
    case twoPointers = "Two Pointers"
    case slidingWindow = "Sliding Window"
    case stackQueue = "Stack & Queue"
    case binarySearch = "Binary Search"
    case linkedList = "Linked List"
    case trees = "Trees & BST"
    case tries = "Tries"
    case heap = "Heap / Priority Queue"
    case backtracking = "Backtracking"
    case graphs = "Graphs & BFS/DFS"
    case dynamicProgramming = "Dynamic Programming"
    case greedy = "Greedy"
    case intervals = "Intervals"
    case mathBit = "Bit Manipulation & Math"
    case strings = "Strings"

    public var id: String { rawValue }

    public var systemIcon: String {
        switch self {
        case .arrays: return "square.grid.2x2"
        case .twoPointers: return "arrow.left.and.right"
        case .slidingWindow: return "rectangle.split.2x1"
        case .stackQueue: return "tray.2.fill"
        case .binarySearch: return "magnifyingglass"
        case .linkedList: return "link"
        case .trees: return "network"
        case .tries: return "textformat.abc"
        case .heap: return "triangle.fill"
        case .backtracking: return "arrow.uturn.backward"
        case .graphs: return "circle.hexagongrid.fill"
        case .dynamicProgramming: return "chart.line.uptrend.xyaxis"
        case .greedy: return "bolt.fill"
        case .intervals: return "calendar.day.timeline.left"
        case .mathBit: return "number"
        case .strings: return "text.quote"
        }
    }
}

// MARK: - Algorithmic Patterns (NeetCode / Blind 75 / SDE Sheets)
public enum DSAPattern: String, CaseIterable, Codable, Identifiable {
    case twoPointers = "Two Pointers"
    case slidingWindow = "Sliding Window"
    case monotonicStack = "Monotonic Stack"
    case binarySearch = "Binary Search"
    case fastSlowPointers = "Fast & Slow Pointers"
    case treesBfsDfs = "Trees & Tree Traversal"
    case heapTopK = "Heap / Top-K Elements"
    case backtracking = "Backtracking"
    case dynamicProg1D = "1D Dynamic Programming"
    case dynamicProg2D = "2D Dynamic Programming"
    case graphsUnionFind = "Graphs & Topological Sort"
    case greedyIntervals = "Greedy & Intervals"

    public var id: String { rawValue }

    public var systemIcon: String {
        switch self {
        case .twoPointers: return "arrow.left.and.right"
        case .slidingWindow: return "rectangle.split.2x1"
        case .monotonicStack: return "square.stack.3d.down.right.fill"
        case .binarySearch: return "magnifyingglass"
        case .fastSlowPointers: return "hare.fill"
        case .treesBfsDfs: return "network"
        case .heapTopK: return "triangle.fill"
        case .backtracking: return "arrow.uturn.backward"
        case .dynamicProg1D: return "chart.line.uptrend.xyaxis"
        case .dynamicProg2D: return "square.grid.3x3.fill"
        case .graphsUnionFind: return "circle.hexagongrid.fill"
        case .greedyIntervals: return "bolt.fill"
        }
    }

    public var targetBenchmark: Int {
        switch self {
        case .twoPointers, .slidingWindow, .binarySearch: return 10
        case .fastSlowPointers, .monotonicStack: return 8
        case .treesBfsDfs: return 15
        case .heapTopK, .backtracking, .greedyIntervals: return 8
        case .dynamicProg1D: return 12
        case .dynamicProg2D: return 10
        case .graphsUnionFind: return 12
        }
    }

    public var coreIntuition: String {
        switch self {
        case .twoPointers: return "Use two pointers moving inward or in lockstep to search pairs in sorted arrays in O(N)."
        case .slidingWindow: return "Expand right pointer and contract left pointer to maintain subarray/substring invariants."
        case .monotonicStack: return "Maintain strictly increasing or decreasing stack to find next greater/smaller elements in O(N)."
        case .binarySearch: return "Divide search space in half each iteration; works on sorted ranges or monotonic condition predicates."
        case .fastSlowPointers: return "Tortoise & hare traversal to detect cycles, find middle node, or palindrome checks."
        case .treesBfsDfs: return "Level-order (BFS) for shortest path/views; recursive DFS (pre/in/post-order) for branch aggregation."
        case .heapTopK: return "Min-heap for K largest elements or max-heap for K smallest elements in O(N log K)."
        case .backtracking: return "Incrementally build candidates and prune dead ends (Permutations, Subsets, N-Queens)."
        case .dynamicProg1D: return "Break problem into overlapping subproblems with memoization or tabulation (dp[i])."
        case .dynamicProg2D: return "Grid-based or two-string recurrence relations (LCS, Edit Distance, Knapsack)."
        case .graphsUnionFind: return "Disjoint-Set Union (DSU) for connectivity/cycles; Kahn's algorithm for topological ordering."
        case .greedyIntervals: return "Sort by start/end time and pick local optima that guarantee global minimum overlaps."
        }
    }
}

// MARK: - Spaced Repetition (SRS) Recall Rating
public enum RecallRating: String, CaseIterable, Identifiable {
    case again = "Again"
    case hard = "Hard"
    case good = "Good"
    case easy = "Easy"

    public var id: String { rawValue }

    public var nextReviewDays: Int {
        switch self {
        case .again: return 1
        case .hard: return 3
        case .good: return 7
        case .easy: return 14
        }
    }

    public var color: Color {
        switch self {
        case .again: return Color.red
        case .hard: return Color.orange
        case .good: return Color.blue
        case .easy: return Color.green
        }
    }

    public var icon: String {
        switch self {
        case .again: return "arrow.counterclockwise"
        case .hard: return "flame"
        case .good: return "hand.thumbsup"
        case .easy: return "sparkles"
        }
    }
}

// MARK: - Solved DSA Problem Item
public struct DSAProblem: Identifiable, Codable, Equatable {
    public var id: UUID
    public var title: String
    public var problemNumber: String
    public var platform: DSAPlatform
    public var difficulty: DSADifficulty
    public var topic: DSATopic
    public var dateSolved: Date
    public var timeSpentMinutes: Int
    public var approachNotes: String
    public var timeComplexity: String
    public var spaceComplexity: String
    public var needsReview: Bool
    public var nextReviewDate: Date?
    public var reviewRepetitions: Int
    public var algorithmPattern: DSAPattern?
    public var codeSnippet: String?
    public var leetcodeSlug: String?

    public init(
        id: UUID = UUID(),
        title: String,
        problemNumber: String = "",
        platform: DSAPlatform = .leetcode,
        difficulty: DSADifficulty = .medium,
        topic: DSATopic = .arrays,
        dateSolved: Date = Date(),
        timeSpentMinutes: Int = 20,
        approachNotes: String = "",
        timeComplexity: String = "O(n)",
        spaceComplexity: String = "O(1)",
        needsReview: Bool = false,
        nextReviewDate: Date? = nil,
        reviewRepetitions: Int = 0,
        algorithmPattern: DSAPattern? = nil,
        codeSnippet: String? = nil,
        leetcodeSlug: String? = nil
    ) {
        self.id = id
        self.title = title
        self.problemNumber = problemNumber
        self.platform = platform
        self.difficulty = difficulty
        self.topic = topic
        self.dateSolved = dateSolved
        self.timeSpentMinutes = timeSpentMinutes
        self.approachNotes = approachNotes
        self.timeComplexity = timeComplexity
        self.spaceComplexity = spaceComplexity
        self.needsReview = needsReview
        self.nextReviewDate = nextReviewDate
        self.reviewRepetitions = reviewRepetitions
        self.algorithmPattern = algorithmPattern
        self.codeSnippet = codeSnippet
        self.leetcodeSlug = leetcodeSlug
    }

    public init(from decoder: Decoder) throws {
        let container = try decoder.container(keyedBy: CodingKeys.self)
        self.id = try container.decodeIfPresent(UUID.self, forKey: .id) ?? UUID()
        self.title = try container.decode(String.self, forKey: .title)
        self.problemNumber = try container.decodeIfPresent(String.self, forKey: .problemNumber) ?? ""
        self.platform = try container.decodeIfPresent(DSAPlatform.self, forKey: .platform) ?? .leetcode
        self.difficulty = try container.decodeIfPresent(DSADifficulty.self, forKey: .difficulty) ?? .medium
        self.topic = try container.decodeIfPresent(DSATopic.self, forKey: .topic) ?? .arrays
        self.dateSolved = try container.decodeIfPresent(Date.self, forKey: .dateSolved) ?? Date()
        self.timeSpentMinutes = try container.decodeIfPresent(Int.self, forKey: .timeSpentMinutes) ?? 20
        self.approachNotes = try container.decodeIfPresent(String.self, forKey: .approachNotes) ?? ""
        self.timeComplexity = try container.decodeIfPresent(String.self, forKey: .timeComplexity) ?? "O(n)"
        self.spaceComplexity = try container.decodeIfPresent(String.self, forKey: .spaceComplexity) ?? "O(1)"
        self.needsReview = try container.decodeIfPresent(Bool.self, forKey: .needsReview) ?? false
        self.nextReviewDate = try container.decodeIfPresent(Date.self, forKey: .nextReviewDate)
        self.reviewRepetitions = try container.decodeIfPresent(Int.self, forKey: .reviewRepetitions) ?? 0
        self.algorithmPattern = try container.decodeIfPresent(DSAPattern.self, forKey: .algorithmPattern)
        self.codeSnippet = try container.decodeIfPresent(String.self, forKey: .codeSnippet)
        self.leetcodeSlug = try container.decodeIfPresent(String.self, forKey: .leetcodeSlug)
    }

    public var displayTitle: String {
        if !problemNumber.isEmpty {
            return "#\(problemNumber) \(title)"
        }
        return title
    }

    public var isDueForReview: Bool {
        if !needsReview { return false }
        guard let due = nextReviewDate else { return true }
        return due <= Date()
    }
}

// MARK: - LeetCode Account & Stats Models
public struct LeetCodeStats: Codable, Equatable {
    public var username: String
    public var totalSolved: Int
    public var easySolved: Int
    public var mediumSolved: Int
    public var hardSolved: Int
    public var ranking: Int?

    public init(
        username: String,
        totalSolved: Int = 0,
        easySolved: Int = 0,
        mediumSolved: Int = 0,
        hardSolved: Int = 0,
        ranking: Int? = nil
    ) {
        self.username = username
        self.totalSolved = totalSolved
        self.easySolved = easySolved
        self.mediumSolved = mediumSolved
        self.hardSolved = hardSolved
        self.ranking = ranking
    }
}

