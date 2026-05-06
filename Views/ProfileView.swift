//
//  ProfileView.swift
//  Padexa
//

import PhotosUI
import SwiftUI

struct ProfileView: View {
    @EnvironmentObject private var authViewModel: AuthViewModel
    @EnvironmentObject private var profileViewModel: ProfileViewModel
    @EnvironmentObject private var matchStore: MatchStore
    @EnvironmentObject private var socialStore: SocialStore
    @Environment(\.dismiss) private var dismiss

    @State private var name: String = ""
    @State private var bio: String = ""
    @State private var selectedAvatar: String = "person.fill"
    @State private var photoItem: PhotosPickerItem?
    @State private var avatarImageData: Data?
    @State private var isVerified = true

    @State private var showAvatarOptions = false
    @State private var showEditSheet = false
    @State private var showSaveConfirmation = false
    @State private var isPhotoPickerPresented = false

    private let avatarOptions: [String] = [
        "person.fill",
        "person.crop.circle.fill",
        "figure.tennis",
        "figure.pickleball",
        "sportscourt.fill",
        "bolt.heart.fill",
        "star.fill",
        "flame.fill"
    ]

    var body: some View {
        ZStack {
            profileBackground

            ScrollView(showsIndicators: false) {
                VStack(spacing: 24) {
                    ProfileHeaderCard(
                        avatarSymbol: selectedAvatar,
                        avatarImageData: currentAvatarData,
                        avatarURL: profileViewModel.profile?.avatarURL,
                        name: displayName,
                        email: displayEmail,
                        isVerified: isVerified,
                        onEdit: { showEditSheet = true }
                    )

                    VStack(spacing: 14) {
                        ProfileSectionTitle("Stats")

                        HStack(spacing: 12) {
                            ProfileStatTile(value: "\(matchStore.matches.count)", label: "Matches", icon: "sportscourt.fill")
                            ProfileStatTile(value: matchStore.winRatePercentDisplay, label: "Win Rate", icon: "trophy.fill")
                            ProfileStatTile(value: "\(profileViewModel.profile?.level ?? 1)", label: "Level", icon: "bolt.fill")
                        }
                    }

                    VStack(spacing: 14) {
                        ProfileSectionTitle("Ranking")
                        HStack(spacing: 12) {
                            ProfileStatTile(value: rankTitle, label: "Tier", icon: "medal.fill")
                            ProfileStatTile(value: "\(profileViewModel.profile?.rating ?? 900)", label: "Rating", icon: "chart.line.uptrend.xyaxis")
                            ProfileStatTile(value: "\(profileViewModel.profile?.winStreak ?? 0)🔥", label: "Streak", icon: "flame.fill")
                        }
                    }

                    if !(profileViewModel.profile?.achievements.isEmpty ?? true) {
                        VStack(spacing: 14) {
                            ProfileSectionTitle("Achievements")
                            ScrollView(.horizontal, showsIndicators: false) {
                                HStack(spacing: 12) {
                                    ForEach(profileViewModel.profile?.achievements ?? []) { achievement in
                                        AchievementBadgeView(achievement: achievement)
                                    }
                                }
                            }
                        }
                    }

                    VStack(spacing: 14) {
                        ProfileSectionTitle("Activity")
                        VStack(spacing: 10) {
                            ForEach(profileActivities.prefix(3)) { activity in
                                VStack(alignment: .leading, spacing: 6) {
                                    Text(activity.summary)
                                        .font(.system(size: 14, weight: .semibold))
                                        .foregroundStyle(.white)
                                    if let metadata = activity.metadata {
                                        Text(metadata)
                                            .font(.system(size: 12, weight: .medium))
                                            .foregroundStyle(PadexaTheme.textSecondary)
                                    }
                                }
                                .frame(maxWidth: .infinity, alignment: .leading)
                                .padding(14)
                                .background(Color.white.opacity(0.05))
                                .clipShape(RoundedRectangle(cornerRadius: 16, style: .continuous))
                            }
                        }
                    }

                    VStack(spacing: 14) {
                        ProfileSectionTitle("Settings")

                        VStack(spacing: 0) {
                            SettingsRow(
                                icon: "pencil.line",
                                title: "Edit Profile",
                                subtitle: "Update your name and profile details",
                                action: { showEditSheet = true }
                            )

                            SettingsRowDivider()

                            SettingsRow(
                                icon: "person.crop.circle.badge.plus",
                                title: "Change Avatar",
                                subtitle: "Switch icon style or choose a photo",
                                action: { showAvatarOptions = true }
                            )

                            SettingsRowDivider()

                            SettingsRow(
                                icon: "lock.shield",
                                title: "Privacy & Security",
                                subtitle: isVerified ? "Your account is secured" : "Verify your email to secure the account",
                                action: {}
                            )
                        }
                        .profileCard()
                    }

                    VStack(spacing: 14) {
                        ProfileSectionTitle("Account")

                        VStack(spacing: 16) {
                            AccountStatusRow(email: displayEmail, isVerified: isVerified)

                            Button(role: .destructive) {
                                authViewModel.logout()
                                profileViewModel.clearProfile()
                                dismiss()
                            } label: {
                                HStack(spacing: 10) {
                                    Image(systemName: "rectangle.portrait.and.arrow.right")
                                        .font(.system(size: 14, weight: .semibold))
                                    Text("Logout")
                                        .font(.system(size: 15, weight: .semibold))
                                }
                                .foregroundStyle(Color.red.opacity(0.92))
                                .frame(maxWidth: .infinity)
                                .padding(.vertical, 12)
                                .background(Color.white.opacity(0.04))
                                .clipShape(RoundedRectangle(cornerRadius: 16, style: .continuous))
                            }
                            .buttonStyle(ScaleTapButtonStyle())
                        }
                        .profileCard()
                    }
                }
                .padding(.horizontal, PadexaTheme.horizontalPadding)
                .padding(.top, 16)
                .padding(.bottom, 48)
            }
        }
        .navigationTitle("Profile")
        .padexaNavigationChrome()
        .toolbar {
            ToolbarItem(placement: .topBarTrailing) {
                Button("Save") {
                    Task {
                        await saveProfile()
                    }
                }
                .font(.system(size: 15, weight: .semibold))
                .disabled(!canSave)
                .opacity(canSave ? 1 : 0.45)
            }
        }
        .onAppear(perform: hydrateFields)
        .sheet(isPresented: $showEditSheet) {
            ProfileEditSheet(name: $name, bio: $bio)
                .presentationDetents([.medium])
                .presentationDragIndicator(.visible)
        }
        .confirmationDialog("Change Avatar", isPresented: $showAvatarOptions) {
            Button("Choose From Photos") {
                isPhotoPickerPresented = true
            }

            ForEach(avatarOptions, id: \.self) { icon in
                Button(iconLabel(for: icon)) {
                    selectedAvatar = icon
                    avatarImageData = nil
                }
            }

            Button("Cancel", role: .cancel) {}
        }
        .photosPicker(isPresented: $isPhotoPickerPresented, selection: $photoItem, matching: .images)
        .alert("Saved", isPresented: $showSaveConfirmation) {
            Button("OK", role: .cancel) {}
        } message: {
            Text("Your profile has been updated.")
        }
        .onChange(of: photoItem) { _, newItem in
            guard let newItem else { return }
            Task {
                if let data = try? await newItem.loadTransferable(type: Data.self) {
                    await MainActor.run {
                        avatarImageData = data
                        authViewModel.updateAvatarData(data)
                    }
                }
            }
        }
    }

