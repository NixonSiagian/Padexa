//
//  SocialService.swift
//  Padexa
//

import Foundation
import Supabase

private struct SocialProfileRecord: Codable {
    let id: String
    let username: String?
    let name: String?
    let avatarURL: String?
    let status: String?
    let rating: Int?
    let xp: Int?
    let level: Int?

    enum CodingKeys: String, CodingKey {
        case id
        case username
        case name
        case avatarURL = "avatar_url"
        case status
        case rating
        case xp
        case level
    }
}

private struct SocialProfileUpsertPayload: Codable {
    let id: String
    let username: String
    let name: String
    let avatarURL: String?
    let status: String
    let rating: Int?
    let xp: Int
    let level: Int
    let updatedAt: Date

    enum CodingKeys: String, CodingKey {
        case id
        case username
        case name
        case avatarURL = "avatar_url"
        case status
        case rating
        case xp
        case level
        case updatedAt = "updated_at"
    }
}

private struct FriendRecord: Codable {
    let id: String
    let userID: String
    let friendID: String
    let status: String
    let createdAt: Date

    enum CodingKeys: String, CodingKey {
        case id
        case userID = "user_id"
        case friendID = "friend_id"
        case status
        case createdAt = "created_at"
    }
}

private struct MatchInviteRecord: Codable {
    let id: String
    let matchID: String
    let senderID: String
    let receiverID: String
    let status: String
    let createdAt: Date

    enum CodingKeys: String, CodingKey {
        case id
        case matchID = "match_id"
        case senderID = "sender_id"
        case receiverID = "receiver_id"
        case status
        case createdAt = "created_at"
    }
}

final class SocialService {
    private let client = SupabaseService.shared.client

    func fetchProfiles() async throws -> [FriendProfile] {
        let records: [SocialProfileRecord] = try await client.database
            .from("profiles")
            .select("id, username, name, avatar_url, status, rating, xp, level")
            .execute()
            .value

        let now = Date()
        return records.map {
            FriendProfile(
                id: $0.id,
                username: $0.username ?? defaultUsername(for: $0.id),
                displayName: $0.name ?? "Padexa Player",
                avatarURL: $0.avatarURL,
                availability: FriendAvailability(rawValue: $0.status ?? "") ?? .offline,
                rating: $0.rating,
                xp: $0.xp ?? 0,
                level: $0.level ?? 1,
                winStreak: 0,
                lastPlayedAt: nil,
                lastActiveAt: now
            )
        }
    }

    func fetchFriendRequests(for userID: String) async throws -> [FriendRequest] {
        let records: [FriendRecord] = try await client.database
            .from("friends")
            .select()
            .or("user_id.eq.\(userID),friend_id.eq.\(userID)")
            .order("created_at", ascending: false)
            .execute()
            .value

        return records.compactMap { record in
            guard let status = FriendRequestStatus(rawValue: record.status) else { return nil }
            let direction: FriendRequestDirection = record.friendID == userID ? .incoming : .outgoing
            return FriendRequest(
                id: record.id,
                userID: record.userID,
                friendID: record.friendID,
                status: status,
                direction: direction,
                createdAt: record.createdAt
            )
        }
    }

    func fetchMatchInvites(for userID: String, profiles: [FriendProfile]) async throws -> [MatchInvite] {
        let records: [MatchInviteRecord] = try await client.database
            .from("match_invites")
            .select()
            .or("sender_id.eq.\(userID),receiver_id.eq.\(userID)")
            .order("created_at", ascending: false)
            .execute()
            .value
        return records.compactMap { record in
            guard let status = MatchInviteStatus(rawValue: record.status) else { return nil }
            return MatchInvite(
                id: record.id,
                matchID: record.matchID,
                senderID: record.senderID,
                senderName: profiles.first(where: { $0.id == record.senderID })?.displayName ?? "Player",
                receiverID: record.receiverID,
                receiverName: profiles.first(where: { $0.id == record.receiverID })?.displayName ?? "Player",
                status: status,
                createdAt: record.createdAt
            )
        }
    }

    func updatePresence(profile: FriendProfile) async throws {
        let payload = SocialProfileUpsertPayload(
            id: profile.id,
            username: profile.username,
            name: profile.displayName,
            avatarURL: profile.avatarURL,
            status: profile.availability.rawValue,
            rating: profile.rating,
            xp: profile.xp,
            level: profile.level,
            updatedAt: .now
        )

        _ = try await client.database
            .from("profiles")
            .upsert(payload, onConflict: "id")
            .execute()
    }

    func createFriendRequest(from userID: String, to friendID: String) async throws -> FriendRequest {
        let request = FriendRequest(
            id: UUID().uuidString,
            userID: userID,
            friendID: friendID,
            status: .pending,
            direction: .outgoing,
            createdAt: .now
        )
        _ = try await client.database
            .from("friends")
            .upsert([
                "id": request.id,
                "user_id": request.userID,
                "friend_id": request.friendID,
                "status": request.status.rawValue,
                "created_at": ISO8601DateFormatter().string(from: request.createdAt)
            ], onConflict: "id")
            .execute()
        return request
    }

    func updateFriendRequest(id: String, status: FriendRequestStatus) async throws {
        _ = try await client.database
            .from("friends")
            .update(["status": status.rawValue])
            .eq("id", value: id)
            .execute()
    }

    func createInvite(matchID: String, senderID: String, receiverID: String) async throws -> MatchInvite {
        let invite = MatchInvite(
            id: UUID().uuidString,
            matchID: matchID,
            senderID: senderID,
            senderName: "",
            receiverID: receiverID,
            receiverName: "",
            status: .pending,
            createdAt: .now
        )
        _ = try await client.database
            .from("match_invites")
            .upsert([
                "id": invite.id,
                "match_id": invite.matchID,
                "sender_id": invite.senderID,
                "receiver_id": invite.receiverID,
                "status": invite.status.rawValue,
                "created_at": ISO8601DateFormatter().string(from: invite.createdAt)
            ], onConflict: "id")
            .execute()
        return invite
    }

    func updateInvite(id: String, status: MatchInviteStatus) async throws {
        _ = try await client.database
            .from("match_invites")
            .update(["status": status.rawValue])
            .eq("id", value: id)
            .execute()
    }

    private func defaultUsername(for id: String) -> String {
        "player_\(id.prefix(6))"
    }
}
