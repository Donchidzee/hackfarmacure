import Foundation

nonisolated extension ProtectionStatus {
    /// The status a verdict raises, or nil when it's worth no alert.
    init?(_ verdict: Verdict) {
        switch verdict.kind {
        case .illegalSale, .impersonation, .lookalike, .unlistedSeller, .anonymousSeller: self = .illegal
        case .authorisedSeller: self = .authorised
        case .nothingFound: return nil
        }
    }
}
