import Foundation
import TideShared

enum JournalNoteCopy {
    static func title(for kind: JournalNoteKind) -> LocalizedStringResource {
        switch kind {
        case .shorterSleepHigherEnergy: "Shorter sleep, higher energy"
        case .shorterSleepStillRested, .sleepLower: "Shorter sleep than usual"
        case .longerSleepLowerEnergy: "Longer sleep, lower energy"
        case .lowerMoodLowerEnergy: "Lower mood, lower energy"
        case .higherIrritabilityShorterSleep: "Higher irritability, shorter sleep"
        case .higherIrritabilityLongerSleep: "Higher irritability, longer sleep"
        case .higherIrritabilityLowerEnergy: "Higher irritability, lower energy"
        case .higherIrritabilityHigherEnergy: "Higher irritability, higher energy"
        case .moodLower: "Lower mood than usual"
        case .moodHigher: "Higher mood than usual"
        case .energyLower: "Lower energy than usual"
        case .energyHigher: "Higher energy than usual"
        case .irritabilityLower: "Lower irritability than usual"
        case .irritabilityHigher: "Higher irritability than usual"
        case .restednessLower: "Less rested than usual"
        case .restednessHigher: "More rested than usual"
        case .sleepHigher: "Longer sleep than usual"
        }
    }

    static func body(for note: JournalNote, locale: Locale) -> String {
        var sentences = [stretchSentence(for: note, locale: locale)]
        if let medication = note.medicationChangeDay {
            sentences.append(String(localized: "You also recorded a medication change on \(dayLabel(medication, locale: locale))."))
        }
        return sentences.joined(separator: " ")
    }

    static func earlierLine(for note: JournalNote, locale: Locale) -> String? {
        guard let earlier = note.mostRecentEarlierStretch else { return nil }
        let dates = rangeLabel(earlier, locale: locale)
        if note.earlierMatchCount > 1 {
            return String(localized: "Similar stretches are in your journal, most recently \(dates).")
        }
        return String(localized: "A similar stretch is in your journal from \(dates).")
    }

    static func shortcutSummary(for metric: Metric, note: JournalNote?, locale: Locale) -> String {
        if let note, note.metrics.contains(metric) {
            return String(localized: title(for: note.kind)) + ". " + body(for: note, locale: locale)
        }
        return String(localized: "There is no current note for \(metric.title).")
    }

    private static func stretchSentence(for note: JournalNote, locale: Locale) -> String {
        let dates = fromToLabel(note.stretch, locale: locale)
        switch note.kind {
        case .shorterSleepStillRested:
            return String(localized: "From \(dates) you recorded about \(sleepPhrase(note.stretchMedians[.sleep])) of sleep. On most of those days you still felt mostly or completely rested. Your usual sleep in this journal is closer to \(sleepPhrase(note.usualMedians[.sleep])).")
        case .shorterSleepHigherEnergy:
            return String(localized: "From \(dates) you recorded about \(sleepPhrase(note.stretchMedians[.sleep])) of sleep. On most of those days energy was closer to \(scalePhrase(.energy, note.stretchMedians[.energy])). Your usual sleep in this journal is closer to \(sleepPhrase(note.usualMedians[.sleep])), and your usual energy is closer to \(scalePhrase(.energy, note.usualMedians[.energy])).")
        case .longerSleepLowerEnergy:
            return String(localized: "From \(dates) you recorded about \(sleepPhrase(note.stretchMedians[.sleep])) of sleep. On most of those days energy was closer to \(scalePhrase(.energy, note.stretchMedians[.energy])). Your usual sleep in this journal is closer to \(sleepPhrase(note.usualMedians[.sleep])), and your usual energy is closer to \(scalePhrase(.energy, note.usualMedians[.energy])).")
        case .lowerMoodLowerEnergy:
            return String(localized: "From \(dates) mood was closer to \(scalePhrase(.mood, note.stretchMedians[.mood])), and energy was closer to \(scalePhrase(.energy, note.stretchMedians[.energy])). Your usual mood in this journal is closer to \(scalePhrase(.mood, note.usualMedians[.mood])), and your usual energy is closer to \(scalePhrase(.energy, note.usualMedians[.energy])).")
        case .higherIrritabilityShorterSleep:
            return String(localized: "From \(dates) irritability was closer to \(scalePhrase(.irritability, note.stretchMedians[.irritability])). Sleep on those days was about \(sleepPhrase(note.stretchMedians[.sleep])). Your usual irritability is closer to \(scalePhrase(.irritability, note.usualMedians[.irritability])), and your usual sleep is closer to \(sleepPhrase(note.usualMedians[.sleep])).")
        case .higherIrritabilityLongerSleep:
            return String(localized: "From \(dates) irritability was closer to \(scalePhrase(.irritability, note.stretchMedians[.irritability])). Sleep on those days was about \(sleepPhrase(note.stretchMedians[.sleep])). Your usual irritability is closer to \(scalePhrase(.irritability, note.usualMedians[.irritability])), and your usual sleep is closer to \(sleepPhrase(note.usualMedians[.sleep])).")
        case .higherIrritabilityLowerEnergy:
            return String(localized: "From \(dates) irritability was closer to \(scalePhrase(.irritability, note.stretchMedians[.irritability])), and energy was closer to \(scalePhrase(.energy, note.stretchMedians[.energy])). Your usual irritability is closer to \(scalePhrase(.irritability, note.usualMedians[.irritability])), and your usual energy is closer to \(scalePhrase(.energy, note.usualMedians[.energy])).")
        case .higherIrritabilityHigherEnergy:
            return String(localized: "From \(dates) irritability was closer to \(scalePhrase(.irritability, note.stretchMedians[.irritability])), and energy was closer to \(scalePhrase(.energy, note.stretchMedians[.energy])). Your usual irritability is closer to \(scalePhrase(.irritability, note.usualMedians[.irritability])), and your usual energy is closer to \(scalePhrase(.energy, note.usualMedians[.energy])).")
        case .sleepLower, .sleepHigher:
            return String(localized: "From \(dates) you recorded about \(sleepPhrase(note.stretchMedians[.sleep])) of sleep. Your usual sleep in this journal is closer to \(sleepPhrase(note.usualMedians[.sleep])).")
        case .moodLower, .moodHigher:
            return scaleSentence(metric: .mood, note: note, dates: dates)
        case .energyLower, .energyHigher:
            return scaleSentence(metric: .energy, note: note, dates: dates)
        case .irritabilityLower, .irritabilityHigher:
            return scaleSentence(metric: .irritability, note: note, dates: dates)
        case .restednessLower, .restednessHigher:
            return scaleSentence(metric: .restedness, note: note, dates: dates)
        }
    }

