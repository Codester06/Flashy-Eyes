import SwiftUI
import AppKit
import Combine


// MARK: - Native macOS Aesthetic Glass Card Modifier
// Minimal, calm frosted glass without loud colors or hover glow effects.
// Pure Apple aesthetic: dark & light themes only, subtle borders, soft native shadows.
public struct MacCardModifier: ViewModifier {
    public var cornerRadius: CGFloat
    public var tint: Color?
    public var showAccentBar: Bool
    public var borderOpacity: Double
    public var borderColor: Color?
    public var interactive: Bool

    @Environment(\.colorScheme) private var colorScheme

    public init(
        cornerRadius: CGFloat = 10,
        tint: Color? = nil,
        showAccentBar: Bool = false,
        borderOpacity: Double = 0.5,
        borderColor: Color? = nil,
        interactive: Bool = true
    ) {
        self.cornerRadius = cornerRadius
        self.tint = tint
        self.showAccentBar = showAccentBar
        self.borderOpacity = borderOpacity
        self.borderColor = borderColor
        self.interactive = interactive
    }

    private var material: Material {
        colorScheme == .dark ? .ultraThinMaterial : .regularMaterial
    }

    public func body(content: Content) -> some View {
        content
            .background(
                ZStack(alignment: .leading) {
                    // 1. Frosted glass material base
                    RoundedRectangle(cornerRadius: cornerRadius, style: .continuous)
                        .fill(material)

                    // 2. Subtle neutral wash (aesthetic monochrome)
                    RoundedRectangle(cornerRadius: cornerRadius, style: .continuous)
                        .fill(
                            colorScheme == .light
                                ? Color.white.opacity(0.65)
                                : Color.white.opacity(0.04)
                        )
                }
            )
            .overlay(
                // 3. Crisp, subtle 0.5pt macOS border (no loud colors)
                RoundedRectangle(cornerRadius: cornerRadius, style: .continuous)
                    .strokeBorder(
                        borderColor ?? (colorScheme == .dark ? Color.white.opacity(0.10) : Color.black.opacity(0.08)),
                        lineWidth: 0.5
                    )
            )
            // 4. Subtle, calm native elevation shadow (no colored glow)
            .shadow(
                color: Color.black.opacity(colorScheme == .dark ? 0.22 : 0.04),
                radius: 6,
                x: 0,
                y: 2
            )
    }
}


// MARK: - Monochrome Card Sparkline View (Draw-in Reveal, Frozen Once Rendered)
public struct CardSparklineView: View {
    public var points: [Double]
    public var color: Color
    public var lineWidth: CGFloat
    public var fillOpacity: Double

    @State private var drawPercentage: CGFloat = 0.0

    public init(
        points: [Double],
        color: Color = .macAccent,
        lineWidth: CGFloat = 1.75,
        fillOpacity: Double = 0.10
    ) {
        self.points = points
        self.color = color
        self.lineWidth = lineWidth
        self.fillOpacity = fillOpacity
    }

    public var body: some View {
        GeometryReader { proxy in
            let w = proxy.size.width
            let h = proxy.size.height

            if points.count >= 2 {
                let minVal = points.min() ?? 0
                let maxVal = max(minVal + 0.001, points.max() ?? 1)
                let range = maxVal - minVal

                let stepX = w / CGFloat(points.count - 1)
                let coords: [CGPoint] = points.enumerated().map { idx, val in
                    let x = CGFloat(idx) * stepX
                    let normalized = CGFloat((val - minVal) / range)
                    let y = h - (normalized * (h - 4)) - 2
                    return CGPoint(x: x, y: y)
                }

                ZStack {
                    // Gradient area fill
                    Path { path in
                        path.move(to: CGPoint(x: coords[0].x, y: h))
                        for pt in coords {
                            path.addLine(to: pt)
                        }
                        path.addLine(to: CGPoint(x: coords.last!.x, y: h))
                        path.closeSubpath()
                    }
                    .fill(
                        LinearGradient(
                            colors: [color.opacity(fillOpacity), color.opacity(0.01)],
                            startPoint: .top,
                            endPoint: .bottom
                        )
                    )

                    // Crisp single-color stroke line
                    Path { path in
                        path.move(to: coords[0])
                        for pt in coords.dropFirst() {
                            path.addLine(to: pt)
                        }
                    }
                    .stroke(color, style: StrokeStyle(lineWidth: lineWidth, lineCap: .round, lineJoin: .round))
                }
                // Left-to-right draw-in clip reveal (200-300ms ease-out)
                .mask(
                    Rectangle()
                        .fill(Color.black)
                        .scaleEffect(x: drawPercentage, y: 1.0, anchor: .leading)
                )
                .onAppear {
                    // Single-pass draw-in animation that freezes completely
                    withAnimation(.easeOut(duration: 0.30)) {
                        drawPercentage = 1.0
                    }
                }
            }
        }
    }
}

