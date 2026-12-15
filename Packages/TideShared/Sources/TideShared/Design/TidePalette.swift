import SwiftUI

public enum TidePalette {
    public static let paper = adaptive(0xFEFEFC, 0x101923)
    public static let inset = adaptive(0xEBF2F3, 0x213141)
    public static let ink = adaptive(0x142939, 0xF2F8FF)
    public static let secondary = adaptive(0x506374, 0xB1C4D3)
    public static let stroke = adaptive(0xDCE5E8, 0x314353)
    public static let accent = adaptive(0x007568, 0x76E4CE)
    public static let onAccent = adaptive(0xFFFFFF, 0x082823)
    public static let warning = adaptive(0xEEB463, 0xEBC68F)
    public static let backdrop = [
        adaptive(0xC8F3EB, 0x134043),
        adaptive(0xDCECFB, 0x22394D),
        adaptive(0xF9E1D8, 0x403047)
    ]

    public static func adaptive(_ light: UInt32, _ dark: UInt32) -> Color {
        Color(uiColor: UIColor { traits in
            UIColor(rgb: traits.userInterfaceStyle == .dark ? dark : light)
        })
    }
}

private extension UIColor {
    convenience init(rgb: UInt32) {
        self.init(red: CGFloat((rgb >> 16) & 255) / 255,
                  green: CGFloat((rgb >> 8) & 255) / 255,
                  blue: CGFloat(rgb & 255) / 255, alpha: 1)
    }
}
