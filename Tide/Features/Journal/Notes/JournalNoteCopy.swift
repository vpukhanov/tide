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
            sentences.append(localized("You also recorded a medication change on \(dayLabel(medication, locale: locale)).",
                                       locale: locale))
        }
        return sentences.joined(separator: " ")
    }

    static func earlierLine(for note: JournalNote, locale: Locale) -> String? {
        guard let earlier = note.mostRecentEarlierStretch else { return nil }
        let dates = rangeLabel(earlier, locale: locale)
        if note.earlierMatchCount > 1 {
            return localized("Similar stretches are in your journal, most recently \(dates).", locale: locale)
        }
        return localized("A similar stretch is in your journal from \(dates).", locale: locale)
    }

    static func shortcutSummary(for metric: Metric, note: JournalNote?, locale: Locale) -> String {
        if let note, note.metrics.contains(metric) {
            var title = title(for: note.kind)
            title.locale = locale
            return String(localized: title) + ". " + body(for: note, locale: locale)
        }
        return localized("There is no current note for \(metric.title(locale: locale)).", locale: locale)
    }

    private static func stretchSentence(for note: JournalNote, locale: Locale) -> String {
        let dates = fromToLabel(note.stretch, locale: locale)
        switch note.kind {
        case .shorterSleepStillRested:
            return localized("From \(dates) you recorded about \(sleepPhrase(note.stretchMedians[.sleep], locale: locale)) of sleep. On most of those days you still felt mostly or completely rested. Your usual sleep in this journal is closer to \(sleepPhrase(note.usualMedians[.sleep], locale: locale)).",
                             locale: locale)
        case .shorterSleepHigherEnergy:
            return localized("From \(dates) you recorded about \(sleepPhrase(note.stretchMedians[.sleep], locale: locale)) of sleep. On most of those days energy was closer to \(scalePhrase(.energy, note.stretchMedians[.energy], locale: locale)). Your usual sleep in this journal is closer to \(sleepPhrase(note.usualMedians[.sleep], locale: locale)), and your usual energy is closer to \(scalePhrase(.energy, note.usualMedians[.energy], locale: locale)).",
                             locale: locale)
        case .longerSleepLowerEnergy:
            return localized("From \(dates) you recorded about \(sleepPhrase(note.stretchMedians[.sleep], locale: locale)) of sleep. On most of those days energy was closer to \(scalePhrase(.energy, note.stretchMedians[.energy], locale: locale)). Your usual sleep in this journal is closer to \(sleepPhrase(note.usualMedians[.sleep], locale: locale)), and your usual energy is closer to \(scalePhrase(.energy, note.usualMedians[.energy], locale: locale)).",
                             locale: locale)
        case .lowerMoodLowerEnergy:
            return localized("From \(dates) mood was closer to \(scalePhrase(.mood, note.stretchMedians[.mood], locale: locale)), and energy was closer to \(scalePhrase(.energy, note.stretchMedians[.energy], locale: locale)). Your usual mood in this journal is closer to \(scalePhrase(.mood, note.usualMedians[.mood], locale: locale)), and your usual energy is closer to \(scalePhrase(.energy, note.usualMedians[.energy], locale: locale)).",
                             locale: locale)
        case .higherIrritabilityShorterSleep:
            return localized("From \(dates) irritability was closer to \(scalePhrase(.irritability, note.stretchMedians[.irritability], locale: locale)). Sleep on those days was about \(sleepPhrase(note.stretchMedians[.sleep], locale: locale)). Your usual irritability is closer to \(scalePhrase(.irritability, note.usualMedians[.irritability], locale: locale)), and your usual sleep is closer to \(sleepPhrase(note.usualMedians[.sleep], locale: locale)).",
                             locale: locale)
        case .higherIrritabilityLongerSleep:
            return localized("From \(dates) irritability was closer to \(scalePhrase(.irritability, note.stretchMedians[.irritability], locale: locale)). Sleep on those days was about \(sleepPhrase(note.stretchMedians[.sleep], locale: locale)). Your usual irritability is closer to \(scalePhrase(.irritability, note.usualMedians[.irritability], locale: locale)), and your usual sleep is closer to \(sleepPhrase(note.usualMedians[.sleep], locale: locale)).",
                             locale: locale)
        case .higherIrritabilityLowerEnergy:
            return localized("From \(dates) irritability was closer to \(scalePhrase(.irritability, note.stretchMedians[.irritability], locale: locale)), and energy was closer to \(scalePhrase(.energy, note.stretchMedians[.energy], locale: locale)). Your usual irritability is closer to \(scalePhrase(.irritability, note.usualMedians[.irritability], locale: locale)), and your usual energy is closer to \(scalePhrase(.energy, note.usualMedians[.energy], locale: locale)).",
                             locale: locale)
        case .higherIrritabilityHigherEnergy:
            return localized("From \(dates) irritability was closer to \(scalePhrase(.irritability, note.stretchMedians[.irritability], locale: locale)), and energy was closer to \(scalePhrase(.energy, note.stretchMedians[.energy], locale: locale)). Your usual irritability is closer to \(scalePhrase(.irritability, note.usualMedians[.irritability], locale: locale)), and your usual energy is closer to \(scalePhrase(.energy, note.usualMedians[.energy], locale: locale)).",
                             locale: locale)
        case .sleepLower, .sleepHigher:
            return localized("From \(dates) you recorded about \(sleepPhrase(note.stretchMedians[.sleep], locale: locale)) of sleep. Your usual sleep in this journal is closer to \(sleepPhrase(note.usualMedians[.sleep], locale: locale)).",
                             locale: locale)
        case .moodLower, .moodHigher:
            return scaleSentence(metric: .mood, note: note, dates: dates, locale: locale)
        case .energyLower, .energyHigher:
            return scaleSentence(metric: .energy, note: note, dates: dates, locale: locale)
        case .irritabilityLower, .irritabilityHigher:
            return scaleSentence(metric: .irritability, note: note, dates: dates, locale: locale)
        case .restednessLower, .restednessHigher:
            return scaleSentence(metric: .restedness, note: note, dates: dates, locale: locale)
        }
    }

    private static func scaleSentence(metric: Metric, note: JournalNote, dates: String, locale: Locale) -> String {
        let name = metricName(metric, locale: locale)
        return localized("From \(dates) you recorded \(name) closer to \(scalePhrase(metric, note.stretchMedians[metric], locale: locale)). Your usual \(name) in this journal is closer to \(scalePhrase(metric, note.usualMedians[metric], locale: locale)).",
                         locale: locale)
    }

    private static func metricName(_ metric: Metric, locale: Locale) -> String {
        let title = metric.title(locale: locale)
        if locale.language.languageCode?.identifier == "en" {
            return title.lowercased()
        }
        return title
    }

    static func sleepPhrase(_ minutes: Double?, locale: Locale) -> String {
        let value = Int((minutes ?? 0).rounded())
        let hours = value / 60
        let remainder = value % 60
        if hours == 0 {
            return localized("\(remainder) minutes", locale: locale)
        }
        let hourPhrase = localized("\(hours) hours", locale: locale)
        if remainder == 0 { return hourPhrase }
        let minutePhrase = localized("\(remainder) minutes", locale: locale)
        return "\(hourPhrase) \(minutePhrase)"
    }

    static func scalePhrase(_ metric: Metric, _ median: Double?, locale: Locale) -> String {
        let value = Int((median ?? 0).rounded())
        let label = metric.display(value, locale: locale)
        if locale.language.languageCode?.identifier == "en" {
            return label.lowercased()
        }
        return label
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
            let month = monthLabel(days.upperBound, locale: locale)
            return localized("\(startDay) to \(endDay) \(month)", locale: locale)
        }
        return localized("\(dayLabel(days.lowerBound, locale: locale)) to \(dayLabel(days.upperBound, locale: locale))",
                         locale: locale)
    }

    static func rangeLabel(_ days: ClosedRange<TideDay>, locale: Locale) -> String {
        fromToLabel(days, locale: locale)
    }

    static func dayLabel(_ day: TideDay, locale: Locale) -> String {
        day.formatted(.dateTime.day().month(.wide).locale(locale))
    }

    private static func monthLabel(_ day: TideDay, locale: Locale) -> String {
        let formatter = DateFormatter()
        formatter.locale = locale
        formatter.calendar = TideDay.calendar
        formatter.timeZone = TideDay.calendar.timeZone
        formatter.dateFormat = "MMMM"
        return formatter.string(from: day.chartDate)
    }

    private static func localized(_ key: String.LocalizationValue, locale: Locale) -> String {
        var resource = LocalizedStringResource(key)
        resource.locale = locale
        return String(localized: resource)
    }
}
