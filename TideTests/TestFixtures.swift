import Foundation
import TideShared
@testable import Tide

func utcDate(_ year: Int, _ month: Int, _ day: Int, hour: Int = 0) -> Date {
    TideDay.calendar.date(from: DateComponents(year: year, month: month, day: day, hour: hour))!
}

func makeCheckIn(on day: TideDay, mood: Int = 3, energy: Int = 3, irritability: Int = 2,
                 restedness: Int = 2, sleep: Int = 480) -> CheckIn {
    CheckIn(day: day, mood: mood, energy: energy, irritability: irritability,
            restedness: restedness, sleep: sleep, revision: 1)
}

func makeCheckInDraft(answers: CheckInAnswers, editing entry: CheckIn? = nil) -> CheckInDraft {
    var draft = CheckInDraft(entry)
    draft.answers = answers
    return draft
}
