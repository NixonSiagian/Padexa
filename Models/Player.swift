//
//  Player.swift
//  Padexa
//

import Foundation

struct Player: Identifiable, Equatable, Codable {
    let id: UUID
    var name: String
    var isGuest: Bool
    var username: String? = nil
    var avatarURL: String? = nil
    var rating: Int? = nil
}