    private var profileBackground: some View {
        LinearGradient(
            colors: [PadexaTheme.background, Color.black, Color(red: 8 / 255, green: 14 / 255, blue: 24 / 255)],
            startPoint: .topLeading,
            endPoint: .bottomTrailing
        )
        .overlay(alignment: .topTrailing) {
            Circle()
                .fill(Color(hex: "22C55E").opacity(0.12))
                .frame(width: 260, height: 260)
                .blur(radius: 44)
                .offset(x: 80, y: -40)
        }
        .overlay(alignment: .topLeading) {
            Circle()
                .fill(Color.white.opacity(0.05))
                .frame(width: 180, height: 180)
                .blur(radius: 36)
                .offset(x: -60, y: -70)
        }
        .ignoresSafeArea()
    }

    private var displayName: String {
        if !name.isEmpty {
            return name
        }
        return profileViewModel.profile?.name ?? authViewModel.currentUser?.name ?? "Player"
    }

    private var rankTitle: String {
        let rating = profileViewModel.profile?.rating ?? 900
        switch rating {
        case ..<900:
            return "Bronze"
        case ..<1100:
            return "Silver"
        case ..<1300:
            return "Gold"
        default:
            return "Platinum"
        }
    }

    private var profileActivities: [SocialActivity] {
        guard let userID = authViewModel.currentUser?.id else { return [] }
        return socialStore.activityFeed.filter { $0.userID == userID }
    }

