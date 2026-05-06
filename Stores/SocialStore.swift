//
//  SocialStore.swift
//  Padexa
//

import Combine
import Foundation
import SwiftUI

@MainActor
final class SocialStore: ObservableObject {
    @Published private(set) var profiles: [FriendProfile] = []
    @Published private(set) var friendRequests: [FriendRequest] = []
    @Published private(set) var matchInvites: [MatchInvite] = []
    @Published private(set) var activities: [SocialActivity] = []
    @Published private(set) var directThreads: [ChatThread] = []
    @Published private(set) var lobbyThreads: [ChatThread] = []
    @Published var searchQuery = ""
    @Published var toast: SocialToast?

    private let service: SocialService
    private let storageKey = "padexa.social.snapshot"
    private var statusSimulationTask: Task<Void, Never>?

    init(service: SocialService? = nil) {
        self.service = service ?? SocialService()
        loadSnapshot()
        if profiles.isEmpty {
            seedSnapshot()
        }
        startStatusSimulation()
    }

    var onlineFriends: [FriendProfile] {
        acceptedFriends
            .filter { $0.availability == .online || $0.availability == .inMatch }
            .sorted {
                availabilityRank($0.availability) < availabilityRank($1.availability)
                || ($0.lastActiveAt > $1.lastActiveAt)
            }
    }

    var offlineFriends: [FriendProfile] {
        acceptedFriends
            .filter { $0.availability == .offline || $0.availability == .doNotDisturb }
            .sorted { $0.displayName < $1.displayName }
    }

    var incomingRequests: [FriendRequest] {
        friendRequests.filter { $0.direction == .incoming && $0.status == .pending }
    }

    var outgoingRequests: [FriendRequest] {
        friendRequests.filter { $0.direction == .outgoing && $0.status == .pending }
    }

    var incomingInvite: MatchInvite? {
        matchInvites.first(where: { $0.status == .pending })
    }

    var suggestedFriends: [FriendSuggestion] {
        onlineFriends.prefix(3).map {
            FriendSuggestion(id: $0.id, profile: $0, reason: "Recently active")
        }
    }

    var quickInviteFriends: [FriendProfile] {
        acceptedFriends
            .sorted { ($0.lastPlayedAt ?? .distantPast) > ($1.lastPlayedAt ?? .distantPast) }
            .prefix(3)
            .map { $0 }
    }

    var searchResults: [FriendProfile] {
        let needle = searchQuery.trimmingCharacters(in: .whitespacesAndNewlines).lowercased()
        guard !needle.isEmpty else { return [] }
        return profiles
            .filter {
                $0.displayName.lowercased().contains(needle)
                || $0.username.lowercased().contains(needle)
            }
            .sorted { $0.displayName < $1.displayName }
    }

    var activityFeed: [SocialActivity] {
        activities.sorted { $0.createdAt > $1.createdAt }
    }

    func bootstrap(currentUser: AuthUser?) async {
        guard let currentUser else { return }
        do {
            let remoteProfiles = try await service.fetchProfiles()
            let remoteRequests = try await service.fetchFriendRequests(for: currentUser.id)
            let remoteInvites = try await service.fetchMatchInvites(for: currentUser.id, profiles: remoteProfiles)

            profiles = mergeRemoteProfiles(remoteProfiles, currentUser: currentUser)
            friendRequests = remoteRequests
            matchInvites = remoteInvites
            seedDynamicContentIfNeeded(for: currentUser)
            persistSnapshot()
        } catch {
            upsertCurrentUser(currentUser, status: .online)
        }
    }

    func handleScenePhase(_ phase: ScenePhase, currentUser: AuthUser?) {
        guard let currentUser else { return }
        switch phase {
        case .active:
            updateOwnStatus(.online, currentUser: currentUser)
        case .background, .inactive:
            updateOwnStatus(.offline, currentUser: currentUser)
        @unknown default:
            break
        }
    }

    func updateOwnStatus(_ availability: FriendAvailability, currentUser: AuthUser) {
        upsertCurrentUser(currentUser, status: availability)
        if let profile = profiles.first(where: { $0.id == currentUser.id }) {
            Task {
                try? await service.updatePresence(profile: profile)
            }
        }
    }

    func sendFriendRequest(to profile: FriendProfile, currentUser: AuthUser?) async {
        guard let currentUser else { return }
        let request = FriendRequest(
            id: UUID().uuidString,
            userID: currentUser.id,
            friendID: profile.id,
            status: .pending,
            direction: .outgoing,
            createdAt: .now
        )
        friendRequests.insert(request, at: 0)
        toast = SocialToast(message: "Friend request sent to \(profile.displayName)")
        persistSnapshot()

        do {
            _ = try await service.createFriendRequest(from: currentUser.id, to: profile.id)
        } catch {
            return
        }
    }

