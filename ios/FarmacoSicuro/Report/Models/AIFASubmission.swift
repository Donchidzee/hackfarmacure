import Foundation

/// Sends a threat's filled-in form to AIFA's reporting desk, so AIFA learns of every illegal site people meet.
/// Simulated in this concept: it takes as long as an upload would and returns a made-up report number.
/// Nothing leaves the iPhone.
enum AIFASubmission {
    private static let uploadTime = Duration.seconds(1.5)

    static func send(_ report: AIFAReport) async -> String {
        try? await Task.sleep(for: uploadTime)
        let year = Calendar.current.component(.year, from: report.alert.date)
        return "AIFA-\(year)-\(String(Int.random(in: 100_000...999_999)))"
    }
}
