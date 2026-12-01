import Foundation
import notify
import os
import SwiftData

/// The saved settings and threats, shared by the app and the screen reader through the app group.
nonisolated enum ProtectionStore {
    static let appGroup = "group.com.lorenzomatrullo.FarmacoSicuro"

    private static let didChange = "com.lorenzomatrullo.FarmacoSicuro.protectionDidChange"
    private static let log = Logger(subsystem: "com.lorenzomatrullo.FarmacoSicuro", category: "Store")

    private static let container: ModelContainer = {
        do {
            let configuration = ModelConfiguration(groupContainer: .identifier(appGroup))
            return try ModelContainer(for: ProtectionSettings.self, SavedThreat.self, configurations: configuration)
        } catch {
            fatalError("The protection's store didn't open: \(error)")
        }
    }()

    static var isActive: Bool {
        get { read(\.isActive) ?? false }
        set { update { $0.isActive = newValue } }
    }

    /// How long the app counts as open after it last said so.
    private static let appOpenWindow: TimeInterval = 10

    /// Set while the app is on screen: it counts for a few seconds, and the app keeps renewing it.
    static var isAppOpen: Bool {
        get { (read(\.appOpenUntil) ?? .distantPast) > .now }
        set { update { $0.appOpenUntil = newValue ? .now.addingTimeInterval(appOpenWindow) : .distantPast } }
    }

    static var isContentFilterOn: Bool {
        get { read(\.isContentFilterOn) ?? false }
        set { update { $0.isContentFilterOn = newValue } }
    }

    static var hasSeenWelcome: Bool {
        get { read(\.hasSeenWelcome) ?? false }
        set { update { $0.hasSeenWelcome = newValue } }
    }

    static var reporter: Reporter {
        get { read(\.reporter) ?? Reporter() }
        set { update { $0.reporter = newValue } }
    }

    static var threatsFlagged: Int {
        read(\.threatsFlagged) ?? 0
    }

    /// Saves a threat and counts it.
    static func save(_ threat: SavedThreat) {
        write { context in
            context.insert(threat)
            try ProtectionSettings.current(in: context).threatsFlagged += 1
        }
    }

    /// Every saved threat, newest first, read into values: a model can't outlive its context.
    static func threats<Value>(_ value: (SavedThreat) -> Value?) -> [Value] {
        let newestFirst = FetchDescriptor<SavedThreat>(sortBy: [SortDescriptor(\.date, order: .reverse)])
        return ((try? ModelContext(container).fetch(newestFirst)) ?? []).compactMap(value)
    }

    static func screenshot(of threat: UUID) -> Data? {
        try? ModelContext(container).fetch(descriptor(for: threat)).first?.screenshot
    }

    static func markReported(_ threat: UUID, number: String) {
        write { context in
            guard let saved = try context.fetch(descriptor(for: threat)).first else { return }
            saved.isReported = true
            saved.reportNumber = number
            saved.reportedAt = .now
        }
    }

    static func delete(_ threat: UUID) {
        write { context in
            try context.delete(model: SavedThreat.self, where: #Predicate { $0.id == threat })
        }
    }

    static func deleteAllThreats() {
        write { context in
            try context.delete(model: SavedThreat.self)
        }
    }

    /// Yields whenever the app or the screen reader changes the settings, in either process.
    static func changes() -> AsyncStream<Void> {
        AsyncStream { continuation in
            var token: Int32 = 0
            notify_register_dispatch(didChange, &token, .main) { _ in
                continuation.yield()
            }
            let registered = token
            continuation.onTermination = { _ in notify_cancel(registered) }
        }
    }

    /// A fresh context every time, so each process reads what the other just saved.
    private static func read<Value>(_ keyPath: KeyPath<ProtectionSettings, Value>) -> Value? {
        try? ProtectionSettings.current(in: ModelContext(container))[keyPath: keyPath]
    }

    private static func descriptor(for threat: UUID) -> FetchDescriptor<SavedThreat> {
        FetchDescriptor(predicate: #Predicate { $0.id == threat })
    }

    private static func update(_ change: (ProtectionSettings) -> Void) {
        write { context in
            change(try ProtectionSettings.current(in: context))
        }
    }

    /// Saves a change in a fresh context and tells the other process.
    private static func write(_ change: (ModelContext) throws -> Void) {
        let context = ModelContext(container)
        do {
            try change(context)
            try context.save()
            notify_post(didChange)
        } catch {
            log.error("Not saved: \(error.localizedDescription, privacy: .public)")
        }
    }
}
