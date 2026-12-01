import ReplayKit
import SwiftUI
import UIKit

struct ProtectionView: View {
    @Environment(\.scenePhase) private var scenePhase
    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    @State private var protection = Protection()
    @State private var picker = RPSystemBroadcastPickerView()
    @State private var openArticle: Article?
    @State private var alertToMarkSafe: ProtectionAlert?
    @State private var isBrowserShown = false

    var body: some View {
        NavigationStack {
            ScrollViewReader { proxy in
                List {
                    Section {
                        VStack(spacing: 24) {
                            ProtectionHero(
                                state: protection.state,
                                threats: protection.threatsFlagged,
                                readiness: protection.readiness,
                                isMet: protection.isMet
                            )
                            PrimaryButton(
                                title: protection.isActive ? "Turn Off Protection" : "Turn On Protection",
                                hint: "Opens the system panel to share your screen with FarmaCure.",
                                action: toggle
                            )
                        }
                        .padding(.vertical, 8)
                    }
                    .listRowBackground(Color.clear)

                    history

                    articles
                }
                .listStyle(.insetGrouped)
                .markSafeConfirmation(for: $alertToMarkSafe, markSafe: protection.markSafe)
                .safeAreaBar(edge: .top) {
                    summary(scrollingWith: proxy)
                }
            }
            .toolbarVisibility(.hidden, for: .navigationBar)
            .navigationDestination(for: ProtectionAlert.self) { alert in
                AlertDetailView(alert: alert, protection: protection)
            }
            .navigationDestination(for: ProtectionPage.self) { page in
                switch page {
                case .allThreats: AllThreatsView(protection: protection)
                }
            }
            .sheet(item: $openArticle) { article in
                ArticleView(article: article)
            }
            .fullScreenCover(isPresented: $isBrowserShown) {
                BrowserView(protection: protection)
            }
            .background {
                BroadcastPicker(picker: picker)
                    .frame(width: 1, height: 1)
                    .opacity(0)
                    .accessibilityHidden(true)
            }
            .sensoryFeedback(.warning, trigger: protection.alerts.first?.id)
            .task { await protection.follow() }
            .task(id: scenePhase) {
                guard scenePhase == .active else {
                    ProtectionStore.isAppOpen = false
                    return
                }
                protection.checkPermissions()
                await protection.resumeShield()
                // Renewed while on screen: the screen reader pauses only for as long as the app is really open.
                while !Task.isCancelled {
                    ProtectionStore.isAppOpen = true
                    try? await Task.sleep(for: .seconds(5))
                }
            }
        }
    }

    private func summary(scrollingWith proxy: ScrollViewProxy) -> some View {
        ScrollView(.horizontal) {
            HStack(spacing: 10) {
                SummaryChip(
                    symbolName: "exclamationmark.triangle.fill",
                    title: "Threats Today",
                    value: protection.alertsToday.formatted(),
                    tint: .orange,
                    action: protection.alerts.first.map { first in
                        { withAnimation(reduceMotion ? nil : .default) { proxy.scrollTo(first.id, anchor: .top) } }
                    }
                )
                SummaryChip(
                    symbolName: "checkmark.seal.fill",
                    title: "Official Lists",
                    value: "AIFA and Ministry",
                    tint: .blue
                ) {
                    openArticle = .officialLists
                }
                SummaryChip(
                    symbolName: "paperplane.fill",
                    title: "Sent to AIFA",
                    value: protection.reportsSent.formatted(),
                    tint: .indigo
                )
                SummaryChip(
                    symbolName: "globe",
                    title: "Browse Safely",
                    value: "Open",
                    tint: .green
                ) {
                    isBrowserShown = true
                }
            }
            .padding(.vertical, 8)
        }
        .scrollIndicators(.hidden)
        .contentMargins(.horizontal, 20, for: .scrollContent)
    }

    private var history: some View {
        Section("Recent Threats") {
            if protection.alerts.isEmpty {
                Label {
                    Text("No threats flagged yet")
                } icon: {
                    Image(systemName: "checkmark.shield.fill")
                        .foregroundStyle(.green)
                }
            } else {
                ForEach(protection.recentAlerts) { alert in
                    ThreatLink(
                        alert: alert,
                        markSafe: { alertToMarkSafe = alert },
                        delete: { protection.delete(alert) }
                    )
                    .id(alert.id)
                }
                NavigationLink("Show All Threats", value: ProtectionPage.allThreats)
                    .badge(protection.alerts.count)
            }
        }
    }

    private var articles: some View {
        Section("Articles") {
            VStack(spacing: 16) {
                ForEach(Article.all) { article in
                    Button {
                        openArticle = article
                    } label: {
                        ArticleCard(article: article)
                    }
                    .buttonStyle(.plain)
                }
            }
            .listRowInsets(EdgeInsets())
            .listRowBackground(Color.clear)
        }
    }

    private func toggle() {
        Task {
            if !protection.isActive {
                await protection.prepareToStart()
            }
            picker.open()
        }
    }
}

#Preview {
    ProtectionView()
}
