//
//  ClubDetailView.swift
//  Padexa
//

import SwiftUI

struct ClubDetailView: View {
    @EnvironmentObject private var authViewModel: AuthViewModel
    @EnvironmentObject private var clubStore: ClubStore

    let clubID: String

    private var club: Club? {
        clubStore.clubs.first(where: { $0.id == clubID })
    }

    private var currentUserID: String? {
        authViewModel.currentUser?.id
    }

    private var isOwner: Bool {
        club?.ownerId == currentUserID
    }

    var body: some View {
        ZStack {
            PadexaTheme.background.ignoresSafeArea()

            if let club {
                ScrollView(showsIndicators: false) {
                    VStack(alignment: .leading, spacing: 22) {
                        VStack(alignment: .leading, spacing: 12) {
                            Text(club.name)
                                .font(.system(size: 28, weight: .bold, design: .rounded))
                                .foregroundStyle(.white)

                            Text(club.description)
                                .font(.system(size: 15, weight: .medium))
                                .foregroundStyle(PadexaTheme.textSecondary)

                            HStack(spacing: 10) {
                                Pill(text: club.isPrivate ? "Private club" : "Public club", isHighlighted: !club.isPrivate)
                                Pill(text: club.memberCountText, isHighlighted: false)
                            }
                        }
                        .padding(22)
                        .frame(maxWidth: .infinity, alignment: .leading)
                        .background(Color.white.opacity(0.05))
                        .clipShape(RoundedRectangle(cornerRadius: 24, style: .continuous))

                        actionSection(for: club)

                        memberSection(title: "Members", members: club.members)

                        if isOwner, !club.joinRequests.isEmpty {
                            requestSection(club: club)
                        }
                    }
                    .padding(.horizontal, PadexaTheme.horizontalPadding)
                    .padding(.vertical, 20)
                }
            } else {
                ContentUnavailableView("Club not found", systemImage: "building.2.crop.circle")
            }
        }
        .navigationTitle("Club")
        .navigationBarTitleDisplayMode(.inline)
        .padexaNavigationChrome()
    }

    @ViewBuilder
    private func actionSection(for club: Club) -> some View {
        if let user = authViewModel.currentUser {
            if club.containsMember(userId: user.id) {
                statusCard(title: "You’re in", subtitle: "This club is now part of your network.")
            } else if club.containsRequest(userId: user.id) {
                statusCard(title: "Request sent", subtitle: "The club owner will review your request.")
            } else {
                PrimaryButton(title: club.isPrivate ? "Request to Join" : "Join Club") {
                    Task {
                        await clubStore.joinClub(club, user: user)
                    }
                }
            }
        } else {
            statusCard(title: "Sign in required", subtitle: "Create an account to join and manage clubs.")
        }
    }

    private func statusCard(title: String, subtitle: String) -> some View {
        VStack(alignment: .leading, spacing: 6) {
            Text(title)
                .font(.system(size: 16, weight: .semibold))
                .foregroundStyle(.white)
            Text(subtitle)
                .font(.system(size: 13, weight: .medium))
                .foregroundStyle(PadexaTheme.textSecondary)
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .padding(18)
        .background(Color.white.opacity(0.05))
        .clipShape(RoundedRectangle(cornerRadius: 18, style: .continuous))
    }

    private func memberSection(title: String, members: [ClubMember]) -> some View {
        VStack(alignment: .leading, spacing: 14) {
            Text(title)
                .font(.system(size: 18, weight: .semibold))
                .foregroundStyle(.white)

            VStack(spacing: 0) {
                ForEach(Array(members.enumerated()), id: \.element.id) { index, member in
                    HStack {
                        VStack(alignment: .leading, spacing: 4) {
                            Text(member.name)
                                .foregroundStyle(.white)
                            Text(member.email)
                                .font(.system(size: 12, weight: .medium))
                                .foregroundStyle(PadexaTheme.textSecondary)
                        }
                        Spacer()
                    }
                    .padding(.horizontal, 16)
                    .padding(.vertical, 14)

                    if index < members.count - 1 {
                        Divider()
                            .background(Color.white.opacity(0.06))
                            .padding(.leading, 16)
                    }
                }
            }
            .background(Color.white.opacity(0.05))
            .clipShape(RoundedRectangle(cornerRadius: 18, style: .continuous))
        }
    }

    private func requestSection(club: Club) -> some View {
        VStack(alignment: .leading, spacing: 14) {
            Text("Join Requests")
                .font(.system(size: 18, weight: .semibold))
                .foregroundStyle(.white)

            VStack(spacing: 12) {
                ForEach(club.joinRequests) { request in
                    VStack(alignment: .leading, spacing: 12) {
                        VStack(alignment: .leading, spacing: 4) {
                            Text(request.name)
                                .foregroundStyle(.white)
                            Text(request.email)
                                .font(.system(size: 12, weight: .medium))
                                .foregroundStyle(PadexaTheme.textSecondary)
                        }

                        HStack(spacing: 12) {
                            Button("Approve") {
                                Task {
                                    await clubStore.approveRequest(clubID: club.id, userID: request.id)
                                }
                            }
                            .buttonStyle(.borderedProminent)
                            .tint(PadexaTheme.primaryGreen)

                            Button("Reject") {
                                clubStore.rejectRequest(clubID: club.id, userID: request.id)
                            }
                            .buttonStyle(.bordered)
                            .tint(.gray)
                        }
                    }
                    .padding(16)
                    .frame(maxWidth: .infinity, alignment: .leading)
                    .background(Color.white.opacity(0.05))
                    .clipShape(RoundedRectangle(cornerRadius: 18, style: .continuous))
                }
            }
        }
    }
}

private struct Pill: View {
    let text: String
    let isHighlighted: Bool

    var body: some View {
        Text(text)
            .font(.system(size: 12, weight: .bold))
            .foregroundStyle(isHighlighted ? .black : .white)
            .padding(.horizontal, 10)
            .padding(.vertical, 6)
            .background(isHighlighted ? PadexaTheme.primaryGreen : Color.white.opacity(0.08))
            .clipShape(Capsule())
    }
}
