import Foundation

public struct FocusScoreCalculator {

    /// Computes Focus Score (0 to 100) from events: (productive) / (productive + distracting) * 100
    public static func computeScore(from events: [ActivityEvent]) -> Double {
        var productive: Double = 0
        var distracting: Double = 0

        for event in events {
            switch event.category {
            case .productive:
                productive += event.durationSeconds
            case .distracting:
                distracting += event.durationSeconds
            case .neutral:
                break
            }
        }

        let total = productive + distracting
        if total <= 0 {
            return 100.0
        }

        let score = (productive / total) * 100.0
        return min(100.0, max(0.0, score))
    }

    /// Computes category summaries (productive, neutral, distracting) with durations and percentages
    public static func computeCategorySummaries(events: [ActivityEvent]) -> [CategorySummary] {
        var durations: [AppCategory: TimeInterval] = [
            .productive: 0,
            .neutral: 0,
            .distracting: 0
        ]

        var totalTime: TimeInterval = 0
        for event in events {
            durations[event.category, default: 0] += event.durationSeconds
            totalTime += event.durationSeconds
        }

        return AppCategory.allCases.map { cat in
            let duration = durations[cat, default: 0]
            let pct = totalTime > 0 ? (duration / totalTime) * 100.0 : 0.0
            return CategorySummary(category: cat, durationSeconds: duration, percentage: pct)
        }
    }

    /// Computes consecutive days where Focus Score >= 70
    public static func computeStreak(endingAt date: Date = Date(), logger: CSVLogger = .shared) -> Int {
        let calendar = Calendar.current
        var streak = 0

        for dayOffset in 0..<365 {
            guard let checkDate = calendar.date(byAdding: .day, value: -dayOffset, to: date) else { break }
            let dayEvents = logger.readEvents(for: checkDate)
            if dayEvents.isEmpty {
                if dayOffset == 0 {
                    continue
                } else {
                    break
                }
            }

            let score = computeScore(from: dayEvents)
            if score >= 70.0 {
                streak += 1
            } else {
                if dayOffset == 0 {
                    continue
                } else {
                    break
                }
            }
        }

        return streak
    }

    /// Computes 7-day stacked daily totals (past 7 days)
    public static func computeWeekStackedTotals(logger: CSVLogger = .shared) -> [DailyStackedSummary] {
        let calendar = Calendar.current
        let today = Date()
        var summaries: [DailyStackedSummary] = []

        let dayFormatter = DateFormatter()
        dayFormatter.dateFormat = "EEE"

        for offset in (0..<7).reversed() {
            guard let date = calendar.date(byAdding: .day, value: -offset, to: today) else { continue }
            let events = logger.readEvents(for: date)

            var prod: Double = 0
            var neut: Double = 0
            var dist: Double = 0

            for ev in events {
                let mins = ev.durationSeconds / 60.0
                switch ev.category {
                case .productive: prod += mins
                case .neutral: neut += mins
                case .distracting: dist += mins
                }
            }

            let label = dayFormatter.string(from: date)
            summaries.append(DailyStackedSummary(
                date: date,
                dayLabel: label,
                productiveMinutes: prod,
                neutralMinutes: neut,
                distractingMinutes: dist
            ))
        }

        return summaries
    }

    /// Computes Top 10 apps by usage duration over the past N days
    public static func computeTopApps(days: Int = 7, logger: CSVLogger = .shared) -> [AppUsageSummary] {
        let calendar = Calendar.current
        let today = Date()
        guard let startDate = calendar.date(byAdding: .day, value: -days, to: today) else { return [] }
        let events = logger.readEvents(from: startDate, to: today)

        var appDurations: [String: (category: AppCategory, duration: TimeInterval)] = [:]
        var maxDuration: TimeInterval = 0

        for ev in events {
            let current = appDurations[ev.appName, default: (ev.category, 0)]
            let newDuration = current.duration + ev.durationSeconds
            appDurations[ev.appName] = (ev.category, newDuration)
            if newDuration > maxDuration {
                maxDuration = newDuration
            }
        }

        let sorted = appDurations.sorted { $0.value.duration > $1.value.duration }
        let topApps = sorted.prefix(10)

        return topApps.map { (appName, data) in
            let pct = maxDuration > 0 ? (data.duration / maxDuration) : 0
            return AppUsageSummary(
                appName: appName,
                category: data.category,
                durationSeconds: data.duration,
                percentage: pct
            )
        }
    }

