import Foundation
import SwiftData

/// A threat the screen reader flagged, saved in the app group so the app lists it and reports it to AIFA.
@Model
nonisolated final class SavedThreat {
    var id = UUID()
    var date = Date.now
    /// The verdict's kind by name.
    var kind = ""
    var seller: String?
    /// The address of a site that isn't on the list, blocked while the threat stays in the history.
    var illegalSite: String?
    /// The active ingredients on screen, never trade names.
    var medicines: [String] = []
    /// The warning signs by name.
    var signs: [String] = []
    var isReported = false
    /// The number AIFA's reporting desk gave the report, and when it was sent.
    var reportNumber: String?
    var reportedAt: Date?
    /// A sample or a Test Alert: no real site, so its report never reaches AIFA.
    var isMadeUp = false
    /// What was on screen, attached to the AIFA report.
    @Attribute(.externalStorage) var screenshot: Data?

    init(kind: String, seller: String?, illegalSite: String?, medicines: [String], signs: [String], isMadeUp: Bool, screenshot: Data?) {
        self.kind = kind
        self.seller = seller
        self.illegalSite = illegalSite
        self.medicines = medicines
        self.signs = signs
        self.isMadeUp = isMadeUp
        self.screenshot = screenshot
    }
}
