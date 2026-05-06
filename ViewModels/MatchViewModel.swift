//
//  MatchViewModel.swift
//  Padexa
//

import Combine
import Foundation

final class MatchViewModel: ObservableObject {
    enum Side {
        case a
        case b
    }

    /// Raw points won in the current game (tennis-style counting).
    @Published private(set) var pointsA: Int = 0
    @Published private(set) var pointsB: Int = 0
    @Published private(set) var gamesA: Int = 0
    @Published private(set) var gamesB: Int = 0

    /// Pair of display strings for current point score (0, 15, 30, 40, Deuce, Ad).
    var pointDisplay: (teamA: String, teamB: String) {
        pointDisplayStrings(pointsA: pointsA, pointsB: pointsB)
    }

    func awardPoint(to side: Side) {
        switch side {
        case .a: pointsA += 1
        case .b: pointsB += 1
        }

        guard isGameComplete(pointsA: pointsA, pointsB: pointsB) else { return }

        if pointsA > pointsB {
            gamesA += 1
        } else {
            gamesB += 1
        }
        pointsA = 0
        pointsB = 0
    }

    func resetMatch() {
        pointsA = 0
        pointsB = 0
        gamesA = 0
        gamesB = 0
    }

    func makeRecordedMatch(
        teamAName: String,
        teamBName: String,
        matchTitle: String? = nil,
        clubName: String? = nil,
        mode: String? = nil,
        playerNames: [String] = [],
        mvpName: String? = nil,
        autoCaption: String? = nil,
        highlightText: String? = nil,
        timelineMoments: [String] = []
    ) -> RecordedMatch {
        let score = "\(gamesA)-\(gamesB)"
        let winner: Bool?
        if gamesA > gamesB { winner = true }
        else if gamesB > gamesA { winner = false }
        else { winner = nil }

        return RecordedMatch(
            id: UUID(),
            date: Date(),
            title: matchTitle,
            clubName: clubName,
            mode: mode,
            teamAName: teamAName,
            teamBName: teamBName,
            gamesScore: score,
            teamAWon: winner,
            playerNames: playerNames,
            mvpName: mvpName,
            autoCaption: autoCaption,
            highlightText: highlightText,
            timelineMoments: timelineMoments
        )
    }

    private func isGameComplete(pointsA: Int, pointsB: Int) -> Bool {
        max(pointsA, pointsB) >= 4 && abs(pointsA - pointsB) >= 2
    }

    private func pointDisplayStrings(pointsA: Int, pointsB: Int) -> (String, String) {
        if pointsA >= 3 && pointsB >= 3 {
            if pointsA == pointsB {
                return ("Deuce", "Deuce")
            }
            if pointsA > pointsB {
                if pointsA - pointsB >= 2 { return (labelForSimple(pointsA), labelForSimple(pointsB)) }
                return ("Ad", "40")
            } else {
                if pointsB - pointsA >= 2 { return (labelForSimple(pointsA), labelForSimple(pointsB)) }
                return ("40", "Ad")
            }
        }

        return (labelForSimple(pointsA), labelForSimple(pointsB))
    }

    private func labelForSimple(_ p: Int) -> String {
        switch p {
        case 0: return "0"
        case 1: return "15"
        case 2: return "30"
        default: return "40"
        }
    }
}
