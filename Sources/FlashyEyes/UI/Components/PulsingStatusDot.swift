import SwiftUI

public struct PulsingStatusDot: View {
    public var isActive: Bool
    public var categoryColor: Color = .green

    @State private var isPulsing: Bool = false

    public init(isActive: Bool, categoryColor: Color = .green) {
        self.isActive = isActive
        self.categoryColor = categoryColor
    }

    public var body: some View {
        ZStack {
            if isActive {
                Circle()
                    .fill(categoryColor.opacity(0.2))
                    .frame(width: 12, height: 12)
                    .scaleEffect(isPulsing ? 1.25 : 0.9)
                    .animation(
                        isPulsing ? .easeInOut(duration: 1.6).repeatForever(autoreverses: true) : .default,
                        value: isPulsing
                    )
            }

            Circle()
                .fill(isActive ? categoryColor : Color.secondary.opacity(0.4))
                .frame(width: 7, height: 7)
        }
        .frame(width: 14, height: 14)
        .onAppear {
            if isActive {
                isPulsing = true
            }
        }
        .onDisappear {
            isPulsing = false
        }
        .onChange(of: isActive) { active in
            isPulsing = active
        }
    }
}
