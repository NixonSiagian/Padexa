//
//  ClubStore.swift
//  Padexa
//

import Combine
import Foundation

@MainActor
final class ClubStore: ObservableObject {
    private let storageKey = "padexa.clubs"
    private let service: ClubService

    @Published private(set) var clubs: [Club] = []
    @Published var isLoading = false
    @Published var errorMessage: String?

    init(service: ClubService = ClubService()) {
        self.service = service
        load()
        if clubs.isEmpty {
            seedClubs()
        }
    }

    func refreshClubs() async {
        isLoading = true
        defer { isLoading = false }

        do {
            let remoteClubs = try await service.fetchClubs()
            if !remoteClubs.isEmpty {
                clubs = remoteClubs
                save()
            }
            errorMessage = nil
        } catch {
            errorMessage = "Showing local clubs while the network is unavailable."
        }
    }

    func createClub(name: String, description: String, isPrivate: Bool, owner: AuthUser) async {
        let cleanName = name.trimmingCharacters(in: .whitespacesAndNewlines)
        let cleanDescription = description.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !cleanName.isEmpty else { return }

        let ownerMember = ClubMember(id: owner.id, name: owner.name, email: owner.email)
        let fallbackClub = Club(
            id: UUID().uuidString,
            name: cleanName,
            description: cleanDescription,
            ownerId: owner.id,
            members: [ownerMember],
            joinRequests: [],
            isPrivate: isPrivate
        )

        do {
            let club = try await service.createClub(
                request: CreateClubRequest(
                    name: cleanName,
                    description: cleanDescription,
                    ownerId: owner.id,
                    ownerName: owner.name,
                    ownerEmail: owner.email,
                    isPrivate: isPrivate
                )
            )
            clubs.insert(club, at: 0)
            errorMessage = nil
        } catch {
            clubs.insert(fallbackClub, at: 0)
            errorMessage = "Club created locally. Sync the backend when available."
        }

        save()
    }

    func joinClub(_ club: Club, user: AuthUser) async {
        guard !club.containsMember(userId: user.id), !club.containsRequest(userId: user.id) else { return }

        let member = ClubMember(id: user.id, name: user.name, email: user.email)

        do {
            let updated = try await service.joinClub(
                request: JoinClubRequest(
                    clubId: club.id,
                    userId: user.id,
                    userName: user.name,
                    userEmail: user.email
                )
            )
            replaceClub(updated)
            errorMessage = nil
            save()
            return
        } catch {
            guard let index = clubs.firstIndex(where: { $0.id == club.id }) else { return }
            if clubs[index].isPrivate {
                clubs[index].joinRequests.append(member)
                errorMessage = "Join request sent."
            } else {
                clubs[index].members.append(member)
                errorMessage = "Joined club."
            }
            save()
        }
    }

    func approveRequest(clubID: String, userID: String) async {
        do {
            let updated = try await service.approveRequest(request: ApproveClubRequest(clubId: clubID, userId: userID))
            replaceClub(updated)
            errorMessage = nil
            save()
            return
        } catch {
            guard let clubIndex = clubs.firstIndex(where: { $0.id == clubID }),
                  let requestIndex = clubs[clubIndex].joinRequests.firstIndex(where: { $0.id == userID }) else { return }

            let member = clubs[clubIndex].joinRequests.remove(at: requestIndex)
            clubs[clubIndex].members.append(member)
            errorMessage = "Request approved."
            save()
        }
    }

    func rejectRequest(clubID: String, userID: String) {
        guard let clubIndex = clubs.firstIndex(where: { $0.id == clubID }) else { return }
        clubs[clubIndex].joinRequests.removeAll { $0.id == userID }
        errorMessage = "Request rejected."
        save()
    }

    private func replaceClub(_ updatedClub: Club) {
        if let index = clubs.firstIndex(where: { $0.id == updatedClub.id }) {
            clubs[index] = updatedClub
        } else {
            clubs.insert(updatedClub, at: 0)
        }
    }

    private func save() {
        guard let data = try? JSONEncoder().encode(clubs) else { return }
        UserDefaults.standard.set(data, forKey: storageKey)
    }

    private func load() {
        guard let data = UserDefaults.standard.data(forKey: storageKey),
              let decoded = try? JSONDecoder().decode([Club].self, from: data) else { return }
        clubs = decoded
    }

    private func seedClubs() {
        clubs = [
            Club(
                id: UUID().uuidString,
                name: "Padexa Social Club",
                description: "Weekly social padel with rotating partners and club ladders.",
                ownerId: "owner-social",
                members: [
                    ClubMember(id: "owner-social", name: "Nixon", email: "nixon@padexa.app"),
                    ClubMember(id: "member-lena", name: "Lena", email: "lena@padexa.app")
                ],
                joinRequests: [],
                isPrivate: false
            ),
            Club(
                id: UUID().uuidString,
                name: "Midnight League",
                description: "Invite-only late evening sessions for competitive players.",
                ownerId: "owner-midnight",
                members: [
                    ClubMember(id: "owner-midnight", name: "Marco", email: "marco@padexa.app")
                ],
                joinRequests: [
                    ClubMember(id: "request-zoe", name: "Zoe", email: "zoe@padexa.app")
                ],
                isPrivate: true
            )
        ]
        save()
    }
}
