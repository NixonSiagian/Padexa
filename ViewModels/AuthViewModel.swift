//
//  AuthViewModel.swift
//  Padexa
//

import AuthenticationServices
import Combine
import Foundation

@MainActor
final class AuthViewModel: ObservableObject {
    @Published private(set) var isAuthenticated: Bool = false
    @Published private(set) var currentUser: AuthUser?
    @Published private(set) var token: String = ""
    @Published private(set) var avatarData: Data?

    @Published var isLoading: Bool = false
    @Published var errorMessage: String? = nil
    @Published private(set) var otpCooldownRemaining: Int = 0

    private let service = AuthService()
    private let appleSignInService = AppleSignInService()
    private let defaults = UserDefaults.standard
    private var otpCooldownTask: Task<Void, Never>?

    private enum Keys {
        static let token = "padexa.auth.token"
        static let user = "padexa.auth.user"
        static let avatarData = "padexa.auth.avatarData"
        static let otpCooldownUntil = "padexa.auth.otpCooldownUntil"
    }

    init() {
        Task {
            await loadSession()
        }
        restoreOTPCooldownIfNeeded()
    }

    func clearError() {
        errorMessage = nil
    }

    var isOTPCooldownActive: Bool {
        otpCooldownRemaining > 0
    }

    func login(email: String, password: String) async throws {
        isLoading = true
        defer { isLoading = false }
        errorMessage = nil

        do {
            let result = try await service.login(email: email, password: password)
            login(user: result.user, token: result.token)
        } catch {
            errorMessage = (error as? LocalizedError)?.errorDescription ?? error.localizedDescription
            throw error
        }
    }

    func sendRegistrationCode(email: String) async throws {
        guard !isOTPCooldownActive else {
            let error = AuthServiceError.backend("Wait \(otpCooldownRemaining)s before requesting another code.")
            errorMessage = error.errorDescription
            throw error
        }

        isLoading = true
        defer { isLoading = false }
        errorMessage = nil

        do {
            try await service.sendEmailOTP(email: email)
            startOTPCooldown(seconds: 60)
        } catch {
            errorMessage = (error as? LocalizedError)?.errorDescription ?? error.localizedDescription
            throw error
        }
    }

    func verifyRegistrationCode(email: String, token: String) async throws {
        isLoading = true
        defer { isLoading = false }
        errorMessage = nil

        do {
            let result = try await service.verifyEmailOTP(email: email, token: token)
            login(user: result.user, token: result.token)
        } catch {
            errorMessage = (error as? LocalizedError)?.errorDescription ?? error.localizedDescription
            throw error
        }
    }

    func configureAppleSignInRequest(_ request: ASAuthorizationAppleIDRequest) {
        appleSignInService.configure(request)
    }

    func handleAppleSignInResult(_ result: Result<ASAuthorization, Error>) async throws {
        isLoading = true
        defer { isLoading = false }
        errorMessage = nil

        do {
            let payload = try appleSignInService.handle(result: result)
            let authResponse = try await service.signInWithApple(
                idToken: payload.idToken,
                email: payload.email,
                name: payload.name
            )
            login(user: authResponse.user, token: authResponse.token)
        } catch {
            errorMessage = (error as? LocalizedError)?.errorDescription ?? error.localizedDescription
            throw error
        }
    }

    func signInWithGoogle() async throws {
        isLoading = true
        defer { isLoading = false }
        errorMessage = nil

        do {
            try await service.startGoogleOAuth()
            if let response = try await service.restoreSession() {
                login(user: response.user, token: response.token)
            }
        } catch {
            errorMessage = (error as? LocalizedError)?.errorDescription ?? error.localizedDescription
            throw error
        }
    }

    func handleOpenURL(_ url: URL) async {
        guard url.scheme?.lowercased() == AuthRedirectConfiguration.callbackScheme else {
            return
        }
        do {
            let authResponse = try await service.completeOAuthSession(from: url)
            login(user: authResponse.user, token: authResponse.token)
            errorMessage = nil
        } catch {
            errorMessage = (error as? LocalizedError)?.errorDescription ?? error.localizedDescription
        }
    }

    func login(user: AuthUser, token: String) {
        applyAuthenticatedSession(user: user, token: token)
    }

    func updateAvatarData(_ data: Data?) {
        avatarData = data
        persistSession()
    }

    func logout() {
        Task {
            try? await service.signOut()
            clearSession()
        }
    }

    private func persistSession() {
        defaults.set(token, forKey: Keys.token)
        if let currentUser, let data = try? JSONEncoder().encode(currentUser) {
            defaults.set(data, forKey: Keys.user)
        } else {
            defaults.removeObject(forKey: Keys.user)
        }
        if let avatarData {
            defaults.set(avatarData, forKey: Keys.avatarData)
        } else {
            defaults.removeObject(forKey: Keys.avatarData)
        }
    }

    private func applyAuthenticatedSession(user: AuthUser, token: String) {
        self.currentUser = user
        self.token = token
        persistSession()
        isAuthenticated = true
    }

    private func loadSession() async {
        avatarData = defaults.data(forKey: Keys.avatarData)

        do {
            guard let response = try await service.restoreSession() else {
                clearSession(clearAvatar: false)
                avatarData = defaults.data(forKey: Keys.avatarData)
                return
            }
            applyAuthenticatedSession(user: response.user, token: response.token)
        } catch {
            errorMessage = (error as? LocalizedError)?.errorDescription ?? error.localizedDescription
            clearSession(clearAvatar: false)
        }
    }

    private func clearSession(clearAvatar: Bool = true) {
        token = ""
        currentUser = nil
        if clearAvatar {
            avatarData = nil
            defaults.removeObject(forKey: Keys.avatarData)
        }
        defaults.removeObject(forKey: Keys.token)
        defaults.removeObject(forKey: Keys.user)
        isAuthenticated = false
    }

    private func startOTPCooldown(seconds: Int) {
        startOTPCooldown(until: Date().addingTimeInterval(TimeInterval(seconds)))
    }

    private func restoreOTPCooldownIfNeeded() {
        guard let expiration = defaults.object(forKey: Keys.otpCooldownUntil) as? Date else { return }
        guard expiration > Date() else {
            defaults.removeObject(forKey: Keys.otpCooldownUntil)
            return
        }
        startOTPCooldown(until: expiration)
    }

    private func startOTPCooldown(until expiration: Date) {
        defaults.set(expiration, forKey: Keys.otpCooldownUntil)
        otpCooldownTask?.cancel()
        updateOTPCooldownRemaining(until: expiration)

        otpCooldownTask = Task { [weak self] in
            while let self {
                let shouldContinue = self.tickOTPCooldown(until: expiration)
                if !shouldContinue {
                    break
                }
                try? await Task.sleep(for: .seconds(1))
            }
        }
    }

    private func tickOTPCooldown(until expiration: Date) -> Bool {
        updateOTPCooldownRemaining(until: expiration)
        return otpCooldownRemaining > 0
    }

    private func updateOTPCooldownRemaining(until expiration: Date) {
        let remaining = max(Int(ceil(expiration.timeIntervalSinceNow)), 0)
        otpCooldownRemaining = remaining

        if remaining == 0 {
            defaults.removeObject(forKey: Keys.otpCooldownUntil)
            otpCooldownTask?.cancel()
            otpCooldownTask = nil
        }
    }
}
