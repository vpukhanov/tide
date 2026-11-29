import Foundation

public struct Medication: Codable, Hashable, Identifiable, Sendable {
    public let id: UUID
    public let name: String
    public let amount: Decimal
    public let unit: String

    public init(id: UUID = UUID(), name: String, amount: Decimal, unit: String) {
        self.id = id
        self.name = name
        self.amount = amount
        self.unit = unit
    }

    public var isValid: Bool {
        !name.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty
            && amount.isFinite && amount > 0
            && !unit.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty
    }

    public static func sameList(_ lhs: [Medication]?, _ rhs: [Medication]?) -> Bool {
        guard let lhs, let rhs else { return lhs == nil && rhs == nil }
        return lhs.count == rhs.count && Set(lhs) == Set(rhs)
    }
}
