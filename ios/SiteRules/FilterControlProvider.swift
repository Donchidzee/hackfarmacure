import Foundation
import NetworkExtension

/// Sets the button on Safari's page for a blocked site, which the content filter shows instead of the shop.
final class FilterControlProvider: NEFilterControlProvider {
    override func startFilter(completionHandler: @escaping (Error?) -> Void) {
        remediationMap = [
            NEFilterProviderRemediationMapRemediationURLs: [BlockedPage.linkKey: BlockedPage.link as NSString],
            NEFilterProviderRemediationMapRemediationButtonTexts: [BlockedPage.buttonKey: BlockedPage.buttonText as NSString],
        ]
        completionHandler(nil)
    }

    override func stopFilter(with reason: NEProviderStopReason, completionHandler: @escaping () -> Void) {
        completionHandler()
    }
}
