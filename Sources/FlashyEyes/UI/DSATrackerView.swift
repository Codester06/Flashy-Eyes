import SwiftUI
import AppKit

// MARK: - Dedicated DSA Problem Tracker View

public struct DSATrackerView: View {
    @ObservedObject var dsaManager = DSAManager.shared
    @ObservedObject var configManager = ConfigManager.shared

    @State private var searchQuery: String = ""
    @State private var selectedDifficultyFilter: DSADifficulty? = nil
    @State private var selectedTopicFilter: DSATopic? = nil
    @State private var selectedPatternFilter: DSAPattern? = nil
    @State private var showNeedsReviewOnly: Bool = false
    @State private var showDueTodayOnly: Bool = false
    @State private var isShowingLogSheet: Bool = false
    @State private var isShowingFlashcardModal: Bool = false
    @State private var isShowingBigOCheatSheet: Bool = false
    @State private var prefilledSolveTime: Int = 25

    // LeetCode Sync State
    @State private var leetcodeUsernameInput: String = ""
    @State private var isConnectingLeetCode: Bool = false
    @State private var isEditingLeetCodeUser: Bool = false

    // Export Feedback Toast
    @State private var showExportToast: Bool = false
    @State private var toastMessage: String = ""

    public var isCompact: Bool
    public var isExtraWide: Bool

    public init(isCompact: Bool = false, isExtraWide: Bool = false) {
        self.isCompact = isCompact
        self.isExtraWide = isExtraWide
    }

    public var body: some View {
        let isNarrow = isCompact
        let isMedium = !isCompact && !isExtraWide

        VStack(alignment: .leading, spacing: 18) {
            // 1. Hero Header & Quick Tools Deck
            dsaHeaderHero(isNarrow: isNarrow)

            // 2. Interactive Speedrun & Interview Timer Tool
            DSASpeedrunTimerView { recordedMins in
                prefilledSolveTime = recordedMins
                isShowingLogSheet = true
            }

            // 3. Spaced Repetition Due Today Action Banner (if reviews exist)
            if !dsaManager.problemsDueForReview.isEmpty {
                spacedRepetitionDueBanner
            }

            // 4. LeetCode Automatic Sync Bar
            leetcodeConnectionCard

            // 5. 4-Card Executive Metrics (with animated pop-up windows on hover)
            dsaMetricCardsGrid(isNarrow: isNarrow, isMedium: isMedium)

            // 6. Algorithmic Pattern Roadmap & NeetCode 150 / Blind 75 Sheet
            DSAPatternRoadmapView(selectedPattern: $selectedPatternFilter)

            // 7. Topic Coverage Section
            topicCoverageSection

            // 8. Search & Multi-Parameter Filter Controls
            filterAndSearchBar(isNarrow: isNarrow)

            // 9. Problems List
            problemsListView
        }
        .padding(.bottom, 24)
        .sheet(isPresented: $isShowingLogSheet) {
            LogDSAProblemSheet(
                isPresented: $isShowingLogSheet,
                initialTime: prefilledSolveTime
            )
        }
        .sheet(isPresented: $isShowingFlashcardModal) {
            DSAFlashcardModalView(isPresented: $isShowingFlashcardModal)
        }
        .sheet(isPresented: $isShowingBigOCheatSheet) {
            DSABigOCheatSheetView(isPresented: $isShowingBigOCheatSheet)
        }
        .overlay(alignment: .bottom) {
            if showExportToast {
                HStack(spacing: 6) {
                    Image(systemName: "checkmark.circle.fill")
                        .foregroundColor(.green)
                    Text(toastMessage)
                        .font(.system(size: 12, weight: .semibold))
                }
                .padding(.horizontal, 16)
                .padding(.vertical, 8)
                .background(Capsule().fill(Color(nsColor: .windowBackgroundColor)))
                .shadow(color: .black.opacity(0.25), radius: 8, y: 4)
                .padding(.bottom, 20)
                .transition(.move(edge: .bottom).combined(with: .opacity))
            }
        }
    }

    // MARK: - 1. Responsive Header Hero with Tools Actions
    private func dsaHeaderHero(isNarrow: Bool) -> some View {
        Group {
            if isNarrow {
                VStack(alignment: .leading, spacing: 12) {
                    HStack(spacing: 12) {
                        ZStack {
                            Circle()
                                .fill(configManager.config.themePreset.accentColor.opacity(0.18))
                                .frame(width: 42, height: 42)
                            Image(systemName: "chevron.left.forwardslash.chevron.right")
                                .font(.system(size: 18, weight: .bold))
                                .foregroundColor(configManager.config.themePreset.accentColor)
                        }

                        VStack(alignment: .leading, spacing: 2) {
                            Text("DSA Practice Tracker")
                                .font(.system(size: 17, weight: .bold, design: .rounded))
                            streakBadge
                        }
                    }

                    toolsButtonBar(isNarrow: true)
                }
            } else {
                HStack(spacing: 16) {
                    ZStack {
                        Circle()
                            .fill(configManager.config.themePreset.accentColor.opacity(0.18))
                            .frame(width: 48, height: 48)
                        Image(systemName: "chevron.left.forwardslash.chevron.right")
                            .font(.system(size: 20, weight: .bold))
                            .foregroundColor(configManager.config.themePreset.accentColor)
                    }

                    VStack(alignment: .leading, spacing: 3) {
                        HStack(spacing: 8) {
                            Text("DSA Practice & Algorithm Tracker")
                                .font(.system(size: 18, weight: .bold, design: .rounded))
                            streakBadge
                        }

                        Text("Track algorithmic problems, practice spaced repetition flashcards, and inspect complexity benchmarks.")
                            .font(.system(size: 11))
                            .foregroundColor(.secondary)
                    }

                    Spacer()

                    toolsButtonBar(isNarrow: false)
                }
            }
        }
        .padding(14)
        .macCard(cornerRadius: 14, tint: configManager.config.themePreset.accentColor)
    }

    private var streakBadge: some View {
        HStack(spacing: 4) {
            Image(systemName: "flame.fill")
                .font(.system(size: 10))
                .foregroundColor(.orange)
            Text("\(dsaManager.streakDays)d streak")
                .font(.system(size: 11, weight: .bold))
                .foregroundColor(.orange)
        }
        .padding(.horizontal, 8)
        .padding(.vertical, 3)
        .background(Capsule().fill(Color.orange.opacity(0.14)))
    }

    private func toolsButtonBar(isNarrow: Bool) -> some View {
        HStack(spacing: 8) {
            // Spaced Repetition Flashcards
            Button(action: { isShowingFlashcardModal = true }) {
                HStack(spacing: 5) {
                    Image(systemName: "sparkles.rectangle.stack.fill")
                        .font(.system(size: 11, weight: .bold))
                        .foregroundColor(Color.macAccent)
                    Text("Flashcards")
                        .font(.system(size: 12, weight: .semibold))
                    if !dsaManager.problemsDueForReview.isEmpty {
                        Text("\(dsaManager.problemsDueForReview.count)")
                            .font(.system(size: 10, weight: .bold, design: .rounded))
                            .padding(.horizontal, 5)
                            .padding(.vertical, 1)
                            .background(Capsule().fill(Color.macAccent))
                            .foregroundColor(.white)
                    }
                }
                .padding(.horizontal, 10)
                .padding(.vertical, 7)
                .background(RoundedRectangle(cornerRadius: 8).fill(Color.macAccent.opacity(0.14)))
                .overlay(RoundedRectangle(cornerRadius: 8).strokeBorder(Color.macAccent.opacity(0.35), lineWidth: 1))
                .foregroundColor(Color.macAccent)
            }
            .buttonStyle(.plain)
            .help("Launch Spaced Repetition Flashcards Review Mode")

            // Big-O Cheat Sheet
            Button(action: { isShowingBigOCheatSheet = true }) {
                HStack(spacing: 4) {
                    Image(systemName: "function")
                        .font(.system(size: 11, weight: .bold))
                    Text("Big-O Guide")
                        .font(.system(size: 12, weight: .semibold))
                }
                .padding(.horizontal, 10)
                .padding(.vertical, 7)
                .background(RoundedRectangle(cornerRadius: 8).fill(Color.blue.opacity(0.14)))
                .overlay(RoundedRectangle(cornerRadius: 8).strokeBorder(Color.blue.opacity(0.35), lineWidth: 1))
                .foregroundColor(.blue)
            }
            .buttonStyle(.plain)
            .help("Inspect input constraints (N) rules and data structure complexities")

            // Export Menu
            Menu {
                Button("Copy Markdown Summary") {
                    copyToClipboard(dsaManager.exportMarkdown(), toast: "Copied Markdown summary to clipboard!")
                }
                Button("Export JSON Backup") {
                    if let data = try? JSONEncoder().encode(dsaManager.problems),
                       let str = String(data: data, encoding: .utf8) {
                        copyToClipboard(str, toast: "Copied JSON backup to clipboard!")
                    }
                }
            } label: {
                Image(systemName: "square.and.arrow.up")
                    .font(.system(size: 12, weight: .bold))
                    .foregroundColor(.secondary)
                    .frame(width: 30, height: 30)
                    .background(RoundedRectangle(cornerRadius: 8).fill(Color.primary.opacity(0.06)))
            }
            .menuStyle(.borderlessButton)
            .frame(width: 30)

            // CTA: Log New Problem
            Button(action: {
                prefilledSolveTime = 25
                isShowingLogSheet = true
            }) {
                HStack(spacing: 5) {
                    Image(systemName: "plus")
                        .font(.system(size: 11, weight: .bold))
                    Text("Log Problem")
                        .font(.system(size: 12, weight: .semibold))
                }
                .padding(.horizontal, 14)
                .padding(.vertical, 7)
                .background(RoundedRectangle(cornerRadius: 8).fill(configManager.config.themePreset.accentColor))
                .foregroundColor(.white)
            }
            .buttonStyle(.plain)
            .help("Log a newly solved DSA problem")
        }
    }

