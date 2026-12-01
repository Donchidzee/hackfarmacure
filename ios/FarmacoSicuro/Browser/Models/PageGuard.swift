import Foundation
import Observation
import os
import UIKit
import WebKit

/// The page the person is visiting, read unseen the way on-screen awareness would: the recognizer reads it,
/// the on-device model understands it, and the Ministry's list judges the seller. Only an illegal seller shows.
@Observable
final class PageGuard {
    enum Phase: Equatable {
        case idle
        /// An illegal seller, saved and reported to AIFA.
        case warning(Verdict)
    }

    /// What the AI reads: a screenful.
    private static let longestText = 4_000
    /// How long the warning waits for the model before the keywords decide alone.
    private static let modelLimit = Duration.seconds(4)
    private static let log = Logger(subsystem: "com.lorenzomatrullo.FarmacoSicuro", category: "Browser")
    /// Moving between a site's pages doesn't save the same threat again within this time.
    private static let quietPeriod: TimeInterval = 600
    private static let searchAddress = "https://duckduckgo.com/?q="

    let page = WebPage()
    private(set) var phase = Phase.idle
    /// When each seller was saved during this browsing.
    private var savedSellers: [String: Date] = [:]

    init() {
        ContextReader.prewarm()
    }

    func open(_ address: String) {
        let trimmed = address.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !trimmed.isEmpty else { return }
        let url: URL? = if trimmed.contains(" ") || !trimmed.contains(".") {
            URL(string: Self.searchAddress + (trimmed.addingPercentEncoding(withAllowedCharacters: .urlQueryAllowed) ?? ""))
        } else if trimmed.contains("://") {
            URL(string: trimmed)
        } else {
            URL(string: "https://" + trimmed)
        }
        guard let url else { return }
        phase = .idle
        page.load(URLRequest(url: url))
    }

    /// Reads what's on screen once the page has loaded. Nothing it reads leaves the iPhone.
    func check() async {
        guard let host = page.url?.host(), !page.isLoading else { return }
        let screenshot = await self.screenshot()
        var text = ""
        if let screenshot {
            text = (try? await TextRecognizer.read(screenshot)) ?? ""
        }
        // A page the recognizer can't read, still loading or blank, is read from its text instead.
        if text.isEmpty {
            text = ((try? await page.callJavaScript("return document.body ? document.body.innerText : ''")) as? String) ?? ""
        }
        // The page's own address comes last: a seller named on the page or by the model comes first.
        let screen = "\(text.prefix(Self.longestText))\n\(host)"
        Self.log.info("Read \(host, privacy: .public): \(text.count) characters, screenshot \(screenshot == nil ? "missing" : "taken", privacy: .public)")
        let verdict = await RulesEngine.shared.check(screen) { await ContextReader.read($0, within: Self.modelLimit) }
        Self.log.info("Verdict: \(verdict.kind.rawValue, privacy: .public), seller \(verdict.seller ?? "none", privacy: .public)")
        guard page.url?.host() == host, ProtectionStatus(verdict)?.isWarning == true else { return }
        let evidence = screenshot.flatMap(UIImage.init(data:))?.jpegData(compressionQuality: 0.6)
        save(verdict, host: host, screenshot: evidence)
        phase = .warning(verdict)
    }

    /// What's on screen: the visible part of the page, not all of it.
    private func screenshot() async -> Data? {
        let viewport = (try? await page.callJavaScript("return [window.innerWidth, window.innerHeight]")) as? [Double]
        let region: WebPage.ExportedContentConfiguration.Region = if let viewport, viewport.count == 2 {
            .rect(CGRect(x: 0, y: 0, width: viewport[0], height: viewport[1]))
        } else {
            .contents
        }
        return try? await page.exported(as: .image(region: region))
    }

    func dismiss() {
        phase = .idle
    }

    /// Saves an illegal seller for the history and its AIFA report, once per visit.
    private func save(_ verdict: Verdict, host: String, screenshot: Data?) {
        let seller = verdict.seller ?? host
        if let saved = savedSellers[seller], Date.now.timeIntervalSince(saved) < Self.quietPeriod { return }
        // The test site and made-up .example sites never reach AIFA.
        let isMadeUp = host.hasSuffix(".trycloudflare.com") || host.hasSuffix(".example")
        ProtectionStore.save(SavedThreat(verdict: verdict, isMadeUp: isMadeUp, screenshot: screenshot))
        SiteBlocker.update()
        savedSellers[seller] = .now
    }
}