    /// Week-over-week productivity change (% difference between last 7 days and prior 7 days)
    public static func computeWeekOverWeekChange(logger: CSVLogger = .shared) -> Double {
        let calendar = Calendar.current
        let today = Date()
        guard let thisWeekStart = calendar.date(byAdding: .day, value: -6, to: today),
              let lastWeekEnd = calendar.date(byAdding: .day, value: -7, to: today),
              let lastWeekStart = calendar.date(byAdding: .day, value: -13, to: today) else {
            return 0.0
        }

        let thisWeekEvents = logger.readEvents(from: thisWeekStart, to: today)
        let lastWeekEvents = logger.readEvents(from: lastWeekStart, to: lastWeekEnd)

        let thisWeekProd = thisWeekEvents.filter { $0.category == .productive }.reduce(0.0) { $0 + $1.durationSeconds }
        let lastWeekProd = lastWeekEvents.filter { $0.category == .productive }.reduce(0.0) { $0 + $1.durationSeconds }

        if lastWeekProd <= 0 {
            return thisWeekProd > 0 ? 100.0 : 0.0
        }

        return ((thisWeekProd - lastWeekProd) / lastWeekProd) * 100.0
    }

    /// Computes day-by-day and cumulative growth comparison between the current 7 days and the preceding 7 days
    public static func computeWeeklyGrowthComparison(logger: CSVLogger = .shared) -> WeeklyGrowthComparison {
        let calendar = Calendar.current
        let today = Date()
        let dayFormatter = DateFormatter()
        dayFormatter.dateFormat = "EEE"

        var dayPoints: [WeeklyGrowthDayPoint] = []
        var runningCurrent: Double = 0
        var runningPast: Double = 0
        var bestDayName = "None"
        var bestDelta: Double = -Double.greatestFiniteMagnitude

        for i in 0..<7 {
            let curOffset = 6 - i
            let pastOffset = 13 - i

            guard let curDate = calendar.date(byAdding: .day, value: -curOffset, to: today),
                  let pastDate = calendar.date(byAdding: .day, value: -pastOffset, to: today) else {
                continue
            }

            let curEvents = logger.readEvents(for: curDate)
            let pastEvents = logger.readEvents(for: pastDate)

            let curProdMins = curEvents.filter { $0.category == .productive }.reduce(0.0) { $0 + $1.durationSeconds } / 60.0
            let pastProdMins = pastEvents.filter { $0.category == .productive }.reduce(0.0) { $0 + $1.durationSeconds } / 60.0

            runningCurrent += curProdMins
            runningPast += pastProdMins
            let delta = curProdMins - pastProdMins

            let dayLabel = dayFormatter.string(from: curDate)

            if delta > bestDelta {
                bestDelta = delta
                bestDayName = dayLabel
            }

            dayPoints.append(WeeklyGrowthDayPoint(
                dayLabel: dayLabel,
                currentMinutes: curProdMins,
                pastMinutes: pastProdMins,
                cumulativeCurrentMinutes: runningCurrent,
                cumulativePastMinutes: runningPast,
                growthMinutes: delta
            ))
        }

        let growthPct: Double
        if runningPast <= 0 {
            growthPct = runningCurrent > 0 ? 100.0 : 0.0
        } else {
            growthPct = ((runningCurrent - runningPast) / runningPast) * 100.0
        }

        return WeeklyGrowthComparison(
            currentWeekTotalMinutes: runningCurrent,
            pastWeekTotalMinutes: runningPast,
            growthPercentage: growthPct,
            isGrowthPositive: runningCurrent >= runningPast,
            dayPoints: dayPoints,
            bestGrowthDay: bestDayName,
            netGrowthMinutes: runningCurrent - runningPast
        )
    }

