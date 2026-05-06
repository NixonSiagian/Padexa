//
//  AuthService.swift
//  Padexa
//

import AuthenticationServices
import Foundation
import Supabase
import UIKit

enum AuthServiceError: LocalizedError {
    case invalidResponse
    case missingSession
    case missingEmail
    case profileSyncFailed
    case backend(String)

    var errorDescription: String? {
        switch self {
        case .invalidResponse:
            return "Invalid server response."
        case .missingSession:
            return "No active session was returned."
        case .missingEmail:
            return "No email was returned for this account."
        case .profileSyncFailed:
            return "Authenticated, but failed to sync the user profile."
        case let .backend(message):
            return message
        }
    }
}

struct AuthResponseBody: Codable {
    let token: String
    let user: AuthUser
}

final class AuthService {
    private let client = SupabaseService.shared.client
    private let profileService = ProfileService()

    func login(email: String, password: String) async throws -> AuthResponseBody {
        let session = try await client.auth.signIn(
            email: email.trimmingCharacters(in: .whitespacesAndNewlines),
            password: password
        )
        return try await buildAuthResponse(from: session)
    }

    func sendEmailOTP(email: String) async throws {
        let cleanEmail = email.trimmingCharacters(in: .whitespacesAndNewlines).lowercased()
        try await client.auth.signInWithOTP(
            email: cleanEmail,
            redirectTo: AuthRedirectConfiguration.redirectURL
        )
    }

    func verifyEmailOTP(email: String, token: String) async throws -> AuthResponseBody {
        let cleanEmail = email.trimmingCharacters(in: .whitespacesAndNewlines).lowercased()
        let cleanToken = token.trimmingCharacters(in: .whitespacesAndNewlines)
        let response = try await client.auth.verifyOTP(
            email: cleanEmail,
            token: cleanToken,
            type: .email
        )
        guard let session = response.session else {
            throw AuthServiceError.missingSession
        }
        let authResponse = try await buildAuthResponse(from: session)
        _ = try await profileService.upsertProfile(
            id: authResponse.user.id,
            name: authResponse.user.name,
            email: authResponse.user.email
        )
        return authResponse
    }

    func signOut() async throws {
        try await client.auth.signOut()
    }

    func restoreSession() async throws -> AuthResponseBody? {
        guard client.auth.currentSession != nil else { return nil }
        let session = try await client.auth.session
        return try await buildAuthResponse(from: session)
    }

    func signInWithApple(idToken: String, email: String?, name: String?) async throws -> AuthResponseBody {
        let session = try await client.auth.signInWithIdToken(
            credentials: .init(
                provider: .apple,
                idToken: idToken
            )
        )
        let authResponse = try await buildAuthResponse(from: session, preferredName: name, preferredEmail: email)
        _ = try await profileService.upsertProfile(
            id: authResponse.user.id,
            name: authResponse.user.name,
            email: authResponse.user.email
        )
        return authResponse
    }

    func startGoogleOAuth() async throws {
        let presentationContextProvider = OAuthPresentationContextProvider()
        _ = try await client.auth.signInWithOAuth(
            provider: .google,
            redirectTo: AuthRedirectConfiguration.redirectURL
        ) { (webSession: ASWebAuthenticationSession) in
            webSession.prefersEphemeralWebBrowserSession = false
            webSession.presentationContextProvider = presentationContextProvider
        }
    }

    func completeOAuthSession(from url: URL) async throws -> AuthResponseBody {
        let session = try await client.auth.session(from: url)
        let authResponse = try await buildAuthResponse(from: session)
        _ = try await profileService.upsertProfile(
            id: authResponse.user.id,
            name: authResponse.user.name,
            email: authResponse.user.email
        )
        return authResponse
    }

    private func buildAuthResponse(
        from session: Session,
        preferredName: String? = nil,
        preferredEmail: String? = nil
    ) async throws -> AuthResponseBody {
        let userID = session.user.id.uuidString
        let baseEmail = preferredEmail ?? session.user.email
        guard let email = baseEmail?.trimmingCharacters(in: .whitespacesAndNewlines).lowercased(), !email.isEmpty else {
            throw AuthServiceError.missingEmail
        }

        let profile = try? await profileService.fetchProfile(id: userID)
        let user = AuthUser(
            id: userID,
            name: resolvedName(from: session, profileName: profile?.name, preferredName: preferredName),
            email: profile?.email ?? email
        )

        return AuthResponseBody(token: session.accessToken, user: user)
    }

    private func resolvedName(from session: Session, profileName: String?, preferredName: String?) -> String {
        if let preferredName, !preferredName.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty {
            return preferredName.trimmingCharacters(in: .whitespacesAndNewlines)
        }
        if let profileName, !profileName.isEmpty {
            return profileName
        }
        if case let .string(metadataName)? = session.user.userMetadata["name"], !metadataName.isEmpty {
            return metadataName
        }
        if let email = session.user.email, let prefix = email.split(separator: "@").first, !prefix.isEmpty {
            return String(prefix)
        }
        return "Padexa Player"
    }
}

private final class OAuthPresentationContextProvider: NSObject, ASWebAuthenticationPresentationContextProviding {
    func presentationAnchor(for session: ASWebAuthenticationSession) -> ASPresentationAnchor {
        let windowScenes = UIApplication.shared.connectedScenes.compactMap { scene in
            scene as? UIWindowScene
        }

        if let keyWindow = windowScenes
            .flatMap(\.windows)
            .first(where: \.isKeyWindow) {
            return keyWindow
        }

        guard let windowScene = windowScenes.first else {
            return UIWindow(frame: .zero)
        }

        return ASPresentationAnchor(windowScene: windowScene)
    }
}
