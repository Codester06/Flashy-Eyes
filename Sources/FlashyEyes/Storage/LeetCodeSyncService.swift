import Foundation

// MARK: - LeetCode Public GraphQL API Client & Sync Engine

public class LeetCodeSyncService {
    public static let shared = LeetCodeSyncService()

    private let endpoint = URL(string: "https://leetcode.com/graphql")!
    private let urlSession: URLSession

    public init() {
        let configuration = URLSessionConfiguration.default
        configuration.timeoutIntervalForRequest = 15.0
        configuration.timeoutIntervalForResource = 30.0
        self.urlSession = URLSession(configuration: configuration)
    }

    // MARK: - API Models
    public struct RawSubmission: Decodable {
        public let id: String
        public let title: String
        public let titleSlug: String
        public let timestamp: String
    }

    public struct QuestionDetail: Decodable {
        public let questionFrontendId: String?
        public let title: String?
        public let difficulty: String?
        public let topicTags: [TopicTag]?

        public struct TopicTag: Decodable {
            public let name: String?
            public let slug: String?
        }
    }

    // MARK: - Fetch Profile & Recent Submissions
    public func fetchProfileAndSubmissions(username: String) async throws -> (stats: LeetCodeStats, submissions: [RawSubmission]) {
        let query = """
        query getUserProfile($username: String!) {
          matchedUser(username: $username) {
            username
            profile {
              ranking
            }
            submitStats: submitStatsGlobal {
              acSubmissionNum {
                difficulty
                count
              }
            }
          }
          recentAcSubmissionList(username: $username, limit: 20) {
            id
            title
            titleSlug
            timestamp
          }
        }
        """

        let payload: [String: Any] = [
            "query": query,
            "variables": ["username": username]
        ]

        var request = URLRequest(url: endpoint)
        request.httpMethod = "POST"
        request.addValue("application/json", forHTTPHeaderField: "Content-Type")
        request.addValue("https://leetcode.com", forHTTPHeaderField: "Referer")
        request.addValue("Mozilla/5.0 (Macintosh; Intel Mac OS X 10_15_7) AppleWebKit/537.36 (KHTML, like Gecko)", forHTTPHeaderField: "User-Agent")
        request.httpBody = try JSONSerialization.data(withJSONObject: payload)

        let (data, response) = try await urlSession.data(for: request)

        guard let httpResponse = response as? HTTPURLResponse, (200...299).contains(httpResponse.statusCode) else {
            throw NSError(domain: "LeetCodeSync", code: 1, userInfo: [NSLocalizedDescriptionKey: "LeetCode server returned an invalid response."])
        }

        guard let json = try JSONSerialization.jsonObject(with: data) as? [String: Any],
              let dataDict = json["data"] as? [String: Any] else {
            throw NSError(domain: "LeetCodeSync", code: 2, userInfo: [NSLocalizedDescriptionKey: "Malformed data from LeetCode."])
        }

        guard let matchedUser = dataDict["matchedUser"] as? [String: Any] else {
            throw NSError(domain: "LeetCodeSync", code: 3, userInfo: [NSLocalizedDescriptionKey: "LeetCode user '\(username)' not found. Please check your username."])
        }

        // Parse Ranking
        var ranking: Int? = nil
        if let profile = matchedUser["profile"] as? [String: Any],
           let rank = profile["ranking"] as? Int {
            ranking = rank
        }

        // Parse Solved Counts
        var totalSolved = 0
        var easySolved = 0
        var mediumSolved = 0
        var hardSolved = 0

        if let submitStats = matchedUser["submitStats"] as? [String: Any],
           let acSubNum = submitStats["acSubmissionNum"] as? [[String: Any]] {
            for item in acSubNum {
                let diff = item["difficulty"] as? String ?? ""
                let count = item["count"] as? Int ?? 0
                switch diff {
                case "All": totalSolved = count
                case "Easy": easySolved = count
                case "Medium": mediumSolved = count
                case "Hard": hardSolved = count
                default: break
                }
            }
        }

        let stats = LeetCodeStats(
            username: username,
            totalSolved: totalSolved,
            easySolved: easySolved,
            mediumSolved: mediumSolved,
            hardSolved: hardSolved,
            ranking: ranking
        )

        // Parse Recent AC Submissions
        var submissions: [RawSubmission] = []
        if let recents = dataDict["recentAcSubmissionList"] as? [[String: Any]] {
            for item in recents {
                if let id = item["id"] as? String,
                   let title = item["title"] as? String,
                   let titleSlug = item["titleSlug"] as? String,
                   let timestamp = item["timestamp"] as? String {
                    submissions.append(RawSubmission(id: id, title: title, titleSlug: titleSlug, timestamp: timestamp))
                }
            }
        }

        return (stats, submissions)
    }

