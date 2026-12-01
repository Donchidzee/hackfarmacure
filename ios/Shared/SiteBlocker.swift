import FamilyControls
import Foundation
import ManagedSettings
import os

/// Blocks illegal sites in any browser: the content filter shows a block page with a button to the Ministry's list,
/// and Screen Time's restricted page takes over when the filter isn't running.
nonisolated enum SiteBlocker {
    private static let log = Logger(subsystem: "com.lorenzomatrullo.FarmacoSicuro", category: "SiteBlocker")

    /// Its own store, so FarmaCure never touches restrictions set anywhere else.
    private static var store: ManagedSettingsStore {
        ManagedSettingsStore(named: ManagedSettingsStore.Name("illegalSites"))
    }

    /// Whether the person let FarmaCure use Screen Time.
    static var isAllowed: Bool {
        AuthorizationCenter.shared.authorizationStatus == .approved
    }

    /// Asks once for Screen Time, for this iPhone's own user.
    static func requestPermission() async {
        do {
            try await AuthorizationCenter.shared.requestAuthorization(for: .individual)
        } catch {
            log.error("Screen Time not allowed: \(error.localizedDescription, privacy: .public)")
        }
    }

    /// Blocks every illegal site in the history. Taking a threat off the history unblocks its site.
    static func update() {
        let sites = Set(ProtectionStore.threats(\.illegalSite))
        SiteList.illegal.write(sites)
        // Screen Time's page would show before the filter's, hiding its button.
        let screenTimeSites = ProtectionStore.isContentFilterOn ? [] : sites
        store.webContent.blockedByFilter = screenTimeSites.isEmpty ? nil : .specific(Set(screenTimeSites.map(WebDomain.init(domain:))))
        log.info("Blocking \(sites.count) sites, Screen Time \(isAllowed ? "allowed" : "not allowed", privacy: .public)")
    }
}
