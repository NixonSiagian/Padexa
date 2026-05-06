//
//  AmericanoViewModel.swift
//  Padexa
//

import Combine
import Foundation

final class AmericanoViewModel: ObservableObject {
    @Published var players: [Player]
    @Published private(set) var rounds: [[Player]] = []
    @Published private(set) var currentRoundIndex: Int = 0
    @Published private(set) var scores: [UUID: Int] = [:]

    init(players: [Player]) {
        self.players = Array(players.prefix(4))
        generateRounds()
    }

    var currentRound: [Player]? {
        guard rounds.indices.contains(currentRoundIndex) else { return nil }
        return rounds[currentRoundIndex]
    }

    var isFinished: Bool {
        currentRound == nil
    }

    func generateRounds() {
        guard players.count == 4 else {
            rounds = []
            currentRoundIndex = 0
            scores = [:]
            return
        }

        // Pairing order in a round: [teamA1, teamA2, teamB1, teamB2]
        rounds = [
            [players[0], players[1], players[2], players[3]],
            [players[0], players[2], players[1], players[3]],
            [players[0], players[3], players[1], players[2]]
        ]
        currentRoundIndex = 0
        scores = Dictionary(uniqueKeysWithValues: players.map { ($0.id, 0) })
    }

    func nextRound() {
        guard currentRoundIndex < rounds.count else { return }
        currentRoundIndex += 1
    }

    func addPoints(playerId: UUID, points: Int) {
        scores[playerId, default: 0] += points
    }

    func awardTeamAPoint() {
        guard let round = currentRound else { return }
        addPoints(playerId: round[0].id, points: 1)
        addPoints(playerId: round[1].id, points: 1)
    }

    func awardTeamBPoint() {
        guard let round = currentRound else { return }
        addPoints(playerId: round[2].id, points: 1)
        addPoints(playerId: round[3].id, points: 1)
    }

    func getLeaderboard() -> [(player: Player, score: Int)] {
        players
            .map { ($0, scores[$0.id, default: 0]) }
            .sorted { lhs, rhs in
                if lhs.1 == rhs.1 { return lhs.0.name < rhs.0.name }
                return lhs.1 > rhs.1
            }
    }
}