    // MARK: - Fetch Question Details
    public func fetchQuestionDetail(titleSlug: String) async -> QuestionDetail? {
        let query = """
        query getQuestionDetail($titleSlug: String!) {
          question(titleSlug: $titleSlug) {
            questionFrontendId
            title
            difficulty
            topicTags {
              name
              slug
            }
          }
        }
        """

        let payload: [String: Any] = [
            "query": query,
            "variables": ["titleSlug": titleSlug]
        ]

        guard let requestBody = try? JSONSerialization.data(withJSONObject: payload) else { return nil }

        var request = URLRequest(url: endpoint)
        request.httpMethod = "POST"
        request.addValue("application/json", forHTTPHeaderField: "Content-Type")
        request.addValue("https://leetcode.com", forHTTPHeaderField: "Referer")
        request.addValue("Mozilla/5.0 (Macintosh; Intel Mac OS X 10_15_7) AppleWebKit/537.36 (KHTML, like Gecko)", forHTTPHeaderField: "User-Agent")
        request.httpBody = requestBody

        guard let (data, response) = try? await urlSession.data(for: request),
              let httpResponse = response as? HTTPURLResponse, (200...299).contains(httpResponse.statusCode) else {
            return nil
        }

        struct ResponseEnvelope: Decodable {
            struct DataWrap: Decodable {
                let question: QuestionDetail?
            }
            let data: DataWrap?
        }

        let decoded = try? JSONDecoder().decode(ResponseEnvelope.self, from: data)
        return decoded?.data?.question
    }

    // MARK: - Topic & Difficulty Mappings
    public func mapDifficulty(_ raw: String?) -> DSADifficulty {
        switch raw?.lowercased() {
        case "easy": return .easy
        case "hard": return .hard
        default: return .medium
        }
    }

    public func mapTopic(from tags: [QuestionDetail.TopicTag]?) -> DSATopic {
        guard let tags = tags, !tags.isEmpty else { return .arrays }
        let names = tags.compactMap { $0.name?.lowercased() }

        if names.contains(where: { $0.contains("dynamic programming") || $0.contains("memoization") }) {
            return .dynamicProgramming
        }
        if names.contains(where: { $0.contains("graph") || $0.contains("depth-first search") || $0.contains("breadth-first search") || $0.contains("union find") || $0.contains("topological sort") }) {
            return .graphs
        }
        if names.contains(where: { $0.contains("tree") || $0.contains("binary tree") || $0.contains("binary search tree") }) {
            return .trees
        }
        if names.contains(where: { $0.contains("trie") }) {
            return .tries
        }
        if names.contains(where: { $0.contains("heap") || $0.contains("priority queue") }) {
            return .heap
        }
        if names.contains(where: { $0.contains("backtracking") }) {
            return .backtracking
        }
        if names.contains(where: { $0.contains("sliding window") }) {
            return .slidingWindow
        }
        if names.contains(where: { $0.contains("two pointers") }) {
            return .twoPointers
        }
        if names.contains(where: { $0.contains("binary search") }) {
            return .binarySearch
        }
        if names.contains(where: { $0.contains("stack") || $0.contains("queue") || $0.contains("monotonic") }) {
            return .stackQueue
        }
        if names.contains(where: { $0.contains("linked list") }) {
            return .linkedList
        }
        if names.contains(where: { $0.contains("greedy") }) {
            return .greedy
        }
        if names.contains(where: { $0.contains("intervals") }) {
            return .intervals
        }
        if names.contains(where: { $0.contains("bit manipulation") || $0.contains("math") }) {
            return .mathBit
        }
        if names.contains(where: { $0.contains("string") }) {
            return .strings
        }
        return .arrays
    }

    // MARK: - Synchronize Recent Submissions with Local Problems
    public func syncLeetCodeSubmissions(
        username: String,
        existingProblems: [DSAProblem]
    ) async throws -> (newProblems: [DSAProblem], updatedStats: LeetCodeStats) {
        let (stats, recentSubmissions) = try await fetchProfileAndSubmissions(username: username)

        var newProblems: [DSAProblem] = []
        let existingTitles = Set(existingProblems.map { $0.title.lowercased().trimmingCharacters(in: .whitespacesAndNewlines) })

        for submission in recentSubmissions {
            let normalizedTitle = submission.title.lowercased().trimmingCharacters(in: .whitespacesAndNewlines)
            if existingTitles.contains(normalizedTitle) {
                continue
            }
            if newProblems.contains(where: { $0.title.lowercased() == normalizedTitle }) {
                continue
            }

            // Fetch detailed question metadata
            let detail = await fetchQuestionDetail(titleSlug: submission.titleSlug)
            let difficulty = mapDifficulty(detail?.difficulty)
            let topic = mapTopic(from: detail?.topicTags)
            let problemNum = detail?.questionFrontendId ?? ""
            let timeInterval = TimeInterval(submission.timestamp) ?? Date().timeIntervalSince1970
            let dateSolved = Date(timeIntervalSince1970: timeInterval)

            let problem = DSAProblem(
                id: UUID(),
                title: submission.title,
                problemNumber: problemNum,
                platform: .leetcode,
                difficulty: difficulty,
                topic: topic,
                dateSolved: dateSolved,
                timeSpentMinutes: 20,
                approachNotes: "Auto-synced from LeetCode profile (@\(username)).",
                timeComplexity: "O(n)",
                spaceComplexity: "O(1)",
                needsReview: false
            )
            newProblems.append(problem)
        }

        return (newProblems, stats)
    }
}
