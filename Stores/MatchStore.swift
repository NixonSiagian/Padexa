//
//  MatchStore.swift
//  Padexa
//

import Combine
import Foundation

@MainActor
final class MatchStore: ObservableObject {
    private let storageKey = "padexa.matches"
    private let service: MatchService
    @Published private(set) var matches: [RecordedMatch] = []

    init(service: MatchService = MatchService()) {
        self.service = service
        load()
    }

    func addMatch(_ match: RecordedMatch) {
        matches.insert(match, at: 0)
        save()
    }

    func addMatch(_ match: RecordedMatch, userID: String?) async {
        addMatch(match)
        guard let userID else { return }
        try? await service.saveMatch(match, userID: userID)
    }

    func syncMatches(for userID: String) async {
        do {
            let remoteMatches = try await service.fetchMatches(for: userID)
            if !remoteMatches.isEmpty {
                matches = remoteMatches
                save()
            }
        } catch {
            return
        }
    }

    func getMatches() -> [RecordedMatch] {
        matches
    }

    func recentMatches(limit: Int = 3) -> [RecordedMatch] {
        Array(matches.prefix(limit))
    }

    var winRatePercentDisplay: String {
        let decided = matches.filter { $0.teamAWon != nil }
        guard !decided.isEmpty else { return "—" }
        let wins = decided.filter { $0.teamAWon == true }.count
        let pct = Int((Double(wins) / Double(decided.count) * 100).rounded())
        return "\(pct)%"
    }

    /// Sum of games won by both sides across finished matches (parses `gamesScore` like "6-4").
    var totalGamesPlayed: Int {
        matches.reduce(0) { sum, m in
            let parts = m.gamesScore.split(separator: "-").map { String($0).trimmingCharacters(in: .whitespaces) }
            guard parts.count >= 2,
                  let a = Int(parts[0]),
                  let b = Int(parts[1]) else { return sum }
            return sum + a + b
        }
    }

    var currentWinStreak: Int {
        var streak = 0
        for match in matches {
            guard let teamAWon = match.teamAWon else { continue }
            if teamAWon {
                streak += 1
            } else {
                break
            }
        }
        return streak
    }

    var bestWinStreak: Int {
        var best = 0
        var current = 0

        for match in matches.reversed() {
            guard let teamAWon = match.teamAWon else { continue }
            if teamAWon {
                current += 1
                best = max(best, current)
            } else {
                current = 0
            }
        }

        return best
    }

    private func save() {
        guard let data = try? JSONEncoder().encode(matches) else { return }
        UserDefaults.standard.set(data, forKey: storageKey)
    }

    private func load() {
        guard let data = UserDefaults.standard.data(forKey: storageKey),
              let decoded = try? JSONDecoder().decode([RecordedMatch].self, from: data) else { return }
        matches = decoded
    }
}
