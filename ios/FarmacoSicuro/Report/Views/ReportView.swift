import QuickLook
import SwiftUI

/// AIFA's official form for one threat: FarmaCure fills it in, the person checks it and sends it.
struct ReportView: View {
    @Environment(\.dismiss) private var dismiss

    @State private var report: AIFAReport
    @State private var previewURL: URL?
    @State private var mailAttachment: URL?
    @State private var isFailureShown = false

    init(alert: ProtectionAlert) {
        _report = State(initialValue: AIFAReport(alert: alert, reporter: ProtectionStore.reporter))
    }

    private var isMailShown: Binding<Bool> {
        Binding {
            mailAttachment != nil
        } set: { isShown in
            if !isShown { mailAttachment = nil }
        }
    }

    var body: some View {
        NavigationStack {
            Form {
                Section {
                    Text("FarmaCure filled in AIFA's official form for this threat. Check it, add your details, and send it.")
                        .foregroundStyle(.secondary)
                }

                Section("What You Found") {
                    LabeledContent("Seller", value: report.alert.seller ?? String(localized: "Not shown"))
                    LabeledContent("Found", value: report.alert.date.formatted(date: .abbreviated, time: .shortened))
                    LabeledContent("Medicine", value: report.alert.medicines.isEmpty
                        ? String(localized: "Not named")
                        : report.alert.medicines.formatted(.list(type: .and)))
                    TextField("Payment Method", text: $report.paymentMethod)
                    TextField("Details", text: $report.details, axis: .vertical)
                }

                if let screenshot = report.screenshot.flatMap(UIImage.init(data:)) {
                    Section("Screenshot") {
                        Image(uiImage: screenshot)
                            .resizable()
                            .scaledToFit()
                            .frame(maxHeight: 320)
                            .frame(maxWidth: .infinity)
                            .accessibilityLabel("Screenshot of the offer")
                    }
                }

                Section {
                    TextField("Name", text: $report.reporter.name)
                        .textContentType(.name)
                    TextField("Email", text: $report.reporter.email)
                        .textContentType(.emailAddress)
                        .keyboardType(.emailAddress)
                        .textInputAutocapitalization(.never)
                        .autocorrectionDisabled()
                    TextField("Phone (Optional)", text: $report.reporter.phone)
                        .textContentType(.telephoneNumber)
                        .keyboardType(.phonePad)
                    TextField("Address (Optional)", text: $report.reporter.address)
                        .textContentType(.fullStreetAddress)
                } header: {
                    Text("Your Details")
                } footer: {
                    Text("AIFA asks who's reporting, so it can contact you. FarmaCure keeps these on your iPhone for next time.")
                }

                Section {
                    Button("Preview Form", systemImage: "doc.text.magnifyingglass") {
                        previewURL = makePDF()
                    }
                } footer: {
                    Text(report.alert.isMadeUp
                        ? "This threat is made up, so the email goes to you instead of AIFA."
                        : "The form goes to AIFA's certified email address. If your email provider can't send to it, send it from a certified mailbox.")
                }
            }
            .navigationTitle("Report to AIFA")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button(role: .cancel) {
                        dismiss()
                    }
                }
                ToolbarItem(placement: .confirmationAction) {
                    Button("Send", role: .confirm, action: send)
                        .disabled(!report.reporter.isComplete)
                }
            }
            .quickLookPreview($previewURL)
            .sheet(isPresented: isMailShown) {
                if let mailAttachment {
                    MailComposer(
                        recipients: report.recipients,
                        subject: report.subject,
                        body: report.body,
                        attachment: mailAttachment,
                        screenshot: report.screenshot,
                        onFinish: finish(isSent:)
                    )
                    .ignoresSafeArea()
                }
            }
            .alert("Couldn't Create the Form", isPresented: $isFailureShown) {
                Button("OK", role: .cancel) {}
            } message: {
                Text("Try again in a moment.")
            }
        }
    }

    /// Opens the mail sheet. Without a mail account, the preview's share button sends the form instead.
    private func send() {
        ProtectionStore.reporter = report.reporter
        guard let url = makePDF() else { return }
        if MailComposer.canSendMail {
            mailAttachment = url
        } else {
            previewURL = url
        }
    }

    private func finish(isSent: Bool) {
        mailAttachment = nil
        guard isSent else { return }
        dismiss()
    }

    private func makePDF() -> URL? {
        do {
            return try report.makePDF()
        } catch {
            isFailureShown = true
            return nil
        }
    }
}
