import MessageUI
import SwiftUI

/// The system's mail sheet, addressed and with the form and the screenshot attached. SwiftUI has no mail composer of its own.
struct MailComposer: UIViewControllerRepresentable {
    let recipients: [String]
    let subject: String
    let body: String
    let attachment: URL
    let screenshot: Data?
    /// Called with true when the person sent the email.
    let onFinish: (_ isSent: Bool) -> Void

    static var canSendMail: Bool {
        MFMailComposeViewController.canSendMail()
    }

    func makeCoordinator() -> Coordinator {
        Coordinator(onFinish: onFinish)
    }

    func makeUIViewController(context: Context) -> MFMailComposeViewController {
        let composer = MFMailComposeViewController()
        composer.mailComposeDelegate = context.coordinator
        composer.setToRecipients(recipients)
        composer.setSubject(subject)
        composer.setMessageBody(body, isHTML: false)
        if let data = try? Data(contentsOf: attachment) {
            composer.addAttachmentData(data, mimeType: "application/pdf", fileName: attachment.lastPathComponent)
        }
        if let screenshot {
            composer.addAttachmentData(screenshot, mimeType: "image/jpeg", fileName: AIFAReport.screenshotName)
        }
        return composer
    }

    func updateUIViewController(_ composer: MFMailComposeViewController, context: Context) {}

    final class Coordinator: NSObject, MFMailComposeViewControllerDelegate {
        private let onFinish: (Bool) -> Void

        init(onFinish: @escaping (Bool) -> Void) {
            self.onFinish = onFinish
        }

        func mailComposeController(_ controller: MFMailComposeViewController, didFinishWith result: MFMailComposeResult, error: Error?) {
            onFinish(result == .sent)
        }
    }
}
