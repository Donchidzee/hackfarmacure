import Foundation

/// A medicine found on screen, named by its active ingredient: the challenge rules allow no trade names.
nonisolated struct Medicine: Hashable, Sendable {
    let ingredient: String
    let supply: Supply
}
