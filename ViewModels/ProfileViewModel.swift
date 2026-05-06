//
//  ProfileViewModel.swift
//  Padexa
//

import Combine
import Foundation

@MainActor
final class ProfileViewModel: ObservableObject {
    private let storageKey = "padexa.profile"
    private let service: ProfileService
    @Published private(set) var profile: Profile?

    init(service: ProfileService? = nil) {
        self.service = service ?? ProfileService()
        load()
    }

    var needsSetup: Bool {
        profile == nil
    }

    func saveProfile(name: String, avatar: String? = nil, isGuest: Bool) {
        let fallbackEmail = isGuest ? "guest@local.padexa" : "unknown@local.padexa"
        saveProfile(
            id: UUID().uuidString,
            name: name,
            email: fallbackEmail,
            username: nil,
            avatar: avatar,
            bio: profile?.bio,
            rating: profile?.rating ?? 900,
            xp: profile?.xp ?? 0,
            level: profile?.level ?? 1,
            winStreak: profile?.winStreak ?? 0,
            achievements: profile?.achievements ?? [],
            isGuest: isGuest
        )
    }

    func saveProfile(
        id: String,
        name: String,
        email: String,
        username: String? = nil,
        avatar: String? = nil,
        avatarURL: String? = nil,
        bio: String? = nil,
        rating: Int = 900,
        xp: Int = 0,
        level: Int = 1,
        winStreak: Int = 0,
        achievements: [Achievement] = [],
        isGuest: Bool
    ) {
        let trimmed = name.trimmingCharacters(in: .whitespacesAndNewlines)
        let trimmedEmail = email.trimmingCharacters(in: .whitespacesAndNewlines).lowercased()
        guard !trimmed.isEmpty else { return }
        profile = Profile(
            id: id,
            name: trimmed,
            email: trimmedEmail,
            username: username,
            avatar: avatar,
            avatarURL: avatarURL,
            bio: bio?.trimmingCharacters(in: .whitespacesAndNewlines),
            rating: rating,
            xp: xp,
            level: level,
            winStreak: winStreak,
            achievements: achievements,
            isGuest: isGuest
        )
        persist()
    }

    func updateProfile(name: String, bio: String?, avatar: String?) {
        guard var current = profile else { return }
        let trimmedName = name.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !trimmedName.isEmpty else { return }
        current.name = trimmedName
        current.bio = bio?.trimmingCharacters(in: .whitespacesAndNewlines)
        current.avatar = avatar
        profile = current
        persist()
    }

    func syncAuthenticatedProfile(user: AuthUser) async {
        do {
            if let remoteProfile = try await service.fetchProfile(id: user.id) {
                profile = Profile(
                    id: remoteProfile.id,
                    name: remoteProfile.name,
                    email: remoteProfile.email,
                    username: profile?.username,
                    avatar: profile?.avatar,
                    avatarURL: remoteProfile.avatarURL,
                    bio: remoteProfile.bio,
                    rating: profile?.rating ?? 900,
                    xp: profile?.xp ?? 0,
                    level: profile?.level ?? 1,
                    winStreak: profile?.winStreak ?? 0,
                    achievements: profile?.achievements ?? [],
                    isGuest: false
                )
            } else {
                let createdProfile = try await service.upsertProfile(id: user.id, name: user.name, email: user.email)
                profile = Profile(
                    id: createdProfile.id,
                    name: createdProfile.name,
                    email: createdProfile.email,
                    username: profile?.username,
                    avatar: profile?.avatar,
                    avatarURL: createdProfile.avatarURL,
                    bio: createdProfile.bio,
                    rating: profile?.rating ?? 900,
                    xp: profile?.xp ?? 0,
                    level: profile?.level ?? 1,
                    winStreak: profile?.winStreak ?? 0,
                    achievements: profile?.achievements ?? [],
                    isGuest: false
                )
            }
            persist()
        } catch {
            upsertFromAuth(id: user.id, name: user.name, email: user.email, isGuest: false)
        }
    }

    func uploadAvatar(data: Data, for userID: String) async throws -> String {
        let avatarURL = try await service.uploadAvatar(data: data, userID: userID)
        if var current = profile {
            current.avatarURL = avatarURL
            profile = current
            persist()
        }
        return avatarURL
    }

