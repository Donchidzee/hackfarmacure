import SwiftUI

/// The bottom of the app. On the treatment tab, the medicine the person is waiting for sits above the tabs on one card,
/// like a fitness summary; on the other tabs, only the tabs stay, floating in glass, in the same place.
struct BottomDock: View {
    @Binding var tab: AppTab
    let journey: Journey
    let showJourney: () -> Void

    private var showsSummary: Bool {
        tab == .treatment
    }

    var body: some View {
        VStack(spacing: 0) {
            if showsSummary {
                JourneySummary(journey: journey, showDetails: showJourney)
                    .padding(.horizontal, 20)
                    .padding(.top, 22)
                    .padding(.bottom, 14)
                    .transition(.move(edge: .bottom).combined(with: .opacity))
            }
            AppTabBar(selection: $tab)
                .padding(10)
        }
        .background {
            if showsSummary {
                RoundedRectangle(cornerRadius: 40, style: .continuous)
                    .fill(Color(uiColor: .secondarySystemGroupedBackground))
                    .shadow(color: .black.opacity(0.1), radius: 24, y: 6)
                    .transition(.opacity)
            }
        }
        .padding(.horizontal, 10)
    }
}
