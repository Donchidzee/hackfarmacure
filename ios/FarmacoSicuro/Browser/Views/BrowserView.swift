import SwiftUI
import WebKit

/// A browser with FarmaCure built in: a concept of how it would work on every page, in any app.
/// Nothing shows while the person browses, until a seller isn't on the Ministry of Health's list.
struct BrowserView: View {
    @Environment(\.dismiss) private var dismiss

    let protection: Protection

    @AppStorage("browserAddress") private var address = ""
    @State private var pageGuard = PageGuard()
    @FocusState private var isEditing: Bool

    var body: some View {
        WebView(pageGuard.page)
            .overlay(alignment: .top) {
                warning
                    .padding(.horizontal)
            }
            .safeAreaInset(edge: .bottom) {
                addressBar
            }
            .animation(.smooth, value: pageGuard.phase)
            .task(id: pageGuard.page.isLoading) {
                if !pageGuard.page.isLoading { await pageGuard.check() }
            }
            .onChange(of: pageGuard.page.url) {
                if !isEditing, let url = pageGuard.page.url { address = url.absoluteString }
            }
            .onAppear {
                pageGuard.open(address)
            }
    }

    @ViewBuilder
    private var warning: some View {
        if case .warning(let verdict) = pageGuard.phase {
            WarningBanner(verdict: verdict, close: pageGuard.dismiss)
            .transition(.move(edge: .top).combined(with: .opacity))
        }
    }

    private var addressBar: some View {
        HStack(spacing: 12) {
            Button("Close", systemImage: "xmark") {
                dismiss()
            }
            Button("Back", systemImage: "chevron.backward") {
                if let previous = pageGuard.page.backForwardList.backList.last {
                    _ = pageGuard.page.load(previous)
                }
            }
            .disabled(pageGuard.page.backForwardList.backList.isEmpty)
            TextField("Search or enter website", text: $address)
                .keyboardType(.webSearch)
                .textInputAutocapitalization(.never)
                .autocorrectionDisabled()
                .submitLabel(.go)
                .focused($isEditing)
                .onSubmit { pageGuard.open(address) }
                .padding(.horizontal, 16)
                .frame(minHeight: 44)
                .glassEffect(.regular.interactive(), in: .capsule)
            Button("Reload", systemImage: "arrow.clockwise") {
                pageGuard.open(address)
            }
        }
        .labelStyle(.iconOnly)
        .font(.title3)
        .padding(.horizontal)
        .padding(.bottom, 8)
    }
}
