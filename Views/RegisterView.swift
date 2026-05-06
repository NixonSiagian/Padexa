//
//  RegisterView.swift
//  Padexa
//

import SwiftUI

struct RegisterView: View {
    @EnvironmentObject private var authViewModel: AuthViewModel

    @State private var email = ""
    @State private var shouldShowVerification = false

    var body: some View {
        AuthScreenContainer(
            eyebrow: "NEW ACCOUNT",
            title: "Create account",
            subtitle: "Start with your email and we’ll send a secure one-time code through Supabase.",
            footer: "by Nixon Siagian"
        ) {
            VStack(alignment: .leading, spacing: 14) {
                InputField(icon: "envelope.fill", placeholder: "Email", kind: .email, text: $email)

                Text("We’ll send a 6-digit verification code to this email.")
                    .font(.system(size: 13, weight: .medium, design: .rounded))
                    .foregroundStyle(PadexaTheme.textSecondary)

                if authViewModel.isOTPCooldownActive {
                    Text("Wait \(authViewModel.otpCooldownRemaining)s before requesting another code.")
                        .font(.system(size: 12, weight: .semibold, design: .rounded))
                        .foregroundStyle(PadexaTheme.primaryGreen)
                }
            }

            if let errorMessage = authViewModel.errorMessage, !errorMessage.isEmpty {
                AuthMessageBanner(message: errorMessage)
            }

            PrimaryButton(title: primaryButtonTitle, isLoading: authViewModel.isLoading) {
                Task { await sendCode() }
            }
            .disabled(authViewModel.isLoading || !canSubmit || authViewModel.isOTPCooldownActive)
            .opacity(authViewModel.isLoading || !canSubmit || authViewModel.isOTPCooldownActive ? 0.6 : 1)

            EmptyView()
                .navigationDestination(isPresented: $shouldShowVerification) {
                    OTPVerificationView(email: sanitizedEmail)
                }

            NavigationLink {
                LoginView()
            } label: {
                Text("Back to sign in")
                    .font(.system(size: 15, weight: .semibold, design: .rounded))
                    .foregroundStyle(.white)
                    .frame(maxWidth: .infinity)
                    .padding(.vertical, 6)
            }
            .simultaneousGesture(TapGesture().onEnded {
                authViewModel.clearError()
            })
        }
        .navigationTitle("")
        .navigationBarTitleDisplayMode(.inline)
        .toolbar(.visible, for: .navigationBar)
        .toolbarBackground(.hidden, for: .navigationBar)
    }

    private var sanitizedEmail: String {
        email.trimmingCharacters(in: .whitespacesAndNewlines).lowercased()
    }

    private var canSubmit: Bool {
        !sanitizedEmail.isEmpty
    }

    private var primaryButtonTitle: String {
        authViewModel.isOTPCooldownActive ? "Wait \(authViewModel.otpCooldownRemaining)s" : "Send Code"
    }

    private func sendCode() async {
        do {
            try await authViewModel.sendRegistrationCode(email: sanitizedEmail)
            withAnimation(.easeInOut(duration: 0.3)) {
                shouldShowVerification = true
            }
        } catch {
            return
        }
    }
}

#Preview {
    NavigationStack {
        RegisterView()
            .environmentObject(AuthViewModel())
    }
}