    /// Generates 7x24 heatmap grid with optional category filter ("All", "Productive", "Distracting")
    public static func computeHeatmap(days: Int = 7, categoryFilter: String = "All", logger: CSVLogger = .shared) -> [HeatmapCell] {
        let calendar = Calendar.current
        let today = Date()
        guard let startDate = calendar.date(byAdding: .day, value: -(days - 1), to: today) else { return [] }
        let events = logger.readEvents(from: startDate, to: today)

        let dayNames = ["Mon", "Tue", "Wed", "Thu", "Fri", "Sat", "Sun"]
        var grid: [String: Double] = [:]

        for ev in events {
            if categoryFilter == "Productive" && ev.category != .productive { continue }
            if categoryFilter == "Distracting" && ev.category != .distracting { continue }

            let weekday = calendar.component(.weekday, from: ev.timestamp)
            let dayIndex = (weekday + 5) % 7
            let hour = calendar.component(.hour, from: ev.timestamp)

            let key = "\(dayIndex)-\(hour)"
            grid[key, default: 0] += ev.durationSeconds / 60.0
        }

        var cells: [HeatmapCell] = []
        for d in 0..<7 {
            for h in 0..<24 {
                let key = "\(d)-\(h)"
                let mins = grid[key, default: 0]
                cells.append(HeatmapCell(
                    dayIndex: d,
                    dayName: dayNames[d],
                    hour: h,
                    activeMinutes: mins
                ))
            }
        }
        return cells
    }

    /// Computes 30-day Focus Scores and 3-day moving average
    public static func compute30DayTrend(logger: CSVLogger = .shared) -> [TrendPoint] {
        let calendar = Calendar.current
        let today = Date()
        let dateFormatter = DateFormatter()
        dateFormatter.dateFormat = "MM/dd"

        var dailyScores: [(date: Date, label: String, score: Double)] = []

        for offset in (0..<30).reversed() {
            guard let date = calendar.date(byAdding: .day, value: -offset, to: today) else { continue }
            let events = logger.readEvents(for: date)
            let score = events.isEmpty ? 0.0 : computeScore(from: events)
            dailyScores.append((date: date, label: dateFormatter.string(from: date), score: score))
        }

        var trendPoints: [TrendPoint] = []
        for (i, entry) in dailyScores.enumerated() {
            let windowStart = max(0, i - 2)
            let window = dailyScores[windowStart...i]
            let avg = window.reduce(0.0) { $0 + $1.score } / Double(window.count)

            trendPoints.append(TrendPoint(
                date: entry.date,
                dateLabel: entry.label,
                score: entry.score,
                movingAverage: avg
            ))
        }

        return trendPoints
    }

    /// Best Day and Most Distracting App insights
    public static func computeInsightsCallouts(logger: CSVLogger = .shared) -> (bestDay: String, mostDistracting: String) {
        let calendar = Calendar.current
        let today = Date()
        guard let startDate = calendar.date(byAdding: .day, value: -30, to: today) else {
            return ("No data", "No data")
        }

        let dayFormatter = DateFormatter()
        dayFormatter.dateFormat = "EEE, MMM d"

        var bestScore: Double = -1
        var bestDayString = "No data yet"

        for offset in 0..<30 {
            guard let d = calendar.date(byAdding: .day, value: -offset, to: today) else { continue }
            let evs = logger.readEvents(for: d)
            if !evs.isEmpty {
                let score = computeScore(from: evs)
                let prodMins = evs.filter { $0.category == .productive }.reduce(0.0) { $0 + $1.durationSeconds } / 60.0
                if score > bestScore && prodMins >= 15 {
                    bestScore = score
                    bestDayString = "\(dayFormatter.string(from: d)) (\(Int(score))%)"
                }
            }
        }

        let allEvents = logger.readEvents(from: startDate, to: today)
        var distractingAppMinutes: [String: Double] = [:]
        for ev in allEvents where ev.category == .distracting {
            distractingAppMinutes[ev.appName, default: 0] += ev.durationSeconds / 60.0
        }

        let topDistracting = distractingAppMinutes.max { $0.value < $1.value }
        let distractingString: String
        if let top = topDistracting, top.value > 0 {
            let totalMins = Int(top.value)
            let hrs = totalMins / 60
            let mins = totalMins % 60
            let timeStr = hrs > 0 ? "\(hrs)h \(mins)m" : "\(mins)m"
            distractingString = "\(top.key) (\(timeStr))"
        } else {
            distractingString = "None recorded"
        }

        return (bestDayString, distractingString)
    }

    // MARK: - New Graph Computations

