//
//  LoginView.swift
//  Padexa
//

import AuthenticationServices
import SwiftUI

struct LoginView: View {
    @EnvironmentObject private var authViewModel: AuthViewModel
    @EnvironmentObject private var profileViewModel: ProfileViewModel

    @State private var email = ""
    @State private var password = ""

    var body: some View {
        AuthScreenContainer(
            eyebrow: "PADEXA ACCESS",
            title: "Sign in",
            subtitle: "Track matches, manage clubs, and get back on court without a crowded flow.",
            footer: "by Nixon Siagian"
        ) {
            VStack(alignment: .leading, spacing: 14) {
                InputField(icon: "envelope.fill", placeholder: "Email", kind: .email, text: $email)
                InputField(icon: "lock.fill", placeholder: "Password", kind: .password, text: $password)
            }

            if let errorMessage = authViewModel.errorMessage, !errorMessage.isEmpty {
                AuthMessageBanner(message: errorMessage)
            }

            PrimaryButton(title: "Sign in", isLoading: authViewModel.isLoading) {
                Task { await submitLogin() }
            }
            .disabled(authViewModel.isLoading || !canSubmit)
            .opacity(authViewModel.isLoading || !canSubmit ? 0.6 : 1)

            NavigationLink {
                RegisterView()
            } label: {
                Text("Create account")
                    .font(.system(size: 15, weight: .semibold, design: .rounded))
                    .foregroundStyle(.white)
                    .frame(maxWidth: .infinity)
                    .padding(.vertical, 6)
            }
            .simultaneousGesture(TapGesture().onEnded {
                authViewModel.clearError()
            })

            AuthDivider()

            SignInWithAppleButton(.signIn) { request in
                authViewModel.configureAppleSignInRequest(request)
            } onCompletion: { result in
                handleAppleSignIn(result)
            }
            .signInWithAppleButtonStyle(.white)
            .frame(height: 58)
            .clipShape(RoundedRectangle(cornerRadius: 20, style: .continuous))
            .disabled(authViewModel.isLoading)
            .opacity(authViewModel.isLoading ? 0.6 : 1)

            OutlineGlassButton(
                title: "Continue with Google",
                systemImage: "globe",
                isLoading: authViewModel.isLoading
            ) {
                Task { await submitGoogle() }
            }
            .disabled(authViewModel.isLoading)
            .opacity(authViewModel.isLoading ? 0.6 : 1)
        }
        .navigationBarTitleDisplayMode(.inline)
        .toolbar(.hidden, for: .navigationBar)
    }

    private var canSubmit: Bool {
        !email.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty && !password.isEmpty
    }

    private func submitLogin() async {
        do {
            try await authViewModel.login(email: email, password: password)
            syncProfileFromAuth()
        } catch {
            return
        }
    }

    private func submitGoogle() async {
        do {
            try await authViewModel.signInWithGoogle()
            syncProfileFromAuth()
        } catch {
            return
        }
    }

    private func handleAppleSignIn(_ result: Result<ASAuthorization, Error>) {
        Task {
            do {
                try await authViewModel.handleAppleSignInResult(result)
                syncProfileFromAuth()
            } catch {
                return
            }
        }
    }

    private func syncProfileFromAuth() {
        guard let user = authViewModel.currentUser else { return }
        Task {
            await profileViewModel.syncAuthenticatedProfile(user: user)
        }
    }
}

#Preview {
    NavigationStack {
        LoginView()
            .environmentObject(AuthViewModel())
            .environmentObject(ProfileViewModel())
    }
}
