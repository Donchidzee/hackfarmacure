import Foundation
import Vision

/// Reads the text on screen with Vision, on the iPhone.
nonisolated enum TextRecognizer {
    /// A frame the screen reader receives from ReplayKit.
    static func read(_ frame: Frame) async throws -> String {
        lines(of: try await request.perform(on: frame.pixels, orientation: frame.orientation))
    }

    /// A picture of the screen, as the browser takes it.
    static func read(_ image: Data) async throws -> String {
        lines(of: try await request.perform(on: image))
    }

    private static var request: RecognizeTextRequest {
        var request = RecognizeTextRequest()
        request.recognitionLanguages = [Locale.Language(identifier: "it-IT")]
        return request
    }

    /// Top to bottom, as people read: Vision measures from the bottom.
    private static func lines(of observations: [RecognizedTextObservation]) -> String {
        observations
            .sorted { $0.boundingBox.origin.y > $1.boundingBox.origin.y }
            .compactMap { $0.topCandidates(1).first?.string }
            .joined(separator: "\n")
    }
}