    /// Computes hourly productive vs distracting velocity points for today (24 hours)
    public static func computeHourlyVelocity(for date: Date = Date(), logger: CSVLogger = .shared) -> [HourlyVelocityPoint] {
        let calendar = Calendar.current
        let events = logger.readEvents(for: date)

        var prodPerHour = Array(repeating: 0.0, count: 24)
        var distPerHour = Array(repeating: 0.0, count: 24)

        for ev in events {
            let hour = calendar.component(.hour, from: ev.timestamp)
            if hour >= 0 && hour < 24 {
                let mins = ev.durationSeconds / 60.0
                if ev.category == .productive {
                    prodPerHour[hour] += mins
                } else if ev.category == .distracting {
                    distPerHour[hour] += mins
                }
            }
        }

        var points: [HourlyVelocityPoint] = []
        for h in 0..<24 {
            let label: String
            if h == 0 { label = "12 AM" }
            else if h < 12 { label = "\(h) AM" }
            else if h == 12 { label = "12 PM" }
            else { label = "\(h - 12) PM" }

            points.append(HourlyVelocityPoint(
                hour: h,
                hourLabel: label,
                productiveMinutes: prodPerHour[h],
                distractingMinutes: distPerHour[h]
            ))
        }

        return points
    }

    /// Computes Deep Work session duration histogram buckets
    public static func computeSessionDurations(for date: Date = Date(), logger: CSVLogger = .shared) -> [SessionDurationBucket] {
        let events = logger.readEvents(for: date)

        var counts = ["< 5m": 0, "5-15m": 0, "15-30m": 0, "30-60m": 0, "60m+": 0]
        var totalMinutes = ["< 5m": 0.0, "5-15m": 0.0, "15-30m": 0.0, "30-60m": 0.0, "60m+": 0.0]

        for ev in events {
            let mins = ev.durationSeconds / 60.0
            if mins < 5 {
                counts["< 5m", default: 0] += 1
                totalMinutes["< 5m", default: 0] += mins
            } else if mins < 15 {
                counts["5-15m", default: 0] += 1
                totalMinutes["5-15m", default: 0] += mins
            } else if mins < 30 {
                counts["15-30m", default: 0] += 1
                totalMinutes["15-30m", default: 0] += mins
            } else if mins < 60 {
                counts["30-60m", default: 0] += 1
                totalMinutes["30-60m", default: 0] += mins
            } else {
                counts["60m+", default: 0] += 1
                totalMinutes["60m+", default: 0] += mins
            }
        }

        let order = ["< 5m", "5-15m", "15-30m", "30-60m", "60m+"]
        return order.map { label in
            SessionDurationBucket(
                label: label,
                count: counts[label, default: 0],
                totalMinutes: totalMinutes[label, default: 0]
            )
        }
    }

    /// Computes context switching metric (Cognitive Fragmentation Index)
    public static func computeContextSwitches(events: [ActivityEvent]) -> ContextSwitchMetric {
        let totalSwitches = events.count
        let totalActiveSeconds = events.reduce(0.0) { $0 + $1.durationSeconds }
        let activeHours = totalActiveSeconds / 3600.0

        return ContextSwitchMetric(totalSwitches: totalSwitches, activeHours: activeHours)
    }

    /// Computes day-of-week average Focus Scores (Mon-Sun) over past 4 weeks
    public static func computeDayOfWeekAverages(logger: CSVLogger = .shared) -> [DayOfWeekAverage] {
        let calendar = Calendar.current
        let today = Date()
        let dayNames = ["Mon", "Tue", "Wed", "Thu", "Fri", "Sat", "Sun"]

        var dayScores: [[Double]] = Array(repeating: [], count: 7)
        var dayProdHours: [Double] = Array(repeating: 0.0, count: 7)

        for offset in 0..<28 {
            guard let d = calendar.date(byAdding: .day, value: -offset, to: today) else { continue }
            let evs = logger.readEvents(for: d)
            let weekday = calendar.component(.weekday, from: d)
            let dayIndex = (weekday + 5) % 7 // Monday = 0

            if !evs.isEmpty {
                let score = computeScore(from: evs)
                dayScores[dayIndex].append(score)
                let prodMins = evs.filter { $0.category == .productive }.reduce(0.0) { $0 + $1.durationSeconds } / 3600.0
                dayProdHours[dayIndex] += prodMins
            }
        }

        return (0..<7).map { i in
            let scores = dayScores[i]
            let avgScore = scores.isEmpty ? 0.0 : scores.reduce(0.0, +) / Double(scores.count)
            return DayOfWeekAverage(
                dayLabel: dayNames[i],
                averageScore: avgScore,
                productiveHours: dayProdHours[i]
            )
        }
    }

