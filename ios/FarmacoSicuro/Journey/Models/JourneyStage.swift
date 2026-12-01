import Foundation

/// A new medicine's road to the person in four steps, like a parcel tracker.
enum JourneyStage: Int, CaseIterable, Identifiable, Comparable {
    case studies
    case europe
    case italy
    case available

    var id: Self { self }

    var shortTitle: String {
        switch self {
        case .studies: "Studies"
        case .europe: "Europe"
        case .italy: "Italy"
        case .available: "Available"
        }
    }

    var title: String {
        switch self {
        case .studies: "In Clinical Studies"
        case .europe: "Under Review in Europe"
        case .italy: "Under Review in Italy"
        case .available: "Available in Italy"
        }
    }

    var detail: String {
        switch self {
        case .studies: "The treatment is still being studied: volunteers try it, under strict rules."
        case .europe: "European experts are checking the results of the studies."
        case .italy: "Europe has approved it. Now Italy decides whether the health service pays for it."
        case .available: "Italy said yes. Now it reaches hospitals: ask your doctor whether it's right for you."
        }
    }

    /// The official stops this step goes through.
    var stops: [JourneyStop] {
        switch self {
        case .studies: [.studies]
        case .europe: [.ema]
        case .italy: [.euApproval, .aifa]
        case .available: [.gazzetta, .region, .centre, .doctor]
        }
    }

    /// The stop the medicine waits at during this step.
    var currentStop: JourneyStop {
        switch self {
        case .studies: .studies
        case .europe: .ema
        case .italy: .aifa
        case .available: .region
        }
    }

    static func < (lhs: Self, rhs: Self) -> Bool {
        lhs.rawValue < rhs.rawValue
    }
}

/// The eight official stops between a study and the doctor's office.
enum JourneyStop: Int, CaseIterable, Identifiable {
    case studies
    case ema
    case euApproval
    case aifa
    case gazzetta
    case region
    case centre
    case doctor

    enum Status {
        case done
        case current
        case upcoming
    }

    var id: Self { self }

    /// A word for the summary card.
    var shortTitle: String {
        switch self {
        case .studies: "Studies"
        case .ema: "EMA"
        case .euApproval: "EU"
        case .aifa: "AIFA"
        case .gazzetta: "Gazzetta"
        case .region: "Region"
        case .centre: "Centre"
        case .doctor: "Doctor"
        }
    }

    var title: String {
        switch self {
        case .studies: "Clinical Studies"
        case .ema: "European Review"
        case .euApproval: "European Approval"
        case .aifa: "AIFA Review"
        case .gazzetta: "Gazzetta Ufficiale"
        case .region: "Your Region"
        case .centre: "Authorised Centre"
        case .doctor: "Your Doctor"
        }
    }

    var detail: String {
        switch self {
        case .studies: "The treatment is tried on people, in three phases and under strict rules."
        case .ema: "The European Medicines Agency checks the results of the studies."
        case .euApproval: "The European Commission authorises the medicine. The count of days starts here."
        case .aifa: "AIFA decides whether and how the national health service pays for it."
        case .gazzetta: "AIFA's decision is published, and the medicine joins the list of the ones paid for."
        case .region: "The Region and its hospitals organise where and how it's given."
        case .centre: "For some treatments, only certain centres can prescribe them."
        case .doctor: "You talk to your doctor, who tells you whether it's right for you."
        }
    }
}