    private var displayEmail: String {
        profileViewModel.profile?.email ?? authViewModel.currentUser?.email ?? ""
    }

    private var canSave: Bool {
        guard !name.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty else {
            return false
        }
        return hasUnsavedChanges
    }

    private var currentAvatarData: Data? {
        avatarImageData ?? authViewModel.avatarData
    }

    private var hasUnsavedChanges: Bool {
        guard let profile = profileViewModel.profile else { return false }

        let storedAvatarData = UserDefaults.standard.data(forKey: avatarStorageKey(for: profile.id))
        return name != profile.name ||
            bio != (profile.bio ?? "") ||
            selectedAvatar != (profile.avatar ?? "person.fill") ||
            currentAvatarData != storedAvatarData
    }

    private func hydrateFields() {
        if profileViewModel.profile == nil, let user = authViewModel.currentUser {
            profileViewModel.upsertFromAuth(id: user.id, name: user.name, email: user.email)
            Task {
                await profileViewModel.syncAuthenticatedProfile(user: user)
            }
        }

        guard let profile = profileViewModel.profile else { return }

        name = profile.name
        bio = profile.bio ?? ""
        selectedAvatar = profile.avatar ?? "person.fill"
        isVerified = !profile.email.isEmpty
        let storedAvatarData = UserDefaults.standard.data(forKey: avatarStorageKey(for: profile.id))
        avatarImageData = storedAvatarData ?? authViewModel.avatarData
        authViewModel.updateAvatarData(storedAvatarData ?? authViewModel.avatarData)
    }

    private func saveProfile() async {
        guard let profile = profileViewModel.profile else { return }

        var avatarURL = profile.avatarURL
        if let data = currentAvatarData {
            avatarURL = try? await profileViewModel.uploadAvatar(data: data, for: profile.id)
        }

        profileViewModel.saveProfile(
            id: profile.id,
            name: name,
            email: profile.email,
            username: profile.username,
            avatar: selectedAvatar,
            avatarURL: avatarURL,
            bio: bio,
            rating: profile.rating,
            xp: profile.xp,
            level: profile.level,
            winStreak: profile.winStreak,
            achievements: profile.achievements,
            isGuest: profile.isGuest
        )

        let key = avatarStorageKey(for: profile.id)
        if let data = currentAvatarData {
            UserDefaults.standard.set(data, forKey: key)
            authViewModel.updateAvatarData(data)
        } else {
            UserDefaults.standard.removeObject(forKey: key)
            authViewModel.updateAvatarData(nil)
        }

        await profileViewModel.syncProfileToRemote()
        showSaveConfirmation = true
    }

    private func avatarStorageKey(for profileID: String) -> String {
        "padexa.avatar.\(profileID)"
    }

    private func iconLabel(for symbol: String) -> String {
        switch symbol {
        case "person.crop.circle.fill": return "Person Circle"
        case "figure.tennis": return "Tennis"
        case "figure.pickleball": return "Pickleball"
        case "sportscourt.fill": return "Court"
        case "bolt.heart.fill": return "Energy"
        case "star.fill": return "Star"
        case "flame.fill": return "Flame"
        default: return "Default"
        }
    }
}

private struct ProfileHeaderCard: View {
    let avatarSymbol: String
    let avatarImageData: Data?
    let avatarURL: String?
    let name: String
    let email: String
    let isVerified: Bool
    let onEdit: () -> Void

