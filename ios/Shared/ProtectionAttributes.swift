import ActivityKit
import Foundation

nonisolated struct ProtectionAttributes: ActivityAttributes {
    struct ContentState: Codable, Hashable, Sendable {
        var status: ProtectionStatus
        var title: String
        /// The site, page or account on screen, when there's a warning.
        var seller: String?
        var detail: String
    }
}
