import SwiftUI

/// Asks before trusting a site that was flagged by mistake, wherever Mark as Safe appears.
struct MarkSafeConfirmation: ViewModifier {
    @Binding var alert: ProtectionAlert?
    let markSafe: (ProtectionAlert) -> Void

    private var isPresented: Binding<Bool> {
        Binding {
            alert != nil
        } set: { isShown in
            if !isShown { alert = nil }
        }
    }

    func body(content: Content) -> some View {
        content.confirmationDialog("Mark as Safe?", isPresented: isPresented, titleVisibility: .visible, presenting: alert) { alert in
            Button("Mark as Safe") {
                markSafe(alert)
            }
        } message: { alert in
            Text(alert.seller.map { "FarmaCure won't flag \($0) again." } ?? "This threat will leave your history.")
        }
    }
}

extension View {
    func markSafeConfirmation(for alert: Binding<ProtectionAlert?>, markSafe: @escaping (ProtectionAlert) -> Void) -> some View {
        modifier(MarkSafeConfirmation(alert: alert, markSafe: markSafe))
    }
}
