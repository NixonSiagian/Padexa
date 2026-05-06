//
//  AppleSignInService.swift
//  Padexa
//

import AuthenticationServices
import Foundation

enum AppleSignInError: LocalizedError {
    case invalidCredential
    case missingToken

    var errorDescription: String? {
        switch self {
        case .invalidCredential:
            return "Unable to read the Apple sign-in credential."
        case .missingToken:
            return "Apple did not return a valid identity token."
        }
    }
}

struct AppleSignInPayload {
    let idToken: String
    let email: String?
    let name: String?
}

final class AppleSignInService {
    private let defaults = UserDefaults.standard
    private let cacheKey = "padexa.auth.apple.cache"

    func configure(_ request: ASAuthorizationAppleIDRequest) {
        request.requestedScopes = [.fullName, .email]
    }

    func handle(result: Result<ASAuthorization, Error>) throws -> AppleSignInPayload {
        switch result {
        case let .failure(error):
            throw error
        case let .success(authorization):
            guard let credential = authorization.credential as? ASAuthorizationAppleIDCredential else {
                throw AppleSignInError.invalidCredential
            }
            guard let identityTokenData = credential.identityToken,
                  let identityToken = String(data: identityTokenData, encoding: .utf8) else {
                throw AppleSignInError.missingToken
            }

            let userID = credential.user
            let cachedUsers = loadCachedUsers()
            let nameFromCredential = PersonNameComponentsFormatter()
                .string(from: credential.fullName ?? PersonNameComponents())
                .trimmingCharacters(in: .whitespacesAndNewlines)

            let resolvedName = nameFromCredential.isEmpty ? cachedUsers[userID]?.name : nameFromCredential
            let resolvedEmail = credential.email?.trimmingCharacters(in: .whitespacesAndNewlines).lowercased()
                ?? cachedUsers[userID]?.email

            if resolvedName != nil || resolvedEmail != nil {
                var updatedUsers = cachedUsers
                updatedUsers[userID] = CachedAppleUser(name: resolvedName, email: resolvedEmail)
                saveCachedUsers(updatedUsers)
            }

            return AppleSignInPayload(
                idToken: identityToken,
                email: resolvedEmail,
                name: resolvedName
            )
        }
    }

    private struct CachedAppleUser: Codable {
        let name: String?
        let email: String?
    }

    private func loadCachedUsers() -> [String: CachedAppleUser] {
        guard let data = defaults.data(forKey: cacheKey),
              let decoded = try? JSONDecoder().decode([String: CachedAppleUser].self, from: data) else {
            return [:]
        }
        return decoded
    }

    private func saveCachedUsers(_ users: [String: CachedAppleUser]) {
        guard let data = try? JSONEncoder().encode(users) else { return }
        defaults.set(data, forKey: cacheKey)
    }
}
