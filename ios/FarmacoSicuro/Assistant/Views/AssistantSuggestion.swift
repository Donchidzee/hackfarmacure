import SwiftUI

/// A question the assistant suggests: a short label, and the question it asks in Italian, the knowledge base's language.
struct AssistantSuggestion: Identifiable {
    let id: String
    let title: LocalizedStringKey
    let symbolName: String
    let question: String

    /// The four around the orb come first.
    static let all = [
        AssistantSuggestion(id: "trials", title: "Clinical Trials", symbolName: "testtube.2", question: "Che cos'è uno studio clinico?"),
        AssistantSuggestion(id: "wait", title: "Waiting Times", symbolName: "hourglass", question: "Perché ci vuole così tanto?"),
        AssistantSuggestion(id: "online", title: "Buying Online", symbolName: "cart", question: "Posso comprarla online?"),
        AssistantSuggestion(id: "pharmacy", title: "Nearby Pharmacy", symbolName: "cross.case", question: "Dov'è la farmacia più vicina?"),
        AssistantSuggestion(id: "join", title: "Joining a Trial", symbolName: "person.badge.plus", question: "Posso partecipare a uno studio?"),
    ]
}
