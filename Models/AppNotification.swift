//
//  AppNotification.swift
//  Padexa
//

import Foundation

struct AppNotification: Identifiable, Equatable, Codable {
    let id: String
    let title: String
    let message: String
    let category: String?
    var isRead: Bool
    let createdAt: Date

    enum CodingKeys: String, CodingKey {
        case id
        case title
        case message
        case category
        case isRead
        case createdAt
    }

    init(id: String, title: String, message: String, category: String? = nil, isRead: Bool, createdAt: Date) {
        self.id = id
        self.title = title
        self.message = message
        self.category = category
        self.isRead = isRead
        self.createdAt = createdAt
    }

    init(from decoder: Decoder) throws {
        let container = try decoder.container(keyedBy: CodingKeys.self)
        id = try container.decode(String.self, forKey: .id)
        title = try container.decode(String.self, forKey: .title)
        message = try container.decode(String.self, forKey: .message)
        category = try container.decodeIfPresent(String.self, forKey: .category)
        isRead = try container.decode(Bool.self, forKey: .isRead)
        createdAt = try container.decode(Date.self, forKey: .createdAt)
    }
}
