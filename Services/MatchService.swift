//
//  MatchService.swift
//  Padexa
//

import Foundation
import Supabase

private struct MatchRecord: Codable {
    let id: UUID
    let userID: String
    let createdAt: Date
    let title: String?
    let clubName: String?
    let teamAName: String
    let teamBName: String
    let gamesScore: String
    let teamAWon: Bool?

    enum CodingKeys: String, CodingKey {
        case id
        case userID = "user_id"
        case createdAt = "created_at"
        case title
        case clubName = "club_name"
        case teamAName = "team_a_name"
        case teamBName = "team_b_name"
        case gamesScore = "games_score"
        case teamAWon = "team_a_won"
    }
}

private struct MatchUpsertPayload: Codable {
    let id: UUID
    let userID: String
    let createdAt: Date
    let title: String?
    let clubName: String?
    let teamAName: String
    let teamBName: String
    let gamesScore: String
    let teamAWon: Bool?

    enum CodingKeys: String, CodingKey {
        case id
        case userID = "user_id"
        case createdAt = "created_at"
        case title
        case clubName = "club_name"
        case teamAName = "team_a_name"
        case teamBName = "team_b_name"
        case gamesScore = "games_score"
        case teamAWon = "team_a_won"
    }
}

final class MatchService {
    private let client = SupabaseService.shared.client

    func fetchMatches(for userID: String) async throws -> [RecordedMatch] {
        let records: [MatchRecord] = try await client.database
            .from("matches")
            .select()
            .eq("user_id", value: userID)
            .order("created_at", ascending: false)
            .execute()
            .value

        return records.map(mapMatch)
    }

    func saveMatch(_ match: RecordedMatch, userID: String) async throws {
        let payload = MatchUpsertPayload(
            id: match.id,
            userID: userID,
            createdAt: match.date,
            title: match.title,
            clubName: match.clubName,
            teamAName: match.teamAName,
            teamBName: match.teamBName,
            gamesScore: match.gamesScore,
            teamAWon: match.teamAWon
        )

        _ = try await client.database
            .from("matches")
            .upsert(payload, onConflict: "id")
            .execute()
    }

    private func mapMatch(_ record: MatchRecord) -> RecordedMatch {
        RecordedMatch(
            id: record.id,
            date: record.createdAt,
            title: record.title,
            clubName: record.clubName,
            teamAName: record.teamAName,
            teamBName: record.teamBName,
            gamesScore: record.gamesScore,
            teamAWon: record.teamAWon
        )
    }
}
