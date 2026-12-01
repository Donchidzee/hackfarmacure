import Foundation

/// Who sends reports to AIFA, remembered for the next report.
nonisolated struct Reporter: Hashable, Sendable {
    var name = ""
    var email = ""
    var phone = ""
    var address = ""

    /// AIFA needs at least a name and an email address to reply.
    var isComplete: Bool {
        !name.trimmingCharacters(in: .whitespaces).isEmpty && email.contains("@")
    }
}
