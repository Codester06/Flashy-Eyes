import Foundation
import SwiftUI

public struct CategorySummary: Identifiable {
    public var id: String { category.rawValue }
    public let category: AppCategory
    public var durationSeconds: TimeInterval
    public var percentage: Double // 0.0 to 100.0

    public var minutes: Double {
        durationSeconds / 60.0
    }

    public var formattedDuration: String {
        let totalMinutes = Int(durationSeconds) / 60
        let hours = totalMinutes / 60
        let mins = totalMinutes % 60
        if hours > 0 {
            return "\(hours)h \(mins)m"
        } else {
            return "\(mins)m"
        }
    }
}

public struct AppUsageSummary: Identifiable {
    public var id: String { appName }
    public let appName: String
    public let category: AppCategory
    public var durationSeconds: TimeInterval
    public var percentage: Double // 0.0 to 1.0

    public var formattedDuration: String {
        let totalMinutes = Int(durationSeconds) / 60
        let hours = totalMinutes / 60
        let mins = totalMinutes % 60
        if hours > 0 {
            return "\(hours)h \(mins)m"
        } else {
            return "\(mins)m"
        }
    }
}

public struct DailyStackedSummary: Identifiable {
    public var id: String { dayLabel }
    public let date: Date
    public let dayLabel: String // e.g., "Mon", "Tue"
    public var productiveMinutes: Double
    public var neutralMinutes: Double
    public var distractingMinutes: Double

    public var totalMinutes: Double {
        productiveMinutes + neutralMinutes + distractingMinutes
    }
}

public struct HeatmapCell: Identifiable {
    public var id: String { "\(dayIndex)-\(hour)" }
    public let dayIndex: Int // 0 to 6 (Monday to Sunday)
    public let dayName: String // "Mon", "Tue", etc.
    public let hour: Int // 0 to 23
    public var activeMinutes: Double

    public var intensity: Double {
        min(1.0, activeMinutes / 60.0)
    }
}

public struct TrendPoint: Identifiable {
    public var id: String { dateLabel }
    public let date: Date
    public let dateLabel: String // e.g. "09/01"
    public let score: Double // 0 to 100
    public var movingAverage: Double // 3-day smoothed
}

public struct GoalWarning: Identifiable {
    public var id: String { category.rawValue }
    public let category: AppCategory
    public let currentMinutes: Int
    public let goalMinutes: Int

    public var message: String {
        switch category {
        case .distracting:
            return "Distracting time exceeded (\(currentMinutes)m / \(goalMinutes)m goal)"
        case .productive:
            return "Productive daily goal reached! (\(currentMinutes)m / \(goalMinutes)m)"
        case .neutral:
            return "Neutral time limit crossed (\(currentMinutes)m / \(goalMinutes)m)"
        }
    }
}

// MARK: - Multi-Parameter Analytics Models

public struct HourlyVelocityPoint: Identifiable {
    public var id: Int { hour }
    public let hour: Int // 0 to 23
    public let hourLabel: String // "9 AM", "2 PM"
    public var productiveMinutes: Double
    public var distractingMinutes: Double
}

public struct SessionDurationBucket: Identifiable {
    public var id: String { label }
    public let label: String // "< 5m", "5-15m", "15-30m", "30-60m", "60m+"
    public var count: Int
    public var totalMinutes: Double
}

public struct ContextSwitchMetric {
    public var totalSwitches: Int
    public var switchesPerHour: Double
    public var fragmentationLevel: String
    public var levelColor: Color

    public init(totalSwitches: Int, activeHours: Double) {
        self.totalSwitches = totalSwitches
        let hours = max(0.5, activeHours)
        let rate = Double(totalSwitches) / hours
        self.switchesPerHour = rate

        if rate < 8.0 {
            self.fragmentationLevel = "Deep Flow State"
            self.levelColor = AppCategory.productive.color
        } else if rate < 20.0 {
            self.fragmentationLevel = "Balanced Focus"
            self.levelColor = AppCategory.neutral.color
        } else {
            self.fragmentationLevel = "High Fragmentation"
            self.levelColor = AppCategory.distracting.color
        }
    }
}

public struct DayOfWeekAverage: Identifiable {
    public var id: String { dayLabel }
    public let dayLabel: String // "Mon", "Tue"...
    public var averageScore: Double // 0 to 100
    public var productiveHours: Double
}

public struct TimeOfDayPerformance: Identifiable {
    public var id: String { name }
    public let name: String // "Morning", "Afternoon", "Evening", "Night"
    public let hoursRange: String // "6 AM – 12 PM"
    public let icon: String
    public var productiveMinutes: Double
    public var distractingMinutes: Double
    public var focusScore: Double
}

public struct CategoryDonutSlice: Identifiable {
    public var id: String { category.rawValue }
    public let category: AppCategory
    public var minutes: Double
    public var percentage: Double
}

public struct CognitiveSwitchTrend: Identifiable {
    public var id: String { dayLabel }
    public let dayLabel: String
    public var switchesPerHour: Double
}

public struct ProductivityRatioPoint: Identifiable {
    public var id: String { dateLabel }
    public let dateLabel: String
    public var productivePct: Double
    public var distractingPct: Double
}

// MARK: - Menu Bar Icon Style
public enum MenuBarIconStyle: String, CaseIterable, Identifiable, Codable {
    case target = "Target"
    case scope = "Scope"
    case bolt = "Energy Bolt"
    case chart = "Analytics Bar"
    case flame = "Streak Flame"
    case brain = "Deep Cognitive"

