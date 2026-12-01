import ActivityKit
import Foundation
import Observation

/// The protection as the app shows it: whether the screen reader is on, what it found, and what it needs.
@Observable
final class Protection {
    /// How many threats the home screen lists before Show All.
    private static let recentCount = 3

    private(set) var isActive = ProtectionStore.isActive
    /// Every threat the screen reader saved, newest first.
    private(set) var alerts = ProtectionStore.threats(ProtectionAlert.init)
    private(set) var threatsFlagged = ProtectionStore.threatsFlagged
    /// Reports on their way to AIFA, so none is sent twice.
    private var sendingIDs: Set<UUID> = []
    /// The warning shows in the Dynamic Island, so Live Activities must be on.
    private(set) var liveActivitiesAllowed = ActivityAuthorizationInfo().areActivitiesEnabled
    /// Blocking illegal sites needs Screen Time.
    private(set) var screenTimeAllowed = SiteBlocker.isAllowed

    var state: ProtectionState {
        isActive ? .on : .off
    }

    /// How much of what the protection needs is in place, from 0 to 1: empty while it's off.
    var readiness: Double {
        guard isActive else { return 0 }
        let met = ProtectionRequirement.allCases.filter(isMet)
        return Double(met.count) / Double(ProtectionRequirement.allCases.count)
    }

    var reportsSent: Int {
        alerts.count { $0.reportNumber != nil }
    }

    var recentAlerts: [ProtectionAlert] {
        Array(alerts.prefix(Self.recentCount))
    }

    var alertsToday: Int {
        alerts.count { Calendar.current.isDateInToday($0.date) }
    }

    func isMet(_ requirement: ProtectionRequirement) -> Bool {
        switch requirement {
        case .screen: isActive
        case .liveActivities: liveActivitiesAllowed
        case .screenTime: screenTimeAllowed
        }
    }

    /// Follows the screen reader for as long as the view is shown.
    func follow() async {
        // The content filter skips the Ministry's sellers: it reads them from the app group, not from the app.
        SiteList.authorised.write(RulesEngine.shared.lists.sellers)
        refresh()
        await sendReports()
        for await _ in ProtectionStore.changes() {
            refresh()
            await sendReports()
        }
    }

    func checkPermissions() {
        liveActivitiesAllowed = ActivityAuthorizationInfo().areActivitiesEnabled
        screenTimeAllowed = SiteBlocker.isAllowed
    }

    /// Asks for Screen Time and starts the quiet shield in the Dynamic Island, before the system asks to share the screen.
    func prepareToStart() async {
        if !SiteBlocker.isAllowed { await SiteBlocker.requestPermission() }
        if SiteBlocker.isAllowed { await ContentFilter.enable() }
        await ProtectionActivity.start()
        checkPermissions()
    }

    /// Brings the shield back to the Dynamic Island when protection is on but its Live Activity isn't running.
    func resumeShield() async {
        guard isActive else { return }
        await ProtectionActivity.start()
    }

    /// Takes a threat off the history, which unblocks its site.
    func delete(_ alert: ProtectionAlert) {
        ProtectionStore.delete(alert.id)
        SiteBlocker.update()
        refresh()
    }

    /// Takes a threat flagged by mistake off the history.
    func markSafe(_ alert: ProtectionAlert) {
        delete(alert)
    }

    /// The alert as the history has it now: a detail screen keeps the one it opened with.
    func current(_ alert: ProtectionAlert) -> ProtectionAlert {
        alerts.first { $0.id == alert.id } ?? alert
    }

    /// Sends every new threat to AIFA on its own, filled in like the official form.
    private func sendReports() async {
        let reporter = ProtectionStore.reporter
        for alert in alerts where alert.reportNumber == nil && !sendingIDs.contains(alert.id) {
            sendingIDs.insert(alert.id)
            let number = await AIFASubmission.send(AIFAReport(alert: alert, reporter: reporter))
            ProtectionStore.markReported(alert.id, number: number)
            sendingIDs.remove(alert.id)
        }
    }

    func clearAlerts() {
        ProtectionStore.deleteAllThreats()
        SiteBlocker.update()
        refresh()
    }

    /// Also reapplies the blocks: the screen reader may not be allowed to, the app always is.
    private func refresh() {
        SiteBlocker.update()
        isActive = ProtectionStore.isActive
        threatsFlagged = ProtectionStore.threatsFlagged
        alerts = ProtectionStore.threats(ProtectionAlert.init)
    }
}
