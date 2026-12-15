import SwiftUI
import Testing
import TideShared

struct ChartTooltipContrastTests {
    @Test(arguments: ColorScheme.allCases)
    func tooltipColorsHaveSufficientContrast(in scheme: ColorScheme) {
        var environment = EnvironmentValues()
        environment.colorScheme = scheme
        let surface = TidePalette.paper.resolve(in: environment)
        #expect(surface.opacity == 1)

        let background = luminance(surface)
        for color in [TidePalette.ink, TidePalette.secondary, TidePalette.accent] {
            let foreground = color.resolve(in: environment)
            #expect(foreground.opacity == 1)
            let text = luminance(foreground)
            let contrast = (max(text, background) + 0.05) / (min(text, background) + 0.05)
            #expect(contrast >= 4.5, "Tooltip color \(foreground) on \(surface)")
        }
    }

    private func luminance(_ color: Color.Resolved) -> Float {
        0.2126 * color.linearRed + 0.7152 * color.linearGreen + 0.0722 * color.linearBlue
    }
}