    public var id: String { rawValue }

    public var systemName: String {
        switch self {
        case .target: return "target"
        case .scope: return "scope"
        case .bolt: return "bolt.fill"
        case .chart: return "chart.bar.fill"
        case .flame: return "flame.fill"
        case .brain: return "brain.head.profile"
        }
    }
}

// MARK: - Flow Session Timeline Block
public struct FlowSessionBlock: Identifiable {
    public var id: String
    public let appName: String
    public let category: AppCategory
    public let startTime: Date
    public let endTime: Date
    public let durationMinutes: Double
    public let formattedTime: String
    public let timeRangeString: String
    public let formattedDuration: String

    public init(id: String, appName: String, category: AppCategory, startTime: Date, durationMinutes: Double, isActive: Bool = false) {
        self.id = id
        self.appName = appName
        self.category = category
        self.startTime = startTime
        self.durationMinutes = max(0.1, durationMinutes)

        let calculatedEnd = startTime.addingTimeInterval(durationMinutes * 60.0)
        self.endTime = calculatedEnd

        let formatter = DateFormatter()
        formatter.dateFormat = "h:mm a"
        let startStr = formatter.string(from: startTime)
        self.formattedTime = startStr

        if isActive || id == "current_active_segment" {
            self.timeRangeString = "\(startStr) – Now"
        } else {
            let endStr = formatter.string(from: calculatedEnd)
            self.timeRangeString = "\(startStr) – \(endStr)"
        }

        let totalSeconds = Int(durationMinutes * 60.0)
        if totalSeconds < 60 {
            self.formattedDuration = "\(max(1, totalSeconds))s"
        } else {
            let mins = totalSeconds / 60
            if mins >= 60 {
                self.formattedDuration = "\(mins / 60)h \(mins % 60)m"
            } else {
                self.formattedDuration = "\(mins)m"
            }
        }
    }
}

// MARK: - Daily Target Achievement Ring Data
public struct DailyTargetRingData: Identifiable {
    public var id: String { dayLabel }
    public let dayLabel: String // "Mon", "Tue"...
    public let date: Date
    public let productiveMinutes: Double
    public let targetMinutes: Double
    public let isToday: Bool

    public var completionRatio: Double {
        targetMinutes > 0 ? min(1.5, productiveMinutes / targetMinutes) : 0
    }

    public var isTargetMet: Bool {
        productiveMinutes >= targetMinutes && targetMinutes > 0
    }
}

// MARK: - Weekly Consistency Metric
public struct WeeklyConsistencyMetric {
    public var totalProductiveMinutes: Double
    public var targetMinutes: Double
    public var averageDailyFlowHours: Double
    public var consistencyScore: Double // 0 to 100%
    public var targetMetDaysCount: Int // e.g. 5
    public var peakDay: String
    public var topSurgeDay: String

    public var weeklyTargetRatio: Double {
        targetMinutes > 0 ? min(1.5, totalProductiveMinutes / targetMinutes) : 0
    }
}

// MARK: - Circadian Productivity Rhythm Point
public struct CircadianRhythmPoint: Identifiable {
    public var id: Int { hour }
    public let hour: Int // 0..23
    public let hourLabel: String // "9 AM"
    public var productiveMinutes: Double
    public var distractingMinutes: Double
    public var isGoldenHour: Bool
}

// MARK: - Session Longevity Decay Point
public struct SessionLongevityPoint: Identifiable {
    public var id: String { bucketLabel }
    public let bucketLabel: String // "<15m", "15-30m", "30-45m", "45-60m", "60m+"
    public var sessionCount: Int
    public var percentage: Double // 0 to 100
}

// MARK: - Advanced Insights Data
public struct AdvancedInsightsData {
    public var peakFocusWindow: String
    public var medianDeepWorkMinutes: Int
    public var longestFlowSprint: String
    public var distractionResistancePct: Int
    public var topFocusDay: String
    public var mostDistractingApp: String
}

// MARK: - Past Week vs Current Week Growth Comparison
public struct WeeklyGrowthDayPoint: Identifiable {
    public var id: String { dayLabel }
    public let dayLabel: String // e.g. "Mon", "Tue"
    public let currentMinutes: Double
    public let pastMinutes: Double
    public let cumulativeCurrentMinutes: Double
    public let cumulativePastMinutes: Double
    public let growthMinutes: Double // current - past
}

public struct WeeklyGrowthComparison {
    public var currentWeekTotalMinutes: Double
    public var pastWeekTotalMinutes: Double
    public var growthPercentage: Double // e.g. +14.5%
    public var isGrowthPositive: Bool
    public var dayPoints: [WeeklyGrowthDayPoint]
    public var bestGrowthDay: String // e.g. "Tue"
    public var netGrowthMinutes: Double

    public init(
        currentWeekTotalMinutes: Double = 0,
        pastWeekTotalMinutes: Double = 0,
        growthPercentage: Double = 0,
        isGrowthPositive: Bool = true,
        dayPoints: [WeeklyGrowthDayPoint] = [],
        bestGrowthDay: String = "None",
        netGrowthMinutes: Double = 0
    ) {
        self.currentWeekTotalMinutes = currentWeekTotalMinutes
        self.pastWeekTotalMinutes = pastWeekTotalMinutes
        self.growthPercentage = growthPercentage
        self.isGrowthPositive = isGrowthPositive
        self.dayPoints = dayPoints
        self.bestGrowthDay = bestGrowthDay
        self.netGrowthMinutes = netGrowthMinutes
    }
}

