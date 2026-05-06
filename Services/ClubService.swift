//
//  ClubService.swift
//  Padexa
//

import Foundation
import Supabase

struct CreateClubRequest: Encodable {
    let name: String
    let description: String
    let ownerId: String
    let ownerName: String
    let ownerEmail: String
    let isPrivate: Bool
}

struct JoinClubRequest {
    let clubId: String
    let userId: String
    let userName: String
    let userEmail: String
}

struct ApproveClubRequest {
    let clubId: String
    let userId: String
}

private struct ClubRecord: Codable {
    let id: String
    let name: String
    let description: String
    let ownerId: String
    let members: [ClubMember]
    let joinRequests: [ClubMember]
    let isPrivate: Bool

    enum CodingKeys: String, CodingKey {
        case id
        case name
        case description
        case ownerId = "owner_id"
        case members
        case joinRequests = "join_requests"
        case isPrivate = "is_private"
    }
}

private struct ClubUpsertPayload: Codable {
    let id: String
    let name: String
    let description: String
    let ownerId: String
    let members: [ClubMember]
    let joinRequests: [ClubMember]
    let isPrivate: Bool

    enum CodingKeys: String, CodingKey {
        case id
        case name
        case description
        case ownerId = "owner_id"
        case members
        case joinRequests = "join_requests"
        case isPrivate = "is_private"
    }
}

final class ClubService {
    private let client = SupabaseService.shared.client

    func fetchClubs() async throws -> [Club] {
        let records: [ClubRecord] = try await client.database
            .from("clubs")
            .select()
            .order("name", ascending: true)
            .execute()
            .value

        return records.map(mapClub)
    }

    func createClub(request: CreateClubRequest) async throws -> Club {
        let owner = ClubMember(id: request.ownerId, name: request.ownerName, email: request.ownerEmail)
        let payload = ClubUpsertPayload(
            id: UUID().uuidString,
            name: request.name,
            description: request.description,
            ownerId: request.ownerId,
            members: [owner],
            joinRequests: [],
            isPrivate: request.isPrivate
        )

        let records: [ClubRecord] = try await client.database
            .from("clubs")
            .insert(payload)
            .select()
            .execute()
            .value

        guard let record = records.first else { throw AuthServiceError.invalidResponse }
        return mapClub(record)
    }

    func joinClub(request: JoinClubRequest) async throws -> Club {
        var club = try await fetchClub(id: request.clubId)
        let member = ClubMember(id: request.userId, name: request.userName, email: request.userEmail)

        if club.isPrivate {
            if !club.joinRequests.contains(where: { $0.id == member.id }) {
                club.joinRequests.append(member)
            }
        } else if !club.members.contains(where: { $0.id == member.id }) {
            club.members.append(member)
        }

        return try await save(club)
    }

    func approveRequest(request: ApproveClubRequest) async throws -> Club {
        var club = try await fetchClub(id: request.clubId)
        guard let requestIndex = club.joinRequests.firstIndex(where: { $0.id == request.userId }) else {
            return club
        }

        let member = club.joinRequests.remove(at: requestIndex)
        if !club.members.contains(where: { $0.id == member.id }) {
            club.members.append(member)
        }

        return try await save(club)
    }

    private func fetchClub(id: String) async throws -> Club {
        let records: [ClubRecord] = try await client.database
            .from("clubs")
            .select()
            .eq("id", value: id)
            .limit(1)
            .execute()
            .value

        guard let record = records.first else { throw AuthServiceError.invalidResponse }
        return mapClub(record)
    }

    private func save(_ club: Club) async throws -> Club {
        let payload = ClubUpsertPayload(
            id: club.id,
            name: club.name,
            description: club.description,
            ownerId: club.ownerId,
            members: club.members,
            joinRequests: club.joinRequests,
            isPrivate: club.isPrivate
        )

        let records: [ClubRecord] = try await client.database
            .from("clubs")
            .upsert(payload, onConflict: "id")
            .select()
            .execute()
            .value

        guard let record = records.first else { throw AuthServiceError.invalidResponse }
        return mapClub(record)
    }

    private func mapClub(_ record: ClubRecord) -> Club {
        Club(
            id: record.id,
            name: record.name,
            description: record.description,
            ownerId: record.ownerId,
            members: record.members,
            joinRequests: record.joinRequests,
            isPrivate: record.isPrivate
        )
    }
}
