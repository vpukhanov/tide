import SwiftUI

public enum TidePalette {
    public static let paper = adaptive(0xFAFAF6, 0x111C1D)
    public static let inset = adaptive(0xEFF1EA, 0x203332)
    public static let ink = adaptive(0x172C2B, 0xE9F3ED)
    public static let secondary = adaptive(0x4D6260, 0xADC5BF)
    public static let stroke = adaptive(0xD9E0D7, 0x34504A)
    public static let accent = adaptive(0x176158, 0x8DE0CA)
    public static let onAccent = adaptive(0xFFFFFF, 0x123930)
    public static let warning = adaptive(0xEEB463, 0xEBC68F)
    public static let sea = Color(rgb: 0x153C3A)
    public static let foam = Color(rgb: 0xB8E4D3)

    public static func adaptive(_ light: UInt32, _ dark: UInt32) -> Color {
        Color(uiColor: UIColor { traits in
            UIColor(rgb: traits.userInterfaceStyle == .dark ? dark : light)
        })
    }
}

private extension Color {
    init(rgb: UInt32) {
        self.init(uiColor: UIColor(rgb: rgb))
    }
}

private extension UIColor {
    convenience init(rgb: UInt32) {
        self.init(red: CGFloat((rgb >> 16) & 255) / 255,
                  green: CGFloat((rgb >> 8) & 255) / 255,
                  blue: CGFloat(rgb & 255) / 255, alpha: 1)
    }
}