    func acceptRequest(_ request: FriendRequest) async {
        updateRequest(id: request.id, status: .accepted)
        toast = SocialToast(message: "Friend request accepted")
        do {
            try await service.updateFriendRequest(id: request.id, status: .accepted)
        } catch {
            return
        }
    }

    func rejectRequest(_ request: FriendRequest) async {
        updateRequest(id: request.id, status: .rejected)
        toast = SocialToast(message: "Request declined")
        do {
            try await service.updateFriendRequest(id: request.id, status: .rejected)
        } catch {
            return
        }
    }

    func sendInvite(
        to friend: FriendProfile,
        matchID: String,
        sender: AuthUser?
    ) async -> MatchInvite? {
        guard let sender else { return nil }

        let invite = MatchInvite(
            id: UUID().uuidString,
            matchID: matchID,
            senderID: sender.id,
            senderName: sender.name,
            receiverID: friend.id,
            receiverName: friend.displayName,
            status: .pending,
            createdAt: .now
        )
        matchInvites.insert(invite, at: 0)
        toast = SocialToast(message: "Invite sent to \(friend.displayName)")
        persistSnapshot()

        Task {
            try? await service.createInvite(matchID: matchID, senderID: sender.id, receiverID: friend.id)
        }

        simulateInviteResponse(for: invite, friend: friend)
        return invite
    }

    func cancelInvite(_ invite: MatchInvite) async {
        updateInvite(id: invite.id, status: .cancelled)
        do {
            try await service.updateInvite(id: invite.id, status: .cancelled)
        } catch {
            return
        }
    }

    func acceptIncomingInvite(_ invite: MatchInvite, currentUser: AuthUser?) async {
        updateInvite(id: invite.id, status: .accepted)
        toast = SocialToast(message: "Match invite accepted")
        guard let currentUser else { return }
        updateOwnStatus(.inMatch, currentUser: currentUser)
        try? await service.updateInvite(id: invite.id, status: .accepted)
    }

    func rejectIncomingInvite(_ invite: MatchInvite) async {
        updateInvite(id: invite.id, status: .rejected)
        toast = SocialToast(message: "Invite rejected")
        try? await service.updateInvite(id: invite.id, status: .rejected)
    }

    func dismissToast() {
        toast = nil
    }

    func addActivity(userID: String, userName: String, type: ActivityType, summary: String, metadata: String? = nil) {
        activities.insert(
            SocialActivity(
                id: UUID().uuidString,
                userID: userID,
                userName: userName,
                type: type,
                summary: summary,
                metadata: metadata,
                createdAt: .now
            ),
            at: 0
        )
        persistSnapshot()
    }

    func sendMessage(_ text: String, in threadID: String, from sender: AuthUser?) {
        guard let sender else { return }
        let message = ChatMessage(
            id: UUID().uuidString,
            threadID: threadID,
            senderID: sender.id,
            senderName: sender.name,
            text: text,
            createdAt: .now
        )

        if let index = directThreads.firstIndex(where: { $0.id == threadID }) {
            directThreads[index].messages.append(message)
        } else if let index = lobbyThreads.firstIndex(where: { $0.id == threadID }) {
            lobbyThreads[index].messages.append(message)
        }

        persistSnapshot()
    }

    func ensureLobbyThread(matchID: String, participants: [String]) -> String {
        if let existing = lobbyThreads.first(where: { $0.id == matchID }) {
            return existing.id
        }

        let thread = ChatThread(
            id: matchID,
            title: "Lobby Chat",
            participantIDs: participants,
            messages: [],
            isLobbyThread: true
        )
        lobbyThreads.insert(thread, at: 0)
        persistSnapshot()
        return thread.id
    }

    func profile(for id: String) -> FriendProfile? {
        profiles.first(where: { $0.id == id })
    }

    private var acceptedFriends: [FriendProfile] {
        let acceptedIDs = Set(friendRequests.compactMap { request -> String? in
            guard request.status == .accepted else { return nil }
            return request.direction == .incoming ? request.userID : request.friendID
        })
        return profiles.filter { acceptedIDs.contains($0.id) }
    }

    private func availabilityRank(_ availability: FriendAvailability) -> Int {
        switch availability {
        case .online: return 0
        case .inMatch: return 1
        case .doNotDisturb: return 2
        case .offline: return 3
        }
    }

    private func updateRequest(id: String, status: FriendRequestStatus) {
        guard let index = friendRequests.firstIndex(where: { $0.id == id }) else { return }
        friendRequests[index].status = status
        persistSnapshot()
    }

