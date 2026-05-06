//
//  PlayerStore.swift
//  Padexa
//

import Combine
import Foundation

final class PlayerStore: ObservableObject {
    private let storageKey = "padexa.players"
    @Published private(set) var players: [Player] = []

    init() {
        load()
    }

    func addPlayer(name: String, isGuest: Bool = false) {
        let trimmed = name.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !trimmed.isEmpty else { return }
        players.append(Player(id: UUID(), name: trimmed, isGuest: isGuest))
        save()
    }

    func addPlayer(_ player: Player) {
        players.append(player)
        save()
    }

    func deletePlayers(at offsets: IndexSet) {
        for index in offsets.sorted(by: >) {
            guard players.indices.contains(index) else { continue }
            players.remove(at: index)
        }
        save()
    }

    func saveRegisteredProfilePlayerIfNeeded(name: String) {
        let trimmed = name.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !trimmed.isEmpty else { return }
        if players.contains(where: { !$0.isGuest && $0.name.caseInsensitiveCompare(trimmed) == .orderedSame }) {
            return
        }
        players.insert(Player(id: UUID(), name: trimmed, isGuest: false), at: 0)
        save()
    }

    private func save() {
        guard let data = try? JSONEncoder().encode(players) else { return }
        UserDefaults.standard.set(data, forKey: storageKey)
    }

    private func load() {
        guard let data = UserDefaults.standard.data(forKey: storageKey),
              let decoded = try? JSONDecoder().decode([Player].self, from: data) else { return }
        players = decoded
    }
}
