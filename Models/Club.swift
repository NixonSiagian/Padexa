//
//  Club.swift
//  Padexa
//

import Foundation

struct ClubMember: Identifiable, Equatable, Codable, Hashable {
    let id: String
    var name: String
    var email: String
}

struct Club: Identifiable, Equatable, Codable {
    let id: String
    var name: String
    var description: String
    var ownerId: String
    var members: [ClubMember]
    var joinRequests: [ClubMember]
    var isPrivate: Bool

    var memberCountText: String {
        "\(members.count) members"
    }

    var visibilityText: String {
        isPrivate ? "Private club" : "Public club"
    }

    func containsMember(userId: String) -> Bool {
        members.contains(where: { $0.id == userId })
    }

    func containsRequest(userId: String) -> Bool {
        joinRequests.contains(where: { $0.id == userId })
    }
}