    /// Computes 4-quadrant time of day performance (Morning, Afternoon, Evening, Night)
    public static func computeTimeOfDayPerformance(events: [ActivityEvent]) -> [TimeOfDayPerformance] {
        let calendar = Calendar.current
        var morningProd = 0.0, morningDist = 0.0
        var afternoonProd = 0.0, afternoonDist = 0.0
        var eveningProd = 0.0, eveningDist = 0.0
        var nightProd = 0.0, nightDist = 0.0

        for ev in events {
            let h = calendar.component(.hour, from: ev.timestamp)
            let mins = ev.durationSeconds / 60.0

            if h >= 6 && h < 12 {
                if ev.category == .productive { morningProd += mins }
                else if ev.category == .distracting { morningDist += mins }
            } else if h >= 12 && h < 18 {
                if ev.category == .productive { afternoonProd += mins }
                else if ev.category == .distracting { afternoonDist += mins }
            } else if h >= 18 && h < 24 {
                if ev.category == .productive { eveningProd += mins }
                else if ev.category == .distracting { eveningDist += mins }
            } else {
                if ev.category == .productive { nightProd += mins }
                else if ev.category == .distracting { nightDist += mins }
            }
        }

        func score(prod: Double, dist: Double) -> Double {
            let tot = prod + dist
            return tot > 0 ? (prod / tot) * 100.0 : 100.0
        }

        return [
            TimeOfDayPerformance(
                name: "Morning",
                hoursRange: "6 AM – 12 PM",
                icon: "sunrise.fill",
                productiveMinutes: morningProd,
                distractingMinutes: morningDist,
                focusScore: score(prod: morningProd, dist: morningDist)
            ),
            TimeOfDayPerformance(
                name: "Afternoon",
                hoursRange: "12 PM – 6 PM",
                icon: "sun.max.fill",
                productiveMinutes: afternoonProd,
                distractingMinutes: afternoonDist,
                focusScore: score(prod: afternoonProd, dist: afternoonDist)
            ),
            TimeOfDayPerformance(
                name: "Evening",
                hoursRange: "6 PM – 12 AM",
                icon: "sunset.fill",
                productiveMinutes: eveningProd,
                distractingMinutes: eveningDist,
                focusScore: score(prod: eveningProd, dist: eveningDist)
            ),
            TimeOfDayPerformance(
                name: "Night",
                hoursRange: "12 AM – 6 AM",
                icon: "moon.stars.fill",
                productiveMinutes: nightProd,
                distractingMinutes: nightDist,
                focusScore: score(prod: nightProd, dist: nightDist)
            )
        ]
    }

    /// Computes Category Donut slices
    public static func computeDonutSlices(events: [ActivityEvent]) -> [CategoryDonutSlice] {
        var mins: [AppCategory: Double] = [.productive: 0, .neutral: 0, .distracting: 0]
        var total = 0.0

        for ev in events {
            let m = ev.durationSeconds / 60.0
            mins[ev.category, default: 0] += m
            total += m
        }

        return AppCategory.allCases.map { cat in
            let m = mins[cat, default: 0]
            let pct = total > 0 ? (m / total) * 100.0 : 0.0
            return CategoryDonutSlice(category: cat, minutes: m, percentage: pct)
        }
    }

    /// Computes Cognitive Switch Rate trend over past 7 days
    public static func computeCognitiveSwitchTrend(logger: CSVLogger = .shared) -> [CognitiveSwitchTrend] {
        let calendar = Calendar.current
        let today = Date()
        let dayFormatter = DateFormatter()
        dayFormatter.dateFormat = "EEE"

        var points: [CognitiveSwitchTrend] = []
        for offset in (0..<7).reversed() {
            guard let d = calendar.date(byAdding: .day, value: -offset, to: today) else { continue }
            let evs = logger.readEvents(for: d)
            let metric = computeContextSwitches(events: evs)
            points.append(CognitiveSwitchTrend(
                dayLabel: dayFormatter.string(from: d),
                switchesPerHour: metric.switchesPerHour
            ))
        }
        return points
    }

