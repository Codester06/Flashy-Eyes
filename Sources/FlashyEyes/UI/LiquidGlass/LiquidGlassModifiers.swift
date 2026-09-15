import AppKit
import SwiftUI

// MARK: - 1. Liquid Glass Multi-Layered Material Hierarchy

public struct LiquidGlassModifier: ViewModifier {
    public var cornerRadius: CGFloat
    public var accentColor: Color?
    public var elevation: CGFloat
    public var showRimHighlight: Bool

    @Environment(\.colorScheme) private var colorScheme
    @ObservedObject private var sync = AdaptiveSyncEngine.shared
    @State private var isHovered: Bool = false

    public init(
        cornerRadius: CGFloat = 16,
        accentColor: Color? = nil,
        elevation: CGFloat = 1.0,
        showRimHighlight: Bool = true
    ) {
        self.cornerRadius = cornerRadius
        self.accentColor = accentColor
        self.elevation = elevation
        self.showRimHighlight = showRimHighlight
    }

    public func body(content: Content) -> some View {
        content
            .background(
                ZStack {
                    // Base: Native Frosted Glass Material
                    RoundedRectangle(cornerRadius: cornerRadius, style: .continuous)
                        .fill(colorScheme == .dark ? .ultraThinMaterial : .regularMaterial)

                    // Depth Refraction tint
                    RoundedRectangle(cornerRadius: cornerRadius, style: .continuous)
                        .fill(
                            colorScheme == .dark
                                ? Color.white.opacity(isHovered ? 0.05 : 0.02)
                                : Color.white.opacity(isHovered ? 0.55 : 0.40)
                        )

                    // Accent wash if present
                    if let accent = accentColor {
                        RoundedRectangle(cornerRadius: cornerRadius, style: .continuous)
                            .fill(accent.opacity(isHovered ? 0.08 : 0.03))
                    }
                }
            )
            .overlay(
                // Specular Glass Rim Light (Simulates physical glass refraction on top edge)
                RoundedRectangle(cornerRadius: cornerRadius, style: .continuous)
                    .strokeBorder(
                        LinearGradient(
                            stops: [
                                .init(color: colorScheme == .dark ? Color.white.opacity(0.24) : Color.white.opacity(0.70), location: 0.0),
                                .init(color: colorScheme == .dark ? Color.white.opacity(0.06) : Color.black.opacity(0.04), location: 0.5),
                                .init(color: colorScheme == .dark ? Color.white.opacity(0.02) : Color.black.opacity(0.08), location: 1.0)
                            ],
                            startPoint: .topLeading,
                            endPoint: .bottomTrailing
                        ),
                        lineWidth: 0.85
                    )
            )
            // Soft Physical Glass Depth Shadow
            .shadow(
                color: Color.black.opacity(colorScheme == .dark ? (0.25 * elevation) : (0.06 * elevation)),
                radius: 10 * elevation,
                x: 0,
                y: 4 * elevation
            )
            .onHover { hovering in
                withAnimation(sync.hoverSpring) {
                    isHovered = hovering
                }
            }
    }
}

// MARK: - 2. Legibility Safeguard Scrim Modifier
// Ensures text remains crisp and readable across arbitrary desktop wallpapers
public struct LegibilityScrimModifier: ViewModifier {
    @Environment(\.colorScheme) private var colorScheme
    public var opacity: Double

    public init(opacity: Double = 0.55) {
        self.opacity = opacity
    }

    public func body(content: Content) -> some View {
        content
            .background(
                RoundedRectangle(cornerRadius: 8, style: .continuous)
                    .fill(
                        colorScheme == .dark
                            ? Color.black.opacity(opacity * 0.5)
                            : Color.white.opacity(opacity * 0.7)
                    )
            )
    }
}

// MARK: - 3. Fluid Interactive Checkbox with Spring Pop
public struct LiquidSpringCheckbox: View {
    @Binding public var isChecked: Bool
    public var accentColor: Color = Color.macSuccess
    public var onToggle: (() -> Void)? = nil

    @ObservedObject private var sync = AdaptiveSyncEngine.shared
    @State private var scaleEffect: CGFloat = 1.0

    public init(isChecked: Binding<Bool>, accentColor: Color = Color.macSuccess, onToggle: (() -> Void)? = nil) {
        self._isChecked = isChecked
        self.accentColor = accentColor
        self.onToggle = onToggle
    }

    public var body: some View {
        Button {
            // Trigger tactile spring pop
            withAnimation(sync.popSpring) {
                isChecked.toggle()
                scaleEffect = 1.28
            }
            onToggle?()

            // Return to rest smoothly
            DispatchQueue.main.asyncAfter(deadline: .now() + 0.12) {
                withAnimation(sync.snappySpring) {
                    scaleEffect = 1.0
                }
            }
        } label: {
            ZStack {
                Circle()
                    .strokeBorder(
                        isChecked ? accentColor : Color.primary.opacity(0.25),
                        lineWidth: 1.5
                    )
                    .background(
                        Circle()
                            .fill(isChecked ? accentColor : Color.clear)
                    )
                    .frame(width: 18, height: 18)

                if isChecked {
                    Image(systemName: "checkmark")
                        .font(.system(size: 10, weight: .black))
                        .foregroundColor(.white)
                        .transition(.scale.combined(with: .opacity))
                }
            }
            .scaleEffect(scaleEffect)
            .contentShape(Circle())
        }
        .buttonStyle(.plain)
    }
}

// MARK: - View Extension Syntactic Sugar

extension View {
    public func liquidGlassCard(
        cornerRadius: CGFloat = 16,
        accentColor: Color? = nil,
        elevation: CGFloat = 1.0,
        showRimHighlight: Bool = true
    ) -> some View {
        self.modifier(
            LiquidGlassModifier(
                cornerRadius: cornerRadius,
                accentColor: accentColor,
                elevation: elevation,
                showRimHighlight: showRimHighlight
            )
        )
    }

    public func legibilityScrim(opacity: Double = 0.55) -> some View {
        self.modifier(LegibilityScrimModifier(opacity: opacity))
    }
}
