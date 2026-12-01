import Foundation

/// How AIFA lets a medicine be sold.
nonisolated enum Supply: String, Sendable {
    case prescription = "rx"
    case withoutPrescription = "otc"
    /// Some packs need a prescription and others don't.
    case depends = "mixed"
}