    private func updateInvite(id: String, status: MatchInviteStatus) {
        guard let index = matchInvites.firstIndex(where: { $0.id == id }) else { return }
        matchInvites[index].status = status
        persistSnapshot()
    }
    private func mergeRemoteProfiles(_ remote: [FriendProfile], currentUser: AuthUser) -> [FriendProfile] {
        var merged = remote
        if let index = merged.firstIndex(where: { $0.id == currentUser.id }) {
            merged[index].displayName = currentUser.name
            merged[index].username = merged[index].username.isEmpty ? "nixon" : merged[index].username
            merged[index].availability = .online
            merged[index].lastActiveAt = .now
        } else {
            merged.insert(
                FriendProfile(
                    id: currentUser.id,
                    username: currentUser.name.lowercased().replacingOccurrences(of: " ", with: "_"),
                    displayName: currentUser.name,
                    avatarURL: nil,
                    availability: .online,
                    rating: 940,
                    xp: 180,
                    level: 3,
                    winStreak: 1,
                    lastPlayedAt: .now.addingTimeInterval(-86400),
                    lastActiveAt: .now
                ),
                at: 0
            )
        }
        return merged
    }

    private func upsertCurrentUser(_ currentUser: AuthUser, status: FriendAvailability) {
        if let index = profiles.firstIndex(where: { $0.id == currentUser.id }) {
            profiles[index].displayName = currentUser.name
            profiles[index].availability = status
            profiles[index].lastActiveAt = .now
        } else {
            profiles.insert(
                FriendProfile(
                    id: currentUser.id,
                    username: currentUser.name.lowercased().replacingOccurrences(of: " ", with: "_"),
                    displayName: currentUser.name,
                    avatarURL: nil,
                    availability: status,
                    rating: 940,
                    xp: 180,
                    level: 3,
                    winStreak: 1,
                    lastPlayedAt: nil,
                    lastActiveAt: .now
                ),
                at: 0
            )
        }
        persistSnapshot()
    }

    private func startStatusSimulation() {
        statusSimulationTask?.cancel()
        statusSimulationTask = Task { [weak self] in
            while let self {
                try? await Task.sleep(for: .seconds(14))
                guard let index = self.profiles.indices.randomElement(), self.profiles[index].id != "self" else { continue }
                if [.online, .offline, .inMatch].contains(self.profiles[index].availability) {
                    let next: FriendAvailability = self.profiles[index].availability == .online ? .inMatch : .online
                    self.profiles[index].availability = next
                    self.profiles[index].lastActiveAt = .now
                    self.persistSnapshot()
                }
            }
        }
    }

    private func simulateInviteResponse(for invite: MatchInvite, friend: FriendProfile) {
        Task { [weak self] in
            try? await Task.sleep(for: .seconds(friend.availability == .online ? 3 : 8))
            guard let self else { return }
            guard let index = self.matchInvites.firstIndex(where: { $0.id == invite.id }),
                  self.matchInvites[index].status == .pending else { return }

            let outcome: MatchInviteStatus = friend.availability == .online ? .accepted : .expired
            self.matchInvites[index].status = outcome
            self.toast = SocialToast(
                message: outcome == .accepted
                ? "\(friend.displayName) joined the lobby"
                : "Invite to \(friend.displayName) expired"
            )
            self.persistSnapshot()
        }
    }

    private func persistSnapshot() {
        let snapshot = SocialSnapshot(
            profiles: profiles,
            friendRequests: friendRequests,
            matchInvites: matchInvites,
            activities: activities,
            directThreads: directThreads,
            lobbyThreads: lobbyThreads
        )
        guard let data = try? JSONEncoder().encode(snapshot) else { return }
        UserDefaults.standard.set(data, forKey: storageKey)
    }

    private func loadSnapshot() {
        guard let data = UserDefaults.standard.data(forKey: storageKey),
              let snapshot = try? JSONDecoder().decode(SocialSnapshot.self, from: data) else { return }
        profiles = snapshot.profiles
        friendRequests = snapshot.friendRequests
        matchInvites = snapshot.matchInvites
        activities = snapshot.activities
        directThreads = snapshot.directThreads
        lobbyThreads = snapshot.lobbyThreads
    }

