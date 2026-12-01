import Foundation

/// One message in the conversation: the person's question, or an answer with what comes with it.
nonisolated struct AssistantMessage: Identifiable, Sendable {
    /// What an answer offers to do next.
    enum Action: Sendable {
        case call112
        case useLocation
        /// Buying medicine online: report the offer to AIFA, and let the protection check sellers.
        case reportToAIFA
        case askYourDoctor

        /// The shared content names them in Italian.
        init?(_ name: String?) {
            switch name {
            case "chiama112": self = .call112
            case "usaPosizione": self = .useLocation
            case "segnalaAifa": self = .reportToAIFA
            case "domandaMedico": self = .askYourDoctor
            default: return nil
            }
        }
    }

    let id = UUID()
    let isFromPerson: Bool
    let text: String
    var source: Fonte?
    var action: Action?
    /// The on-device model rephrased the source's note.
    var isRephrased = false
    /// Where open studies are, from the public registry: never a title, a sponsor or a hospital.
    var sites: [StudySite] = []
    var otherSources: [Fonte] = []
    var note: String?
    var pharmacies: [FoundPharmacy] = []
    /// The pharmacy question this answer is for, asked again with the person's location.
    var pharmacyRequest: PharmacyRequest?
    /// The illness of a registry search, so the answer can open the trial map on it.
    var searchedIllness: String?
}
