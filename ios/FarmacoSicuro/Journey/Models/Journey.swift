import Foundation
import Observation

/// The medicine the person is waiting for: where it is on its road, and how long since Europe approved it.
/// It's sample data, a made-up active ingredient with test dates, so a person can see how the wait works.
@Observable
final class Journey {
    /// A made-up active ingredient.
    let medicine: String
    let euApproval: Date?
    /// Italy's median wait, in days, from the European approval to the health service paying for a medicine,
    /// from the EFPIA Patients W.A.I.T. Indicator.
    let usualWait: Int
    /// Questions to bring to the doctor, in Italian.
    let questionsForYourDoctor: [String]
    private(set) var stage: JourneyStage

    private let firstStage: JourneyStage

    init(content: Contenuti = .shared) {
        let sample = content.esempio
        medicine = sample.principioAttivo
        euApproval = Self.romeDate(sample.okEuropeo)
        usualWait = content.riferimento.giorni
        questionsForYourDoctor = content.intanto.domande
        firstStage = JourneyStage(rawValue: sample.passo) ?? .italy
        stage = firstStage
    }

    var isApprovedInEurope: Bool {
        stage >= .italy
    }

    /// Days from the European approval to today, in Rome's calendar, once Europe has approved it.
    var daysSinceApproval: Int? {
        guard isApprovedInEurope, let euApproval else { return nil }
        let calendar = Self.romeCalendar
        let days = calendar.dateComponents([.day], from: calendar.startOfDay(for: euApproval), to: calendar.startOfDay(for: .now)).day
        return max(0, days ?? 0)
    }

    /// «Europe approved it 7 months ago»: people read months, not days.
    var timeSentence: String? {
        guard let days = daysSinceApproval else { return nil }
        let months = Int((Double(days) / 30.44).rounded())
        let ago = switch months {
        case ..<1: "less than a month ago"
        case 1: "a month ago"
        default: "\(months) months ago"
        }
        return "Europe approved it \(ago). In Italy it usually takes a little over a year."
    }

    var isLastStage: Bool {
        stage == JourneyStage.allCases.last
    }

    func status(of stop: JourneyStop) -> JourneyStop.Status {
        let current = stage.currentStop
        if stop.rawValue < current.rawValue { return .done }
        return stop == current ? .current : .upcoming
    }

    /// For the demo only: the sample moves to its next step. A real medicine moves with official acts.
    func showNextStep() {
        guard let next = JourneyStage(rawValue: stage.rawValue + 1) else { return }
        stage = next
    }

    func startOver() {
        stage = firstStage
    }

    private static var romeCalendar: Calendar {
        var calendar = Calendar(identifier: .gregorian)
        calendar.timeZone = TimeZone(identifier: "Europe/Rome") ?? .current
        return calendar
    }

    private static func romeDate(_ text: String) -> Date? {
        let formatter = DateFormatter()
        formatter.calendar = romeCalendar
        formatter.timeZone = romeCalendar.timeZone
        formatter.locale = Locale(identifier: "en_US_POSIX")
        formatter.dateFormat = "yyyy-MM-dd"
        return formatter.date(from: text)
    }
}
