import SwiftUI

/// Nested tidal contours. Only the large, featured mark moves continuously.
struct MoodBloom: View {
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @State private var drifting = false

    let level: Int?
    var animates = false

    var body: some View {
        let colors = palette
        ZStack {
            ForEach(0..<5) { layer in
                let depth = Double(layer) / 4
                let contour = Contour(level: Double(level ?? 3), depth: depth)
                let gradient = LinearGradient(colors: [colors.light, colors.middle, colors.deep],
                                              startPoint: .topTrailing, endPoint: .bottomLeading)
                contour
                    .fill(gradient)
                    .opacity(0.33 + depth * 0.42)
                    .overlay {
                        contour.stroke(.white.opacity(0.55), lineWidth: 0.6)
                    }
                    .scaleEffect(1 - depth * 0.58)
                    .scaleEffect(drifting ? 1 - 0.10 * depth : 1)
                    .rotationEffect(.degrees(drifting ? 15 + depth * 26 : 0))
            }
        }
        .aspectRatio(1, contentMode: .fit)
        .animation(reduceMotion ? nil : .smooth(duration: 0.46), value: level)
        .onChange(of: animates && !reduceMotion, initial: true) { _, enabled in
            let tide = Animation.easeInOut(duration: 5.5).repeatForever(autoreverses: true)
            withAnimation(enabled ? tide : nil) { drifting = enabled }
        }
        .accessibilityHidden(true)
        .allowsHitTesting(false)
    }

    private var palette: (light: Color, middle: Color, deep: Color) {
        switch level {
        case 1: (.init(red: 1, green: 0.74, blue: 0.78), .init(red: 0.76, green: 0.37, blue: 0.65), .indigo)
        case 2: (.init(red: 0.89, green: 0.78, blue: 1), .init(red: 0.60, green: 0.47, blue: 0.91), .blue)
        case 3: (.init(red: 0.71, green: 0.96, blue: 0.98), .init(red: 0.33, green: 0.72, blue: 0.91), .indigo)
        case 4: (.init(red: 1, green: 0.95, blue: 0.63), .init(red: 0.24, green: 0.84, blue: 0.72), .init(red: 0.04, green: 0.49, blue: 0.73))
        case 5: (.init(red: 1, green: 0.95, blue: 0.62), .init(red: 1, green: 0.71, blue: 0.29), .init(red: 0.98, green: 0.43, blue: 0.37))
        default: (.init(red: 1, green: 0.84, blue: 0.67), .init(red: 0.43, green: 0.86, blue: 0.83), .indigo)
        }
    }
}

private struct Contour: Shape {
    var level: Double
    let depth: Double

    var animatableData: Double {
        get { level }
        set { level = newValue }
    }

    func path(in rect: CGRect) -> Path {
        var path = Path()
        let radius = min(rect.width, rect.height) * 0.433
        let phase = 1.5 * depth
        let intensity = abs(level - 3) / 2
        let count = rect.width < 48 ? 64 : 128
        for index in 0..<count {
            let angle = 2 * Double.pi * Double(index) / Double(count)
            let ripple = level < 3 ? sin(9 * angle - phase) : cos(5 * angle + phase)
            let wave = 0.085 * sin(3 * angle - phase) + 0.055 * cos(4 * angle + phase)
            let length = radius * (1 + wave + (0.04 + 0.12 * intensity) * ripple)
            let point = CGPoint(x: rect.midX + cos(angle) * length, y: rect.midY + sin(angle) * length)
            if index == 0 { path.move(to: point) } else { path.addLine(to: point) }
        }
        path.closeSubpath()
        return path
    }
}

#Preview("Pleasantness") {
    HStack {
        ForEach(1...5, id: \.self) { level in
            MoodBloom(level: level)
        }
    }
    .padding()
    .background(TideBackdrop())
}
