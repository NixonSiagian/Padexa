//
//  SocialModels.swift
//  Padexa
//

import Foundation

enum FriendAvailability: String, Codable, CaseIterable, Identifiable {
    case online
    case offline
    case inMatch = "in_match"
    case doNotDisturb = "do_not_disturb"

    var id: String { rawValue }
}

enum FriendRequestDirection: String, Codable {
    case incoming
    case outgoing
}

enum FriendRequestStatus: String, Codable {
    case pending
    case accepted
    case rejected
}

enum MatchInviteStatus: String, Codable {
    case pending
    case accepted
    case rejected
    case expired
    case cancelled
}

enum RankTier: String, Codable, CaseIterable, Identifiable {
    case bronze
    case silver
    case gold
    case platinum

    var id: String { rawValue }

    var title: String { rawValue.capitalized }
}

enum ActivityType: String, Codable, CaseIterable, Identifiable {
    case matchWon = "match_won"
    case matchCreated = "match_created"
    case achievementUnlocked = "achievement_unlocked"
    case inviteAccepted = "invite_accepted"

    var id: String { rawValue }
}

struct Achievement: Identifiable, Equatable, Codable {
    let id: String
    let title: String
    let detail: String
    let systemImage: String
}

struct SocialActivity: Identifiable, Equatable, Codable {
    let id: String
    let userID: String
    let userName: String
    let type: ActivityType
    let summary: String
    let metadata: String?
    let createdAt: Date
}

struct ChatMessage: Identifiable, Equatable, Codable {
    let id: String
    let threadID: String
    let senderID: String
    let senderName: String
    let text: String
    let createdAt: Date
}

struct ChatThread: Identifiable, Equatable, Codable {
    let id: String
    let title: String
    let participantIDs: [String]
    var messages: [ChatMessage]
    var isLobbyThread: Bool
}

struct FriendProfile: Identifiable, Equatable, Codable {
    let id: String
    var username: String
    var displayName: String
    var avatarURL: String?
    var availability: FriendAvailability
    var rating: Int?
    var xp: Int
    var level: Int
    var winStreak: Int
    var lastPlayedAt: Date?
    var lastActiveAt: Date

    var tier: RankTier {
        let rating = rating ?? 0
        switch rating {
        case ..<900:
            return .bronze
        case ..<1100:
            return .silver
        case ..<1300:
            return .gold
        default:
            return .platinum
        }
    }

    var initials: String {
        let pieces = displayName.split(separator: " ").prefix(2)
        let letters = pieces.compactMap { $0.first }.map(String.init).joined()
        return letters.isEmpty ? String(displayName.prefix(1)).uppercased() : letters.uppercased()
    }

    enum CodingKeys: String, CodingKey {
        case id
        case username
        case displayName
        case avatarURL
        case availability
        case rating
        case xp
        case level
        case winStreak
        case lastPlayedAt
        case lastActiveAt
    }

    init(
        id: String,
        username: String,
        displayName: String,
        avatarURL: String?,
        availability: FriendAvailability,
        rating: Int?,
        xp: Int = 0,
        level: Int = 1,
        winStreak: Int = 0,
        lastPlayedAt: Date?,
        lastActiveAt: Date
    ) {
        self.id = id
        self.username = username
        self.displayName = displayName
        self.avatarURL = avatarURL
        self.availability = availability
        self.rating = rating
        self.xp = xp
        self.level = level
        self.winStreak = winStreak
        self.lastPlayedAt = lastPlayedAt
        self.lastActiveAt = lastActiveAt
    }

    init(from decoder: Decoder) throws {
        let container = try decoder.container(keyedBy: CodingKeys.self)
        id = try container.decode(String.self, forKey: .id)
        username = try container.decode(String.self, forKey: .username)
        displayName = try container.decode(String.self, forKey: .displayName)
        avatarURL = try container.decodeIfPresent(String.self, forKey: .avatarURL)
        availability = try container.decodeIfPresent(FriendAvailability.self, forKey: .availability) ?? .offline
        rating = try container.decodeIfPresent(Int.self, forKey: .rating)
        xp = try container.decodeIfPresent(Int.self, forKey: .xp) ?? 0
        level = try container.decodeIfPresent(Int.self, forKey: .level) ?? 1
        winStreak = try container.decodeIfPresent(Int.self, forKey: .winStreak) ?? 0
        lastPlayedAt = try container.decodeIfPresent(Date.self, forKey: .lastPlayedAt)
        lastActiveAt = try container.decodeIfPresent(Date.self, forKey: .lastActiveAt) ?? .now
    }
}

struct FriendRequest: Identifiable, Equatable, Codable {
    let id: String
    let userID: String
    let friendID: String
    var status: FriendRequestStatus
    var direction: FriendRequestDirection
    let createdAt: Date
}

struct MatchInvite: Identifiable, Equatable, Codable {
    let id: String
    let matchID: String
    let senderID: String
    let senderName: String
    let receiverID: String
    let receiverName: String
    var status: MatchInviteStatus
    let createdAt: Date
}

struct FriendSuggestion: Identifiable, Equatable {
    let id: String
    let profile: FriendProfile
    let reason: String
}

struct SocialToast: Identifiable, Equatable {
    let id = UUID()
    let message: String
}
