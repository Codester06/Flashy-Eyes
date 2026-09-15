import SwiftUI

// MARK: - Spaced Repetition (SRS) Flashcard Mode
public struct DSAFlashcardModalView: View {
    @Binding var isPresented: Bool
    @ObservedObject var dsaManager = DSAManager.shared

    @State private var currentIndex: Int = 0
    @State private var isFlipped: Bool = false
    @State private var cardRotation: Double = 0
    @State private var reviewCompleted: Bool = false

    private var queue: [DSAProblem] {
        let due = dsaManager.problemsDueForReview
        if !due.isEmpty { return due }
        // Fallback to all flagged review problems
        return dsaManager.problems.filter { $0.needsReview }
    }

    public init(isPresented: Binding<Bool>) {
        self._isPresented = isPresented
    }

    public var body: some View {
        VStack(spacing: 20) {
            // Header Bar
            HStack {
                HStack(spacing: 8) {
                    ZStack {
                        Circle()
                            .fill(Color.macAccent.opacity(0.16))
                            .frame(width: 32, height: 32)
                        Image(systemName: "sparkles.rectangle.stack.fill")
                            .font(.system(size: 14, weight: .bold))
                            .foregroundColor(.macAccent)
                    }

                    VStack(alignment: .leading, spacing: 1) {
                        Text("Spaced Repetition Flashcards")
                            .font(.system(size: 15, weight: .bold, design: .rounded))
                        Text(queue.isEmpty ? "No reviews due" : "Card \(min(currentIndex + 1, queue.count)) of \(queue.count)")
                            .font(.system(size: 11))
                            .foregroundColor(.secondary)
                    }
                }

                Spacer()

                Button(action: { isPresented = false }) {
                    Image(systemName: "xmark.circle.fill")
                        .font(.system(size: 18))
                        .foregroundColor(.secondary.opacity(0.8))
                }
                .buttonStyle(.plain)
            }

            Divider().opacity(0.12)

            if queue.isEmpty || reviewCompleted || currentIndex >= queue.count {
                // Completed State
                VStack(spacing: 16) {
                    ZStack {
                        Circle()
                            .fill(Color.green.opacity(0.14))
                            .frame(width: 72, height: 72)
                        Image(systemName: "checkmark.seal.fill")
                            .font(.system(size: 36))
                            .foregroundColor(.green)
                    }

                    VStack(spacing: 4) {
                        Text("All Reviews Completed!")
                            .font(.system(size: 18, weight: .bold, design: .rounded))
                        Text("Great job keeping your algorithmic recall sharp. Your next spaced review sessions have been scheduled.")
                            .font(.system(size: 12))
                            .foregroundColor(.secondary)
                            .multilineTextAlignment(.center)
                            .frame(maxWidth: 320)
                    }

                    Button("Done") {
                        isPresented = false
                    }
                    .font(.system(size: 13, weight: .semibold))
                    .padding(.horizontal, 24)
                    .padding(.vertical, 8)
                    .background(RoundedRectangle(cornerRadius: 8).fill(Color.green))
                    .foregroundColor(.white)
                    .buttonStyle(.plain)
                }
                .frame(maxWidth: .infinity, minHeight: 320)
            } else {
                let problem = queue[currentIndex]

                // Interactive 3D Flip Card Container
                ZStack {
                    if !isFlipped {
                        // Card Front: Question & Context
                        cardFront(problem: problem)
                    } else {
                        // Card Back: Intuition, Complexities, Pattern
                        cardBack(problem: problem)
                            .rotation3DEffect(.degrees(180), axis: (x: 0, y: 1, z: 0))
                    }
                }
                .frame(maxWidth: .infinity)
                .frame(height: 280)
                .rotation3DEffect(.degrees(cardRotation), axis: (x: 0, y: 1, z: 0))
                .animation(.spring(response: 0.45, dampingFraction: 0.75), value: cardRotation)
                .onTapGesture {
                    flipCard()
                }

                // Flip Card Prompt / Rating Deck
                if !isFlipped {
                    Button(action: flipCard) {
                        HStack(spacing: 6) {
                            Image(systemName: "arrow.triangle.2.circlepath")
                                .font(.system(size: 12))
                            Text("Click card to reveal intuition & complexity")
                                .font(.system(size: 12, weight: .medium))
                        }
                        .foregroundColor(.secondary)
                        .padding(.vertical, 8)
                    }
                    .buttonStyle(.plain)
                } else {
                    // Recall Rating Buttons (Again, Hard, Good, Easy)
                    VStack(spacing: 8) {
                        Text("How well did you recall the optimal approach?")
                            .font(.system(size: 11, weight: .medium))
                            .foregroundColor(.secondary)

                        HStack(spacing: 12) {
                            ForEach(RecallRating.allCases) { rating in
                                Button(action: {
                                    handleRate(problem: problem, rating: rating)
                                }) {
                                    VStack(spacing: 4) {
                                        HStack(spacing: 4) {
                                            Image(systemName: rating.icon)
                                                .font(.system(size: 10))
                                            Text(rating.rawValue)
                                                .font(.system(size: 12, weight: .bold))
                                        }
                                        Text("+\(rating.nextReviewDays)d")
                                            .font(.system(size: 9))
                                            .opacity(0.8)
                                    }
                                    .foregroundColor(rating.color)
                                    .padding(.horizontal, 16)
                                    .padding(.vertical, 8)
                                    .frame(maxWidth: .infinity)
                                    .background(RoundedRectangle(cornerRadius: 8).fill(rating.color.opacity(0.12)))
                                    .overlay(
                                        RoundedRectangle(cornerRadius: 8)
                                            .strokeBorder(rating.color.opacity(0.3), lineWidth: 1)
                                    )
                                }
                                .buttonStyle(.plain)
                            }
                        }
                    }
                }
            }
        }
        .padding(24)
        .frame(width: 520)
        .background(VisualEffectView(material: .hudWindow, blendingMode: .behindWindow))
    }

