import Foundation
import Observation

/// The trial map's search, shared by the map, the treatment's details and the assistant's See on Map.
@Observable
final class TrialMap {
    /// The illness as the person writes it, in Italian.
    var query = ""
    var onlyRecruiting = true
    private(set) var result: TrialResult?
    /// The illness the result is for.
    private(set) var illness: String?
    /// The English term the registries were asked for.
    private(set) var englishTerm: String?
    private(set) var isSearching = false
    private(set) var message: String?

    private let content: Contenuti

    init(content: Contenuti = .shared) {
        self.content = content
    }

    /// The person's words become the registries' English: a chosen suggestion's own term, then the on-device model,
    /// then the dictionary, then the words as written.
    func search(_ words: String? = nil, english known: String? = nil) {
        if let words { query = words }
        let illness = query.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !illness.isEmpty, !isSearching else { return }
        isSearching = true
        message = nil
        Task {
            var english = known ?? ""
            if english.isEmpty {
                english = await OnDeviceModel.understandIllness(content.ai.prefissoMalattia + illness)?.english ?? ""
            }
            if english.trimmingCharacters(in: .whitespaces).isEmpty, let entry = content.fromDictionary(illness) {
                english = entry.english
            }
            if english.trimmingCharacters(in: .whitespaces).isEmpty {
                english = ItalianText.illnessName(illness)
            }
            englishTerm = english
            let result = await TrialSearch.search(english, onlyRecruiting: onlyRecruiting, genericWords: content.mappa.paroleGeneriche)
            self.result = result
            self.illness = illness
            isSearching = false
            if result.failures == 2 {
                message = String(localized: "Can't reach the registries. Check your connection and try again.")
            } else if result.places.isEmpty {
                message = String(localized: "No open studies found for «\(illness)». Try a broader name, or ask your doctor.")
            }
        }
    }

    /// Searches again with the same illness, after a filter changes.
    func refresh() {
        guard let illness, !isSearching else { return }
        search(illness, english: englishTerm)
    }

    /// Whether the map already shows this illness.
    func shows(_ illness: String?) -> Bool {
        guard let illness else { return false }
        return ItalianText.normalize(illness) == ItalianText.normalize(self.illness ?? "")
    }
}
