import Foundation
import FoundationModels

/// The illness a question is about, in the person's words and in the registries' English.
nonisolated struct UnderstoodIllness: Sendable {
    let name: String
    let english: String
    /// A broader category, to widen a search that finds nothing.
    let broaderEnglish: String
    let broaderItalian: String
}

/// A pharmacy question in the person's own words: whether it is one, which town, on foot or not.
nonisolated struct UnderstoodPharmacy: Sendable {
    let isPharmacy: Bool
    let town: String
    let isOnFoot: Bool
}

@Generable
nonisolated struct IllnessReading {
    @Guide(description: "Il nome della malattia o del disturbo, in italiano, come lo ha scritto la persona")
    var name: String
    @Guide(description: "Il termine medico inglese standard (MeSH) usato da ClinicalTrials.gov, per esempio multiple sclerosis, migraine disorders, cystic fibrosis")
    var english: String
    @Guide(description: "Una categoria medica più generale, in inglese, per allargare la ricerca")
    var broaderEnglish: String
    @Guide(description: "La stessa categoria più generale, in italiano semplice")
    var broaderItalian: String
}

@Generable
nonisolated struct PharmacyReading {
    @Guide(description: "true se la persona cerca una farmacia o un farmacista, altrimenti false")
    var isPharmacy: Bool
    @Guide(description: "Il comune o la città che la persona scrive, come lo scrive; vuoto se non ne scrive uno")
    var town: String
    @Guide(description: "true se la persona vuole andarci a piedi, altrimenti false")
    var isOnFoot: Bool
}

/// The on-device model, on iPhones with it turned on. It only reads a question or rephrases a note from the
/// knowledge base: the guards and the checks in `Assistant` decide what is shown. Nothing it reads leaves the iPhone.
nonisolated enum OnDeviceModel {
    static var isAvailable: Bool {
        if case .available = SystemLanguageModel.default.availability { return true }
        return false
    }

    /// Only the illness's name, never advice or a diagnosis: the registry search uses it, nothing else.
    static func understandIllness(_ question: String) async -> UnderstoodIllness? {
        guard isAvailable else { return nil }
        let session = LanguageModelSession(instructions: Contenuti.shared.ai.capisci)
        guard let reading = try? await session.respond(to: question, generating: IllnessReading.self).content else { return nil }
        return UnderstoodIllness(name: reading.name, english: reading.english, broaderEnglish: reading.broaderEnglish, broaderItalian: reading.broaderItalian)
    }

    /// Only whether it's a pharmacy question, the town written and whether on foot: never a medicine.
    static func understandPharmacy(_ question: String) async -> UnderstoodPharmacy? {
        guard isAvailable else { return nil }
        let session = LanguageModelSession(instructions: Contenuti.shared.farmacie.capisci)
        guard let reading = try? await session.respond(to: question, generating: PharmacyReading.self).content else { return nil }
        return UnderstoodPharmacy(
            isPharmacy: reading.isPharmacy,
            town: reading.town.trimmingCharacters(in: .whitespacesAndNewlines),
            isOnFoot: reading.isOnFoot
        )
    }

    /// The note in simpler words, from the note only.
    static func rephrase(question: String, note: String) async -> String? {
        guard isAvailable else { return nil }
        let session = LanguageModelSession(instructions: Contenuti.shared.ai.riformula)
        let answer = try? await session.respond(to: "NOTA: \(note)\n\nDOMANDA: \(question)").content
        return answer?.trimmingCharacters(in: .whitespacesAndNewlines)
    }
}
