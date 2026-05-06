//
//  Profile.swift
//  Padexa
//

import Foundation

struct Profile: Identifiable, Equatable, Codable {
    let id: String
    var name: String
    var email: String
    var username: String?
    var avatar: String?
    var avatarURL: String?
    var bio: String?
    var rating: Int
    var xp: Int
    var level: Int
    var winStreak: Int
    var achievements: [Achievement]
    var isGuest: Bool

    enum CodingKeys: String, CodingKey {
        case id
        case name
        case email
        case username
        case avatar
        case avatarURL
        case bio
        case rating
        case xp
        case level
        case winStreak
        case achievements
        case isGuest
    }

    init(
        id: String,
        name: String,
        email: String,
        username: String? = nil,
        avatar: String? = nil,
        avatarURL: String? = nil,
        bio: String? = nil,
        rating: Int = 900,
        xp: Int = 0,
        level: Int = 1,
        winStreak: Int = 0,
        achievements: [Achievement] = [],
        isGuest: Bool
    ) {
        self.id = id
        self.name = name
        self.email = email
        self.username = username
        self.avatar = avatar
        self.avatarURL = avatarURL
        self.bio = bio
        self.rating = rating
        self.xp = xp
        self.level = level
        self.winStreak = winStreak
        self.achievements = achievements
        self.isGuest = isGuest
    }

    init(from decoder: Decoder) throws {
        let container = try decoder.container(keyedBy: CodingKeys.self)
        id = try container.decode(String.self, forKey: .id)
        name = try container.decode(String.self, forKey: .name)
        email = try container.decode(String.self, forKey: .email)
        username = try container.decodeIfPresent(String.self, forKey: .username)
        avatar = try container.decodeIfPresent(String.self, forKey: .avatar)
        avatarURL = try container.decodeIfPresent(String.self, forKey: .avatarURL)
        bio = try container.decodeIfPresent(String.self, forKey: .bio)
        rating = try container.decodeIfPresent(Int.self, forKey: .rating) ?? 900
        xp = try container.decodeIfPresent(Int.self, forKey: .xp) ?? 0
        level = try container.decodeIfPresent(Int.self, forKey: .level) ?? 1
        winStreak = try container.decodeIfPresent(Int.self, forKey: .winStreak) ?? 0
        achievements = try container.decodeIfPresent([Achievement].self, forKey: .achievements) ?? []
        isGuest = try container.decode(Bool.self, forKey: .isGuest)
    }
}
