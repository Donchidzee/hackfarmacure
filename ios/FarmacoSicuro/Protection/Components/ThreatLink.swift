import SwiftUI

/// A threat that opens its details, with Mark as Safe and Delete a swipe or a long press away.
struct ThreatLink: View {
    let alert: ProtectionAlert
    var showsTimeOnly = false
    let markSafe: () -> Void
    let delete: () -> Void

    var body: some View {
        NavigationLink(value: alert) {
            ThreatRow(alert: alert, showsTimeOnly: showsTimeOnly)
        }
        .swipeActions {
            Button("Delete", systemImage: "trash", role: .destructive, action: delete)
            Button("Mark as Safe", systemImage: "checkmark.shield", action: markSafe)
                .tint(.green)
        }
        .contextMenu {
            Button("Mark as Safe", systemImage: "checkmark.shield", action: markSafe)
            Button("Delete", systemImage: "trash", role: .destructive, action: delete)
        }
    }
}
