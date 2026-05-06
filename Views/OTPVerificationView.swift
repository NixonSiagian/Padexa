//
//  OTPVerificationView.swift
//  Padexa
//

import SwiftUI

struct OTPVerificationView: View {
    @EnvironmentObject private var authViewModel: AuthViewModel
    @EnvironmentObject private var profileViewModel: ProfileViewModel

    let email: String

    @State private var digits = Array(repeating: "", count: 6)

    var body: some View {
        AuthScreenContainer(
            eyebrow: "VERIFY EMAIL",
            title: "Enter Code",
            subtitle: "Type the 6-digit code sent to \(email).",
            footer: "by Nixon Siagian"
        ) {
            VStack(alignment: .leading, spacing: 14) {
                OTPCodeField(digits: $digits)

                Text("Code expires based on your Supabase email OTP policy.")
                    .font(.system(size: 13, weight: .medium, design: .rounded))
                    .foregroundStyle(PadexaTheme.textSecondary)

                if authViewModel.isOTPCooldownActive {
                    Text("Resend available in \(authViewModel.otpCooldownRemaining)s.")
                        .font(.system(size: 12, weight: .semibold, design: .rounded))
                        .foregroundStyle(PadexaTheme.primaryGreen)
                }
            }

            if let errorMessage = authViewModel.errorMessage, !errorMessage.isEmpty {
                AuthMessageBanner(message: errorMessage)
            }

            PrimaryButton(title: "Verify", isLoading: authViewModel.isLoading) {
                Task { await verifyCode() }
            }
            .disabled(authViewModel.isLoading || verificationCode.count != 6)
            .opacity(authViewModel.isLoading || verificationCode.count != 6 ? 0.6 : 1)

            OutlineGlassButton(
                title: resendButtonTitle,
                systemImage: "paperplane",
                isLoading: authViewModel.isLoading
            ) {
                Task { await resendCode() }
            }
            .disabled(authViewModel.isLoading || authViewModel.isOTPCooldownActive)
            .opacity(authViewModel.isLoading || authViewModel.isOTPCooldownActive ? 0.6 : 1)
        }
        .navigationTitle("")
        .navigationBarTitleDisplayMode(.inline)
        .toolbar(.visible, for: .navigationBar)
        .toolbarBackground(.hidden, for: .navigationBar)
    }

    private var verificationCode: String {
        digits.joined()
    }

    private var resendButtonTitle: String {
        authViewModel.isOTPCooldownActive ? "Wait \(authViewModel.otpCooldownRemaining)s" : "Resend code"
    }

    private func verifyCode() async {
        do {
            try await authViewModel.verifyRegistrationCode(email: email, token: verificationCode)
            syncProfileFromAuth()
        } catch {
            return
        }
    }

    private func resendCode() async {
        do {
            try await authViewModel.sendRegistrationCode(email: email)
        } catch {
            return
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
        OTPVerificationView(email: "player@padexa.app")
            .environmentObject(AuthViewModel())
            .environmentObject(ProfileViewModel())
    }
}
