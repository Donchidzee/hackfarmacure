import Combine
import SwiftUI
import UIKit

/// Three tabs over one bottom dock: the assistant above the medicine the person is waiting for, the clinical trial map,
/// and the protection against illegal sellers.
struct AppView: View {
    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    @State private var tab = AppTab.treatment
    @State private var profile = CareProfile()
    @State private var journey = Journey()
    @State private var assistant = Assistant()
    @State private var trials = TrialMap()
    @State private var isJourneyShown = false
    /// The dock steps aside for the keyboard, so the field being typed in sits right above it.
    @State private var isKeyboardShown = false
    @State private var isWelcomeShown = !ProtectionStore.hasSeenWelcome

    var body: some View {
        ZStack {
            AssistantView(
                assistant: assistant,
                profile: profile,
                journey: journey,
                isSelected: tab == .treatment,
                showMap: showMap(for:),
                showProtection: { select(.protection) }
            )
            .tabContent(isSelected: tab == .treatment)

            TrialMapView(trials: trials, profile: profile, isSelected: tab == .trials)
                .tabContent(isSelected: tab == .trials)

            ProtectionView()
                .tabContent(isSelected: tab == .protection)
        }
        .safeAreaInset(edge: .bottom, spacing: 0) {
            if !isKeyboardShown {
                BottomDock(tab: $tab, journey: journey) {
                    isJourneyShown = true
                }
                .transition(.move(edge: .bottom).combined(with: .opacity))
            }
        }
        .sheet(isPresented: $isJourneyShown) {
            JourneyView(journey: journey, profile: profile, trials: trials) {
                select(.trials)
            }
        }
        .sheet(isPresented: $isWelcomeShown, onDismiss: { ProtectionStore.hasSeenWelcome = true }) {
            WelcomeView()
        }
        .onReceive(NotificationCenter.default.publisher(for: UIResponder.keyboardWillShowNotification)) { _ in
            withAnimation(reduceMotion ? nil : .smooth(duration: 0.25)) { isKeyboardShown = true }
        }
        .onReceive(NotificationCenter.default.publisher(for: UIResponder.keyboardWillHideNotification)) { _ in
            withAnimation(reduceMotion ? nil : .smooth(duration: 0.25)) { isKeyboardShown = false }
        }
    }

    private func select(_ tab: AppTab) {
        withAnimation(reduceMotion ? nil : .smooth(duration: 0.35)) {
            self.tab = tab
        }
    }

    /// The assistant's See on the Map: the map searches the illness, with the profile's English term when it's theirs.
    private func showMap(for illness: String) {
        let details = profile.details
        let isTheirs = ItalianText.normalize(illness) == ItalianText.normalize(details.illness ?? "")
        if !trials.shows(illness) {
            trials.search(illness, english: isTheirs ? details.englishIllness : nil)
        }
        select(.trials)
    }
}
