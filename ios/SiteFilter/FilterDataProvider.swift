import Foundation
import NetworkExtension
import Synchronization

/// Sees every page any browser or app loads. A site FarmaCure already found illegal is blocked at once; a page
/// from a site that isn't on the Ministry's list is read as it arrives, and blocked before it shows if it sells
/// prescription drugs. Listed pharmacies and all other traffic pass untouched.
final class FilterDataProvider: NEFilterDataProvider {
    private struct Lists {
        var illegal: Set<String> = []
        var authorised: Set<String> = []
        var readDate = Date.distantPast
    }

    /// The lists change only when a threat is found or taken off the history: they're read again at most this often.
    private static let refreshInterval: TimeInterval = 2
    /// Enough of a page to see what it sells: shops name their products near the top.
    private static let pageBytes = 64 * 1024

    private let lists = Mutex(Lists())

    override func startFilter(completionHandler: @escaping (Error?) -> Void) {
        completionHandler(nil)
    }

    override func stopFilter(with reason: NEProviderStopReason, completionHandler: @escaping () -> Void) {
        completionHandler()
    }

    override func handleNewFlow(_ flow: NEFilterFlow) -> NEFilterNewFlowVerdict {
        guard let host = flow.url?.host() ?? (flow as? NEFilterSocketFlow)?.remoteHostname else { return .allow() }
        let lists = currentLists
        if SiteList.contains(host, in: lists.illegal) {
            return flow is NEFilterBrowserFlow ? .remediateVerdict(withRemediationURLMapKey: BlockedPage.linkKey, remediationButtonTextMapKey: BlockedPage.buttonKey) : .drop()
        }
        // Only the page itself is read, never its images or scripts, and never a listed pharmacy's.
        guard let request = (flow as? NEFilterBrowserFlow)?.request,
              request.url == request.mainDocumentURL,
              !SiteList.contains(host, in: lists.authorised) else { return .allow() }
        return .filterDataVerdict(withFilterInbound: true, peekInboundBytes: Self.pageBytes, filterOutbound: false, peekOutboundBytes: 0)
    }

    override func handleInboundData(from flow: NEFilterFlow, readBytesStartOffset offset: Int, readBytes: Data) -> NEFilterDataVerdict {
        guard PageSigns.sellsPrescriptionDrugs(String(decoding: readBytes, as: UTF8.self)) else { return .allow() }
        return .remediateVerdict(withRemediationURLMapKey: BlockedPage.linkKey, remediationButtonTextMapKey: BlockedPage.buttonKey)
    }

    override func handleInboundDataComplete(for flow: NEFilterFlow) -> NEFilterDataVerdict {
        .allow()
    }

    private var currentLists: Lists {
        lists.withLock { lists in
            if Date.now.timeIntervalSince(lists.readDate) > Self.refreshInterval {
                lists.illegal = SiteList.illegal.read()
                lists.authorised = SiteList.authorised.read()
                lists.readDate = .now
            }
            return lists
        }
    }
}
