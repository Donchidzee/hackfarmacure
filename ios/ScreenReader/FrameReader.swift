import Foundation
import Synchronization
import os

/// Reads one frame at a time, at most every second and a half, and reports what the rules find.
actor FrameReader {
    private struct Schedule {
        var isReading = false
        var nextRead = ContinuousClock.now
    }

    private static let interval = Duration.seconds(1.5)
    /// The same warning for the same site isn't repeated within this time.
    private static let quietPeriod = Duration.seconds(60)
    /// How long the warning stays in the Dynamic Island before it goes back to the quiet shield.
    private static let warningTime = Duration.seconds(30)

    private nonisolated let schedule = Mutex(Schedule())
    private let log = Logger(subsystem: "com.lorenzomatrullo.FarmacoSicuro", category: "ScreenReader")
    private var lastText = ""
    private var lastWarnings: [String: ContinuousClock.Instant] = [:]
    private var quietTask: Task<Void, Never>?

    /// Keeps a frame only when no other is being read and the interval has passed: the rest are dropped.
    nonisolated func claimFrame() -> Bool {
        schedule.withLock { schedule in
            guard !schedule.isReading, ContinuousClock.now >= schedule.nextRead else { return false }
            schedule.isReading = true
            return true
        }
    }

    func read(_ frame: Frame) async {
        defer {
            schedule.withLock { $0 = Schedule(isReading: false, nextRead: .now + Self.interval) }
        }
        guard !ProtectionStore.isAppOpen else { return }
        do {
            let text = try await TextRecognizer.read(frame)
            guard !text.isEmpty, text != lastText else { return }
            lastText = text
            // Keywords first, the model when they find nothing; the official lists then judge the seller.
            let verdict = await RulesEngine.shared.check(text) { await ContextReader.read($0) }
            await report(verdict) {
                Screenshot.jpeg(of: frame)
            }
        } catch {
            log.error("Screen not read: \(error.localizedDescription, privacy: .public)")
        }
    }

    /// Blocks the site, warns at the top of the screen, and saves the threat with a screenshot taken only then.
    /// A seller on the list shows nothing.
    private func report(_ verdict: Verdict, screenshot: () -> Data?) async {
        guard let status = ProtectionStatus(verdict), status.isWarning, isNew("\(verdict.seller ?? "")|\(status.rawValue)") else { return }
        ProtectionStore.save(SavedThreat(verdict: verdict, screenshot: screenshot()))
        SiteBlocker.update()
        await ProtectionActivity.warn(title: verdict.title, seller: verdict.seller, detail: verdict.explanation)
        quietTask?.cancel()
        quietTask = Task {
            try? await Task.sleep(for: Self.warningTime)
            guard !Task.isCancelled else { return }
            await ProtectionActivity.start()
        }
    }

    private func isNew(_ warning: String) -> Bool {
        let now = ContinuousClock.now
        lastWarnings = lastWarnings.filter { now - $0.value < Self.quietPeriod }
        guard lastWarnings[warning] == nil else { return false }
        lastWarnings[warning] = now
        return true
    }
}