// MARK: - View Extensions
public extension View {
    func macCard(
        cornerRadius: CGFloat = 10,
        tint: Color? = nil,
        showAccentBar: Bool = true,
        borderOpacity: Double = 0.5,
        borderColor: Color? = nil,
        interactive: Bool = true
    ) -> some View {
        self.modifier(MacCardModifier(
            cornerRadius: cornerRadius,
            tint: tint,
            showAccentBar: showAccentBar,
            borderOpacity: borderOpacity,
            borderColor: borderColor,
            interactive: interactive
        ))
    }

    func glassCard(
        material: Material = .ultraThinMaterial,
        cornerRadius: CGFloat = 10,
        tint: Color? = nil,
        borderOpacity: Double = 0.5,
        borderColor: Color? = nil,
        shadowRadius: CGFloat = 0,
        shadowY: CGFloat = 0,
        shadowOpacity: Double = 0
    ) -> some View {
        self.modifier(MacCardModifier(
            cornerRadius: cornerRadius,
            tint: tint,
            showAccentBar: false,
            borderOpacity: borderOpacity,
            borderColor: borderColor,
            interactive: true
        ))
    }

    func glassRow(tint: Color? = nil, isHovered: Bool = false) -> some View {
        let activeTint = tint ?? Color.macAccent
        return self
            .background(
                RoundedRectangle(cornerRadius: 8, style: .continuous)
                    .fill(isHovered ? activeTint.opacity(0.08) : Color.primary.opacity(0.03))
            )
            .overlay(
                RoundedRectangle(cornerRadius: 8, style: .continuous)
                    .strokeBorder(isHovered ? activeTint.opacity(0.25) : Color.macSeparator.opacity(0.3), lineWidth: 0.5)
            )
    }

    func glassSettingsCard(tint: Color? = nil) -> some View {
        self.modifier(MacCardModifier(
            cornerRadius: 12,
            tint: tint,
            showAccentBar: false,
            borderOpacity: 0.35,
            borderColor: nil,
            interactive: false
        ))
    }
}

// MARK: - Native macOS Aesthetic Background (Monochrome, Zero Colorful Blobs)
// Serene, calm, clean Apple aesthetic canvas: dark and light theme only, no neon gradients.
public struct SubtleMacBackgroundView: View {
    @Environment(\.colorScheme) private var colorScheme

    public init() {}

    public var body: some View {
        let isLight = colorScheme == .light

        ZStack {
            // Base window canvas
            (isLight ? Color(nsColor: .windowBackgroundColor) : Color(hex: "121214"))
                .ignoresSafeArea()

            // Soft monochromatic light wash at the top for subtle depth
            RadialGradient(
                colors: [
                    isLight ? Color.white.opacity(0.35) : Color.white.opacity(0.025),
                    Color.clear
                ],
                center: .top,
                startRadius: 20,
                endRadius: 650
            )
            .ignoresSafeArea()

            // Subtle tactile grain texture
            StaticTactileGrainOverlay()
                .opacity(isLight ? 0.010 : 0.014)
                .ignoresSafeArea()
        }
    }
}

// MARK: - Static Tactile Grain Overlay (Zero-Render-Pass Procedural Grain)
public struct StaticTactileGrainOverlay: View {
    public init() {}

    public var body: some View {
        Canvas { context, size in
            let step: CGFloat = 4.0
            var x: CGFloat = 0
            while x < size.width {
                var y: CGFloat = 0
                while y < size.height {
                    let seed = Int(x * 12.9898 + y * 78.233) % 100
                    if seed < 22 {
                        let dotRect = CGRect(x: x, y: y, width: 1.0, height: 1.0)
                        context.fill(Path(dotRect), with: .color(seed % 2 == 0 ? .black : .white))
                    }
                    y += step
                }
                x += step
            }
        }
        .allowsHitTesting(false)
    }
}

// Backwards compatibility aliases
public typealias LivingAuroraBackgroundView = SubtleMacBackgroundView
public typealias AmbientBackgroundView = SubtleMacBackgroundView

