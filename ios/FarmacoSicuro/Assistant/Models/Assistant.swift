import Foundation
import Observation

/// The assistant, Claudia's «Chiedi a Tappa» in FarmaCure. Safety first: the guards answer before anything else
/// (an emergency gets 112; doses, diagnoses, eligibility and buying online get the doctor, the pharmacist or AIFA).
/// Then nearby pharmacies, the open trials in the public registry, or the knowledge base, always with its source.
/// The on-device model only rephrases a note, and its text is checked before it's shown.
@Observable
final class Assistant {
    private(set) var messages: [AssistantMessage] = []
    private(set) var isThinking = false
    let isModelAvailable = OnDeviceModel.isAvailable

    private let content: Contenuti
    /// A new conversation drops the answers still on their way.
    private var conversation = UUID()

    init(content: Contenuti = .shared) {
        self.content = content
    }

    func ask(_ text: String) {
        let question = text.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !question.isEmpty, !isThinking else { return }
        messages.append(AssistantMessage(isFromPerson: true, text: question))
        let route = QuestionRouter.route(question, in: content)

        if let safetyGuard = route.safetyGuard {
            messages.append(AssistantMessage(
                isFromPerson: false,
                text: safetyGuard.risposta,
                source: safetyGuard.fonte,
                action: AssistantMessage.Action(safetyGuard.azione),
                otherSources: safetyGuard.altreFonti ?? []
            ))
            return
        }
        switch route.category {
        case "farmacie":
            answer { await self.pharmacyAnswer(question, understood: nil) }
        case "ricerca":
            answer { await self.registryAnswer(question) }
        default:
            guard let entry = route.entry else {
                // In the person's own words, the on-device model may still recognise a pharmacy question.
                answer {
                    if let understood = await OnDeviceModel.understandPharmacy(question), understood.isPharmacy {
                        return await self.pharmacyAnswer(question, understood: understood)
                    }
                    return AssistantMessage(isFromPerson: false, text: self.content.nonSo)
                }
                return
            }
            answer { await self.knowledgeAnswer(question, entry: entry) }
        }
    }

    /// Use My Location: the system asks once, then the same question is answered with the location.
    func useLocation(for request: PharmacyRequest?) {
        guard !isThinking else { return }
        let texts = content.farmacie
        var request = request ?? PharmacyRequest()
        request.town = nil
        request.writtenPlace = nil
        messages.append(AssistantMessage(isFromPerson: true, text: texts.usaPosizione))
        answer {
            guard await LocationReader.shared.requestPermission(), let location = await LocationReader.shared.current() else {
                return AssistantMessage(isFromPerson: false, text: texts.posizioneNegata, source: texts.fonte)
            }
            return Pharmacies.answer(request, location: location, texts: texts)
        }
    }

    func startOver() {
        conversation = UUID()
        messages = []
        isThinking = false
    }

    private func answer(_ reply: @escaping () async -> AssistantMessage) {
        let conversation = conversation
        isThinking = true
        Task {
            let message = await reply()
            guard conversation == self.conversation else { return }
            isThinking = false
            messages.append(message)
        }
    }

    /// The note from the knowledge base, rephrased on the iPhone when the model is there and its text passes the checks.
    private func knowledgeAnswer(_ question: String, entry: Voce) async -> AssistantMessage {
        if let rephrased = await OnDeviceModel.rephrase(question: question, note: entry.risposta),
           Self.isAllowed(rephrased, note: entry.risposta, forbidden: content.vietate) {
            return AssistantMessage(isFromPerson: false, text: rephrased, source: entry.fonte, isRephrased: true, otherSources: entry.altreFonti ?? [])
        }
        return AssistantMessage(isFromPerson: false, text: entry.risposta, source: entry.fonte, otherSources: entry.altreFonti ?? [])
    }

    /// The town from the words, or from the model; the location only if the person already allowed it.
    private func pharmacyAnswer(_ question: String, understood: UnderstoodPharmacy?) async -> AssistantMessage {
        let texts = content.farmacie
        var request = Pharmacies.request(question, texts: texts)
        var understood = understood
        if request.town == nil, understood == nil {
            understood = await OnDeviceModel.understandPharmacy(question)
        }
        if let understood {
            if request.town == nil, !understood.town.isEmpty {
                request.town = PharmacyList.shared.town(named: understood.town, texts: texts)
                if request.town == nil { request.writtenPlace = understood.town }
            }
            request.isOnFoot = request.isOnFoot || understood.isOnFoot
        }
        let location = LocationReader.shared.isAllowed ? await LocationReader.shared.current() : nil
        return Pharmacies.answer(request, location: location, texts: texts)
    }

