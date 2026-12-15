import SwiftUI
import TideShared
import WidgetKit

/// The three currents fill the space between labels, shrinking as text grows.
struct TideCurrent: View {
    var body: some View {
        ZStack {
            Current(depth: 0)
                .fill(LinearGradient(colors: [TidePalette.adaptive(0x13BBA9, 0x39CFBC),
                                              TidePalette.adaptive(0x96E7BF, 0xB9F6D4)],
                                     startPoint: .leading, endPoint: .trailing))
            Current(depth: 1)
                .fill(LinearGradient(colors: [TidePalette.adaptive(0x068DAB, 0x38BCE1),
                                              TidePalette.adaptive(0x1BD0BC, 0x50E1CA)],
                                     startPoint: .leading, endPoint: .trailing))
                .opacity(0.88)
            Current(depth: 2)
                .fill(LinearGradient(colors: [TidePalette.adaptive(0x6D72D8, 0x999BFA),
                                              TidePalette.adaptive(0x34ADD9, 0x65CAEB)],
                                     startPoint: .leading, endPoint: .trailing))
                .opacity(0.74)
        }
        .widgetAccentable()
        .accessibilityHidden(true)
        .allowsHitTesting(false)
    }

    private struct Current: Shape {
        let depth: CGFloat

        func path(in rect: CGRect) -> Path {
            func point(_ x: CGFloat, _ y: CGFloat) -> CGPoint {
                CGPoint(x: x * rect.width, y: (y + 0.21 * depth) * rect.height)
            }

            var path = Path()
            path.move(to: point(0, 0.22))
            path.addCurve(to: point(0.5, 0.22), control1: point(0.17, 0.46), control2: point(0.32, 0.46))
            path.addCurve(to: point(1, 0.22), control1: point(0.68, -0.02), control2: point(0.83, -0.02))
            path.addLine(to: point(1, 0.36))
            path.addCurve(to: point(0.5, 0.36), control1: point(0.83, 0.16), control2: point(0.68, 0.16))
            path.addCurve(to: point(0, 0.36), control1: point(0.32, 0.60), control2: point(0.17, 0.60))
            path.closeSubpath()
            return path
        }
    }
}
