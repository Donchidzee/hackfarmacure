import Foundation
import FoundationModels
import os

/// Asks Apple's on-device model what the screen shows: nothing it reads leaves the iPhone.
nonisolated enum ContextReader {
    /// The default guardrails refuse the very ads the protection looks for, so the model answers in plain text,
    /// which reading a screen's own text is allowed to produce.
    private static let model = SystemLanguageModel(guardrails: .permissiveContentTransformations)
    /// A screenful, not a whole page: less to read is a faster answer.
    private static let longestText = 1_000
    /// Two short lines: a longer answer only costs time.
    private static let longestAnswer = 40
    private static let instructions = """
        You classify the text of an iPhone screen, recognised from a screenshot and usually in Italian, \
        for a tool that protects people from illegal online pharmacies. Answer in exactly two lines:
        OFFER: yes if the screen sells, advertises or delivers medicines, drugs, pills, injections or therapies, \
        such as an online pharmacy or shop, a sponsored ad, a social media post or a chat offering them. \
        Otherwise no: news, articles, search results and health advice are no.
        SELLER: the website address shown, otherwise the page, profile or account that makes the offer, \
        exactly as written. Never the social network or the medicine. none if no seller is shown.
        """
    private static let log = Logger(subsystem: "com.lorenzomatrullo.FarmacoSicuro", category: "ContextReader")

    /// Whether Apple Intelligence is on and ready on this iPhone.
    static var isAvailable: Bool {
        model.isAvailable
    }

    /// Loads the model ahead of the first screen, so that one isn't slower than the rest.
    static func prewarm() {
        guard isAvailable else { return }
        LanguageModelSession(model: model, instructions: instructions).prewarm()
    }

    /// The context, or nil when the model takes longer than a person would wait: the keywords then read it alone.
    static func read(_ text: String, within limit: Duration) async -> ScreenContext? {
        await withTaskGroup(of: ScreenContext?.self) { group in
            group.addTask { await read(text) }
            group.addTask {
                try? await Task.sleep(for: limit)
                return nil
            }
            let first = await group.next() ?? nil
            group.cancelAll()
            return first
        }
    }

    /// The context of the screen, or nil when the model is unavailable or declines: the keywords then read it alone.
    static func read(_ text: String) async -> ScreenContext? {
        guard isAvailable else { return nil }
        let session = LanguageModelSession(model: model, instructions: instructions)
        do {
            let answer = try await session.respond(
                to: String(text.prefix(longestText)),
                options: GenerationOptions(samplingMode: .greedy, maximumResponseTokens: longestAnswer)
            ).content
            return context(from: answer)
        } catch {
            log.error("Screen context not read: \(error.localizedDescription, privacy: .public)")
            return nil
        }
    }

    /// Reads the two lines back, or nil when the model answered something else.
    private static func context(from answer: String) -> ScreenContext? {
        let lines = answer.split(whereSeparator: \.isNewline).map { $0.trimmingCharacters(in: .whitespaces) }
        func value(_ label: String) -> String? {
            lines.first { $0.uppercased().hasPrefix(label + ":") }
                .map { $0.dropFirst(label.count + 1).trimmingCharacters(in: .whitespaces.union(.punctuationCharacters)) }
        }
        guard let offer = value("OFFER") else { return nil }
        // Ads print the seller as «Name · Sponsorizzato»: only the name counts.
        let seller = value("SELLER")
            .flatMap { $0.split(whereSeparator: { "·•|".contains($0) }).first?.trimmingCharacters(in: .whitespaces) }
            .flatMap { ["", "none", "nessuno"].contains($0.lowercased()) ? nil : $0 }
        return ScreenContext(isMedicineOffer: offer.lowercased().hasPrefix("y") || offer.lowercased().hasPrefix("s"), seller: seller)
    }
}
