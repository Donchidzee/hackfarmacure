import SwiftUI

extension ProtectionStatus {
    var tint: Color {
        switch self {
        case .watching: .secondary
        case .authorised: .green
        case .illegal: .red
        }
    }
}