// MARK: - AppKit NSVisualEffectView wrapper for seamless macOS HUD background
public struct VisualEffectView: NSViewRepresentable {
    public var material: NSVisualEffectView.Material = .hudWindow
    public var blendingMode: NSVisualEffectView.BlendingMode = .behindWindow
    public var state: NSVisualEffectView.State = .active

    public init(
        material: NSVisualEffectView.Material = .hudWindow,
        blendingMode: NSVisualEffectView.BlendingMode = .behindWindow,
        state: NSVisualEffectView.State = .active
    ) {
        self.material = material
        self.blendingMode = blendingMode
        self.state = state
    }

    public func makeNSView(context: Context) -> NSVisualEffectView {
        let view = NSVisualEffectView()
        view.material = material
        view.blendingMode = blendingMode
        view.state = state
        return view
    }

    public func updateNSView(_ nsView: NSVisualEffectView, context: Context) {
        nsView.material = material
        nsView.blendingMode = blendingMode
        nsView.state = state
    }
}

// MARK: - Liquid Glass Card Modifier (Aesthetic, Neutral, No Hover Glow)
public struct LiquidGlassCard: ViewModifier {
    public var cornerRadius: CGFloat
    public var glowColor: Color
    public var isActive: Bool

    @Environment(\.colorScheme) private var colorScheme

    public init(cornerRadius: CGFloat = 20, glowColor: Color = .primary, isActive: Bool = false) {
        self.cornerRadius = cornerRadius
        self.glowColor = glowColor
        self.isActive = isActive
    }

    private var material: Material { colorScheme == .dark ? .ultraThinMaterial : .regularMaterial }

    public func body(content: Content) -> some View {
        content
            .background(
                ZStack {
                    // 1. Frosted glass material base
                    RoundedRectangle(cornerRadius: cornerRadius, style: .continuous)
                        .fill(material)

                    // 2. Subtle neutral wash
                    RoundedRectangle(cornerRadius: cornerRadius, style: .continuous)
                        .fill(
                            colorScheme == .dark
                                ? Color.white.opacity(0.04)
                                : Color.white.opacity(0.60)
                        )
                }
            )
            .overlay(
                // 3. Crisp subtle border
                RoundedRectangle(cornerRadius: cornerRadius, style: .continuous)
                    .strokeBorder(
                        colorScheme == .dark
                            ? Color.white.opacity(0.10)
                            : Color.black.opacity(0.08),
                        lineWidth: 0.5
                    )
            )
            // 4. Clean native shadow (no colored hover glow)
            .shadow(
                color: Color.black.opacity(colorScheme == .dark ? 0.22 : 0.04),
                radius: 6,
                x: 0,
                y: 2
            )
    }
}


public extension View {
    func liquidGlass(cornerRadius: CGFloat = 20, glowColor: Color = .macAccent, isActive: Bool = false) -> some View {
        self.modifier(LiquidGlassCard(cornerRadius: cornerRadius, glowColor: glowColor, isActive: isActive))
    }
}

// MARK: - Liquid Timer Wave View
// Sine-wave "fluid in a glass capsule" animation replacing the traditional circular ring.
// Fluid level tracks timer progress; a gentle phase offset creates a sloshing effect.
public struct LiquidTimerWave: View {
    public var progress: Double       // 0.0 → 1.0
    public var fluidColor: Color
    public var isRunning: Bool
    public var size: CGFloat          // width of capsule

    @State private var wavePhase: Double = 0
    @State private var sloshAmplitude: Double = 0.5

    // Timer for wave animation (avoids TimelineView on macOS 12 targets)
    let waveTimer = Timer.publish(every: 0.033, on: .main, in: .common).autoconnect()

    @Environment(\.colorScheme) private var colorScheme

    public init(progress: Double, fluidColor: Color = .primary, isRunning: Bool, size: CGFloat = 200) {
        self.progress = progress
        self.fluidColor = fluidColor
        self.isRunning = isRunning
        self.size = size
    }

    private var capsuleHeight: CGFloat { size * 1.25 }

