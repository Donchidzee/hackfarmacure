import CoreVideo
import ImageIO

/// One frame of the screen, as ReplayKit hands it over.
/// Everything after only reads it, and ReplayKit reuses the buffer only once every reference is gone.
nonisolated struct Frame: @unchecked Sendable {
    let pixels: CVPixelBuffer
    /// Landscape apps arrive rotated, and text is read only the right way up.
    let orientation: CGImagePropertyOrientation
}