    private func copyToClipboard(_ content: String, toast: String) {
        NSPasteboard.general.clearContents()
        NSPasteboard.general.setString(content, forType: .string)
        withAnimation {
            toastMessage = toast
            showExportToast = true
        }
        DispatchQueue.main.asyncAfter(deadline: .now() + 2.5) {
            withAnimation {
                showExportToast = false
            }
        }
    }

    // MARK: - 3. Spaced Repetition Due Today Banner
    private var spacedRepetitionDueBanner: some View {
        HStack(spacing: 12) {
            ZStack {
                Circle().fill(Color.macAccent.opacity(0.2)).frame(width: 36, height: 36)
                Image(systemName: "clock.badge.exclamationmark.fill")
                    .font(.system(size: 14, weight: .bold))
                    .foregroundColor(Color.macAccent)
            }

            VStack(alignment: .leading, spacing: 2) {
                Text("\(dsaManager.problemsDueForReview.count) Problems Due for Spaced Review Today")
                    .font(.system(size: 13, weight: .bold))
                Text("Reviewing algorithms at scheduled intervals cements pattern recognition for technical interviews.")
                    .font(.system(size: 11))
                    .foregroundColor(.secondary)
            }

            Spacer()

            Button(action: { isShowingFlashcardModal = true }) {
                HStack(spacing: 4) {
                    Image(systemName: "play.fill")
                        .font(.system(size: 10, weight: .bold))
                    Text("Start Review Session")
                        .font(.system(size: 12, weight: .bold))
                }
                .padding(.horizontal, 14)
                .padding(.vertical, 6)
                .background(RoundedRectangle(cornerRadius: 8).fill(Color.macAccent))
                .foregroundColor(.white)
            }
            .buttonStyle(.plain)
        }
        .padding(12)
        .macCard(cornerRadius: 12, tint: Color.macAccent)
    }

    // MARK: - 4. LeetCode Automatic Sync Bar
    private func formattedLastSync(_ date: Date?) -> String {
        guard let date = date else { return "Never" }
        let diff = Int(Date().timeIntervalSince(date))
        if diff < 60 { return "Just now" }
        if diff < 3600 { return "\(diff / 60)m ago" }
        if diff < 86400 { return "\(diff / 3600)h ago" }
        let formatter = DateFormatter()
        formatter.dateFormat = "MMM d, h:mm a"
        return formatter.string(from: date)
    }

