import Foundation

/// What the protection decided: a seller on the Ministry of Health's list is OK, any other is illegal.
nonisolated enum ProtectionStatus: String, Codable, Hashable, Sendable {
    /// Nothing to warn about: the protection checks quietly.
    case watching
    case authorised
    case illegal

    var title: String {
        switch self {
        case .watching: "Protection On"
        case .authorised: "Authorized Seller"
        case .illegal: "Illegal Seller"
        }
    }

    /// One word, for labels.
    var shortTitle: String {
        switch self {
        case .watching: "On"
        case .authorised: "OK"
        case .illegal: "Illegal"
        }
    }

    var symbolName: String {
        switch self {
        case .watching: "shield.lefthalf.filled"
        case .authorised: "checkmark.seal.fill"
        case .illegal: "exclamationmark.triangle.fill"
        }
    }

    var isWarning: Bool {
        self == .illegal
    }
}