    /// Computes productivity ratio timeline over past N days
    public static func computeProductivityRatioTimeline(days: Int = 14, logger: CSVLogger = .shared) -> [ProductivityRatioPoint] {
        let calendar = Calendar.current
        let today = Date()
        let dateFormatter = DateFormatter()
        dateFormatter.dateFormat = "MM/dd"

        var points: [ProductivityRatioPoint] = []
        for offset in (0..<days).reversed() {
            guard let d = calendar.date(byAdding: .day, value: -offset, to: today) else { continue }
            let evs = logger.readEvents(for: d)
            let score = computeScore(from: evs)
            points.append(ProductivityRatioPoint(
                dateLabel: dateFormatter.string(from: d),
                productivePct: score,
                distractingPct: max(0, 100.0 - score)
            ))
        }
        return points
    }

    // MARK: - Advanced Multi-Parameter Computations

    /// Computes today's chronological session blocks for the Flow Timeline Tape (newest first)
    public static func computeTodayFlowBlocks(events: [ActivityEvent]) -> [FlowSessionBlock] {
        let sorted = events.sorted { $0.timestamp > $1.timestamp }
        var blocks: [FlowSessionBlock] = []

        // Prepend currently active app session if tracking
        let tracker = ActivityTracker.shared
        if tracker.isTracking && tracker.currentSegmentElapsed >= 3 {
            let activeBlock = FlowSessionBlock(
                id: "current_active_segment",
                appName: tracker.currentApp,
                category: tracker.currentCategory,
                startTime: Date().addingTimeInterval(-tracker.currentSegmentElapsed),
                durationMinutes: max(0.1, tracker.currentSegmentElapsed / 60.0)
            )
            blocks.append(activeBlock)
        }

        for ev in sorted {
            let mins = ev.durationSeconds / 60.0
            if mins < 0.1 { continue }
            let block = FlowSessionBlock(
                id: "\(ev.id.uuidString)",
                appName: ev.appName,
                category: ev.category,
                startTime: ev.timestamp,
                durationMinutes: mins
            )
            blocks.append(block)
        }

        return Array(blocks.prefix(30))
    }

    /// Computes 7-Day Target Achievement Rings (Mon through Sun)
    public static func computeDailyTargetRings(logger: CSVLogger = .shared, targetHours: Double = 4.0) -> [DailyTargetRingData] {
        let calendar = Calendar.current
        let today = Date()
        let dayNames = ["Mon", "Tue", "Wed", "Thu", "Fri", "Sat", "Sun"]
        let targetMins = targetHours * 60.0

        var rings: [DailyTargetRingData] = []
        for offset in (0..<7).reversed() {
            guard let d = calendar.date(byAdding: .day, value: -offset, to: today) else { continue }
            let evs = logger.readEvents(for: d)
            let prodMins = evs.filter { $0.category == .productive }.reduce(0.0) { $0 + $1.durationSeconds } / 60.0

            let weekday = calendar.component(.weekday, from: d)
            let dayIndex = (weekday + 5) % 7 // Monday = 0
            let isToday = calendar.isDate(d, inSameDayAs: today)

            rings.append(DailyTargetRingData(
                dayLabel: dayNames[dayIndex],
                date: d,
                productiveMinutes: prodMins,
                targetMinutes: targetMins,
                isToday: isToday
            ))
        }
        return rings
    }

