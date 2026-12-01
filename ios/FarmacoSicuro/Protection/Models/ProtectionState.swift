import SwiftUI

/// What the main screen says.
enum ProtectionState {
    case off
    case on

    var title: String {
        switch self {
        case .off: "Not Protected"
        case .on: "Protected"
        }
    }

    var detail: String {
        switch self {
        case .off: "Turn on protection to check shops and ads in any app before you buy."
        case .on: "Checking shops and ads as you browse. You're warned only if a seller isn't on the Ministry of Health's list."
        }
    }

    var tint: Color {
        switch self {
        case .off: .secondary
        case .on: .accentColor
        }
    }
}
