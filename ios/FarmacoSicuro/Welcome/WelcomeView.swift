import SwiftUI

/// What FarmaCure does, on first launch and from Protezione.
struct WelcomeView: View {
    @Environment(\.dismiss) private var dismiss

    @ScaledMetric(relativeTo: .largeTitle) private var symbolSize = 64

    var body: some View {
        ScrollView {
            content
                .padding(.horizontal, 32)
        }
        .scrollBounceBehavior(.basedOnSize)
        .safeAreaBar(edge: .bottom) {
            PrimaryButton(title: "Continue") {
                dismiss()
            }
            .padding(.horizontal, 32)
            .padding(.bottom, 16)
        }
    }

    private var content: some View {
        VStack(spacing: 32) {
            VStack(spacing: 12) {
                Image(systemName: "shield.lefthalf.filled")
                    .font(.system(size: symbolSize))
                    .foregroundStyle(.tint)
                    .accessibilityHidden(true)
                Text("FarmaCure")
                    .font(.largeTitle.bold())
                Text("Follows the medicine you're waiting for, and warns you before you buy from an illegal seller.")
                    .font(.title3)
                    .foregroundStyle(.secondary)
                    .multilineTextAlignment(.center)
            }
            .padding(.top, 36)

            VStack(alignment: .leading, spacing: 28) {
                WelcomeRow(
                    symbolName: "pills",
                    title: "Follows Your Treatment",
                    detail: "Shows where a new medicine is on its way to you, from the studies to your doctor."
                )
                WelcomeRow(
                    symbolName: "map",
                    title: "Finds Clinical Trials",
                    detail: "Shows where your illness is studied, from the official European and US registries."
                )
                WelcomeRow(
                    symbolName: "bubble.left.and.text.bubble.right",
                    title: "Answers From Official Sources",
                    detail: "Ask anything about a new treatment. Your doctor always has the last word."
                )
                WelcomeRow(
                    symbolName: "checkmark.shield",
                    title: "Stops Illegal Sites",
                    detail: "If a seller isn't on the Ministry of Health's list, you're warned and the site is blocked, in any browser."
                )
            }
        }
        .padding(.bottom, 24)
    }
}

#Preview {
    WelcomeView()
}