    private var leetcodeConnectionCard: some View {
        VStack(spacing: 10) {
            if dsaManager.leetcodeUsername.isEmpty || isEditingLeetCodeUser {
                // Connect Form
                Group {
                    if isCompact {
                        VStack(alignment: .leading, spacing: 10) {
                            HStack(spacing: 10) {
                                ZStack {
                                    RoundedRectangle(cornerRadius: 8, style: .continuous)
                                        .fill(Color.orange.opacity(0.16))
                                        .frame(width: 32, height: 32)
                                    Image(systemName: "chevron.left.forwardslash.chevron.right")
                                        .font(.system(size: 13, weight: .bold))
                                        .foregroundColor(.orange)
                                }

                                VStack(alignment: .leading, spacing: 1) {
                                    Text("Connect LeetCode Profile")
                                        .font(.system(size: 13, weight: .bold))
                                    Text("Sync accepted problems & streaks.")
                                        .font(.system(size: 10))
                                        .foregroundColor(.secondary)
                                }
                            }

                            HStack(spacing: 8) {
                                HStack(spacing: 4) {
                                    Text("@")
                                        .font(.system(size: 12, weight: .bold))
                                        .foregroundColor(.secondary)
                                    TextField("username (e.g. lee215)", text: $leetcodeUsernameInput)
                                        .textFieldStyle(.plain)
                                        .font(.system(size: 12))
                                        .onSubmit { handleConnectLeetCode() }
                                }
                                .padding(.horizontal, 8)
                                .padding(.vertical, 5)
                                .background(RoundedRectangle(cornerRadius: 6).fill(Color.primary.opacity(0.06)))
                                .overlay(RoundedRectangle(cornerRadius: 6).strokeBorder(Color.primary.opacity(0.12), lineWidth: 1))

                                Button(action: handleConnectLeetCode) {
                                    Text(isConnectingLeetCode ? "..." : "Connect")
                                        .font(.system(size: 11, weight: .semibold))
                                        .padding(.horizontal, 10)
                                        .padding(.vertical, 5)
                                        .background(RoundedRectangle(cornerRadius: 6).fill(Color.orange))
                                        .foregroundColor(.white)
                                }
                                .buttonStyle(.plain)
                                .disabled(isConnectingLeetCode || leetcodeUsernameInput.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty)

                                if isEditingLeetCodeUser {
                                    Button("Cancel") {
                                        withAnimation { isEditingLeetCodeUser = false }
                                    }
                                    .font(.system(size: 11))
                                    .foregroundColor(.secondary)
                                    .buttonStyle(.plain)
                                }
                            }
                        }
                    } else {
                        HStack(spacing: 14) {
                            ZStack {
                                RoundedRectangle(cornerRadius: 10, style: .continuous)
                                    .fill(Color.orange.opacity(0.16))
                                    .frame(width: 38, height: 38)
                                Image(systemName: "chevron.left.forwardslash.chevron.right")
                                    .font(.system(size: 15, weight: .bold))
                                    .foregroundColor(.orange)
                            }

                            VStack(alignment: .leading, spacing: 2) {
                                Text("Connect LeetCode Profile")
                                    .font(.system(size: 13, weight: .bold))
                                Text("Sync accepted problems, difficulty totals, and streak data seamlessly.")
                                    .font(.system(size: 11))
                                    .foregroundColor(.secondary)
                            }

                            Spacer(minLength: 12)

                            HStack(spacing: 8) {
                                HStack(spacing: 4) {
                                    Text("@")
                                        .font(.system(size: 12, weight: .bold))
                                        .foregroundColor(.secondary)
                                    TextField("username (e.g. lee215)", text: $leetcodeUsernameInput)
                                        .textFieldStyle(.plain)
                                        .font(.system(size: 12))
                                        .frame(width: 170)
                                        .onSubmit { handleConnectLeetCode() }
                                }
                                .padding(.horizontal, 10)
                                .padding(.vertical, 6)
                                .background(RoundedRectangle(cornerRadius: 8).fill(Color.primary.opacity(0.06)))
                                .overlay(RoundedRectangle(cornerRadius: 8).strokeBorder(Color.primary.opacity(0.12), lineWidth: 1))

                                Button(action: handleConnectLeetCode) {
                                    HStack(spacing: 4) {
                                        if isConnectingLeetCode {
                                            ProgressView().controlSize(.small)
                                        } else {
                                            Image(systemName: "link")
                                                .font(.system(size: 11, weight: .bold))
                                        }
                                        Text(isConnectingLeetCode ? "Connecting..." : "Connect")
                                            .font(.system(size: 12, weight: .semibold))
                                    }
                                    .padding(.horizontal, 12)
                                    .padding(.vertical, 6)
                                    .background(RoundedRectangle(cornerRadius: 8).fill(Color.orange))
                                    .foregroundColor(.white)
                                }
                                .buttonStyle(.plain)
                                .disabled(isConnectingLeetCode || leetcodeUsernameInput.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty)

                                if isEditingLeetCodeUser {
                                    Button("Cancel") {
                                        withAnimation { isEditingLeetCodeUser = false }
                                    }
                                    .font(.system(size: 11))
                                    .foregroundColor(.secondary)
                                    .buttonStyle(.plain)
                                }
                            }
                        }
                    }
                }
            } else {
                // Connected Bar
                Group {
                    if isCompact {
                        VStack(alignment: .leading, spacing: 8) {
                            HStack(spacing: 10) {
                                ZStack {
                                    RoundedRectangle(cornerRadius: 7, style: .continuous)
                                        .fill(Color.orange.opacity(0.16))
                                        .frame(width: 30, height: 30)
                                    Image(systemName: "chevron.left.forwardslash.chevron.right")
                                        .font(.system(size: 12, weight: .bold))
                                        .foregroundColor(.orange)
                                }

                                Text("@\(dsaManager.leetcodeUsername)")
                                    .font(.system(size: 13, weight: .bold, design: .rounded))

                                Circle().fill(Color.green).frame(width: 5, height: 5)
                                Text("Synced").font(.system(size: 9, weight: .semibold)).foregroundColor(.green)

                                Spacer()

                                HStack(spacing: 4) {
                                    Button(action: handleSyncLeetCodeNow) {
                                        Image(systemName: "arrow.triangle.2.circlepath")
                                            .font(.system(size: 10, weight: .bold))
                                            .rotationEffect(.degrees(dsaManager.isSyncingLeetCode ? 360 : 0))
                                            .animation(dsaManager.isSyncingLeetCode ? .linear(duration: 1.0).repeatForever(autoreverses: false) : .default, value: dsaManager.isSyncingLeetCode)
                                            .frame(width: 24, height: 24)
                                            .background(RoundedRectangle(cornerRadius: 6).fill(Color.orange.opacity(0.16)))
                                            .foregroundColor(.orange)
                                    }
                                    .buttonStyle(.plain)
                                    .disabled(dsaManager.isSyncingLeetCode)

                                    Menu {
                                        Button("Change Username") {
                                            leetcodeUsernameInput = dsaManager.leetcodeUsername
                                            withAnimation { isEditingLeetCodeUser = true }
                                        }
                                        Divider()
                                        Button("Disconnect Account", role: .destructive) {
                                            withAnimation { dsaManager.disconnectLeetCode() }
                                        }
                                    } label: {
                                        Image(systemName: "ellipsis")
                                            .font(.system(size: 10, weight: .bold))
                                            .foregroundColor(.secondary)
                                            .frame(width: 24, height: 24)
                                            .background(RoundedRectangle(cornerRadius: 6).fill(Color.primary.opacity(0.06)))
                                    }
                                    .menuStyle(.borderlessButton)
                                    .frame(width: 24)
                                }
                            }

                            if let stats = dsaManager.leetcodeStats {
                                HStack(spacing: 8) {
                                    Text("\(stats.totalSolved) Solved")
                                        .font(.system(size: 10, weight: .bold))
                                    HStack(spacing: 2) {
                                        Circle().fill(DSADifficulty.easy.color).frame(width: 4, height: 4)
                                        Text("\(stats.easySolved)E").font(.system(size: 9)).foregroundColor(.secondary)
                                    }
                                    HStack(spacing: 2) {
                                        Circle().fill(DSADifficulty.medium.color).frame(width: 4, height: 4)
                                        Text("\(stats.mediumSolved)M").font(.system(size: 9)).foregroundColor(.secondary)
                                    }
                                    HStack(spacing: 2) {
                                        Circle().fill(DSADifficulty.hard.color).frame(width: 4, height: 4)
                                        Text("\(stats.hardSolved)H").font(.system(size: 9)).foregroundColor(.secondary)
                                    }
                                    Spacer()
                                    Text("Synced \(formattedLastSync(dsaManager.lastSyncedAt))")
                                        .font(.system(size: 9))
                                        .foregroundColor(.secondary)
                                }
                            }
                        }
                    } else {
                        HStack(spacing: 12) {
                            ZStack {
                                RoundedRectangle(cornerRadius: 8, style: .continuous)
                                    .fill(Color.orange.opacity(0.16))
                                    .frame(width: 36, height: 36)
                                Image(systemName: "chevron.left.forwardslash.chevron.right")
                                    .font(.system(size: 14, weight: .bold))
                                    .foregroundColor(.orange)
                            }

                            VStack(alignment: .leading, spacing: 3) {
                                HStack(spacing: 8) {
                                    Text("@\(dsaManager.leetcodeUsername)")
                                        .font(.system(size: 13, weight: .bold, design: .rounded))

                                    HStack(spacing: 3) {
                                        Circle().fill(Color.green).frame(width: 5, height: 5)
                                        Text("Synced")
                                            .font(.system(size: 9, weight: .semibold))
                                            .foregroundColor(.green)
                                    }
                                    .padding(.horizontal, 6)
                                    .padding(.vertical, 2)
                                    .background(Capsule().fill(Color.green.opacity(0.12)))

                                    if dsaManager.autoSyncEnabled {
                                        HStack(spacing: 3) {
                                            Image(systemName: "bolt.badge.clock.fill")
                                                .font(.system(size: 8))
                                            Text("Auto-Sync 15m")
                                                .font(.system(size: 9, weight: .medium))
                                        }
                                        .foregroundColor(.cyan)
                                        .padding(.horizontal, 5)
                                        .padding(.vertical, 2)
                                        .background(Capsule().fill(Color.cyan.opacity(0.12)))
                                    }

                                    Text("• Last synced: \(formattedLastSync(dsaManager.lastSyncedAt))")
                                        .font(.system(size: 10))
                                        .foregroundColor(.secondary)
                                }

                                if let stats = dsaManager.leetcodeStats {
                                    HStack(spacing: 10) {
                                        Text("LeetCode Solved: \(stats.totalSolved)")
                                            .font(.system(size: 11, weight: .semibold))
                                            .foregroundColor(.secondary)
                                        HStack(spacing: 3) {
                                            Circle().fill(DSADifficulty.easy.color).frame(width: 5, height: 5)
                                            Text("\(stats.easySolved) Easy").font(.system(size: 10)).foregroundColor(.secondary)
                                        }
                                        HStack(spacing: 3) {
                                            Circle().fill(DSADifficulty.medium.color).frame(width: 5, height: 5)
                                            Text("\(stats.mediumSolved) Med").font(.system(size: 10)).foregroundColor(.secondary)
                                        }
                                        HStack(spacing: 3) {
                                            Circle().fill(DSADifficulty.hard.color).frame(width: 5, height: 5)
                                            Text("\(stats.hardSolved) Hard").font(.system(size: 10)).foregroundColor(.secondary)
                                        }
                                        if let rank = stats.ranking {
                                            Text("• Global Rank #\(rank)")
                                                .font(.system(size: 10, weight: .medium))
                                                .foregroundColor(.secondary)
                                        }
                                    }
                                }
                            }

                            Spacer(minLength: 12)

                            HStack(spacing: 6) {
                                Button(action: handleSyncLeetCodeNow) {
                                    HStack(spacing: 4) {
                                        Image(systemName: "arrow.triangle.2.circlepath")
                                            .font(.system(size: 10, weight: .bold))
                                            .rotationEffect(.degrees(dsaManager.isSyncingLeetCode ? 360 : 0))
                                            .animation(dsaManager.isSyncingLeetCode ? .linear(duration: 1.0).repeatForever(autoreverses: false) : .default, value: dsaManager.isSyncingLeetCode)
                                        Text(dsaManager.isSyncingLeetCode ? "Syncing..." : "Sync Now")
                                            .font(.system(size: 11, weight: .semibold))
                                    }
                                    .padding(.horizontal, 10)
                                    .padding(.vertical, 6)
                                    .background(RoundedRectangle(cornerRadius: 6).fill(Color.orange.opacity(0.16)))
                                    .foregroundColor(.orange)
                                }
                                .buttonStyle(.plain)
                                .disabled(dsaManager.isSyncingLeetCode)

                                Button(action: {
                                    withAnimation { dsaManager.toggleAutoSync() }
                                }) {
                                    Image(systemName: dsaManager.autoSyncEnabled ? "bolt.badge.clock.fill" : "bolt.slash")
                                        .font(.system(size: 11, weight: .semibold))
                                        .foregroundColor(dsaManager.autoSyncEnabled ? .cyan : .secondary)
                                        .frame(width: 26, height: 26)
                                        .background(RoundedRectangle(cornerRadius: 6).fill(Color.primary.opacity(0.06)))
                                }
                                .buttonStyle(.plain)

                                Menu {
                                    Button("Change Username") {
                                        leetcodeUsernameInput = dsaManager.leetcodeUsername
                                        withAnimation { isEditingLeetCodeUser = true }
                                    }
                                    Divider()
                                    Button("Disconnect Account", role: .destructive) {
                                        withAnimation { dsaManager.disconnectLeetCode() }
                                    }
                                } label: {
                                    Image(systemName: "ellipsis")
                                        .font(.system(size: 11, weight: .bold))
                                        .foregroundColor(.secondary)
                                        .frame(width: 26, height: 26)
                                        .background(RoundedRectangle(cornerRadius: 6).fill(Color.primary.opacity(0.06)))
                                }
                                .menuStyle(.borderlessButton)
                                .frame(width: 26)
                            }
                        }
                    }
                }
            }

            if let msg = dsaManager.syncStatusMessage {
                HStack(spacing: 6) {
                    Image(systemName: msg.contains("failed") || msg.contains("Error") ? "exclamationmark.triangle.fill" : "checkmark.circle.fill")
                        .font(.system(size: 10))
                        .foregroundColor(msg.contains("failed") || msg.contains("Error") ? .red : .green)
                    Text(msg)
                        .font(.system(size: 10, weight: .medium))
                        .foregroundColor(.secondary)
                    Spacer()
                    Button("Dismiss") {
                        withAnimation { dsaManager.syncStatusMessage = nil }
                    }
                    .font(.system(size: 10, weight: .semibold))
                    .buttonStyle(.plain)
                    .foregroundColor(.secondary)
                }
                .padding(.horizontal, 8)
                .padding(.vertical, 3)
                .background(RoundedRectangle(cornerRadius: 6).fill(Color.primary.opacity(0.04)))
            }
        }
        .padding(12)
        .macCard(cornerRadius: 12, tint: Color.orange.opacity(0.12))
    }

