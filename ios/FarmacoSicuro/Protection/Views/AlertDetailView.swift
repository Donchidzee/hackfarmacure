import SwiftUI

/// One threat in full, with what to do next.
struct AlertDetailView: View {
    @Environment(\.dismiss) private var dismiss

    let alert: ProtectionAlert
    let protection: Protection

    @State private var alertToMarkSafe: ProtectionAlert?
    @State private var isReportShown = false

    /// The report as it stands now: it's sent while this screen may be open.
    private var report: ProtectionAlert {
        protection.current(alert)
    }

    var body: some View {
        List {
            Section {
                VStack(alignment: .leading, spacing: 8) {
                    Label(alert.status.shortTitle, systemImage: alert.status.symbolName)
                        .font(.headline)
                        .foregroundStyle(alert.status.tint)
                    Text(alert.title)
                        .font(.largeTitle.bold())
                    Text(alert.detail)
                        .font(.title3)
                        .foregroundStyle(.secondary)
                }
                .padding(.vertical, 8)
                .listRowBackground(Color.clear)
            }

            Section {
                LabeledContent("Seller", value: alert.seller ?? "Not shown")
                LabeledContent("When", value: alert.date.formatted(date: .abbreviated, time: .shortened))
            } footer: {
                Text(CareAdvice.text)
            }

            Section {
                if let number = report.reportNumber, let sent = report.reportedAt {
                    LabeledContent("Sent to AIFA", value: sent.formatted(date: .abbreviated, time: .shortened))
                    LabeledContent("Report Number", value: number)
                } else {
                    LabeledContent("Sending to AIFA") {
                        ProgressView()
                    }
                }
                Button("View Report", systemImage: "doc.text") {
                    isReportShown = true
                }
            } header: {
                Text("AIFA Report")
            } footer: {
                Text("FarmaCure fills in AIFA's official form and sends it for you, so AIFA learns of every illegal site.")
            }

            Section {
                Button("Mark as Safe", systemImage: "checkmark.shield") {
                    alertToMarkSafe = alert
                }
            } footer: {
                Text("Use this if FarmaCure flagged a safe site by mistake.")
            }
        }
        .listStyle(.insetGrouped)
        .navigationBarTitleDisplayMode(.inline)
        .markSafeConfirmation(for: $alertToMarkSafe) { alert in
            protection.markSafe(alert)
            dismiss()
        }
        .sheet(isPresented: $isReportShown) {
            ReportView(alert: alert)
        }
    }
}
