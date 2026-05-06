//
//  ProfileService.swift
//  Padexa
//

import Foundation
import Supabase

struct ProfileRecord: Codable {
    let id: String
    let name: String
    let email: String
    let avatarURL: String?
    let bio: String?

    enum CodingKeys: String, CodingKey {
        case id
        case name
        case email
        case avatarURL = "avatar_url"
        case bio
    }
}

struct ProfileUpsertPayload: Codable {
    let id: String
    let name: String
    let email: String
    let avatarURL: String?
    let bio: String?

    enum CodingKeys: String, CodingKey {
        case id
        case name
        case email
        case avatarURL = "avatar_url"
        case bio
    }
}

final class ProfileService {
    private let client = SupabaseService.shared.client

    func fetchProfile(id: String) async throws -> ProfileRecord? {
        let profiles: [ProfileRecord] = try await client.database
            .from("profiles")
            .select()
            .eq("id", value: id)
            .limit(1)
            .execute()
            .value

        return profiles.first
    }

    func upsertProfile(
        id: String,
        name: String,
        email: String,
        avatarURL: String? = nil,
        bio: String? = nil
    ) async throws -> ProfileRecord {
        let payload = ProfileUpsertPayload(
            id: id,
            name: name,
            email: email,
            avatarURL: avatarURL,
            bio: bio
        )

        let profiles: [ProfileRecord] = try await client.database
            .from("profiles")
            .upsert(payload, onConflict: "id")
            .select()
            .execute()
            .value

        guard let profile = profiles.first else {
            throw AuthServiceError.invalidResponse
        }
        return profile
    }

    func uploadAvatar(data: Data, userID: String) async throws -> String {
        let path = "\(userID)/avatar.jpg"
        let fileOptions = FileOptions(cacheControl: "3600", contentType: "image/jpeg", upsert: true)

        if let _ = try? await client.storage.from("avatars").update(path, data: data, options: fileOptions) {
            return try client.storage.from("avatars").getPublicURL(path: path).absoluteString
        }

        _ = try await client.storage.from("avatars").upload(path, data: data, options: fileOptions)
        return try client.storage.from("avatars").getPublicURL(path: path).absoluteString
    }
}
