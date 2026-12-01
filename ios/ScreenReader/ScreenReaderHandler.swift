import CoreMedia
import ImageIO
import ReplayKit

/// Runs while the protection is on: ReplayKit hands over every frame of the screen.
final class ScreenReaderHandler: RPBroadcastSampleHandler {
    private let reader = FrameReader()

    override func broadcastStarted(withSetupInfo setupInfo: [String: NSObject]?) {
        ProtectionStore.isActive = true
        SiteList.authorised.write(RulesEngine.shared.lists.sellers)
        ContextReader.prewarm()
        Task { await ProtectionActivity.start() }
    }

    override func broadcastFinished() {
        ProtectionStore.isActive = false
        Task { await ProtectionActivity.end() }
    }

    override func processSampleBuffer(_ sampleBuffer: CMSampleBuffer, with sampleBufferType: RPSampleBufferType) {
        guard sampleBufferType == .video,
              let pixelBuffer = CMSampleBufferGetImageBuffer(sampleBuffer),
              reader.claimFrame() else { return }
        let frame = Frame(pixels: pixelBuffer, orientation: Self.orientation(of: sampleBuffer))
        Task { [reader] in await reader.read(frame) }
    }

    private static func orientation(of sampleBuffer: CMSampleBuffer) -> CGImagePropertyOrientation {
        let value = CMGetAttachment(sampleBuffer, key: RPVideoSampleOrientationKey as CFString, attachmentModeOut: nil) as? NSNumber
        return value.flatMap { CGImagePropertyOrientation(rawValue: $0.uint32Value) } ?? .up
    }
}