    /// Computes Weekly Consistency Index and summary metrics
    public static func computeWeeklyConsistency(logger: CSVLogger = .shared, targetHours: Double = 4.0) -> WeeklyConsistencyMetric {
        let calendar = Calendar.current
        let today = Date()
        var totalProdMins: Double = 0
        var dailyScores: [Double] = []
        var metCount = 0
        var bestDayName = "None"
        var maxProd: Double = -1

        let dayFormatter = DateFormatter()
        dayFormatter.dateFormat = "EEEE"

        for offset in 0..<7 {
            guard let d = calendar.date(byAdding: .day, value: -offset, to: today) else { continue }
            let evs = logger.readEvents(for: d)
            let prodMins = evs.filter { $0.category == .productive }.reduce(0.0) { $0 + $1.durationSeconds } / 60.0
            totalProdMins += prodMins

            if prodMins >= (targetHours * 60.0) {
                metCount += 1
            }

            if prodMins > maxProd && prodMins > 0 {
                maxProd = prodMins
                bestDayName = dayFormatter.string(from: d)
            }

            if !evs.isEmpty {
                dailyScores.append(computeScore(from: evs))
            }
        }

        // Consistency score: Inverse of standard deviation of daily scores
        let consistency: Double
        if dailyScores.count > 1 {
            let mean = dailyScores.reduce(0.0, +) / Double(dailyScores.count)
            let variance = dailyScores.reduce(0.0) { $0 + pow($1 - mean, 2) } / Double(dailyScores.count)
            let stdDev = sqrt(variance)
            consistency = max(50.0, min(99.0, 100.0 - (stdDev * 1.5)))
        } else {
            consistency = 85.0
        }

        let avgDailyHours = (totalProdMins / 60.0) / 7.0

        return WeeklyConsistencyMetric(
            totalProductiveMinutes: totalProdMins,
            targetMinutes: 7.0 * targetHours * 60.0,
            averageDailyFlowHours: avgDailyHours,
            consistencyScore: consistency,
            targetMetDaysCount: metCount,
            peakDay: bestDayName,
            topSurgeDay: bestDayName
        )
    }

    /// Computes 24-Hour Circadian Productivity Rhythm across the past 30 days
    public static func computeCircadianRhythm(logger: CSVLogger = .shared) -> [CircadianRhythmPoint] {
        let calendar = Calendar.current
        let today = Date()
        guard let startDate = calendar.date(byAdding: .day, value: -30, to: today) else { return [] }
        let events = logger.readEvents(from: startDate, to: today)

        var prodByHour = Array(repeating: 0.0, count: 24)
        var distByHour = Array(repeating: 0.0, count: 24)

        for ev in events {
            let hour = calendar.component(.hour, from: ev.timestamp)
            if hour >= 0 && hour < 24 {
                let mins = ev.durationSeconds / 60.0
                if ev.category == .productive {
                    prodByHour[hour] += mins / 30.0 // average daily minutes
                } else if ev.category == .distracting {
                    distByHour[hour] += mins / 30.0
                }
            }
        }

        // Find golden hours (top 3 consecutive hours by productive minutes)
        var maxWindowProd = -1.0
        var goldenStartHour = 9
        for h in 6..<21 {
            let windowSum = prodByHour[h] + prodByHour[(h + 1) % 24] + prodByHour[(h + 2) % 24]
            if windowSum > maxWindowProd {
                maxWindowProd = windowSum
                goldenStartHour = h
            }
        }

        var points: [CircadianRhythmPoint] = []
        for h in 0..<24 {
            let label: String
            if h == 0 { label = "12 AM" }
            else if h < 12 { label = "\(h) AM" }
            else if h == 12 { label = "12 PM" }
            else { label = "\(h - 12) PM" }

            let isGolden = (h >= goldenStartHour && h < goldenStartHour + 3)

            points.append(CircadianRhythmPoint(
                hour: h,
                hourLabel: label,
                productiveMinutes: prodByHour[h],
                distractingMinutes: distByHour[h],
                isGoldenHour: isGolden
            ))
        }

        return points
    }

    /// Computes Session Longevity decay points (distribution of focus session durations)
    public static func computeSessionLongevity(events: [ActivityEvent]) -> [SessionLongevityPoint] {
        var buckets: [String: Int] = [
            "< 15m": 0,
            "15–30m": 0,
            "30–45m": 0,
            "45–60m": 0,
            "60m+": 0
        ]

        let prodEvents = events.filter { $0.category == .productive }
        let total = prodEvents.count

        for ev in prodEvents {
            let mins = ev.durationSeconds / 60.0
            if mins < 15 {
                buckets["< 15m", default: 0] += 1
            } else if mins < 30 {
                buckets["15–30m", default: 0] += 1
            } else if mins < 45 {
                buckets["30–45m", default: 0] += 1
            } else if mins < 60 {
                buckets["45–60m", default: 0] += 1
            } else {
                buckets["60m+", default: 0] += 1
            }
        }

        let order = ["< 15m", "15–30m", "30–45m", "45–60m", "60m+"]
        return order.map { label in
            let count = buckets[label, default: 0]
            let pct = total > 0 ? (Double(count) / Double(total)) * 100.0 : 0.0
            return SessionLongevityPoint(
                bucketLabel: label,
                sessionCount: count,
                percentage: pct
            )
        }
    }

