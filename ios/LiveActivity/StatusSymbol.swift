import SwiftUI

/// The status icon in its colour, animating when the status changes.
struct StatusSymbol: View {
    let status: ProtectionStatus

    var body: some View {
        Image(systemName: status.symbolName)
            .foregroundStyle(status.tint)
            .contentTransition(.symbolEffect(.replace))
            .accessibilityLabel(status.title)
    }
}