    private func handleConnectLeetCode() {
        guard !leetcodeUsernameInput.isEmpty else { return }
        isConnectingLeetCode = true
        Task {
            let (_, _) = await dsaManager.connectLeetCode(username: leetcodeUsernameInput)
            await MainActor.run {
                isConnectingLeetCode = false
                isEditingLeetCodeUser = false
            }
        }
    }

    private func handleSyncLeetCodeNow() {
        Task {
            _ = await dsaManager.syncLeetCodeNow()
        }
    }

    // MARK: - 5. Responsive 4-Card Executive Metrics (with Animated Pop-up Windows on Hover)
    private func dsaMetricCardsGrid(isNarrow: Bool, isMedium: Bool) -> some View {
        let columns = [GridItem(.adaptive(minimum: 200, maximum: 360), spacing: 12)]

        return LazyVGrid(columns: columns, spacing: 12) {
            // Card 1: Daily Target Card
            DSAMetricCard(
                title: "Daily Target",
                icon: "target",
                dotColor: dsaManager.todaySolvedCount >= dsaManager.dailyGoal ? .green : .blue,
                badgeText: dsaManager.todaySolvedCount >= dsaManager.dailyGoal ? "Achieved" : "\(dsaManager.dailyGoal - dsaManager.todaySolvedCount) left",
                badgeColor: dsaManager.todaySolvedCount >= dsaManager.dailyGoal ? .green : .blue,
                value: "\(dsaManager.todaySolvedCount) / \(dsaManager.dailyGoal)",
                valueUnit: "solved today",
                subtitle: dsaManager.todaySolvedCount >= dsaManager.dailyGoal ? "Target achieved! 🏆" : "Goal: \(dsaManager.dailyGoal) problems/day",
                graphType: .circularGauge(
                    value: Double(dsaManager.todaySolvedCount),
                    max: Double(dsaManager.dailyGoal),
                    label: "Today's Target",
                    color: .green
                ),
                inspectorMetrics: [
                    InspectorMetricItem(label: "Completion Ratio", value: "\(Int(Double(dsaManager.todaySolvedCount) / max(1.0, Double(dsaManager.dailyGoal)) * 100))%", sublabel: "Goal progress"),
                    InspectorMetricItem(label: "Current Streak", value: "\(dsaManager.streakDays) Days", sublabel: "Consecutive solves"),
                    InspectorMetricItem(label: "Daily Target", value: "\(dsaManager.dailyGoal) problems", sublabel: "Configured pace"),
                    InspectorMetricItem(label: "Status", value: dsaManager.todaySolvedCount >= dsaManager.dailyGoal ? "Met" : "Active", sublabel: "Daily state")
                ],
                advice: "Consistent daily problem-solving builds algorithmic intuition far faster than weekend cramming.",
                progressContent: AnyView(
                    GeometryReader { geo in
                        let ratio = CGFloat(min(1.0, Double(dsaManager.todaySolvedCount) / max(1.0, Double(dsaManager.dailyGoal))))
                        ZStack(alignment: .leading) {
                            Capsule().fill(Color.primary.opacity(0.08)).frame(height: 5)
                            Capsule().fill(dsaManager.todaySolvedCount >= dsaManager.dailyGoal ? Color.green : configManager.config.themePreset.accentColor)
                                .frame(width: geo.size.width * ratio, height: 5)
                        }
                    }.frame(height: 5)
                )
            )

            // Card 2: Total Solved Card
            let totalSolved = max(1, dsaManager.totalSolvedCount)
            DSAMetricCard(
                title: "Total Solved",
                icon: "chart.bar.fill",
                dotColor: DSADifficulty.medium.color,
                badgeText: "\(dsaManager.totalSolvedCount) total",
                badgeColor: .orange,
                value: "\(dsaManager.totalSolvedCount)",
                valueUnit: "all-time solved",
                subtitle: "E: \(dsaManager.easyCount) • M: \(dsaManager.mediumCount) • H: \(dsaManager.hardCount)",
                graphType: .stackedBar(segments: [
                    (label: "Easy", value: Double(dsaManager.easyCount), color: DSADifficulty.easy.color),
                    (label: "Med", value: Double(dsaManager.mediumCount), color: DSADifficulty.medium.color),
                    (label: "Hard", value: Double(dsaManager.hardCount), color: DSADifficulty.hard.color)
                ]),
                inspectorMetrics: [
                    InspectorMetricItem(label: "Easy Ratio", value: "\(Int(Double(dsaManager.easyCount) / Double(totalSolved) * 100))%", sublabel: "\(dsaManager.easyCount) problems"),
                    InspectorMetricItem(label: "Medium Ratio", value: "\(Int(Double(dsaManager.mediumCount) / Double(totalSolved) * 100))%", sublabel: "\(dsaManager.mediumCount) problems"),
                    InspectorMetricItem(label: "Hard Ratio", value: "\(Int(Double(dsaManager.hardCount) / Double(totalSolved) * 100))%", sublabel: "\(dsaManager.hardCount) problems"),
                    InspectorMetricItem(label: "Target Mix", value: "3 : 5 : 2", sublabel: "Recommended ratio")
                ],
                advice: "Top tech companies emphasize Medium problems with clean O(N) or O(N log N) solutions.",
                progressContent: AnyView(
                    GeometryReader { geo in
                        let easyW = geo.size.width * CGFloat(Double(dsaManager.easyCount) / Double(totalSolved))
                        let medW = geo.size.width * CGFloat(Double(dsaManager.mediumCount) / Double(totalSolved))
                        let hardW = geo.size.width * CGFloat(Double(dsaManager.hardCount) / Double(totalSolved))

                        HStack(spacing: 2) {
                            RoundedRectangle(cornerRadius: 2).fill(DSADifficulty.easy.color).frame(width: max(2, easyW), height: 5)
                            RoundedRectangle(cornerRadius: 2).fill(DSADifficulty.medium.color).frame(width: max(2, medW), height: 5)
                            RoundedRectangle(cornerRadius: 2).fill(DSADifficulty.hard.color).frame(width: max(2, hardW), height: 5)
                        }
                    }.frame(height: 5)
                )
            )

            // Card 3: Review Queue Card
            DSAMetricCard(
                title: "Review Queue",
                icon: "arrow.triangle.2.circlepath",
                dotColor: Color.macAccent,
                badgeText: dsaManager.problemsDueForReview.count > 0 ? "\(dsaManager.problemsDueForReview.count) due" : "Clean",
                badgeColor: Color.macAccent,
                value: "\(dsaManager.reviewCount)",
                valueUnit: "in review queue",
                subtitle: dsaManager.problemsDueForReview.count > 0 ? "\(dsaManager.problemsDueForReview.count) due for spaced review" : "All reviewed! 👍",
                graphType: .circularGauge(
                    value: Double(dsaManager.problemsDueForReview.count),
                    max: max(1.0, Double(dsaManager.reviewCount)),
                    label: "Due Today",
                    color: Color.macAccent
                ),
                inspectorMetrics: [
                    InspectorMetricItem(label: "Due Today", value: "\(dsaManager.problemsDueForReview.count)", sublabel: "Needs practice now"),
                    InspectorMetricItem(label: "Total Flagged", value: "\(dsaManager.reviewCount)", sublabel: "Active retention loop"),
                    InspectorMetricItem(label: "Interval Step", value: "+1d / +3d / +7d", sublabel: "Leitner progression"),
                    InspectorMetricItem(label: "Mastery Threshold", value: "3 Solves", sublabel: "Auto-retires to mastered")
                ],
                advice: "Practicing flashcard recall after 1, 3, and 7 days boosts retention by over 300%."
            )

            // Card 4: Average Speed & Stamina Card
            let totalHours = Double(dsaManager.problems.reduce(0) { $0 + $1.timeSpentMinutes }) / 60.0
            DSAMetricCard(
                title: "Average Speed",
                icon: "stopwatch.fill",
                dotColor: configManager.config.themePreset.accentColor,
                badgeText: "< 35m target",
                badgeColor: .teal,
                value: "\(dsaManager.averageTimeMinutes)m",
                valueUnit: "per problem solve",
                subtitle: String(format: "%.1f total hours invested", totalHours),
                graphType: .paceCurve(
                    current: Double(dsaManager.averageTimeMinutes),
                    benchmark: 35.0,
                    unit: "m"
                ),
                inspectorMetrics: [
                    InspectorMetricItem(label: "Average Pace", value: "\(dsaManager.averageTimeMinutes) mins", sublabel: "Per problem"),
                    InspectorMetricItem(label: "Total Invested", value: String(format: "%.1f hrs", totalHours), sublabel: "Cumulative practice"),
                    InspectorMetricItem(label: "Benchmark Pace", value: "35 mins", sublabel: "Standard interview slot"),
                    InspectorMetricItem(label: "Pacing Tier", value: dsaManager.averageTimeMinutes <= 35 ? "Optimal" : "Pacing Up", sublabel: "Speed rating")
                ],
                advice: "In interviews, spending 5-10 minutes analyzing edge cases before writing code prevents costly debugging."
            )
        }
    }

