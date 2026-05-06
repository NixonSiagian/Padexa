//
//  AuthUser.swift
//  Padexa
//

import Foundation

struct AuthUser: Codable, Equatable, Identifiable, Hashable {
    let id: String
    var name: String
    let email: String
}
