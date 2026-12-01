import SwiftUI

/// The one main action of a screen: full width, prominent glass.
struct PrimaryButton: View {
    let title: LocalizedStringKey
    var hint: LocalizedStringKey?
    let action: () -> Void

    var body: some View {
        Button(action: action) {
            Text(title)
                .frame(maxWidth: .infinity)
        }
        .buttonStyle(.glassProminent)
        .controlSize(.large)
        .accessibilityHint(hint ?? "")
    }
}