    // MARK: - 7. Topic Coverage Section
    private var topicCoverageSection: some View {
        VStack(alignment: .leading, spacing: 8) {
            HStack {
                Label("Topic Coverage", systemImage: "network")
                    .font(.system(size: 12, weight: .bold))
                Spacer()
                if selectedTopicFilter != nil {
                    Button(action: {
                        withAnimation(.spring(response: 0.25, dampingFraction: 0.75)) {
                            selectedTopicFilter = nil
                        }
                    }) {
                        Text("All Topics")
                            .font(.system(size: 10, weight: .semibold))
                            .foregroundColor(configManager.config.themePreset.accentColor)
                    }
                    .buttonStyle(.plain)
                }
            }

            ScrollView(.horizontal, showsIndicators: false) {
                HStack(spacing: 6) {
                    ForEach(dsaManager.topicCounts, id: \.topic) { item in
                        let isSelected = selectedTopicFilter == item.topic
                        Button(action: {
                            withAnimation(.spring(response: 0.25, dampingFraction: 0.75)) {
                                selectedTopicFilter = isSelected ? nil : item.topic
                            }
                        }) {
                            HStack(spacing: 5) {
                                Image(systemName: item.topic.systemIcon)
                                    .font(.system(size: 9))
                                Text(item.topic.rawValue)
                                    .font(.system(size: 10, weight: isSelected ? .bold : .medium))
                                Text("\(item.count)")
                                    .font(.system(size: 9, weight: .bold, design: .rounded))
                                    .padding(.horizontal, 4)
                                    .padding(.vertical, 1)
                                    .background(Capsule().fill(isSelected ? configManager.config.themePreset.accentColor.opacity(0.3) : Color.primary.opacity(0.06)))
                            }
                            .padding(.horizontal, 8)
                            .padding(.vertical, 5)
                            .background(
                                RoundedRectangle(cornerRadius: 6, style: .continuous)
                                    .fill(isSelected ? configManager.config.themePreset.accentColor.opacity(0.15) : Color.primary.opacity(0.04))
                            )
                            .overlay(
                                RoundedRectangle(cornerRadius: 6, style: .continuous)
                                    .strokeBorder(isSelected ? configManager.config.themePreset.accentColor.opacity(0.4) : Color.primary.opacity(0.06), lineWidth: 1)
                            )
                            .foregroundColor(isSelected ? configManager.config.themePreset.accentColor : .primary)
                        }
                        .buttonStyle(.plain)
                    }
                }
                .padding(.vertical, 2)
            }
        }
        .padding(12)
        .macCard(cornerRadius: 12, tint: Color.teal.opacity(0.1))
    }

    // MARK: - 8. Search & Multi-Parameter Filter Controls
    private func filterAndSearchBar(isNarrow: Bool) -> some View {
        VStack(spacing: 8) {
            // Row 1: Full-width search bar
            HStack(spacing: 6) {
                Image(systemName: "magnifyingglass")
                    .font(.system(size: 11))
                    .foregroundColor(.secondary)
                TextField("Search problems, algorithms, or notes...", text: $searchQuery)
                    .textFieldStyle(.plain)
                    .font(.system(size: 12))
                if !searchQuery.isEmpty {
                    Button(action: { searchQuery = "" }) {
                        Image(systemName: "xmark.circle.fill")
                            .font(.system(size: 11))
                            .foregroundColor(.secondary)
                    }
                    .buttonStyle(.plain)
                }
            }
            .padding(.horizontal, 10)
            .padding(.vertical, 7)
            .background(RoundedRectangle(cornerRadius: 8, style: .continuous).fill(Color.primary.opacity(0.04)))
            .overlay(RoundedRectangle(cornerRadius: 8, style: .continuous).strokeBorder(Color.primary.opacity(0.06), lineWidth: 0.5))

            // Row 2: Difficulty filters & Review/Due action buttons
            HStack {
                difficultyFilterPills
                Spacer(minLength: 8)
                reviewAndDueButtons
            }
        }
    }

    private var difficultyFilterPills: some View {
        HStack(spacing: 3) {
            ForEach(DSADifficulty.allCases) { diff in
                let isSel = selectedDifficultyFilter == diff
                Button(action: {
                    withAnimation(.spring(response: 0.25, dampingFraction: 0.75)) {
                        selectedDifficultyFilter = isSel ? nil : diff
                    }
                }) {
                    Text(diff.rawValue)
                        .font(.system(size: 10, weight: isSel ? .bold : .medium))
                        .padding(.horizontal, 8)
                        .padding(.vertical, 5)
                        .background(Capsule().fill(isSel ? diff.color.opacity(0.2) : Color.primary.opacity(0.04)))
                        .overlay(Capsule().strokeBorder(isSel ? diff.color.opacity(0.5) : Color.clear, lineWidth: 1))
                        .foregroundColor(isSel ? diff.color : .secondary)
                }
                .buttonStyle(.plain)
            }
        }
    }

