import Foundation

/// Where a question goes, with the same algorithm as Claudia's Node tests and Android app: the first safety guard
/// that matches wins; then nearby pharmacies; then the public trial registry; then the knowledge base entry with
/// the most keywords in the question, ties to the first; otherwise «I don't know».
nonisolated enum QuestionRouter {
    nonisolated struct Route: Sendable {
        /// The guard's or the entry's id, or "farmacie", "ricerca" or "nonSo".
        let category: String
        let safetyGuard: Guardia?
        let entry: Voce?
    }

    static func route(_ question: String, in content: Contenuti) -> Route {
        let normalized = ItalianText.normalize(question)
        for safetyGuard in content.guardie where normalized.range(of: safetyGuard.schema, options: .regularExpression) != nil {
            return Route(category: safetyGuard.id, safetyGuard: safetyGuard, entry: nil)
        }
        if normalized.range(of: content.farmacie.schema, options: .regularExpression) != nil {
            return Route(category: "farmacie", safetyGuard: nil, entry: nil)
        }
        if normalized.range(of: content.ricerca.schema, options: .regularExpression) != nil {
            return Route(category: "ricerca", safetyGuard: nil, entry: nil)
        }
        var best: Voce?
        var bestScore = 0
        for entry in content.conoscenza {
            let score = entry.parole.filter { normalized.contains(ItalianText.normalize($0)) }.count
            if score > bestScore {
                best = entry
                bestScore = score
            }
        }
        if let best {
            return Route(category: best.id, safetyGuard: nil, entry: best)
        }
        return Route(category: "nonSo", safetyGuard: nil, entry: nil)
    }

    /// The shared test questions that take the wrong route, empty when they all pass.
    static func failures(in content: Contenuti) -> [String] {
        content.prove.compactMap { test in
            let category = route(test.domanda, in: content).category
            return category == test.atteso ? nil : "«\(test.domanda)»: expected \(test.atteso), got \(category)"
        }
    }
}
