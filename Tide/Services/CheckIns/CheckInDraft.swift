import TideShared

struct CheckInDraft: Equatable {
    var answers: CheckInAnswers
    var medications: [Medication]?
    let prefill: CheckInAnswers
    private let originalAnswers: CheckInAnswers
    private let originalMedications: [Medication]?
    private var confirmedAnswers: CheckInAnswers?

    init(_ entry: CheckIn?, prefill: CheckInAnswers = CheckInAnswers()) {
        answers = entry?.answers ?? CheckInAnswers()
        medications = entry?.medications
        self.prefill = prefill
        originalAnswers = answers
        originalMedications = medications
        for metric in Metric.allCases where prefill[metric] != nil {
            answers[metric] = prefill[metric]
        }
    }

    static func == (lhs: Self, rhs: Self) -> Bool {
        lhs.answers == rhs.answers && Medication.sameList(lhs.medications, rhs.medications)
    }

    subscript(metric: Metric) -> Int? {
        get { answers[metric] }
        set { answers[metric] = newValue }
    }

    var answeredCount: Int { Metric.allCases.count { self[$0] != nil } }

    struct Replacement: Error {
        let saved: CheckInAnswers
        let metrics: [Metric]
    }

    /// Confirm only the values the user actually saw, even if another device syncs mid-review.
    func checkReplacements(against current: CheckIn?) throws {
        guard !prefill.isEmpty else { return }
        let saved = current?.answers ?? CheckInAnswers()
        let replacements = Metric.allCases.filter { metric in
            guard self[metric] != originalAnswers[metric], self[metric] != saved[metric] else { return false }
            // A blank answer that has stayed blank is safe to fill in.
            guard saved[metric] != nil || originalAnswers[metric] != nil || confirmedAnswers?[metric] != nil else {
                return false
            }
            return confirmedAnswers == nil || confirmedAnswers?[metric] != saved[metric]
        }
        if !replacements.isEmpty { throw Replacement(saved: saved, metrics: replacements) }
    }

    func confirming(_ replacement: Replacement) -> Self {
        var copy = self
        copy.confirmedAnswers = replacement.saved
        return copy
    }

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
