import SwiftUI

public struct InteractiveIconButton: View {
    public var icon: String
    public var tooltip: String = ""
    public var hoverColor: Color? = nil
    public var rotationOnTap: Bool = false
    public var action: () -> Void

    @State private var isHovered: Bool = false
    @State private var isPressed: Bool = false
    @State private var rotationDegrees: Double = 0

    public init(
        icon: String,
        tooltip: String = "",
        hoverColor: Color? = nil,
        rotationOnTap: Bool = false,
        action: @escaping () -> Void
    ) {
        self.icon = icon
        self.tooltip = tooltip
        self.hoverColor = hoverColor
        self.rotationOnTap = rotationOnTap
        self.action = action
    }

    public var body: some View {
        Button(action: {
            if rotationOnTap {
                withAnimation(.spring(response: 0.45, dampingFraction: 0.65)) {
                    rotationDegrees += 360
                }
            }
            action()
        }) {
            Image(systemName: icon)
                .font(.system(size: 13, weight: .medium))
                .foregroundColor(isHovered ? .primary : .secondary)
                .rotationEffect(.degrees(rotationDegrees))
                .padding(6)
                .background(
                    RoundedRectangle(cornerRadius: 8, style: .continuous)
                        .fill(.thinMaterial)
                        .opacity(isHovered ? 1.0 : 0.6)
                )
                .overlay(
                    RoundedRectangle(cornerRadius: 8, style: .continuous)
                        .strokeBorder(isHovered ? Color.white.opacity(0.2) : Color.clear, lineWidth: 0.5)
                )
        }
        .buttonStyle(.plain)
        .help(tooltip)
        .onHover { hovering in
            withAnimation(.spring(response: 0.3, dampingFraction: 0.6)) {
                isHovered = hovering
            }
        }
        ._onButtonGesture(pressing: { pressing in
            withAnimation(.spring(response: 0.15, dampingFraction: 0.6)) {
                isPressed = pressing
            }
        }, perform: {})
    }
}