    /// «C'è una cura per…?»: the open studies in the public registry, the nearest centre to the region named, the doctor.
    private func registryAnswer(_ question: String) async -> AssistantMessage {
        let texts = content.ricerca
        var understood = await OnDeviceModel.understandIllness(question)
        if understood?.english.trimmingCharacters(in: .whitespaces).isEmpty ?? true, let known = content.fromDictionary(question) {
            understood = UnderstoodIllness(name: known.name, english: known.english, broaderEnglish: "", broaderItalian: "")
        }
        // Not in the dictionary: the name as written, since gene names and acronyms work as they are.
        if understood?.english.trimmingCharacters(in: .whitespaces).isEmpty ?? true, let written = Self.writtenName(question) {
            understood = UnderstoodIllness(name: written, english: written, broaderEnglish: "", broaderItalian: "")
        }
        guard let understood, !understood.english.trimmingCharacters(in: .whitespaces).isEmpty else {
            return AssistantMessage(isFromPerson: false, text: texts.nonCapito)
        }
        let region = ItalianRegion.find(in: ItalianText.normalize(question))
        do {
            var result = try await RegistrySearch.search(understood.english, field: "query.cond", from: region)
            if result.total == 0 {
                result = try await RegistrySearch.search(understood.english, field: "query.term", from: region)
            }
            var label = understood.name
            var lines: [String] = []
            if result.total == 0, !understood.broaderEnglish.trimmingCharacters(in: .whitespaces).isEmpty {
                let broader = try await RegistrySearch.search(understood.broaderEnglish, field: "query.cond", from: region)
                if broader.total > 0 {
                    lines.append(texts.nessuno.replacingOccurrences(of: "{condizione}", with: understood.name) + " "
                        + texts.allargo.replacingOccurrences(of: "{generale}", with: understood.broaderItalian))
                    result = broader
                    label = understood.broaderItalian
                }
            }
            if result.total == 0 {
                lines.append(texts.nessuno.replacingOccurrences(of: "{condizione}", with: label))
            } else if result.studiesInItaly > 0 {
                lines.append(texts.italia
                    .replacingOccurrences(of: "{n}", with: "\(result.studiesInItaly)")
                    .replacingOccurrences(of: "{condizione}", with: label))
            } else {
                let countries = result.countries.prefix(4).map { "\($0.name) (\($0.studies))" }.joined(separator: ", ")
                lines.append(texts.estero
                    .replacingOccurrences(of: "{condizione}", with: label)
                    .replacingOccurrences(of: "{paesi}", with: countries))
            }
            if let nearest = result.sites.first, let kilometres = nearest.kilometres, kilometres < 10 {
                lines.append(texts.vicinoZona.replacingOccurrences(of: "{luogo}", with: "\(nearest.city), \(nearest.country)"))
            } else if let nearest = result.sites.first, let kilometres = nearest.kilometres {
                lines.append(texts.vicino
                    .replacingOccurrences(of: "{luogo}", with: "\(nearest.city), \(nearest.country)")
                    .replacingOccurrences(of: "{km}", with: "\(kilometres)"))
            } else if region == nil, result.total > 0 {
                lines.append(texts.chiediRegione)
            }
            lines.append(texts.chiusura)
            var message = AssistantMessage(isFromPerson: false, text: lines.joined(separator: "\n\n"), source: texts.fonte)
            message.sites = Array(result.sites.prefix(3))
            message.searchedIllness = understood.name
            message.note = texts.privacy
            return message
        } catch {
            return AssistantMessage(isFromPerson: false, text: texts.errore)
        }
    }

    /// «C'è una cura per CFTR? Vivo in Puglia» → «CFTR»: the words after «per», «su» or «contro», up to the
    /// punctuation or «vivo/abito in».
    static func writtenName(_ question: String) -> String? {
        guard let range = question.range(of: #"(?i)\b(per|contro|sulla|sullo|sul|su)\s+(.+)$"#, options: .regularExpression) else { return nil }
        var rest = String(question[range]).replacingOccurrences(of: #"(?i)^(per|contro|sulla|sullo|sul|su)\s+"#, with: "", options: .regularExpression)
        if let end = rest.range(of: #"(?i)[?.!,;]|\b(vivo|abito|sono)\b"#, options: .regularExpression) {
            rest = String(rest[..<end.lowerBound])
        }
        let name = ItalianText.illnessName(rest).trimmingCharacters(in: .whitespaces)
        return name.count >= 2 ? name : nil
    }

    /// The model's text is shown only if it's short, has no forbidden phrase (advice, eligibility, doses, prices)
    /// and every number in it is already in the note: no invented figures.
    static func isAllowed(_ text: String, note: String, forbidden: String) -> Bool {
        let normalized = ItalianText.normalize(text)
        guard !normalized.isEmpty, text.count <= 500, normalized.range(of: forbidden, options: .regularExpression) == nil else { return false }
        let normalizedNote = ItalianText.normalize(note)
        guard let numbers = try? NSRegularExpression(pattern: "[0-9]+") else { return false }
        for match in numbers.matches(in: normalized, range: NSRange(normalized.startIndex..., in: normalized)) {
            guard let range = Range(match.range, in: normalized), normalizedNote.contains(normalized[range]) else { return false }
        }
        return true
    }
}
