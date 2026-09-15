import SwiftUI

public struct FocusScoreRing: View {
    public var score: Double
    public var streak: Int
    public var size: CGFloat = 82

    @State private var animatedProgress: Double = 0

    public init(score: Double, streak: Int, size: CGFloat = 82) {
        self.score = score
        self.streak = streak
        self.size = size
    }

    private var ringColor: Color {
        if score >= 75 {
            return AppCategory.productive.color
        } else if score >= 45 {
            return AppCategory.neutral.color
        } else {
            return AppCategory.distracting.color
        }
    }

    public var body: some View {
        HStack(spacing: 16) {
            // Circular Ring (Crisp, No Glow)
            ZStack {
                Circle()
                    .stroke(Color.primary.opacity(0.08), lineWidth: 7)

                Circle()
                    .trim(from: 0, to: CGFloat(animatedProgress / 100.0))
                    .stroke(
                        ringColor,
                        style: StrokeStyle(lineWidth: 7, lineCap: .round)
                    )
                    .rotationEffect(.degrees(-90))

                VStack(spacing: 0) {
                    Text("\(Int(animatedProgress))")
                        .font(.system(.title2, design: .rounded, weight: .bold))
                        .monospacedDigit()
                        .contentTransition(.numericText())
                    Text("FOCUS")
                        .font(.system(size: 8, weight: .bold))
                        .foregroundColor(.secondary)
                }
            }
            .frame(width: size, height: size)

            // Right side stats: Streak & Evaluation
            VStack(alignment: .leading, spacing: 4) {
                HStack(spacing: 5) {
                    Image(systemName: "flame.fill")
                        .foregroundColor(.orange)
                        .font(.system(size: 13, weight: .semibold))
                    Text("\(streak) Day Streak")
                        .font(.subheadline)
                        .fontWeight(.semibold)
                        .monospacedDigit()
                }

                Text(scoreDescription)
                    .font(.footnote)
                    .foregroundColor(.secondary)
                    .lineLimit(2)
                    .fixedSize(horizontal: false, vertical: true)
            }

            Spacer()
        }
        .padding(14)
        .glassCard(material: .ultraThinMaterial, cornerRadius: 14)
        .onAppear {
            withAnimation(.spring(response: 0.5, dampingFraction: 0.8)) {
                animatedProgress = score
            }
        }
        .onChange(of: score) { newScore in
            withAnimation(.spring(response: 0.5, dampingFraction: 0.8)) {
                animatedProgress = newScore
            }
        }
    }

    private var scoreDescription: String {
        if score >= 80 {
            return "Exceptional focus today. Sustained high momentum."
        } else if score >= 60 {
            return "Good productivity balance. Minor context shifts."
        } else if score >= 40 {
            return "Moderate distractions noted. Time for a focus block."
        } else {
            return "Distraction-heavy session. Re-align with deep work."
        }
    }
}

public struct FocusMiniRing: View {
    public var score: Double
    public var size: CGFloat = 36

    public init(score: Double, size: CGFloat = 36) {
        self.score = score
        self.size = size
    }

    private var ringColor: Color {
        if score >= 75 { return AppCategory.productive.color }
        else if score >= 45 { return AppCategory.neutral.color }
        else { return AppCategory.distracting.color }
    }

    public var body: some View {
        ZStack {
            Circle()
                .stroke(Color.primary.opacity(0.08), lineWidth: 3.5)
            Circle()
                .trim(from: 0, to: CGFloat(min(100, max(0, score)) / 100.0))
                .stroke(ringColor, style: StrokeStyle(lineWidth: 3.5, lineCap: .round))
                .rotationEffect(.degrees(-90))
            Text("\(Int(score))")
                .font(.system(size: 10, weight: .bold, design: .rounded))
                .monospacedDigit()
        }
        .frame(width: size, height: size)
    }
}

