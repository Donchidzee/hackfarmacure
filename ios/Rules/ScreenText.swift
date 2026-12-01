import Foundation

/// What the screen shows, folded for matching: lower case, no accents, words only.
nonisolated struct ScreenText: Sendable {
    private static let saleWords = [
        "acquista", "compra", "carrello", "ordina", "spedizione", "consegna",
        "prezzo", "offerta", "sconto", "paga", "in vendita",
    ]
    private static let medicineWords = [
        "compresse", "capsule", "penna", "fiale", "sciroppo", "bustine", "pillole",
        "farmaco", "medicinale", "ricetta", "confezione", "iniezion", "dimagr",
    ]
    /// Real endings, plus .example and .test, reserved for made-up sites, so demos never name a real one.
    private static let domainEndings: Set<String> = [
        "it", "com", "eu", "net", "org", "shop", "store", "online", "info", "biz", "example", "test",
    ]

    let words: [String]
    /// The first site address on screen, without www.
    let host: String?

    private let folded: String
    private let hasPrice: Bool
    private let hasDose: Bool

    init(_ text: String) {
        let lowered = text.folding(options: [.caseInsensitive, .diacriticInsensitive], locale: Locale(identifier: "it_IT"))
        words = lowered.split { !$0.isLetter && !$0.isNumber }.map(String.init)
        folded = words.joined(separator: " ")
        host = Self.firstHost(in: lowered)
        hasPrice = lowered.contains("€")
        hasDose = lowered.contains(#/\d+([,.]\d+)?\s?(mg|mcg|ml|ui)\b/#)
    }

    func contains(_ phrase: String) -> Bool {
        folded.contains(phrase)
    }

    var offersSale: Bool {
        hasPrice || Self.saleWords.contains(where: contains)
    }

    /// A dose, a form or a medical word.
    var hasMedicineContext: Bool {
        hasDose || Self.medicineWords.contains(where: contains)
    }

    private static func firstHost(in text: String) -> String? {
        let address = #/(?:https?://)?(?:www\.)?((?:[a-z0-9-]+\.)+([a-z]{2,7}))(?![a-z0-9-])/#
        return text.matches(of: address)
            .first { domainEndings.contains(String($0.output.2)) }
            .map { String($0.output.1) }
    }
}