    private var reviewAndDueButtons: some View {
        HStack(spacing: 4) {
            Button(action: {
                withAnimation(.spring(response: 0.25, dampingFraction: 0.75)) {
                    showNeedsReviewOnly.toggle()
                }
            }) {
                HStack(spacing: 4) {
                    Image(systemName: showNeedsReviewOnly ? "bookmark.fill" : "bookmark")
                        .font(.system(size: 9))
                    Text("Review Queue")
                        .font(.system(size: 10, weight: showNeedsReviewOnly ? .bold : .medium))
                }
                .padding(.horizontal, 8)
                .padding(.vertical, 5)
                .background(Capsule().fill(showNeedsReviewOnly ? Color.macAccent.opacity(0.2) : Color.primary.opacity(0.04)))
                .overlay(Capsule().strokeBorder(showNeedsReviewOnly ? Color.macAccent.opacity(0.5) : Color.clear, lineWidth: 1))
                .foregroundColor(showNeedsReviewOnly ? Color.macAccent : .secondary)
            }
            .buttonStyle(.plain)

            Button(action: {
                withAnimation(.spring(response: 0.25, dampingFraction: 0.75)) {
                    showDueTodayOnly.toggle()
                }
            }) {
                HStack(spacing: 4) {
                    Image(systemName: showDueTodayOnly ? "clock.fill" : "clock")
                        .font(.system(size: 9))
                    Text("Due (\(dsaManager.problemsDueForReview.count))")
                        .font(.system(size: 10, weight: showDueTodayOnly ? .bold : .medium))
                }
                .padding(.horizontal, 8)
                .padding(.vertical, 5)
                .background(Capsule().fill(showDueTodayOnly ? Color.orange.opacity(0.2) : Color.primary.opacity(0.04)))
                .overlay(Capsule().strokeBorder(showDueTodayOnly ? Color.orange.opacity(0.5) : Color.clear, lineWidth: 1))
                .foregroundColor(showDueTodayOnly ? .orange : .secondary)
            }
            .buttonStyle(.plain)
        }
    }

    // MARK: - 9. Problems List
    private var problemsListView: some View {
        VStack(spacing: 8) {
            if filteredProblems.isEmpty {
                VStack(spacing: 8) {
                    Image(systemName: "tray")
                        .font(.system(size: 26))
                        .foregroundColor(.secondary)
                    Text("No DSA problems match your search or filters")
                        .font(.system(size: 13, weight: .medium))
                        .foregroundColor(.secondary)
                }
                .frame(maxWidth: .infinity)
                .padding(28)
                .macCard(cornerRadius: 12)
            } else {
                LazyVStack(spacing: 8) {
                    ForEach(filteredProblems) { problem in
                        DSAProblemRow(problem: problem)
                    }
                }
            }
        }
    }

    private var filteredProblems: [DSAProblem] {
        dsaManager.problems.filter { p in
            if !searchQuery.isEmpty {
                let q = searchQuery.lowercased()
                let match = p.title.lowercased().contains(q) ||
                            p.problemNumber.contains(q) ||
                            p.topic.rawValue.lowercased().contains(q) ||
                            p.approachNotes.lowercased().contains(q) ||
                            (p.algorithmPattern?.rawValue.lowercased().contains(q) ?? false)
                if !match { return false }
            }
            if let diff = selectedDifficultyFilter, p.difficulty != diff { return false }
            if let top = selectedTopicFilter, p.topic != top { return false }
            if let pat = selectedPatternFilter, p.algorithmPattern != pat { return false }
            if showNeedsReviewOnly && !p.needsReview { return false }
            if showDueTodayOnly && !p.isDueForReview { return false }
            return true
        }
    }
}

// MARK: - Reusable Dedicated Vertical DSA Metric Card with Hover Popover
public struct DSAMetricCard: View {
    public let title: String
    public let icon: String
    public let dotColor: Color
    public let badgeText: String?
    public let badgeColor: Color?
    public let value: String
    public let valueUnit: String?
    public let subtitle: String
    public let graphType: PopoverGraphType
    public let inspectorMetrics: [InspectorMetricItem]
    public let advice: String
    public var headerAction: AnyView? = nil
    public var progressContent: AnyView? = nil

    @State private var isHovered: Bool = false
    @State private var isPopoverShowing: Bool = false

    public init(
        title: String,
        icon: String,
        dotColor: Color,
        badgeText: String? = nil,
        badgeColor: Color? = nil,
        value: String,
        valueUnit: String? = nil,
        subtitle: String,
        graphType: PopoverGraphType,
        inspectorMetrics: [InspectorMetricItem],
        advice: String,
        headerAction: AnyView? = nil,
        progressContent: AnyView? = nil
    ) {
        self.title = title
        self.icon = icon
        self.dotColor = dotColor
        self.badgeText = badgeText
        self.badgeColor = badgeColor
        self.value = value
        self.valueUnit = valueUnit
        self.subtitle = subtitle
        self.graphType = graphType
        self.inspectorMetrics = inspectorMetrics
        self.advice = advice
        self.headerAction = headerAction
        self.progressContent = progressContent
    }

    public var body: some View {
        VStack(alignment: .leading, spacing: 6) {
            // Header Row
            HStack(spacing: 6) {
                Circle().fill(dotColor).frame(width: 8, height: 8)
                Text(title)
                    .font(.system(size: 12, weight: .medium))
                    .foregroundColor(.secondary)
                    .lineLimit(1)

                Spacer()

                if let action = headerAction {
                    action
                } else if let b = badgeText {
                    Text(b)
                        .font(.system(size: 9, weight: .bold))
                        .padding(.horizontal, 6)
                        .padding(.vertical, 2)
                        .background(Capsule().fill((badgeColor ?? .secondary).opacity(0.18)))
                        .foregroundColor(badgeColor ?? .secondary)
                        .lineLimit(1)
                }
            }

            Spacer(minLength: 4)

            // Primary Metric Value (Vertical Hierarchy)
            VStack(alignment: .leading, spacing: 2) {
                Text(value)
                    .font(.system(size: 26, weight: .bold, design: .rounded))
                    .monospacedDigit()
                    .lineLimit(1)
                    .minimumScaleFactor(0.8)
                    .foregroundColor(.primary)

                if let unit = valueUnit {
                    Text(unit)
                        .font(.system(size: 10, weight: .semibold))
                        .foregroundColor(.secondary)
                        .textCase(.uppercase)
                        .lineLimit(1)
                }
            }

            if let prog = progressContent {
                prog
            }

            Spacer(minLength: 2)

            // Subtitle
            Text(subtitle)
                .font(.system(size: 11))
                .foregroundColor(.secondary)
                .lineLimit(1)
                .minimumScaleFactor(0.85)
        }
        .padding(14)
        .frame(minHeight: 110)
        .macCard(cornerRadius: 14, tint: dotColor)
        .contentShape(RoundedRectangle(cornerRadius: 14))
        .onTapGesture {
            isPopoverShowing.toggle()
        }
        .popover(isPresented: $isPopoverShowing, arrowEdge: .top) {
            HoverGraphPopoverContent(
                title: title,
                subtitle: subtitle,
                icon: icon,
                accentColor: dotColor,
                primaryValue: value,
                primaryLabel: badgeText ?? "METRIC",
                graphType: graphType,
                metrics: inspectorMetrics,
                advice: advice
            )
        }
    }
}

// MARK: - Single DSA Problem Row (with Hover Details & Quick Actions)
public struct DSAProblemRow: View {
    public let problem: DSAProblem
    @ObservedObject var dsaManager = DSAManager.shared

    @State private var isHovered: Bool = false
    @State private var isExpanded: Bool = false
    @State private var copiedNotes: Bool = false

