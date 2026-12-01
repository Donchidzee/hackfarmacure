import Foundation

/// How a seller on screen relates to the Ministry of Health's list of authorised online sellers.
nonisolated enum SellerMatch: Equatable, Sendable {
    case authorised
    /// An authorised address hidden inside a longer one, like farmacia.it.offerte.com.
    case impersonation
    /// One or two letters, or the ending, away from an authorised address.
    case lookalike
    case unknown

    /// A page or an account named on screen instead of an address, like Farmacia Rossi or @farmaciarossi.
    init(account: String, names: Set<String>) {
        let compacted = account
            .folding(options: [.caseInsensitive, .diacriticInsensitive], locale: Locale(identifier: "it_IT"))
            .filter { $0.isLetter || $0.isNumber }
        self = names.contains(compacted) ? .authorised : .unknown
    }

    init(host: String, sellers: Set<String>) {
        if sellers.contains(host) || sellers.contains(where: { host.hasSuffix("." + $0) }) {
            self = .authorised
        } else if sellers.contains(where: { host.contains($0 + ".") || host.contains($0 + "-") }) {
            self = .impersonation
        } else if sellers.contains(where: { Self.resembles(host, $0) }) {
            self = .lookalike
        } else {
            self = .unknown
        }
    }

    private static func resembles(_ host: String, _ seller: String) -> Bool {
        let candidate = name(of: host), authorised = name(of: seller)
        guard authorised.count >= 6 else { return false }
        let allowed = authorised.count >= 10 ? 2 : 1
        return abs(candidate.count - authorised.count) <= allowed && distance(candidate, authorised) <= allowed
    }

    /// The part before the ending: farmacia-rossi for shop.farmacia-rossi.it.
    private static func name(of host: String) -> String {
        let parts = host.split(separator: ".")
        return parts.count >= 2 ? String(parts[parts.count - 2]) : host
    }

    /// The letters to change, add or remove to turn one name into the other.
    private static func distance(_ first: String, _ second: String) -> Int {
        let a = Array(first), b = Array(second)
        guard !a.isEmpty, !b.isEmpty else { return max(a.count, b.count) }
        var previous = Array(0...b.count)
        for i in 1...a.count {
            var current = [i] + Array(repeating: 0, count: b.count)
            for j in 1...b.count {
                current[j] = min(previous[j] + 1, current[j - 1] + 1, previous[j - 1] + (a[i - 1] == b[j - 1] ? 0 : 1))
            }
            previous = current
        }
        return previous[b.count]
    }
}
