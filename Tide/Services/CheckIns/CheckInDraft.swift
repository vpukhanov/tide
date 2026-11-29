import TideShared

struct CheckInDraft: Equatable {
    var answers: CheckInAnswers
    var medications: [Medication]?
    private let originalAnswers: CheckInAnswers
    private let originalMedications: [Medication]?

    init(_ entry: CheckIn?) {
        answers = entry?.answers ?? CheckInAnswers()
        medications = entry?.medications
        originalAnswers = answers
        originalMedications = medications
    }

    static func == (lhs: Self, rhs: Self) -> Bool {
        lhs.answers == rhs.answers && Medication.sameList(lhs.medications, rhs.medications)
    }

    subscript(metric: Metric) -> Int? {
        get { answers[metric] }
        set { answers[metric] = newValue }
    }

    var answeredCount: Int { Metric.allCases.count { self[$0] != nil } }

    var hasChanges: Bool {
        answers != originalAnswers || !Medication.sameList(medications, originalMedications)
    }

    var canSave: Bool {
        (!answers.isEmpty || medications != nil) && validMedications && Metric.allCases.allSatisfy { metric in
            guard let value = self[metric] else { return true }
            return metric.validValues.contains(value)
        }
    }

    private var validMedications: Bool {
        guard let medications else { return true }
        return medications.allSatisfy(\.isValid) && Set(medications.map(\.id)).count == medications.count
    }

    mutating func setMedicationList(_ list: [Medication]?, inherited: [Medication]?) {
        medications = originalMedications == nil && MedicationTimeline.hasSameMedications(inherited, list) ? nil : list
    }

    func resolving(against current: CheckIn?, inheritedMedications: [Medication]?) -> Self {
        var draft = self
        for metric in Metric.allCases where self[metric] == originalAnswers[metric] {
            draft[metric] = current?[metric]
        }

        if Medication.sameList(medications, originalMedications) {
            draft.medications = current?.medications
        } else if current?.medications == nil && MedicationTimeline.hasSameMedications(inheritedMedications, medications) {
            draft.medications = nil
        }
        return draft
    }

    func entry(for day: TideDay, revision: Int) -> CheckIn? {
        guard canSave else { return nil }
        return CheckIn(day: day, answers: answers, medications: medications, revision: revision)
    }
}
