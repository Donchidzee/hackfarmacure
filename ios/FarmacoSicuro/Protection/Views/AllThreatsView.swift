import SwiftUI

/// Every threat flagged so far, by day, with search.
struct AllThreatsView: View {
    let protection: Protection

    @State private var searchText = ""
    @State private var alertToMarkSafe: ProtectionAlert?
    @State private var isClearConfirmationShown = false

    var body: some View {
        let days = ThreatDay.days(from: protection.alerts.filter(matchesSearch))

        List {
            ForEach(days) { day in
                Section(day.title) {
                    ForEach(day.alerts) { alert in
                        ThreatLink(
                            alert: alert,
                            showsTimeOnly: true,
                            markSafe: { alertToMarkSafe = alert },
                            delete: { protection.delete(alert) }
                        )
                    }
                }
            }
        }
        .listStyle(.insetGrouped)
        .overlay {
            if protection.alerts.isEmpty {
                ContentUnavailableView(
                    "No Threats",
                    systemImage: "checkmark.shield",
                    description: Text("Sites and ads that FarmaCure flags appear here.")
                )
            } else if days.isEmpty {
                ContentUnavailableView.search(text: searchText)
            }
        }
        .navigationTitle("All Threats")
        .toolbarVisibility(.visible, for: .navigationBar)
        .searchable(text: $searchText, prompt: "Sites and Threats")
        .toolbar {
            if !protection.alerts.isEmpty {
                ToolbarItem(placement: .topBarTrailing) {
                    Button("Clear", role: .destructive) {
                        isClearConfirmationShown = true
                    }
                    .confirmationDialog("Clear All Threats?", isPresented: $isClearConfirmationShown, titleVisibility: .visible) {
                        Button("Clear All Threats", role: .destructive, action: protection.clearAlerts)
                    } message: {
                        Text("Your history will be empty. The number of threats flagged stays the same.")
                    }
                }
            }
        }
        .markSafeConfirmation(for: $alertToMarkSafe, markSafe: protection.markSafe)
    }

    private func matchesSearch(_ alert: ProtectionAlert) -> Bool {
        searchText.isEmpty
            || alert.title.localizedStandardContains(searchText)
            || alert.seller?.localizedStandardContains(searchText) == true
    }
}
