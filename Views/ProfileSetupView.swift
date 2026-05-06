//
//  ProfileSetupView.swift
//  Padexa
//

import SwiftUI

struct ProfileSetupView: View {
    @EnvironmentObject private var profileViewModel: ProfileViewModel
    @EnvironmentObject private var playerStore: PlayerStore
    @State private var name: String = ""

    var body: some View {
        ZStack {
            PadexaTheme.background.ignoresSafeArea()

            VStack(alignment: .leading, spacing: 16) {
                Text("Welcome to Padexa")
                    .font(.system(size: 30, weight: .bold, design: .rounded))
                    .foregroundStyle(PadexaTheme.textPrimary)
                Text("Create your profile to start tracking matches.")
                    .foregroundStyle(PadexaTheme.textSecondary)

                TextField("Your name", text: $name)
                    .textInputAutocapitalization(.words)
                    .padding(12)
                    .background(PadexaTheme.surface)
                    .clipShape(RoundedRectangle(cornerRadius: PadexaTheme.cornerRadiusSmall, style: .continuous))
                    .foregroundStyle(PadexaTheme.textPrimary)

                Button {
                    continueAsGuest()
                } label: {
                    Text("Continue as Guest")
                        .frame(maxWidth: .infinity)
                        .padding(.vertical, 14)
                }
                .buttonStyle(.bordered)
                .tint(PadexaTheme.textSecondary)

                Button {
                    saveProfile()
                } label: {
                    Text("Save Profile")
                        .font(.system(size: 16, weight: .bold))
                        .foregroundStyle(.black)
                        .frame(maxWidth: .infinity)
                        .padding(.vertical, 14)
                        .background(PadexaTheme.primaryGreen)
                        .clipShape(RoundedRectangle(cornerRadius: PadexaTheme.cornerRadiusMedium, style: .continuous))
                }
                .buttonStyle(ScaleTapButtonStyle())
                .disabled(trimmedName.isEmpty)
                .opacity(trimmedName.isEmpty ? 0.5 : 1)
            }
            .padding(PadexaTheme.horizontalPadding)
        }
    }

    private var trimmedName: String {
        name.trimmingCharacters(in: .whitespacesAndNewlines)
    }

    private func continueAsGuest() {
        let fallback = trimmedName.isEmpty ? "Guest" : trimmedName
        profileViewModel.saveProfile(name: fallback, isGuest: true)
    }

    private func saveProfile() {
        profileViewModel.saveProfile(name: trimmedName, isGuest: false)
        playerStore.saveRegisteredProfilePlayerIfNeeded(name: trimmedName)
    }
}

#Preview {
    ProfileSetupView()
        .environmentObject(ProfileViewModel())
        .environmentObject(PlayerStore())
}