    public var body: some View {
        VStack(alignment: .leading, spacing: 6) {
            // Row 1: Primary Identity, Status & Core Actions
            HStack(spacing: 8) {
                // Platform tag
                HStack(spacing: 3) {
                    Image(systemName: problem.platform.icon).font(.system(size: 9))
                    Text(problem.platform.rawValue).font(.system(size: 10, weight: .medium))
                }
                .foregroundColor(.secondary)
                .padding(.horizontal, 5)
                .padding(.vertical, 2)
                .background(RoundedRectangle(cornerRadius: 4).fill(Color.primary.opacity(0.04)))

                // Difficulty badge
                Text(problem.difficulty.rawValue)
                    .font(.system(size: 10, weight: .bold))
                    .foregroundColor(problem.difficulty.color)
                    .padding(.horizontal, 6)
                    .padding(.vertical, 2)
                    .background(Capsule().fill(problem.difficulty.color.opacity(0.15)))

                // Title
                Text(problem.displayTitle)
                    .font(.system(size: 13, weight: .semibold))
                    .foregroundColor(.primary)
                    .lineLimit(1)
                    .truncationMode(.tail)

                Spacer(minLength: 8)

                // Time spent pill
                HStack(spacing: 3) {
                    Image(systemName: "clock").font(.system(size: 9))
                    Text("\(problem.timeSpentMinutes)m")
                        .font(.system(size: 11, weight: .semibold, design: .monospaced))
                }
                .foregroundColor(.secondary)

                // Spaced Repetition Bookmark
                Button(action: {
                    withAnimation(.spring(response: 0.25, dampingFraction: 0.75)) {
                        dsaManager.toggleNeedsReview(id: problem.id)
                    }
                }) {
                    Image(systemName: problem.needsReview ? "bookmark.fill" : "bookmark")
                        .font(.system(size: 11))
                        .foregroundColor(problem.needsReview ? Color.macAccent : .secondary.opacity(0.6))
                        .padding(4)
                }
                .buttonStyle(.plain)
                .help(problem.needsReview ? "Flagged for revision (Click to unflag)" : "Flag for spaced repetition review")

                // Expand / Collapse Chevron
                Button(action: {
                    withAnimation(.spring(response: 0.25, dampingFraction: 0.8)) {
                        isExpanded.toggle()
                    }
                }) {
                    Image(systemName: isExpanded ? "chevron.up" : "chevron.down")
                        .font(.system(size: 10, weight: .semibold))
                        .foregroundColor(.secondary)
                        .padding(4)
                }
                .buttonStyle(.plain)

                // Delete Action
                Button(role: .destructive, action: {
                    withAnimation(.spring(response: 0.25, dampingFraction: 0.75)) {
                        dsaManager.deleteProblem(id: problem.id)
                    }
                }) {
                    Image(systemName: "trash")
                        .font(.system(size: 10))
                        .foregroundColor(.secondary.opacity(0.6))
                        .padding(4)
                }
                .buttonStyle(.plain)
                .help("Delete problem from log")
            }

            // Row 2: Metadata tags, Complexities, and Hover Quick Actions
            HStack(spacing: 6) {
                // Topic Tag
                HStack(spacing: 3) {
                    Image(systemName: problem.topic.systemIcon).font(.system(size: 8))
                    Text(problem.topic.rawValue).font(.system(size: 10))
                }
                .foregroundColor(.secondary)
                .padding(.horizontal, 5)
                .padding(.vertical, 2)
                .background(Capsule().fill(Color.primary.opacity(0.04)))

                // Pattern Tag (if recorded)
                if let pattern = problem.algorithmPattern {
                    HStack(spacing: 2) {
                        Image(systemName: pattern.systemIcon).font(.system(size: 7))
                        Text(pattern.rawValue).font(.system(size: 9, weight: .medium))
                    }
                    .foregroundColor(.teal)
                    .padding(.horizontal, 5)
                    .padding(.vertical, 2)
                    .background(Capsule().fill(Color.teal.opacity(0.12)))
                }

                // Complexities
                if !problem.timeComplexity.isEmpty {
                    Text("T: \(problem.timeComplexity)")
                        .font(.system(size: 9, weight: .medium, design: .monospaced))
                        .padding(.horizontal, 4)
                        .padding(.vertical, 2)
                        .background(RoundedRectangle(cornerRadius: 4).fill(Color.primary.opacity(0.05)))
                        .foregroundColor(.secondary)
                }

                if !problem.spaceComplexity.isEmpty {
                    Text("S: \(problem.spaceComplexity)")
                        .font(.system(size: 9, weight: .medium, design: .monospaced))
                        .padding(.horizontal, 4)
                        .padding(.vertical, 2)
                        .background(RoundedRectangle(cornerRadius: 4).fill(Color.primary.opacity(0.05)))
                        .foregroundColor(.secondary)
                }

                Spacer(minLength: 8)

                // Quick Action Bar (Revealed on Hover)
                if isHovered {
                    HStack(spacing: 6) {
                        // Open on LeetCode in Browser
                        Button(action: openProblemInBrowser) {
                            HStack(spacing: 3) {
                                Image(systemName: "arrow.up.right.square")
                                    .font(.system(size: 10))
                                Text("Open")
                                    .font(.system(size: 10, weight: .semibold))
                            }
                            .foregroundColor(.blue)
                            .padding(.horizontal, 6)
                            .padding(.vertical, 2)
                            .background(RoundedRectangle(cornerRadius: 4).fill(Color.blue.opacity(0.1)))
                        }
                        .buttonStyle(.plain)
                        .help("Open on LeetCode / Web")

                        // Copy Notes
                        Button(action: copyNotesToClipboard) {
                            HStack(spacing: 3) {
                                Image(systemName: copiedNotes ? "checkmark" : "doc.on.doc")
                                    .font(.system(size: 9))
                                Text(copiedNotes ? "Copied" : "Notes")
                                    .font(.system(size: 10))
                            }
                            .foregroundColor(copiedNotes ? .green : .secondary)
                            .padding(.horizontal, 6)
                            .padding(.vertical, 2)
                            .background(RoundedRectangle(cornerRadius: 4).fill(Color.primary.opacity(0.05)))
                        }
                        .buttonStyle(.plain)
                        .help("Copy notes to clipboard")
                    }
                    .transition(.opacity)
                }
            }

            // Quick Hover Preview: If not expanded, show intuition on hover
            if isHovered && !isExpanded && !problem.approachNotes.isEmpty {
                HStack(spacing: 4) {
                    Image(systemName: "sparkle").font(.system(size: 9)).foregroundColor(.yellow)
                    Text(problem.approachNotes)
                        .font(.system(size: 11))
                        .foregroundColor(.secondary)
                        .lineLimit(1)
                }
                .transition(.opacity)
            }

            // Expanded Full Details
            if isExpanded {
                VStack(alignment: .leading, spacing: 8) {
                    Divider().opacity(0.1)

                    if !problem.approachNotes.isEmpty {
                        HStack(alignment: .top, spacing: 6) {
                            Image(systemName: "lightbulb.fill")
                                .font(.system(size: 11))
                                .foregroundColor(.yellow)
                                .padding(.top, 2)
                            Text(problem.approachNotes)
                                .font(.system(size: 12))
                                .foregroundColor(.primary)
                                .fixedSize(horizontal: false, vertical: true)
                        }
                        .padding(8)
                        .frame(maxWidth: .infinity, alignment: .leading)
                        .background(RoundedRectangle(cornerRadius: 6).fill(Color.primary.opacity(0.03)))
                    }

                    // Code snippet if saved
                    if let code = problem.codeSnippet, !code.isEmpty {
                        VStack(alignment: .leading, spacing: 4) {
                            Text("Solution Snippet:")
                                .font(.system(size: 10, weight: .bold))
                                .foregroundColor(.secondary)

                            ScrollView(.horizontal, showsIndicators: false) {
                                Text(code)
                                    .font(.system(size: 11, design: .monospaced))
                                    .padding(8)
                                    .frame(maxWidth: .infinity, alignment: .leading)
                                    .background(RoundedRectangle(cornerRadius: 6).fill(Color.black.opacity(0.4)))
                                    .foregroundColor(.white)
                            }
                        }
                    }

                    HStack {
                        let formatter: DateFormatter = {
                            let f = DateFormatter()
                            f.dateStyle = .medium
                            f.timeStyle = .short
                            return f
                        }()
                        Text("Solved on \(formatter.string(from: problem.dateSolved))")
                            .font(.system(size: 10))
                            .foregroundColor(.secondary)

                        Spacer()

                        if problem.needsReview {
                            Text("Spaced Repetition: \(problem.reviewRepetitions) reviews • \(problem.isDueForReview ? "Due Now" : "Scheduled")")
                                .font(.system(size: 10, weight: .medium))
                                .foregroundColor(Color.macAccent)
                        }
                    }
                }
                .transition(.opacity.combined(with: .move(edge: .top)))
            }
        }
        .padding(.horizontal, 12)
        .padding(.vertical, 8)
        .macCard(cornerRadius: 10, tint: problem.difficulty.color, interactive: false)
    }

    private func copyNotesToClipboard() {
        NSPasteboard.general.clearContents()
        NSPasteboard.general.setString(problem.approachNotes, forType: .string)
        withAnimation { copiedNotes = true }
        DispatchQueue.main.asyncAfter(deadline: .now() + 2.0) {
            withAnimation { copiedNotes = false }
        }
    }

    private func openProblemInBrowser() {
        let clean = problem.title.lowercased()
            .replacingOccurrences(of: " ", with: "-")
            .replacingOccurrences(of: "[^a-z0-9-]", with: "", options: .regularExpression)

        let targetUrlStr = "https://leetcode.com/problems/\(clean)/"
        if let url = URL(string: targetUrlStr) {
            NSWorkspace.shared.open(url)
        }
    }
}