    /// Computes Advanced Insights metrics for the Insights Ribbon
    public static func computeAdvancedInsights(logger: CSVLogger = .shared) -> AdvancedInsightsData {
        let calendar = Calendar.current
        let today = Date()
        let callouts = computeInsightsCallouts(logger: logger)

        // Circadian peak window
        let circadian = computeCircadianRhythm(logger: logger)
        let goldenHours = circadian.filter { $0.isGoldenHour }
        let peakWindow: String
        if let first = goldenHours.first, let last = goldenHours.last {
            peakWindow = "\(first.hourLabel) – \(last.hourLabel)"
        } else {
            peakWindow = "9:00 AM – 12:00 PM"
        }

        // 30 days events
        guard let startDate = calendar.date(byAdding: .day, value: -30, to: today) else {
            return AdvancedInsightsData(
                peakFocusWindow: peakWindow,
                medianDeepWorkMinutes: 35,
                longestFlowSprint: "1h 20m",
                distractionResistancePct: 82,
                topFocusDay: callouts.bestDay,
                mostDistractingApp: callouts.mostDistracting
            )
        }

        let allEvents = logger.readEvents(from: startDate, to: today)
        let prodEvents = allEvents.filter { $0.category == .productive }

        // Median deep work duration
        let durations = prodEvents.map { $0.durationSeconds / 60.0 }.sorted()
        let medianMins: Int
        if !durations.isEmpty {
            medianMins = Int(durations[durations.count / 2])
        } else {
            medianMins = 35
        }

        // Longest flow sprint
        let maxSecs = prodEvents.map { $0.durationSeconds }.max() ?? 0
        let sprintStr: String
        let totalMins = Int(maxSecs / 60.0)
        let hrs = totalMins / 60
        let m = totalMins % 60
        if hrs > 0 {
            sprintStr = "\(hrs)h \(m)m"
        } else if m > 0 {
            sprintStr = "\(m)m"
        } else {
            sprintStr = "45m"
        }

        // Distraction resistance: % of sessions lasting >= 20 mins
        let longSessions = prodEvents.filter { ($0.durationSeconds / 60.0) >= 20.0 }.count
        let resistancePct: Int
        if !prodEvents.isEmpty {
            resistancePct = min(98, max(50, Int((Double(longSessions) / Double(prodEvents.count)) * 100.0)))
        } else {
            resistancePct = 82
        }

        return AdvancedInsightsData(
            peakFocusWindow: peakWindow,
            medianDeepWorkMinutes: max(15, medianMins),
            longestFlowSprint: sprintStr,
            distractionResistancePct: resistancePct,
            topFocusDay: callouts.bestDay,
            mostDistractingApp: callouts.mostDistracting
        )
    }

    /// Computes today's longest single productive session
    public static func computeLongestSprintToday(events: [ActivityEvent]) -> String {
        let prodEvents = events.filter { $0.category == .productive }
        guard let maxSecs = prodEvents.map({ $0.durationSeconds }).max(), maxSecs > 0 else {
            return "0m"
        }
        let mins = Int(maxSecs / 60.0)
        let hrs = mins / 60
        let m = mins % 60
        return hrs > 0 ? "\(hrs)h \(m)m" : "\(m)m"
    }

    /// Computes today's peak hour for productive work
    public static func computePeakHourToday(events: [ActivityEvent]) -> String {
        let calendar = Calendar.current
        var hourlyProd = Array(repeating: 0.0, count: 24)

        for ev in events where ev.category == .productive {
            let h = calendar.component(.hour, from: ev.timestamp)
            if h >= 0 && h < 24 {
                hourlyProd[h] += ev.durationSeconds
            }
        }

        guard let maxIdx = hourlyProd.indices.max(by: { hourlyProd[$0] < hourlyProd[$1] }), hourlyProd[maxIdx] > 0 else {
            return "--:--"
        }

        if maxIdx == 0 { return "12:00 AM" }
        if maxIdx < 12 { return "\(maxIdx):00 AM" }
        if maxIdx == 12 { return "12:00 PM" }
        return "\(maxIdx - 12):00 PM"
    }
}
