import Foundation
import TideShared

extension Medication {
    func formattedAmount(locale: Locale) -> String {
        amount.formatted(.number.grouping(.never).precision(.fractionLength(0...128)).locale(locale))
    }

    func formattedDose(locale: Locale) -> String {
        "\(formattedAmount(locale: locale)) \(unit)"
    }
}
