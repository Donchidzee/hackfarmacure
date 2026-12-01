import Foundation

/// One day of the full threat history.
struct ThreatDay: Identifiable {
    let day: Date
    let alerts: [ProtectionAlert]

    var id: Date { day }

    var title: String {
        let calendar = Calendar.current
        if calendar.isDateInToday(day) { return String(localized: "Today") }
        if calendar.isDateInYesterday(day) { return String(localized: "Yesterday") }
        return day.formatted(.dateTime.weekday(.wide).month(.wide).day())
    }

    /// The threats grouped by day, newest first.
    static func days(from alerts: [ProtectionAlert]) -> [ThreatDay] {
        Dictionary(grouping: alerts) { Calendar.current.startOfDay(for: $0.date) }
            .map { ThreatDay(day: $0.key, alerts: $0.value.sorted { $0.date > $1.date }) }
            .sorted { $0.day > $1.day }
    }
}