    var body: some View {
        VStack(alignment: .leading, spacing: 18) {
            HStack(alignment: .top) {
                avatarView

                Spacer(minLength: 16)

                Button(action: onEdit) {
                    Text("Edit Profile")
                        .font(.system(size: 13, weight: .semibold))
                        .foregroundStyle(.white)
                        .padding(.horizontal, 14)
                        .padding(.vertical, 9)
                        .background(Color.white.opacity(0.12))
                        .overlay(
                            Capsule()
                                .stroke(Color.white.opacity(0.12), lineWidth: 1)
                        )
                        .clipShape(Capsule())
                }
                .buttonStyle(ScaleTapButtonStyle())
            }

            VStack(alignment: .leading, spacing: 8) {
                HStack(spacing: 8) {
                    Text(name)
                        .font(.system(size: 28, weight: .bold, design: .rounded))
                        .foregroundStyle(.white)
                        .lineLimit(1)
                        .minimumScaleFactor(0.8)

                    if isVerified {
                        Image(systemName: "checkmark.seal.fill")
                            .font(.system(size: 16, weight: .bold))
                            .foregroundStyle(PadexaTheme.primaryGreen)
                    }
                }

                Text(email)
                    .font(.system(size: 15, weight: .medium))
                    .foregroundStyle(Color.white.opacity(0.72))
            }
        }
        .padding(24)
        .background(
            LinearGradient(
                colors: [
                    Color.white.opacity(0.08),
                    Color(hex: "163047").opacity(0.92),
                    Color(hex: "0C1724").opacity(0.96)
                ],
                startPoint: .topLeading,
                endPoint: .bottomTrailing
            )
        )
        .overlay(
            RoundedRectangle(cornerRadius: 24, style: .continuous)
                .stroke(Color.white.opacity(0.08), lineWidth: 1)
        )
        .clipShape(RoundedRectangle(cornerRadius: 24, style: .continuous))
        .shadow(color: .black.opacity(0.34), radius: 24, x: 0, y: 14)
    }

    private var avatarView: some View {
        ZStack {
            Circle()
                .fill(
                    LinearGradient(
                        colors: [Color.white.opacity(0.22), Color.white.opacity(0.05)],
                        startPoint: .topLeading,
                        endPoint: .bottomTrailing
                    )
                )
                .frame(width: 92, height: 92)

            if let avatarImageData, let image = UIImage(data: avatarImageData) {
                Image(uiImage: image)
                    .resizable()
                    .scaledToFill()
                    .frame(width: 92, height: 92)
                    .clipShape(Circle())
            } else if let avatarURL, let url = URL(string: avatarURL) {
                AsyncImage(url: url) { image in
                    image
                        .resizable()
                        .scaledToFill()
                } placeholder: {
                    ProgressView()
                        .tint(PadexaTheme.primaryGreen)
                }
                .frame(width: 92, height: 92)
                .clipShape(Circle())
            } else {
                Image(systemName: avatarSymbol)
                    .font(.system(size: 34, weight: .semibold))
                    .foregroundStyle(PadexaTheme.primaryGreen)
            }
        }
        .overlay(
            Circle()
                .stroke(Color.white.opacity(0.12), lineWidth: 1)
        )
        .shadow(color: .black.opacity(0.28), radius: 16, x: 0, y: 10)
    }
}

private struct ProfileStatTile: View {
    let value: String
    let label: String
    let icon: String

    var body: some View {
        VStack(alignment: .leading, spacing: 12) {
            Image(systemName: icon)
                .font(.system(size: 14, weight: .semibold))
                .foregroundStyle(PadexaTheme.primaryGreen)
                .frame(width: 34, height: 34)
                .background(Color.white.opacity(0.06))
                .clipShape(RoundedRectangle(cornerRadius: 10, style: .continuous))

            Text(value)
                .font(.system(size: 24, weight: .bold, design: .rounded))
                .foregroundStyle(.white)

            Text(label)
                .font(.system(size: 13, weight: .medium))
                .foregroundStyle(PadexaTheme.textSecondary)
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .padding(16)
        .background(Color.white.opacity(0.05))
        .overlay(
            RoundedRectangle(cornerRadius: 18, style: .continuous)
                .stroke(Color.white.opacity(0.06), lineWidth: 1)
        )
        .clipShape(RoundedRectangle(cornerRadius: 18, style: .continuous))
        .shadow(color: .black.opacity(0.22), radius: 12, x: 0, y: 8)
    }
}

private struct AchievementBadgeView: View {
    let achievement: Achievement