    public var body: some View {
        ZStack {
            // Glass capsule container
            RoundedRectangle(cornerRadius: size * 0.30, style: .continuous)
                .fill(.ultraThinMaterial)

            // Fluid wave fill via Canvas
            Canvas { ctx, canvasSize in
                let w = canvasSize.width
                let h = canvasSize.height
                let clamped = max(0.02, min(0.98, progress))
                let fluidTop = h * CGFloat(1.0 - clamped)
                let amp: CGFloat = isRunning ? CGFloat(sloshAmplitude) * 4.5 : 1.8
                let freq: CGFloat = 2.0 * .pi / w

                // Primary wave
                var wave = Path()
                wave.move(to: CGPoint(x: 0, y: h))
                for px in stride(from: CGFloat(0), through: w, by: 1.5) {
                    let phase1: CGFloat = freq * px + CGFloat(wavePhase)
                    let phase2: CGFloat = freq * px * 1.4 + CGFloat(wavePhase) * 0.9
                    let waveY: CGFloat = fluidTop + amp * CGFloat(sin(phase1)) + (amp * 0.5) * CGFloat(sin(phase2))
                    wave.addLine(to: CGPoint(x: px, y: waveY))
                }

                wave.addLine(to: CGPoint(x: w, y: h))
                wave.closeSubpath()

                let isDark = colorScheme == .dark
                let baseColor = (fluidColor != .primary) ? fluidColor : (isDark ? Color.white : Color.primary)
                let topOpacity = isRunning ? (isDark ? 0.38 : 0.30) : (isDark ? 0.22 : 0.16)
                let bottomOpacity = isRunning ? (isDark ? 0.22 : 0.18) : (isDark ? 0.12 : 0.08)

                ctx.fill(
                    wave,
                    with: .linearGradient(
                        Gradient(colors: [baseColor.opacity(topOpacity), baseColor.opacity(bottomOpacity)]),
                        startPoint: CGPoint(x: w * 0.5, y: fluidTop),
                        endPoint: CGPoint(x: w * 0.5, y: h)
                    )
                )

                // Foam / refraction layer
                var foam = Path()
                foam.move(to: CGPoint(x: 0, y: h))
                for px in stride(from: CGFloat(0), through: w, by: 1.5) {
                    let foamPhase: CGFloat = freq * px + CGFloat(wavePhase) * 1.2 + .pi * 0.5
                    let foamY: CGFloat = fluidTop + (amp * 0.65) * CGFloat(sin(foamPhase))
                    foam.addLine(to: CGPoint(x: px, y: foamY))
                }
                foam.addLine(to: CGPoint(x: w, y: h))
                foam.closeSubpath()

                ctx.fill(foam, with: .color((isDark ? Color.white : Color.black).opacity(isRunning ? 0.10 : 0.05)))
            }
            .clipShape(RoundedRectangle(cornerRadius: size * 0.30, style: .continuous))
            .onReceive(waveTimer) { _ in
                // Continuous gentle ripple motion when idle/paused, full velocity when running
                wavePhase += isRunning ? 0.052 : 0.016
            }


            // Capsule glass border + specular top highlight
            RoundedRectangle(cornerRadius: size * 0.30, style: .continuous)
                .strokeBorder(
                    LinearGradient(
                        colors: [Color.white.opacity(0.55), Color.white.opacity(0.08)],
                        startPoint: .top,
                        endPoint: .bottom
                    ),
                    lineWidth: 1.0
                )

            // Top-edge refractive shimmer
            VStack {
                RoundedRectangle(cornerRadius: size * 0.30, style: .continuous)
                    .fill(
                        LinearGradient(
                            colors: [Color.white.opacity(0.35), Color.clear],
                            startPoint: .top,
                            endPoint: UnitPoint(x: 0.5, y: 0.30)
                        )
                    )
                    .frame(height: size * 0.28)
                Spacer()
            }
        }
        .frame(width: size, height: capsuleHeight)
        .onAppear {
            withAnimation(.spring(response: 0.55, dampingFraction: 0.50)) { sloshAmplitude = 1.1 }
            DispatchQueue.main.asyncAfter(deadline: .now() + 1.3) {
                withAnimation(.easeOut(duration: 0.9)) { sloshAmplitude = 0.5 }
            }
        }
        .onChange(of: isRunning) { running in
            withAnimation(.spring(response: 0.45, dampingFraction: 0.55)) { sloshAmplitude = running ? 1.3 : 0.5 }
            if running {
                DispatchQueue.main.asyncAfter(deadline: .now() + 1.1) {
                    withAnimation(.easeOut(duration: 0.9)) { sloshAmplitude = 0.5 }
                }
            }
        }
        .onChange(of: progress) { _ in
            withAnimation(.spring(response: 0.40, dampingFraction: 0.60)) { sloshAmplitude = 0.85 }
            DispatchQueue.main.asyncAfter(deadline: .now() + 0.7) {
                withAnimation(.easeOut(duration: 0.6)) { sloshAmplitude = 0.5 }
            }
        }
    }
}

