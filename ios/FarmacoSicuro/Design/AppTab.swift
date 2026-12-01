import SwiftUI

/// The app's three tabs, switched from the bottom of the screen.
enum AppTab: CaseIterable, Identifiable {
    /// The assistant, above the medicine the person is waiting for.
    case treatment
    case trials
    case protection

    var id: Self { self }

    var title: LocalizedStringKey {
        switch self {
        case .treatment: "Your Treatment"
        case .trials: "Clinical Trials"
        case .protection: "Protection"
        }
    }

    var symbolName: String {
        switch self {
        case .treatment: "pills.fill"
        case .trials: "map.fill"
        case .protection: "shield.lefthalf.filled"
        }
    }
}

extension View {
    /// Keeps a tab alive while another one shows, so a conversation, a map or a list keeps its place.
    func tabContent(isSelected: Bool) -> some View {
        opacity(isSelected ? 1 : 0)
            .allowsHitTesting(isSelected)
            .accessibilityHidden(!isSelected)
    }
}
