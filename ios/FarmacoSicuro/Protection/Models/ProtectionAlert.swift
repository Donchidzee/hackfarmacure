import Foundation

/// A threat in the history.
nonisolated struct ProtectionAlert: Identifiable, Hashable, Sendable {
    let id: UUID
    let date: Date
    let kind: Verdict.Kind
    let status: ProtectionStatus
    let title: String
    let shortTitle: String
    let detail: String
    /// The site, page or account that sells.
    let seller: String?
    /// The active ingredients on screen, never trade names.
    let medicines: [String]
    let signs: [WarningSign]
    /// The number AIFA gave the report, once it's sent.
    let reportNumber: String?
    let reportedAt: Date?
    /// A Test Alert: no real site, so its report never reaches AIFA.
    let isMadeUp: Bool

    /// Reads a saved threat, or nil when it's of a kind this version doesn't know.
    init?(_ threat: SavedThreat) {
        guard let kind = Verdict.Kind(rawValue: threat.kind) else { return nil }
        let verdict = Verdict(kind: kind, host: nil, account: threat.seller, illegalSite: nil, medicines: [], signs: [])
        guard let status = ProtectionStatus(verdict) else { return nil }
        id = threat.id
        date = threat.date
        self.kind = kind
        self.status = status
        title = verdict.title
        shortTitle = verdict.shortTitle
        detail = verdict.explanation
        seller = threat.seller
        medicines = threat.medicines
        signs = threat.signs.compactMap(WarningSign.init(rawValue:))
        reportNumber = threat.reportNumber
        reportedAt = threat.reportedAt
        isMadeUp = threat.isMadeUp
    }
}
