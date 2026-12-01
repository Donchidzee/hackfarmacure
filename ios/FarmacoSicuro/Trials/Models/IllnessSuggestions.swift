import Foundation

/// An illness name suggested while typing, with the registries' English term, so a chosen one is searched exactly.
nonisolated struct IllnessSuggestion: Identifiable, Hashable, Sendable {
    let name: String
    let english: String
    /// The synonym that matched, when it isn't the main name.
    let synonym: String?

    var id: String { name }
}

/// The names suggested while typing, like the EMA's trial map: Tappa's dictionary and Orphanet's nomenclature of rare
/// diseases, the same algorithm as Claudia's Node tests and Android app.
nonisolated final class IllnessSuggestions: Sendable {
    private nonisolated struct Entry: Sendable {
        let name: String
        let english: String
        let names: [(text: String, normalized: String, words: [String])]
    }

    static let shared = IllnessSuggestions()

    private let entries: [Entry]
    /// The first entries are the dictionary's, which come first among equal matches.
    private let dictionaryCount = Contenuti.shared.dizionario.count

    private init() {
        guard let url = Bundle.main.url(forResource: "suggerimenti", withExtension: "json"),
              let data = try? Data(contentsOf: url),
              let json = try? JSONSerialization.jsonObject(with: data) as? [String: Any]
        else {
            entries = []
            return
        }
        entries = (json["voci"] as? [[Any]] ?? []).compactMap { entry in
            guard entry.count == 3, let name = entry[0] as? String, let english = entry[1] as? String else { return nil }
            let names = [name] + (entry[2] as? [String] ?? [])
            return Entry(name: name, english: english, names: names.map { text in
                let normalized = ItalianText.normalize(text)
                return (text, normalized, normalized.split(separator: " ").map(String.init))
            })
        }
    }

    func suggestions(for written: String, limit: Int = 6) -> [IllnessSuggestion] {
        let query = ItalianText.normalize(written)
        guard query.count >= 2 else { return [] }
        let pieces = query.split(separator: " ").map(String.init)
        var found: [(suggestion: IllnessSuggestion, prefix: Int, source: Int, length: Int)] = []
        for (position, entry) in entries.enumerated() {
            for name in entry.names where pieces.allSatisfy({ piece in name.words.contains { $0.hasPrefix(piece) } }) {
                found.append((
                    IllnessSuggestion(name: entry.name, english: entry.english, synonym: name.text == entry.name ? nil : name.text),
                    name.normalized.hasPrefix(query) ? 0 : 1,
                    position < dictionaryCount ? 0 : 1,
                    name.normalized.count
                ))
                break
            }
        }
        found.sort { ($0.prefix, $0.source, $0.length) < ($1.prefix, $1.source, $1.length) }
        return found.prefix(limit).map(\.suggestion)
    }
}