    private func flipCard() {
        withAnimation(.spring(response: 0.45, dampingFraction: 0.75)) {
            isFlipped.toggle()
            cardRotation += 180
        }
    }

    private func handleRate(problem: DSAProblem, rating: RecallRating) {
        dsaManager.recordRecallResult(problemId: problem.id, rating: rating)

        withAnimation(.spring(response: 0.35, dampingFraction: 0.8)) {
            isFlipped = false
            cardRotation = 0
            if currentIndex + 1 < queue.count {
                currentIndex += 1
            } else {
                reviewCompleted = true
            }
        }
    }

    // MARK: - Card Front
    private func cardFront(problem: DSAProblem) -> some View {
        VStack(spacing: 16) {
            HStack {
                HStack(spacing: 4) {
                    Image(systemName: problem.platform.icon)
                        .font(.system(size: 9))
                    Text(problem.platform.rawValue)
                        .font(.system(size: 10, weight: .semibold))
                }
                .foregroundColor(.secondary)
                .padding(.horizontal, 8)
                .padding(.vertical, 3)
                .background(Capsule().fill(Color.primary.opacity(0.05)))

                Spacer()

                Text(problem.difficulty.rawValue)
                    .font(.system(size: 11, weight: .bold))
                    .foregroundColor(problem.difficulty.color)
                    .padding(.horizontal, 8)
                    .padding(.vertical, 3)
                    .background(Capsule().fill(problem.difficulty.color.opacity(0.15)))
            }

            Spacer()

            VStack(spacing: 8) {
                Text(problem.displayTitle)
                    .font(.system(size: 20, weight: .bold, design: .rounded))
                    .multilineTextAlignment(.center)

                HStack(spacing: 4) {
                    Image(systemName: problem.topic.systemIcon)
                        .font(.system(size: 10))
                    Text(problem.topic.rawValue)
                        .font(.system(size: 11))
                }
                .foregroundColor(.secondary)
                .padding(.horizontal, 8)
                .padding(.vertical, 3)
                .background(Capsule().fill(Color.primary.opacity(0.04)))
            }

            Spacer()

            HStack {
                Image(systemName: "hand.tap.fill")
                    .font(.system(size: 11))
                Text("Tap to reveal optimal strategy")
                    .font(.system(size: 11))
            }
            .foregroundColor(.secondary.opacity(0.7))
        }
        .padding(20)
        .frame(maxWidth: .infinity, maxHeight: .infinity)
        .macCard(cornerRadius: 16, tint: problem.difficulty.color)
    }

    // MARK: - Card Back
    private func cardBack(problem: DSAProblem) -> some View {
        VStack(alignment: .leading, spacing: 12) {
            HStack {
                Text("Key Intuition & Strategy")
                    .font(.system(size: 12, weight: .bold))
                    .foregroundColor(.secondary)
                Spacer()
                if let pattern = problem.algorithmPattern {
                    HStack(spacing: 3) {
                        Image(systemName: pattern.systemIcon)
                            .font(.system(size: 9))
                        Text(pattern.rawValue)
                            .font(.system(size: 10, weight: .bold))
                    }
                    .foregroundColor(.cyan)
                    .padding(.horizontal, 6)
                    .padding(.vertical, 2)
                    .background(Capsule().fill(Color.cyan.opacity(0.12)))
                }
            }

            // Approach Notes
            if !problem.approachNotes.isEmpty {
                Text(problem.approachNotes)
                    .font(.system(size: 13, weight: .medium))
                    .foregroundColor(.primary)
                    .fixedSize(horizontal: false, vertical: true)
                    .padding(10)
                    .frame(maxWidth: .infinity, alignment: .leading)
                    .background(RoundedRectangle(cornerRadius: 8).fill(Color.primary.opacity(0.04)))
            } else {
                Text("No custom approach notes recorded for this problem.")
                    .font(.system(size: 12))
                    .foregroundColor(.secondary)
                    .italic()
            }

            // Complexities
            HStack(spacing: 12) {
                HStack(spacing: 4) {
                    Text("Time:")
                        .font(.system(size: 11, weight: .bold))
                        .foregroundColor(.secondary)
                    Text(problem.timeComplexity.isEmpty ? "O(N)" : problem.timeComplexity)
                        .font(.system(size: 11, weight: .bold, design: .monospaced))
                        .foregroundColor(.primary)
                }
                .padding(.horizontal, 8)
                .padding(.vertical, 4)
                .background(RoundedRectangle(cornerRadius: 6).fill(Color.primary.opacity(0.04)))

                HStack(spacing: 4) {
                    Text("Space:")
                        .font(.system(size: 11, weight: .bold))
                        .foregroundColor(.secondary)
                    Text(problem.spaceComplexity.isEmpty ? "O(1)" : problem.spaceComplexity)
                        .font(.system(size: 11, weight: .bold, design: .monospaced))
                        .foregroundColor(.primary)
                }
                .padding(.horizontal, 8)
                .padding(.vertical, 4)
                .background(RoundedRectangle(cornerRadius: 6).fill(Color.primary.opacity(0.04)))

                Spacer()

                Text("Repetitions: \(problem.reviewRepetitions)")
                    .font(.system(size: 10))
                    .foregroundColor(.secondary)
            }

            Spacer()
        }
        .padding(20)
        .frame(maxWidth: .infinity, maxHeight: .infinity)
        .macCard(cornerRadius: 16, tint: Color.macAccent)
    }
}
