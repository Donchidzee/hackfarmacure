import Foundation

/// A list of sites as a plain file in the app group: the content filter reads it, and can't open the store.
nonisolated struct SiteList: Sendable {
    /// The sites FarmaCure found illegal, blocked on every visit.
    static let illegal = SiteList(fileName: "illegal-sites.json")
    /// The Ministry of Health's authorised sellers, which the filter never reads or blocks.
    static let authorised = SiteList(fileName: "authorised-sites.json")

    let fileName: String

    private var url: URL? {
        FileManager.default.containerURL(forSecurityApplicationGroupIdentifier: ProtectionStore.appGroup)?
            .appending(path: fileName)
    }

    func write(_ sites: Set<String>) {
        guard let url, let data = try? JSONEncoder().encode(sites.sorted()) else { return }
        try? data.write(to: url, options: .atomic)
    }

    func read() -> Set<String> {
        guard let url, let data = try? Data(contentsOf: url) else { return [] }
        return Set((try? JSONDecoder().decode([String].self, from: data)) ?? [])
    }

    /// A site and every address under it, like shop.example.com for example.com.
    static func contains(_ host: String, in sites: Set<String>) -> Bool {
        let host = host.lowercased().replacing(/^www\./, with: "")
        return sites.contains(host) || sites.contains { host.hasSuffix("." + $0) }
    }
}
