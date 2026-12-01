import SwiftUI

/// The warning on the page: calm, but clear about who sells, what's wrong, and what to do.
struct WarningBanner: View {
    let verdict: Verdict
    let close: () -> Void

    var body: some View {
        VStack(alignment: .leading, spacing: 8) {
            HStack(alignment: .firstTextBaseline) {
                Label(verdict.title, systemImage: "exclamationmark.triangle.fill")
                    .font(.headline)
                    .foregroundStyle(.red)
                Spacer()
                Button("Close", systemImage: "xmark", action: close)
                    .labelStyle(.iconOnly)
                    .foregroundStyle(.secondary)
            }
            if let seller = verdict.seller {
                Text(seller)
                    .font(.subheadline.weight(.semibold))
                    .lineLimit(1)
                    .truncationMode(.middle)
            }
            Text(verdict.explanation)
                .font(.subheadline)
            Text(CareAdvice.text)
                .font(.footnote)
                .foregroundStyle(.secondary)
            Label("Reported to AIFA for you", systemImage: "paperplane.fill")
                .font(.footnote.weight(.semibold))
                .foregroundStyle(.secondary)
                .padding(.top, 4)
        }
        .padding(16)
        .glassEffect(.regular, in: .rect(cornerRadius: 24))
        .accessibilityElement(children: .contain)
    }
}

#Preview {
    WarningBanner(
        verdict: Verdict(kind: .unlistedSeller, host: "pillole-veloci.example", account: nil, illegalSite: "pillole-veloci.example", medicines: [], signs: []),
        close: {}
    )
    .padding()
}
