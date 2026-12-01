import Foundation

/// Decides a verdict from the official lists alone: the AI reads the context, never the verdict.
nonisolated struct RulesEngine: Sendable {
    static let shared = RulesEngine(lists: .bundled)

    /// Medicine names on screen are one to three words long.
    private static let longestName = 3

    let lists: OfficialLists

    /// Keywords first: a clear offer is decided at once, and the model is asked only when the keywords find nothing,
    /// such as an ad with no medicine named.
    func check(_ text: String, reading: (String) async -> ScreenContext?) async -> Verdict {
        let quick = check(text)
        guard quick.kind == .nothingFound else { return quick }
        return check(text, context: await reading(text))
    }

    /// Checks the screen's text, with what the on-device model read in it when it's available.
    func check(_ text: String, context: ScreenContext? = nil) -> Verdict {
        let screen = ScreenText(text)
        let medicines = medicines(on: screen)
        let signs = WarningSign.allCases.filter { $0.phrases.contains(where: screen.contains) }
        // The seller the model named comes first: on social media it's a page or an account, not an address.
        let host = context?.seller.flatMap { ScreenText($0).host } ?? screen.host
        let account = host == nil ? context?.seller : nil
        let seller: SellerMatch = if let host {
            SellerMatch(host: host, sellers: lists.sellers)
        } else if let account {
            SellerMatch(account: account, names: lists.sellerNames)
        } else {
            .unknown
        }
        let isSale = screen.offersSale || signs.contains(.noPrescription) || signs.contains(.chatOrder)
        // The model decides whether the screen offers medicines. Without it, a known medicine for sale,
        // or a warning sign beside medical words, is an offer.
        let isOffer = context?.isMedicineOffer ?? ((isSale && !medicines.isEmpty) || (!signs.isEmpty && screen.hasMedicineContext))
        let kind: Verdict.Kind = if seller == .impersonation {
            .impersonation
        } else if seller == .lookalike, isOffer || !medicines.isEmpty {
            .lookalike
        } else if isOffer, medicines.contains(where: { $0.supply == .prescription }) {
            .illegalSale
        } else if seller == .authorised {
            .authorisedSeller
        } else if isOffer {
            host == nil && account == nil ? .anonymousSeller : .unlistedSeller
        } else {
            .nothingFound
        }
        // An authorised pharmacy offering a prescription medicine is warned about, never blocked.
        let isIllegal = kind != .authorisedSeller && kind != .nothingFound
        let illegalSite = isIllegal && seller != .authorised ? host : nil
        return Verdict(kind: kind, host: host, account: account, illegalSite: illegalSite, medicines: medicines, signs: signs)
    }

    /// The longest name at each position wins, and each active ingredient counts once.
    private func medicines(on screen: ScreenText) -> [Medicine] {
        var found: [Medicine] = []
        var index = screen.words.startIndex
        while index < screen.words.endIndex {
            let longest = min(Self.longestName, screen.words.endIndex - index)
            let match = (1...longest).reversed().lazy.compactMap { length in
                medicine(named: screen.words[index..<index + length].joined(separator: " "), on: screen).map { (length, $0) }
            }.first
            if let (_, medicine) = match, !found.contains(where: { $0.ingredient == medicine.ingredient }) {
                found.append(medicine)
            }
            index += match?.0 ?? 1
        }
        return found
    }

    private func medicine(named name: String, on screen: ScreenText) -> Medicine? {
        if name.count >= 6, let supply = lists.ingredients[name] {
            return Medicine(ingredient: name, supply: supply)
        }
        // Many brands are everyday words: they count only beside a dose, a form or a medical word.
        guard name.count >= 4, screen.hasMedicineContext, let brand = lists.brands[name] else { return nil }
        return Medicine(ingredient: brand.ingredients, supply: brand.supply)
    }
}
