import Foundation
import SwiftData

/// The one saved settings row, shared by the app and the screen reader.
@Model
nonisolated final class ProtectionSettings {
    var isActive = false
    /// FarmaCure's own screens show threats, so the screen reader pauses while the app is open.
    /// The app renews it while it's on screen, so a crash or a stop from Xcode can't pause it for good.
    var appOpenUntil = Date.distantPast
    /// While the content filter runs, it blocks with its own page, and Screen Time steps aside.
    var isContentFilterOn = false
    /// Every threat flagged so far: clearing the history doesn't reset it.
    var threatsFlagged = 0
    var hasSeenWelcome = false
    /// Who sends reports to AIFA, as plain fields with defaults, so stores saved before them migrate on their own.
    var reporterName = ""
    var reporterEmail = ""
    var reporterPhone = ""
    var reporterAddress = ""

    init() {}

    var reporter: Reporter {
        get {
            Reporter(name: reporterName, email: reporterEmail, phone: reporterPhone, address: reporterAddress)
        }
        set {
            reporterName = newValue.name
            reporterEmail = newValue.email
            reporterPhone = newValue.phone
            reporterAddress = newValue.address
        }
    }

    /// The saved row, created the first time it's needed.
    static func current(in context: ModelContext) throws -> ProtectionSettings {
        if let saved = try context.fetch(FetchDescriptor<ProtectionSettings>()).first {
            return saved
        }
        let settings = ProtectionSettings()
        context.insert(settings)
        return settings
    }
}
