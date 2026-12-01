import Foundation

/// What the rules decided about a shop or an ad, with the words shown for it.
/// A seller on the Ministry of Health's list is OK: every other seller of medicines is illegal.
nonisolated struct Verdict: Hashable, Sendable {
    enum Kind: String, Sendable {
        case illegalSale
        case impersonation
        case lookalike
        /// A site, a page or an account that isn't on the list.
        case unlistedSeller
        /// An offer that doesn't say who sells.
        case anonymousSeller
        case authorisedSeller
        case nothingFound
    }

    let kind: Kind
    let host: String?
    /// The page or account named on screen when there's no address, as on social media.
    let account: String?
    /// The address of a site that isn't on the list, which Screen Time blocks.
    let illegalSite: String?
    let medicines: [Medicine]
    let signs: [WarningSign]

    /// Who sells, as the screen shows them.
    var seller: String? {
        host ?? account
    }

    var title: String {
        switch kind {
        case .illegalSale: "Illegal Sale in Italy"
        case .impersonation: "Fake Pharmacy"
        case .lookalike: "Fake Pharmacy Address"
        case .unlistedSeller, .anonymousSeller: "Illegal Seller"
        case .authorisedSeller: "Authorized Seller"
        case .nothingFound: "No Medicine Found"
        }
    }

    /// A few words, for lists.
    var shortTitle: String {
        switch kind {
        case .illegalSale: "Illegal Sale"
        case .impersonation: "Fake Pharmacy"
        case .lookalike: "Fake Address"
        case .unlistedSeller, .anonymousSeller: "Illegal Seller"
        case .authorisedSeller: "Authorized Seller"
        case .nothingFound: "No Medicine Found"
        }
    }

    var explanation: String {
        switch kind {
        case .illegalSale: "This medicine needs a prescription, so no one can sell it online in Italy."
        case .impersonation: "The address copies an authorized pharmacy's, but it's a different site."
        case .lookalike: "The address looks like an authorized pharmacy's, but it's a different site."
        case .unlistedSeller: "This seller isn't on the Ministry of Health's list, so it can't sell medicines in Italy."
        case .anonymousSeller: "This offer doesn't show who sells. Authorized sellers always do."
        case .authorisedSeller: "This seller is on the Ministry of Health's list."
        case .nothingFound: "Nothing on screen offers a medicine for sale."
        }
    }
}
