import SwiftUI
import TideShared

/// An abstract current drawn at the view's native resolution.
struct TideCurrent: View {
    var strength: Double = 0.30

    var body: some View {
        Canvas { context, size in
            let width = size.width
            let height = size.height
            for line in 0..<13 {
                let offset = CGFloat(line)
                var path = Path()
                path.move(to: CGPoint(x: -width * 0.10, y: height * (0.68 + offset * 0.037)))
                path.addCurve(
                    to: CGPoint(x: width * 0.51, y: height * (0.56 + offset * 0.036)),
                    control1: CGPoint(x: width * 0.16, y: height * (0.87 + offset * 0.039)),
                    control2: CGPoint(x: width * 0.31, y: height * (0.77 + offset * 0.034))
                )
                path.addCurve(
                    to: CGPoint(x: width * 1.08, y: height * (0.14 + offset * 0.058)),
                    control1: CGPoint(x: width * 0.75, y: height * (0.29 + offset * 0.033)),
                    control2: CGPoint(x: width * 0.79, y: height * (-0.14 + offset * 0.063))
                )
                context.stroke(path, with: .color(TidePalette.foam.opacity(strength * (1 - Double(line) * 0.035))),
                               lineWidth: line == 3 ? 1.35 : 0.75)
            }
        }
        .accessibilityHidden(true)
        .allowsHitTesting(false)
    }
}
