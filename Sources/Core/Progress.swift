import Foundation

// MARK: - Progress
//
// Local only. No iCloud, no account: a file that is closed stays closed on this
// phone, and the instrument is meant to be carried, not synced.

@MainActor
final class Progress: ObservableObject {

    @Published private(set) var closed: [Int: Double] = [:]
    @Published private(set) var prologueSeen: Bool = false

    private let filesKey = "fieldnotes.files.v1"
    private let prologueKey = "fieldnotes.prologue.v1"

    init() {
        load()
    }

    // MARK: Queries

    func isClosed(_ id: Int) -> Bool {
        closed[id] != nil
    }

    func isUnlocked(_ id: Int) -> Bool {
        if id <= 1 { return true }
        return isClosed(id) || isClosed(id - 1)
    }

    var closedCount: Int { closed.count }

    var total: Int { Levels.all.count }

    var nextOpen: Level {
        Levels.all.first { !isClosed($0.id) } ?? Levels.all[0]
    }

    var finished: Bool { closedCount >= total }

    // MARK: Mutations

    func close(_ level: Level, value: Double) {
        closed[level.id] = value
        save()
    }

    func markPrologueSeen() {
        prologueSeen = true
        UserDefaults.standard.set(true, forKey: prologueKey)
    }

    func erase() {
        closed = [:]
        UserDefaults.standard.removeObject(forKey: filesKey)
    }

    // MARK: Storage

    private func load() {
        prologueSeen = UserDefaults.standard.bool(forKey: prologueKey)
        guard let raw = UserDefaults.standard.dictionary(forKey: filesKey) as? [String: Double] else { return }
        var restored: [Int: Double] = [:]
        for (key, value) in raw {
            if let id = Int(key) { restored[id] = value }
        }
        closed = restored
    }

    private func save() {
        var raw: [String: Double] = [:]
        for (key, value) in closed { raw[String(key)] = value }
        UserDefaults.standard.set(raw, forKey: filesKey)
    }
}
