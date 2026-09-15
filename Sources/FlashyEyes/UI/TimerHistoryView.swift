import SwiftUI
import Charts

public struct TimerHistoryView: View {
    @ObservedObject var historyManager = TimerHistoryManager.shared
    @State private var selectedDays: Int = 7
    @State private var filterPhase: String = "All"
    @Environment(\.dismiss) private var dismiss

    public init() {}

    private var filteredRecords: [TimerSessionRecord] {
        if filterPhase == "All" {
            return historyManager.records
        } else if filterPhase == "Completed" {
            return historyManager.records.filter { $0.isCompleted }
        } else {
            return historyManager.records.filter { $0.phase.localizedCaseInsensitiveContains(filterPhase) }
        }
    }

    public var body: some View {
        VStack(spacing: 0) {
            // Window Header
            HStack {
                HStack(spacing: 10) {
                    ZStack {
                        RoundedRectangle(cornerRadius: 10, style: .continuous)
                            .fill(Color.macSuccess.opacity(0.16))
                            .frame(width: 36, height: 36)
                            .overlay(
                                RoundedRectangle(cornerRadius: 10, style: .continuous)
                                    .strokeBorder(Color.macSuccess.opacity(0.4), lineWidth: 1)
                            )
                        Image(systemName: "chart.xyaxis.line")
                            .font(.system(size: 17, weight: .bold))
                            .foregroundColor(Color.macSuccess)
                    }

                    VStack(alignment: .leading, spacing: 2) {
                        Text("Timer Progress & History")
                            .font(.system(size: 18, weight: .heavy, design: .rounded))
                        Text("Session cadence, interval completions & velocity tracking")
                            .font(.system(size: 11))
                            .foregroundColor(.secondary)
                    }
                }

                Spacer()

                // Timeframe Selector
                Picker("Timeframe", selection: $selectedDays) {
                    Text("7 Days").tag(7)
                    Text("14 Days").tag(14)
                    Text("30 Days").tag(30)
                }
                .pickerStyle(.segmented)
                .frame(width: 190)
            }
            .padding(18)
            .background(VisualEffectView(material: .headerView, blendingMode: .behindWindow))

            Divider().opacity(0.12)

            ScrollView(.vertical, showsIndicators: true) {
                VStack(spacing: 18) {
                    // Metric Command Deck
                    LazyVGrid(columns: [GridItem(.flexible()), GridItem(.flexible()), GridItem(.flexible()), GridItem(.flexible())], spacing: 12) {
                        historyMetricCard(
                            title: "Total Timer Focus",
                            value: String(format: "%.1fh", historyManager.totalTimerMinutes / 60.0),
                            icon: "bolt.fill",
                            color: Color.macSuccess
                        )
                        historyMetricCard(
                            title: "Today's Timer",
                            value: String(format: "%dm", Int(historyManager.todayTimerMinutes)),
                            icon: "timer",
                            color: Color.macAccent
                        )
                        historyMetricCard(
                            title: "Completed Cycles",
                            value: "\(historyManager.completedSessionsCount)",
                            icon: "checkmark.seal.fill",
                            color: Color.macCatDesign
                        )
                        historyMetricCard(
                            title: "Session Streak",
                            value: "\(historyManager.currentStreakDays)d",
                            icon: "flame.fill",
                            color: Color.orange
                        )
                    }

                    // Progress Chart Card
                    VStack(alignment: .leading, spacing: 12) {
                        HStack {
                            VStack(alignment: .leading, spacing: 2) {
                                Text("FOCUS CADENCE VELOCITY")
                                    .font(.system(size: 10, weight: .heavy, design: .monospaced))
                                    .foregroundColor(.secondary)
                                Text("Daily Timer Minutes")
                                    .font(.system(size: 14, weight: .bold))
                            }
                            Spacer()
                        }

                        let progressData = historyManager.dailyProgress(days: selectedDays)
                        Chart(progressData) { item in
                            BarMark(
                                x: .value("Day", item.dayLabel),
                                y: .value("Minutes", item.totalMinutes)
                            )
                            .foregroundStyle(
                                LinearGradient(
                                    colors: [Color.macSuccess, Color.macAccent],
                                    startPoint: .bottom,
                                    endPoint: .top
                                )
                            )
                            .cornerRadius(4)
                        }
                        .chartYAxis {
                            AxisMarks(position: .leading)
                        }
                        .frame(height: 180)
                    }
                    .padding(16)
                    .liquidGlassCard(cornerRadius: 14)

                    // Session Log Table
                    VStack(alignment: .leading, spacing: 12) {
                        HStack {
                            VStack(alignment: .leading, spacing: 2) {
                                Text("CHRONOLOGICAL SESSION LOG")
                                    .font(.system(size: 10, weight: .heavy, design: .monospaced))
                                    .foregroundColor(.secondary)
                                Text("Recorded Intervals (\(filteredRecords.count))")
                                    .font(.system(size: 14, weight: .bold))
                            }

                            Spacer()

                            // Filter Pills
                            HStack(spacing: 4) {
                                ForEach(["All", "Focus", "Break", "Completed"], id: \.self) { filter in
                                    Button(action: {
                                        withAnimation(.spring(response: 0.28, dampingFraction: 0.72)) {
                                            filterPhase = filter
                                        }
                                    }) {
                                        Text(filter)
                                            .font(.system(size: 10.5, weight: filterPhase == filter ? .bold : .medium))
                                            .padding(.horizontal, 8)
                                            .padding(.vertical, 4)
                                            .background(
                                                Capsule().fill(filterPhase == filter ? Color.primary.opacity(0.12) : Color.clear)
                                            )
                                            .foregroundColor(filterPhase == filter ? .primary : .secondary)
                                    }
                                    .buttonStyle(.plain)
                                }
                            }
                            .padding(2)
                            .background(Capsule().fill(Color.primary.opacity(0.04)))
                        }

                        if filteredRecords.isEmpty {
                            VStack(spacing: 8) {
                                Image(systemName: "timer")
                                    .font(.system(size: 26))
                                    .foregroundColor(.secondary.opacity(0.5))
                                Text("No timer sessions recorded in this filter yet.")
                                    .font(.system(size: 12))
                                    .foregroundColor(.secondary)
                            }
                            .frame(maxWidth: .infinity)
                            .padding(.vertical, 28)
                        } else {
                            VStack(spacing: 6) {
                                ForEach(filteredRecords.prefix(20)) { record in
                                    HStack(spacing: 12) {
                                        ZStack {
                                            Circle()
                                                .fill(record.isCompleted ? Color.macSuccess.opacity(0.15) : Color.primary.opacity(0.06))
                                                .frame(width: 28, height: 28)
                                            Image(systemName: record.isCompleted ? "checkmark" : "pause.fill")
                                                .font(.system(size: 11, weight: .bold))
                                                .foregroundColor(record.isCompleted ? Color.macSuccess : .secondary)
                                        }

                                        VStack(alignment: .leading, spacing: 1) {
                                            HStack(spacing: 6) {
                                                Text(record.mode)
                                                    .font(.system(size: 12, weight: .bold))
                                                Text("•")
                                                    .font(.system(size: 8))
                                                    .foregroundColor(.secondary)
                                                Text(record.phase)
                                                    .font(.system(size: 11, weight: .medium))
                                                    .foregroundColor(record.phase == "Focus" ? Color.macSuccess : Color.macAccent)
                                            }
                                            Text(record.formattedDate)
                                                .font(.system(size: 10))
                                                .foregroundColor(.secondary)
                                        }

                                        Spacer()

                                        Text(record.formattedDuration)
                                            .font(.system(size: 12, weight: .bold, design: .monospaced))
                                            .foregroundColor(.primary)
                                            .padding(.horizontal, 8)
                                            .padding(.vertical, 3)
                                            .background(
                                                Capsule().fill(Color.primary.opacity(0.05))
                                            )
                                    }
                                    .padding(.horizontal, 10)
                                    .padding(.vertical, 7)
                                    .background(
                                        RoundedRectangle(cornerRadius: 8)
                                            .fill(Color.primary.opacity(0.03))
                                    )
                                }
                            }
                        }
                    }
                    .padding(16)
                    .liquidGlassCard(cornerRadius: 14)
                }
                .padding(18)
            }
        }
        .frame(minWidth: 680, minHeight: 620)
        .background(
            VisualEffectView(material: .sidebar, blendingMode: .behindWindow)
                .ignoresSafeArea()
        )
    }

    private func historyMetricCard(title: String, value: String, icon: String, color: Color) -> some View {
        VStack(alignment: .leading, spacing: 6) {
            HStack {
                Image(systemName: icon)
                    .font(.system(size: 12, weight: .bold))
                    .foregroundColor(color)
                Spacer()
            }
            Text(value)
                .font(.system(size: 20, weight: .heavy, design: .rounded))
                .foregroundColor(.primary)
            Text(title)
                .font(.system(size: 10.5, weight: .medium))
                .foregroundColor(.secondary)
        }
        .padding(12)
        .liquidGlassCard(cornerRadius: 12, accentColor: color)
    }
}
