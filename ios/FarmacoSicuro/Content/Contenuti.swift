import Foundation

// Tappa's shared content, the same `contenuti.json` that Claudia's Android app and its Node tests read: the sample
// medicine, the assistant's safety guards and knowledge base, and the registries' wording. Its keys are Italian
// because the file is shared. The app speaks Italian only where Italian is the point: the assistant's answers,
// which come from Italian sources, and the messages a person sends to an Italian doctor.

nonisolated struct Fonte: Decodable, Hashable, Sendable {
    let nome: String
    let url: String
}

nonisolated struct Riferimento: Decodable, Sendable {
    /// Italy's median wait, in days, from the European approval to the health service paying for a medicine.
    let giorni: Int
    let fonte: Fonte
}

/// The sample medicine: a made-up active ingredient with test dates.
nonisolated struct Esempio: Decodable, Sendable {
    let principioAttivo: String
    let okEuropeo: String
    let passo: Int
}

nonisolated struct Intanto: Decodable, Sendable {
    /// Three questions to bring to the doctor, in Italian.
    let domande: [String]
}

/// A safety guard: a regular expression on normalised text, and the answer that wins over everything else.
nonisolated struct Guardia: Decodable, Sendable {
    let id: String
    let schema: String
    let risposta: String
    let azione: String?
    let fonte: Fonte?
    let altreFonti: [Fonte]?
}

/// A knowledge base entry: its keywords, the answer and its source.
nonisolated struct Voce: Decodable, Sendable {
    let id: String
    let parole: [String]
    let risposta: String
    let fonte: Fonte?
    let altreFonti: [Fonte]?
}

/// «C'è una cura per…?»: the open trials in the public registry.
nonisolated struct Ricerca: Decodable, Sendable {
    let schema, nessuno, allargo, italia, estero, vicino, vicinoZona, chiediRegione, chiusura, privacy, nonCapito, errore: String
    let fonte: Fonte
}

/// «Dov'è la farmacia più vicina?»: the answers and limits of the pharmacy search.
nonisolated struct FarmacieTesti: Decodable, Sendable {
    let schema, aPiediSchema: String
    let preposizioni, nonComuni: [String]
    let aPiediKm, raggioKm: Double
    let quante: Int
    let vicine, vicineAPiedi, lontaneAPiedi, comune, comuneVicine, tempo, chiediLuogo, luogoNonTrovato, posizioneNegata,
        nessunaVicina, chiusura, privacy, usaPosizione, capisci: String
    let fonte: Fonte
}

/// The trial map's data: the words too generic to search alone, the registries' names and the doctor's message.
nonisolated struct MappaTesti: Decodable, Sendable {
    let messaggioMedico: String
    let paroleGeneriche: [String]
    let registri: [String: String]
    let fonti: [Fonte]
}

nonisolated struct DoveSiStudiaTesti: Decodable, Sendable {
    /// The countries counted as Europe, by their English names.
    let europa: [String]
}

/// The on-device model's instructions, shared with Android so both models get the same rules.
nonisolated struct IstruzioniAI: Decodable, Sendable {
    let capisci, riformula, prefissoMalattia: String
}

/// Which hospital wards usually look after an illness, by keyword, from the most specific rule to the most general.
nonisolated struct RegolaSpecialita: Decodable, Sendable {
    let parole: [String]
    let codici: [String]
}

nonisolated struct ConFonte: Decodable, Sendable {
    let fonte: Fonte
}

nonisolated struct ConFonti: Decodable, Sendable {
    let fonti: [Fonte]
}

/// A test question and the route it must take, shared with Node and Kotlin.
nonisolated struct Prova: Decodable, Sendable {
    let domanda: String
    let atteso: String
}

nonisolated struct Contenuti: Decodable, Sendable {
    let riferimento: Riferimento
    let esempio: Esempio
    let intanto: Intanto
    let guardie: [Guardia]
    let ricerca: Ricerca
    let farmacie: FarmacieTesti
    let mappa: MappaTesti
    let doveSiStudia: DoveSiStudiaTesti
    /// Italian illness names and the registries' English terms, for when the on-device model isn't there.
    let dizionario: [String: String]
    let ai: IstruzioniAI
    let specialita: [RegolaSpecialita]
    let dove: ConFonte
    let trattamenti: ConFonti
    /// What the on-device model must never say: advice, eligibility, doses, prices.
    let vietate: String
    let conoscenza: [Voce]
    let nonSo: String
    let prove: [Prova]

    static let shared: Contenuti = {
        guard let url = Bundle.main.url(forResource: "contenuti", withExtension: "json"),
              let data = try? Data(contentsOf: url),
              let content = try? JSONDecoder().decode(Contenuti.self, from: data)
        else { fatalError("contenuti.json is missing or invalid in \(Bundle.main.bundlePath)") }
        return content
    }()

    /// The longest known Italian illness name in the text, with its English term for the registries.
    func fromDictionary(_ text: String) -> (name: String, english: String)? {
        let normalized = ItalianText.normalize(text)
        let found = dizionario.keys.filter { normalized.range(of: "\\b\($0)\\b", options: .regularExpression) != nil }
        guard let key = found.max(by: { $0.count < $1.count }), let english = dizionario[key] else { return nil }
        return (key, english)
    }
}

nonisolated enum ItalianText {
    /// The same normalisation as Node and Kotlin: lowercase, no accents, anything outside a-z 0-9 % € becomes a space.
    static func normalize(_ text: String) -> String {
        text.folding(options: [.diacriticInsensitive, .caseInsensitive], locale: Locale(identifier: "it_IT"))
            .lowercased()
            .replacingOccurrences(of: "[^a-z0-9%€]+", with: " ", options: .regularExpression)
            .trimmingCharacters(in: .whitespaces)
    }

    /// «Ho una sclerosi multipla» → «sclerosi multipla»: only the illness's name, never the whole sentence.
    static func illnessName(_ phrase: String) -> String {
        var name = phrase.trimmingCharacters(in: .whitespacesAndNewlines.union(.punctuationCharacters))
        let prefixes = #"^(?i)(ciao|salve|allora|io|ho|ha|soffro di|soffre di|mi hanno (detto|diagnosticato)|gli hanno diagnosticato|le hanno diagnosticato|hanno diagnosticato|il medico (mi )?ha detto|vorrei sapere (della|del|di)|cerco (una cura per)?|una cura per|è|e|una|uno|un|la|il|lo|l'|di|della|del|mia|mio|sua|suo)\s+"#
        while let range = name.range(of: prefixes, options: .regularExpression) {
            name.removeSubrange(range)
        }
        if name.lowercased().hasPrefix("l'") { name.removeFirst(2) }
        return name.isEmpty ? phrase : name
    }
}