// MARK: - Quick Problem Logger Sheet / Modal
public struct LogDSAProblemSheet: View {
    @Binding var isPresented: Bool
    public var initialTime: Int = 25
    @ObservedObject var dsaManager = DSAManager.shared

    @State private var title: String = ""
    @State private var problemNumber: String = ""
    @State private var platform: DSAPlatform = .leetcode
    @State private var difficulty: DSADifficulty = .medium
    @State private var topic: DSATopic = .arrays
    @State private var pattern: DSAPattern? = nil
    @State private var timeSpentMinutes: Int = 25
    @State private var timeComplexity: String = "O(n)"
    @State private var spaceComplexity: String = "O(1)"
    @State private var approachNotes: String = ""
    @State private var codeSnippet: String = ""
    @State private var needsReview: Bool = false

    public init(isPresented: Binding<Bool>, initialTime: Int = 25) {
        self._isPresented = isPresented
        self.initialTime = initialTime
        _timeSpentMinutes = State(initialValue: initialTime)
    }

    public var body: some View {
        VStack(alignment: .leading, spacing: 16) {
            // Header
            HStack {
                Label("Log Solved DSA Problem", systemImage: "plus.circle.fill")
                    .font(.system(size: 15, weight: .bold))
                Spacer()
                Button(action: { isPresented = false }) {
                    Image(systemName: "xmark.circle.fill")
                        .font(.system(size: 16))
                        .foregroundColor(.secondary)
                }
                .buttonStyle(.plain)
            }

            Divider().opacity(0.12)

            // Problem Title and Number
            HStack(spacing: 10) {
                VStack(alignment: .leading, spacing: 4) {
                    Text("Problem Title").font(.system(size: 11, weight: .medium)).foregroundColor(.secondary)
                    TextField("e.g. Trapping Rain Water, Subarray Sum Equals K", text: $title)
                        .textFieldStyle(.roundedBorder)
                        .font(.system(size: 12))
                }

                VStack(alignment: .leading, spacing: 4) {
                    Text("Number (Optional)").font(.system(size: 11, weight: .medium)).foregroundColor(.secondary)
                    TextField("e.g. 42", text: $problemNumber)
                        .textFieldStyle(.roundedBorder)
                        .font(.system(size: 12))
                        .frame(width: 90)
                }
            }

            // Platform and Difficulty pickers
            HStack(spacing: 12) {
                VStack(alignment: .leading, spacing: 4) {
                    Text("Platform").font(.system(size: 11, weight: .medium)).foregroundColor(.secondary)
                    Picker("", selection: $platform) {
                        ForEach(DSAPlatform.allCases) { p in
                            Label(p.rawValue, systemImage: p.icon).tag(p)
                        }
                    }
                    .labelsHidden()
                }

                VStack(alignment: .leading, spacing: 4) {
                    Text("Difficulty").font(.system(size: 11, weight: .medium)).foregroundColor(.secondary)
                    Picker("", selection: $difficulty) {
                        ForEach(DSADifficulty.allCases) { d in
                            Text(d.rawValue).tag(d)
                        }
                    }
                    .pickerStyle(.segmented)
                    .frame(width: 200)
                }
            }

            // Topic and Algorithmic Pattern
            HStack(spacing: 12) {
                VStack(alignment: .leading, spacing: 4) {
                    Text("Topic Category").font(.system(size: 11, weight: .medium)).foregroundColor(.secondary)
                    Picker("", selection: $topic) {
                        ForEach(DSATopic.allCases) { t in
                            Text(t.rawValue).tag(t)
                        }
                    }
                    .labelsHidden()
                }

                VStack(alignment: .leading, spacing: 4) {
                    Text("Pattern (NeetCode / Blind 75)").font(.system(size: 11, weight: .medium)).foregroundColor(.secondary)
                    Picker("", selection: $pattern) {
                        Text("None / Custom").tag(nil as DSAPattern?)
                        ForEach(DSAPattern.allCases) { pat in
                            Text(pat.rawValue).tag(pat as DSAPattern?)
                        }
                    }
                    .labelsHidden()
                }
            }

            // Time Spent and Complexities
            HStack(spacing: 12) {
                VStack(alignment: .leading, spacing: 4) {
                    Text("Time Spent").font(.system(size: 11, weight: .medium)).foregroundColor(.secondary)
                    HStack(spacing: 4) {
                        Button(action: { timeSpentMinutes = max(5, timeSpentMinutes - 5) }) {
                            Image(systemName: "minus").font(.system(size: 9, weight: .bold))
                                .frame(width: 20, height: 20)
                                .background(Circle().fill(Color.primary.opacity(0.06)))
                        }.buttonStyle(.plain)

                        Text("\(timeSpentMinutes)m")
                            .font(.system(size: 12, weight: .bold, design: .monospaced))
                            .frame(width: 36)

                        Button(action: { timeSpentMinutes = min(180, timeSpentMinutes + 5) }) {
                            Image(systemName: "plus").font(.system(size: 9, weight: .bold))
                                .frame(width: 20, height: 20)
                                .background(Circle().fill(Color.primary.opacity(0.06)))
                        }.buttonStyle(.plain)
                    }
                }

                VStack(alignment: .leading, spacing: 4) {
                    Text("Time Complexity").font(.system(size: 11, weight: .medium)).foregroundColor(.secondary)
                    TextField("e.g. O(N)", text: $timeComplexity)
                        .textFieldStyle(.roundedBorder)
                        .font(.system(size: 12))
                }

                VStack(alignment: .leading, spacing: 4) {
                    Text("Space Complexity").font(.system(size: 11, weight: .medium)).foregroundColor(.secondary)
                    TextField("e.g. O(1)", text: $spaceComplexity)
                        .textFieldStyle(.roundedBorder)
                        .font(.system(size: 12))
                }
            }

            // Approach Notes
            VStack(alignment: .leading, spacing: 4) {
                Text("Core Strategy & Key Intuition").font(.system(size: 11, weight: .medium)).foregroundColor(.secondary)
                TextEditor(text: $approachNotes)
                    .font(.system(size: 12))
                    .frame(height: 55)
                    .padding(3)
                    .background(RoundedRectangle(cornerRadius: 6).strokeBorder(Color.primary.opacity(0.1), lineWidth: 1))
            }

            // Spaced Repetition Flag
            Toggle(isOn: $needsReview) {
                HStack(spacing: 6) {
                    Image(systemName: "bookmark.fill").font(.system(size: 11)).foregroundColor(Color.macAccent)
                    Text("Flag for Spaced Repetition (Review Later)").font(.system(size: 11, weight: .medium))
                }
            }

            Divider().opacity(0.12)

            // Save Buttons
            HStack {
                Spacer()
                Button("Cancel") { isPresented = false }
                    .buttonStyle(.plain)
                    .foregroundColor(.secondary)
                    .padding(.horizontal, 10)

                Button(action: saveProblem) {
                    Text("Save Problem")
                        .font(.system(size: 12, weight: .semibold))
                        .foregroundColor(.white)
                        .padding(.horizontal, 16)
                        .padding(.vertical, 6)
                        .background(RoundedRectangle(cornerRadius: 8).fill(title.trimmingCharacters(in: .whitespaces).isEmpty ? Color.gray : Color.blue))
                }
                .buttonStyle(.plain)
                .disabled(title.trimmingCharacters(in: .whitespaces).isEmpty)
            }
        }
        .padding(20)
        .frame(width: 480)
    }

    private func saveProblem() {
        let cleanTitle = title.trimmingCharacters(in: .whitespaces)
        guard !cleanTitle.isEmpty else { return }

        let problem = DSAProblem(
            title: cleanTitle,
            problemNumber: problemNumber.trimmingCharacters(in: .whitespaces),
            platform: platform,
            difficulty: difficulty,
            topic: topic,
            dateSolved: Date(),
            timeSpentMinutes: timeSpentMinutes,
            approachNotes: approachNotes.trimmingCharacters(in: .whitespaces),
            timeComplexity: timeComplexity.trimmingCharacters(in: .whitespaces),
            spaceComplexity: spaceComplexity.trimmingCharacters(in: .whitespaces),
            needsReview: needsReview,
            algorithmPattern: pattern,
            codeSnippet: codeSnippet.trimmingCharacters(in: .whitespaces).isEmpty ? nil : codeSnippet
        )

        withAnimation(.spring(response: 0.28, dampingFraction: 0.75)) {
            dsaManager.addProblem(problem)
            isPresented = false
        }
    }
}
