//
//  LandingView.swift
//  Padexa
//

import AuthenticationServices
import SwiftUI

struct LandingView: View {
    @EnvironmentObject private var authViewModel: AuthViewModel
    @EnvironmentObject private var profileViewModel: ProfileViewModel

    @State private var alertMessage: String?
    @State private var showAlert = false

    var body: some View {
        NavigationStack {
            ZStack {
                authBackground

                ScrollView(showsIndicators: false) {
                    VStack(alignment: .leading, spacing: 28) {
                        VStack(alignment: .leading, spacing: 12) {
                            Text("Padexa")
                                .font(.system(size: 40, weight: .bold, design: .rounded))
                                .foregroundStyle(.white)

                            Text("Play, track, share, and grow your padel community in one place.")
                                .font(.system(size: 17, weight: .medium))
                                .foregroundStyle(PadexaTheme.textSecondary)
                        }
                        .padding(.top, 36)

                        VStack(alignment: .leading, spacing: 14) {
                            AuthFeatureRow(icon: "person.3.fill", title: "Clubs", subtitle: "Create clubs, manage requests, and build your player base.")
                            AuthFeatureRow(icon: "sportscourt.fill", title: "Matches", subtitle: "Run live scoreboards and save polished post-match cards.")
                            AuthFeatureRow(icon: "sparkles", title: "Pro Upgrade", subtitle: "Unlock advanced stats, themes, and custom scoreboards.")
                        }
                        .padding(20)
                        .background(Color.white.opacity(0.05))
                        .overlay(
                            RoundedRectangle(cornerRadius: 24, style: .continuous)
                                .stroke(Color.white.opacity(0.08), lineWidth: 1)
                        )
                        .clipShape(RoundedRectangle(cornerRadius: 24, style: .continuous))

                        VStack(spacing: 14) {
                            NavigationLink {
                                LoginView()
                            } label: {
                                Text("Login")
                                    .font(.system(size: 16, weight: .bold))
                                    .foregroundStyle(.black)
                                    .frame(maxWidth: .infinity)
                                    .padding(.vertical, 14)
                                    .background(
                                        LinearGradient(
                                            colors: [Color(hex: "22C55E"), Color(hex: "34D399")],
                                            startPoint: .topLeading,
                                            endPoint: .bottomTrailing
                                        )
                                    )
                                    .clipShape(RoundedRectangle(cornerRadius: 20, style: .continuous))
                            }
                            .buttonStyle(ScaleTapButtonStyle())

                            NavigationLink {
                                RegisterView()
                            } label: {
                                Text("Register")
                                    .font(.system(size: 16, weight: .semibold))
                                    .foregroundStyle(.white)
                                    .frame(maxWidth: .infinity)
                                    .padding(.vertical, 14)
                                    .background(Color.white.opacity(0.06))
                                    .overlay(
                                        RoundedRectangle(cornerRadius: 20, style: .continuous)
                                            .stroke(Color.white.opacity(0.08), lineWidth: 1)
                                    )
                                    .clipShape(RoundedRectangle(cornerRadius: 20, style: .continuous))
                            }
                            .buttonStyle(ScaleTapButtonStyle())

                            SignInWithAppleButton(.continue) { request in
                                authViewModel.configureAppleSignInRequest(request)
                            } onCompletion: { result in
                                handleAppleSignIn(result)
                            }
                            .signInWithAppleButtonStyle(.white)
                            .frame(height: 54)
                            .clipShape(RoundedRectangle(cornerRadius: 20, style: .continuous))
                            .disabled(authViewModel.isLoading)
                            .opacity(authViewModel.isLoading ? 0.65 : 1)

                            OutlineGlassButton(title: "Continue with Google", systemImage: "globe") {
                                Task { await handleGoogleSignIn() }
                            }
                            .disabled(authViewModel.isLoading)
                            .opacity(authViewModel.isLoading ? 0.65 : 1)

                            Text("© 2026 Padexa • Built by Nixon Siagian")
                                .font(.system(size: 12, weight: .medium))
                                .foregroundStyle(PadexaTheme.textMuted)
                                .frame(maxWidth: .infinity, alignment: .center)
                        }
                    }
                    .padding(.horizontal, PadexaTheme.horizontalPadding)
                    .padding(.bottom, 28)
                }
            }
            .alert("Sign In Failed", isPresented: $showAlert) {
                Button("OK", role: .cancel) {}
            } message: {
                Text(alertMessage ?? "Something went wrong.")
            }
        }
    }

    private var authBackground: some View {
        LinearGradient(
            colors: [Color(hex: "0F172A"), Color.black, Color(hex: "102033")],
            startPoint: .topLeading,
            endPoint: .bottomTrailing
        )
        .overlay(alignment: .topTrailing) {
            Circle()
                .fill(PadexaTheme.primaryGreen.opacity(0.14))
                .frame(width: 280, height: 280)
                .blur(radius: 44)
                .offset(x: 80, y: -40)
        }
        .ignoresSafeArea()
    }

    private func handleAppleSignIn(_ result: Result<ASAuthorization, Error>) {
        Task {
            do {
                try await authViewModel.handleAppleSignInResult(result)
                syncProfileFromAuth()
            } catch {
                alertMessage = (error as? LocalizedError)?.errorDescription ?? error.localizedDescription
                showAlert = true
            }
        }
    }

    private func syncProfileFromAuth() {
        guard let user = authViewModel.currentUser else { return }
        Task {
            await profileViewModel.syncAuthenticatedProfile(user: user)
        }
    }

    private func handleGoogleSignIn() async {
        do {
            try await authViewModel.signInWithGoogle()
            syncProfileFromAuth()
        } catch {
            alertMessage = (error as? LocalizedError)?.errorDescription ?? error.localizedDescription
            showAlert = true
        }
    }
}

private struct AuthFeatureRow: View {
    let icon: String
    let title: String
    let subtitle: String

    var body: some View {
        HStack(alignment: .top, spacing: 14) {
            Image(systemName: icon)
                .font(.system(size: 18, weight: .semibold))
                .foregroundStyle(PadexaTheme.primaryGreen)
                .frame(width: 38, height: 38)
                .background(Color.white.opacity(0.06))
                .clipShape(RoundedRectangle(cornerRadius: 12, style: .continuous))

            VStack(alignment: .leading, spacing: 4) {
                Text(title)
                    .font(.system(size: 15, weight: .semibold))
                    .foregroundStyle(.white)
                Text(subtitle)
                    .font(.system(size: 13, weight: .medium))
                    .foregroundStyle(PadexaTheme.textSecondary)
            }
        }
    }
}
