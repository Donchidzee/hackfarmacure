import CoreImage
import ImageIO

/// A small JPEG of the screen, kept with a threat as evidence for AIFA.
nonisolated enum Screenshot {
    /// Half size is still readable, and keeps the screen reader well inside its memory limit.
    private static let scale = 0.5
    private static let quality = 0.6

    static func jpeg(of frame: Frame) -> Data? {
        let image = CIImage(cvPixelBuffer: frame.pixels)
            .oriented(frame.orientation)
            .transformed(by: CGAffineTransform(scaleX: scale, y: scale))
        guard let colorSpace = CGColorSpace(name: CGColorSpace.sRGB) else { return nil }
        let options = [CIImageRepresentationOption(rawValue: kCGImageDestinationLossyCompressionQuality as String): quality]
        return CIContext().jpegRepresentation(of: image, colorSpace: colorSpace, options: options)
    }
}