    var body: some View {
        VStack(alignment: .leading, spacing: 10) {
            Image(systemName: achievement.systemImage)
                .font(.system(size: 18, weight: .bold))
                .foregroundStyle(PadexaTheme.primaryGreen)
            Text(achievement.title)
                .font(.system(size: 14, weight: .bold))
                .foregroundStyle(.white)
            Text(achievement.detail)
                .font(.system(size: 12, weight: .medium))
                .foregroundStyle(PadexaTheme.textSecondary)
                .fixedSize(horizontal: false, vertical: true)
        }
        .frame(width: 180, alignment: .leading)
        .padding(16)
        .background(Color.white.opacity(0.05))
        .overlay(
            RoundedRectangle(cornerRadius: 18, style: .continuous)
                .stroke(Color.white.opacity(0.06), lineWidth: 1)
        )
        .clipShape(RoundedRectangle(cornerRadius: 18, style: .continuous))
    }
}

private struct ProfileSectionTitle: View {
    let title: String

    init(_ title: String) {
        self.title = title
    }

    var body: some View {
        HStack {
            Text(title)
                .font(.system(size: 18, weight: .semibold))
                .foregroundStyle(.white.opacity(0.94))
            Spacer()
        }
        .padding(.horizontal, 2)
    }
}

struct SettingsRow: View {
    let icon: String
    let title: String
    let subtitle: String
    let action: () -> Void

    var body: some View {
        Button(action: action) {
            HStack(spacing: 14) {
                Image(systemName: icon)
                    .font(.system(size: 16, weight: .semibold))
                    .foregroundStyle(PadexaTheme.primaryGreen)
                    .frame(width: 36, height: 36)
                    .background(Color.white.opacity(0.06))
                    .clipShape(RoundedRectangle(cornerRadius: 12, style: .continuous))

                VStack(alignment: .leading, spacing: 4) {
                    Text(title)
                        .font(.system(size: 15, weight: .semibold))
                        .foregroundStyle(.white)
                    Text(subtitle)
                        .font(.system(size: 13, weight: .medium))
                        .foregroundStyle(PadexaTheme.textSecondary)
                        .multilineTextAlignment(.leading)
                }

                Spacer(minLength: 12)

                Image(systemName: "chevron.right")
                    .font(.system(size: 12, weight: .bold))
                    .foregroundStyle(Color.white.opacity(0.34))
            }
            .padding(.horizontal, 16)
            .padding(.vertical, 15)
        }
        .buttonStyle(ScaleTapButtonStyle())
    }
}

private struct SettingsRowDivider: View {
    var body: some View {
        Rectangle()
            .fill(Color.white.opacity(0.06))
            .frame(height: 1)
            .padding(.leading, 66)
    }
}

private struct AccountStatusRow: View {
    let email: String
    let isVerified: Bool

    var body: some View {
        HStack(spacing: 14) {
            Image(systemName: isVerified ? "checkmark.shield.fill" : "exclamationmark.shield.fill")
                .font(.system(size: 18, weight: .semibold))
                .foregroundStyle(isVerified ? PadexaTheme.primaryGreen : Color.orange)
                .frame(width: 38, height: 38)
                .background(Color.white.opacity(0.06))
                .clipShape(RoundedRectangle(cornerRadius: 12, style: .continuous))

            VStack(alignment: .leading, spacing: 4) {
                Text("Signed in")
                    .font(.system(size: 13, weight: .medium))
                    .foregroundStyle(PadexaTheme.textSecondary)
                Text(email)
                    .font(.system(size: 15, weight: .semibold))
                    .foregroundStyle(.white)
                    .lineLimit(1)
                    .minimumScaleFactor(0.75)
            }

            Spacer(minLength: 12)

            Text(isVerified ? "Verified" : "Unverified")
                .font(.system(size: 12, weight: .bold))
                .foregroundStyle(isVerified ? Color.black : .white)
                .padding(.horizontal, 12)
                .padding(.vertical, 7)
                .background(isVerified ? PadexaTheme.primaryGreen : Color.white.opacity(0.08))
                .clipShape(Capsule())
        }
    }
}

private struct ProfileEditSheet: View {
    @Binding var name: String
    @Binding var bio: String
    @Environment(\.dismiss) private var dismiss

