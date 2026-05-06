//
//  RecordedMatch.swift
//  Padexa
//

import Foundation

struct RecordedMatch: Identifiable, Equatable, Codable {
    let id: UUID
    let date: Date
    let title: String?
    let clubName: String?
    let mode: String?
    let teamAName: String
    let teamBName: String
    /// Games won, e.g. "6-4" or "2-1"
    let gamesScore: String
    /// `nil` if games are tied when recorded
    let teamAWon: Bool?
    let playerNames: [String]
    let mvpName: String?
    let autoCaption: String?
    let highlightText: String?
    let timelineMoments: [String]

    var teamLine: String {
        "\(teamAName) vs \(teamBName)"
    }

    enum CodingKeys: String, CodingKey {
        case id
        case date
        case title
        case clubName
        case mode
        case teamAName
        case teamBName
        case gamesScore
        case teamAWon
        case playerNames
        case mvpName
        case autoCaption
        case highlightText
        case timelineMoments
    }

    init(
        id: UUID,
        date: Date,
        title: String?,
        clubName: String?,
        mode: String? = nil,
        teamAName: String,
        teamBName: String,
        gamesScore: String,
        teamAWon: Bool?,
        playerNames: [String] = [],
        mvpName: String? = nil,
        autoCaption: String? = nil,
        highlightText: String? = nil,
        timelineMoments: [String] = []
    ) {
        self.id = id
        self.date = date
        self.title = title
        self.clubName = clubName
        self.mode = mode
        self.teamAName = teamAName
        self.teamBName = teamBName
        self.gamesScore = gamesScore
        self.teamAWon = teamAWon
        self.playerNames = playerNames
        self.mvpName = mvpName
        self.autoCaption = autoCaption
        self.highlightText = highlightText
        self.timelineMoments = timelineMoments
    }

    init(from decoder: Decoder) throws {
        let container = try decoder.container(keyedBy: CodingKeys.self)
        id = try container.decode(UUID.self, forKey: .id)
        date = try container.decode(Date.self, forKey: .date)
        title = try container.decodeIfPresent(String.self, forKey: .title)
        clubName = try container.decodeIfPresent(String.self, forKey: .clubName)
        mode = try container.decodeIfPresent(String.self, forKey: .mode)
        teamAName = try container.decode(String.self, forKey: .teamAName)
        teamBName = try container.decode(String.self, forKey: .teamBName)
        gamesScore = try container.decode(String.self, forKey: .gamesScore)
        teamAWon = try container.decodeIfPresent(Bool.self, forKey: .teamAWon)
        playerNames = try container.decodeIfPresent([String].self, forKey: .playerNames) ?? []
        mvpName = try container.decodeIfPresent(String.self, forKey: .mvpName)
        autoCaption = try container.decodeIfPresent(String.self, forKey: .autoCaption)
        highlightText = try container.decodeIfPresent(String.self, forKey: .highlightText)
        timelineMoments = try container.decodeIfPresent([String].self, forKey: .timelineMoments) ?? []
    }
}