    func syncProfileToRemote() async {
        guard let profile else { return }

        do {
            let remoteProfile = try await service.upsertProfile(
                id: profile.id,
                name: profile.name,
                email: profile.email,
                avatarURL: profile.avatarURL,
                bio: profile.bio
            )
            self.profile = Profile(
                id: remoteProfile.id,
                name: remoteProfile.name,
                email: remoteProfile.email,
                username: profile.username,
                avatar: profile.avatar,
                avatarURL: remoteProfile.avatarURL,
                bio: remoteProfile.bio,
                rating: profile.rating,
                xp: profile.xp,
                level: profile.level,
                winStreak: profile.winStreak,
                achievements: profile.achievements,
                isGuest: profile.isGuest
            )
            persist()
        } catch {
            return
        }
    }

    func upsertFromAuth(id: String, name: String, email: String, isGuest: Bool = false) {
        let currentAvatar = profile?.avatar
        let currentAvatarURL = profile?.avatarURL
        let currentBio = profile?.bio
        saveProfile(
            id: id,
            name: name,
            email: email,
            username: profile?.username,
            avatar: currentAvatar,
            avatarURL: currentAvatarURL,
            bio: currentBio,
            rating: profile?.rating ?? 900,
            xp: profile?.xp ?? 0,
            level: profile?.level ?? 1,
            winStreak: profile?.winStreak ?? 0,
            achievements: profile?.achievements ?? [],
            isGuest: isGuest
        )
    }

    func applyMatchProgress(didWin: Bool, mvpName: String?) {
        guard var current = profile else { return }
        current.xp += didWin ? 60 : 35
        current.rating += didWin ? 18 : -6
        current.winStreak = didWin ? current.winStreak + 1 : 0
        current.level = max(1, (current.xp / 120) + 1)
        current.rating = max(current.rating, 700)

        var unlocked = current.achievements
        if unlocked.isEmpty {
            unlocked.append(Achievement(id: "first_match", title: "First Match", detail: "Completed your first recorded match.", systemImage: "sportscourt.fill"))
        }
        if didWin && !unlocked.contains(where: { $0.id == "first_win" }) {
            unlocked.append(Achievement(id: "first_win", title: "First Win", detail: "Closed out a winning match.", systemImage: "trophy.fill"))
        }
        if current.winStreak >= 3 && !unlocked.contains(where: { $0.id == "streak_3" }) {
            unlocked.append(Achievement(id: "streak_3", title: "Hot Streak", detail: "Reached a 3-match win streak.", systemImage: "flame.fill"))
        }
        if mvpName == current.name && !unlocked.contains(where: { $0.id == "mvp" }) {
            unlocked.append(Achievement(id: "mvp", title: "MVP", detail: "Earned MVP honors after a match.", systemImage: "star.circle.fill"))
        }
        current.achievements = unlocked
        profile = current
        persist()
    }

    func clearProfile() {
        profile = nil
        UserDefaults.standard.removeObject(forKey: storageKey)
    }

    private struct LegacyProfile: Codable {
        let id: UUID
        let name: String
        let avatar: String?
        let isGuest: Bool
    }

    private func decodeProfile(from data: Data) -> Profile? {
        if let v2 = try? JSONDecoder().decode(Profile.self, from: data) {
            return v2
        }

        // Backward compatibility with older Profile schema.
        if let legacy = try? JSONDecoder().decode(LegacyProfile.self, from: data) {
            return Profile(
                id: legacy.id.uuidString,
                name: legacy.name,
                email: legacy.isGuest ? "guest@local.padexa" : "unknown@local.padexa",
                username: nil,
                avatar: legacy.avatar,
                avatarURL: nil,
                bio: nil,
                rating: 900,
                xp: 0,
                level: 1,
                winStreak: 0,
                achievements: [],
                isGuest: legacy.isGuest
            )
        }
        return nil
    }

    private func persist() {
        guard let profile, let data = try? JSONEncoder().encode(profile) else { return }
        UserDefaults.standard.set(data, forKey: storageKey)
    }

    private func load() {
        guard let data = UserDefaults.standard.data(forKey: storageKey),
              let decoded = decodeProfile(from: data) else { return }
        profile = decoded
        persist()
    }
}