    var body: some View {
        NavigationStack {
            ZStack {
                PadexaTheme.background.ignoresSafeArea()

                VStack(spacing: 18) {
                    VStack(alignment: .leading, spacing: 10) {
                        Text("Display Name")
                            .font(.system(size: 13, weight: .medium))
                            .foregroundStyle(PadexaTheme.textSecondary)

                        TextField("Your name", text: $name)
                            .textInputAutocapitalization(.words)
                            .padding(14)
                            .background(Color.white.opacity(0.06))
                            .foregroundStyle(.white)
                            .clipShape(RoundedRectangle(cornerRadius: 16, style: .continuous))
                    }

                    VStack(alignment: .leading, spacing: 10) {
                        Text("Bio")
                            .font(.system(size: 13, weight: .medium))
                            .foregroundStyle(PadexaTheme.textSecondary)

                        TextField("Add a short bio", text: $bio, axis: .vertical)
                            .lineLimit(3...5)
                            .padding(14)
                            .background(Color.white.opacity(0.06))
                            .foregroundStyle(.white)
                            .clipShape(RoundedRectangle(cornerRadius: 16, style: .continuous))
                    }

                    Spacer()
                }
                .padding(PadexaTheme.horizontalPadding)
            }
            .navigationTitle("Edit Profile")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .topBarLeading) {
                    Button("Close") {
                        dismiss()
                    }
                }

                ToolbarItem(placement: .topBarTrailing) {
                    Button("Done") {
                        dismiss()
                    }
                    .fontWeight(.semibold)
                }
            }
            .toolbarBackground(PadexaTheme.surface, for: .navigationBar)
            .toolbarBackground(.visible, for: .navigationBar)
            .toolbarColorScheme(.dark, for: .navigationBar)
            .tint(PadexaTheme.primaryGreen)
        }
    }
}

private extension View {
    func profileCard() -> some View {
        self
            .padding(16)
            .background(Color.white.opacity(0.05))
            .overlay(
                RoundedRectangle(cornerRadius: 20, style: .continuous)
                    .stroke(Color.white.opacity(0.07), lineWidth: 1)
            )
            .clipShape(RoundedRectangle(cornerRadius: 20, style: .continuous))
            .shadow(color: .black.opacity(0.22), radius: 16, x: 0, y: 10)
    }
}

extension Color {
    init(hex: String) {
        let hexSanitized = hex.trimmingCharacters(in: CharacterSet.alphanumerics.inverted)
        var int: UInt64 = 0
        Scanner(string: hexSanitized).scanHexInt64(&int)
        let a, r, g, b: UInt64
        switch hexSanitized.count {
        case 3:
            (a, r, g, b) = (255, (int >> 8) * 17, (int >> 4 & 0xF) * 17, (int & 0xF) * 17)
        case 6:
            (a, r, g, b) = (255, int >> 16, int >> 8 & 0xFF, int & 0xFF)
        case 8:
            (a, r, g, b) = (int >> 24, int >> 16 & 0xFF, int >> 8 & 0xFF, int & 0xFF)
        default:
            (a, r, g, b) = (255, 0, 0, 0)
        }
        self.init(
            .sRGB,
            red: Double(r) / 255,
            green: Double(g) / 255,
            blue: Double(b) / 255,
            opacity: Double(a) / 255
        )
    }
}

#Preview {
    NavigationStack {
        ProfileView()
    }
    .environmentObject(AuthViewModel())
    .environmentObject(ProfileViewModel())
}