    private func seedSnapshot() {
        let now = Date()
        profiles = [
            FriendProfile(id: "self", username: "nixon", displayName: "Nixon Siagian", avatarURL: nil, availability: .online, rating: 1040, xp: 420, level: 7, winStreak: 3, lastPlayedAt: now.addingTimeInterval(-7200), lastActiveAt: now),
            FriendProfile(id: "friend-lena", username: "lena.smash", displayName: "Lena Park", avatarURL: nil, availability: .online, rating: 980, xp: 340, level: 6, winStreak: 2, lastPlayedAt: now.addingTimeInterval(-5400), lastActiveAt: now.addingTimeInterval(-60)),
            FriendProfile(id: "friend-marco", username: "marco.spin", displayName: "Marco Ruiz", avatarURL: nil, availability: .inMatch, rating: 1180, xp: 620, level: 9, winStreak: 4, lastPlayedAt: now.addingTimeInterval(-10800), lastActiveAt: now.addingTimeInterval(-120)),
            FriendProfile(id: "friend-zoe", username: "zoe.volley", displayName: "Zoe Tan", avatarURL: nil, availability: .offline, rating: 860, xp: 220, level: 4, winStreak: 1, lastPlayedAt: now.addingTimeInterval(-86400), lastActiveAt: now.addingTimeInterval(-3600)),
            FriendProfile(id: "friend-kai", username: "kai.lob", displayName: "Kai Morgan", avatarURL: nil, availability: .online, rating: 1260, xp: 840, level: 11, winStreak: 5, lastPlayedAt: now.addingTimeInterval(-4000), lastActiveAt: now.addingTimeInterval(-30)),
        ]
        friendRequests = [
            FriendRequest(id: UUID().uuidString, userID: "friend-lena", friendID: "self", status: .accepted, direction: .incoming, createdAt: now.addingTimeInterval(-200000)),
            FriendRequest(id: UUID().uuidString, userID: "friend-marco", friendID: "self", status: .accepted, direction: .incoming, createdAt: now.addingTimeInterval(-150000)),
            FriendRequest(id: UUID().uuidString, userID: "friend-zoe", friendID: "self", status: .accepted, direction: .incoming, createdAt: now.addingTimeInterval(-100000)),
            FriendRequest(id: UUID().uuidString, userID: "friend-kai", friendID: "self", status: .pending, direction: .incoming, createdAt: now.addingTimeInterval(-1800)),
            FriendRequest(id: UUID().uuidString, userID: "self", friendID: "invite-sasha", status: .pending, direction: .outgoing, createdAt: now.addingTimeInterval(-900)),
        ]
        matchInvites = []
        activities = [
            SocialActivity(id: UUID().uuidString, userID: "friend-kai", userName: "Kai Morgan", type: .matchWon, summary: "Kai won 6-4", metadata: "5-match streak", createdAt: now.addingTimeInterval(-3200)),
            SocialActivity(id: UUID().uuidString, userID: "friend-marco", userName: "Marco Ruiz", type: .matchCreated, summary: "Marco created a late-night lobby", metadata: "2 spots left", createdAt: now.addingTimeInterval(-6400)),
        ]
        directThreads = [
            ChatThread(
                id: "thread-lena",
                title: "Lena Park",
                participantIDs: ["self", "friend-lena"],
                messages: [
                    ChatMessage(id: UUID().uuidString, threadID: "thread-lena", senderID: "friend-lena", senderName: "Lena Park", text: "Down for a rematch tonight?", createdAt: now.addingTimeInterval(-1600))
                ],
                isLobbyThread: false
            )
        ]
        lobbyThreads = []
        persistSnapshot()
    }

    private func seedDynamicContentIfNeeded(for currentUser: AuthUser) {
        if activities.isEmpty {
            addActivity(userID: currentUser.id, userName: currentUser.name, type: .matchCreated, summary: "Joined the social feed", metadata: nil)
        }
        if directThreads.isEmpty {
            directThreads = [
                ChatThread(
                    id: "thread-\(currentUser.id)",
                    title: "Padexa Squad",
                    participantIDs: [currentUser.id],
                    messages: [],
                    isLobbyThread: false
                )
            ]
        }
    }
}

private struct SocialSnapshot: Codable {
    let profiles: [FriendProfile]
    let friendRequests: [FriendRequest]
    let matchInvites: [MatchInvite]
    let activities: [SocialActivity]
    let directThreads: [ChatThread]
    let lobbyThreads: [ChatThread]

    init(
        profiles: [FriendProfile],
        friendRequests: [FriendRequest],
        matchInvites: [MatchInvite],
        activities: [SocialActivity],
        directThreads: [ChatThread],
        lobbyThreads: [ChatThread]
    ) {
        self.profiles = profiles
        self.friendRequests = friendRequests
        self.matchInvites = matchInvites
        self.activities = activities
        self.directThreads = directThreads
        self.lobbyThreads = lobbyThreads
    }

    init(from decoder: Decoder) throws {
        let container = try decoder.container(keyedBy: CodingKeys.self)
        profiles = try container.decodeIfPresent([FriendProfile].self, forKey: .profiles) ?? []
        friendRequests = try container.decodeIfPresent([FriendRequest].self, forKey: .friendRequests) ?? []
        matchInvites = try container.decodeIfPresent([MatchInvite].self, forKey: .matchInvites) ?? []
        activities = try container.decodeIfPresent([SocialActivity].self, forKey: .activities) ?? []
        directThreads = try container.decodeIfPresent([ChatThread].self, forKey: .directThreads) ?? []
        lobbyThreads = try container.decodeIfPresent([ChatThread].self, forKey: .lobbyThreads) ?? []
    }
}