    private static func scaleSentence(metric: Metric, note: JournalNote, dates: String) -> String {
        String(localized: "From \(dates) you recorded \(metric.title.lowercased()) closer to \(scalePhrase(metric, note.stretchMedians[metric])). Your usual \(metric.title.lowercased()) in this journal is closer to \(scalePhrase(metric, note.usualMedians[metric])).")
    }

    static func sleepPhrase(_ minutes: Double?) -> String {
        let value = Int((minutes ?? 0).rounded())
        let hours = value / 60
        let remainder = value % 60
        if hours == 0 {
            return remainder == 1
                ? String(localized: "1 minute")
                : String(localized: "\(remainder) minutes")
        }
        let hourPhrase = hours == 1 ? String(localized: "1 hour") : String(localized: "\(hours) hours")
        if remainder == 0 { return hourPhrase }
        let minutePhrase = remainder == 1
            ? String(localized: "1 minute")
            : String(localized: "\(remainder) minutes")
        return "\(hourPhrase) \(minutePhrase)"
    }

    static func scalePhrase(_ metric: Metric, _ median: Double?) -> String {
        let value = Int((median ?? 0).rounded())
        return metric.display(value).lowercased()
    }

    static func fromToLabel(_ days: ClosedRange<TideDay>, locale: Locale) -> String {
        if days.lowerBound == days.upperBound {
            return dayLabel(days.lowerBound, locale: locale)
        }
        let calendar = TideDay.calendar
        let startMonth = calendar.component(.month, from: days.lowerBound.chartDate)
        let endMonth = calendar.component(.month, from: days.upperBound.chartDate)
        if startMonth == endMonth, days.lowerBound.year == days.upperBound.year {
            let startDay = calendar.component(.day, from: days.lowerBound.chartDate)
            let endDay = calendar.component(.day, from: days.upperBound.chartDate)
            let month = days.upperBound.formatted(.dateTime.month(.wide).locale(locale))
            return String(localized: "\(startDay) to \(endDay) \(month)")
        }
        return String(localized: "\(dayLabel(days.lowerBound, locale: locale)) to \(dayLabel(days.upperBound, locale: locale))")
    }

    static func rangeLabel(_ days: ClosedRange<TideDay>, locale: Locale) -> String {
        fromToLabel(days, locale: locale)
    }

    static func dayLabel(_ day: TideDay, locale: Locale) -> String {
        day.formatted(.dateTime.day().month(.wide).locale(locale))
    }
}
