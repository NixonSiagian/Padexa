//
//  FriendsView.swift
//  Padexa
//

import SwiftUI

struct FriendsView: View {
    @EnvironmentObject private var authViewModel: AuthViewModel
    @EnvironmentObject private var socialStore: SocialStore

    @State private var selectedProfile: FriendProfile?
    @State private var selectedThreadID: String?
    @State private var draftMessage = ""

    var body: some View {
        ZStack {
            PadexaTheme.background
                .ignoresSafeArea()

            ScrollView(showsIndicators: false) {
                VStack(alignment: .leading, spacing: 20) {
                    addFriendSection

                    if let invite = socialStore.incomingInvite {
                        incomingInviteBanner(invite)
                    }

                    if !socialStore.incomingRequests.isEmpty {
                        requestSection(title: "Incoming Requests") {
                            ForEach(socialStore.incomingRequests) { request in
                                if let profile = socialStore.profile(for: request.userID) {
                                    IncomingRequestCard(profile: profile) {
                                        Task { await socialStore.acceptRequest(request) }
                                    } onReject: {
                                        Task { await socialStore.rejectRequest(request) }
                                    }
                                }
                            }
                        }
                    }

                    friendsSection(title: "Online Friends", subtitle: "Available now", friends: socialStore.onlineFriends)
                    friendsSection(title: "Offline Friends", subtitle: "See who was active recently", friends: socialStore.offlineFriends)

                    if !socialStore.outgoingRequests.isEmpty {
                        requestSection(title: "Pending Outgoing") {
                            ForEach(socialStore.outgoingRequests) { request in
                                if let profile = socialStore.profile(for: request.friendID) {
                                    PendingFriendRow(profile: profile)
                                }
                            }
                        }
                    }

                    activityFeedSection
                    chatSection
                }
                .padding(.horizontal, PadexaTheme.horizontalPadding)
                .padding(.vertical, 18)
            }
        }
        .navigationTitle("Friends")
        .padexaNavigationChrome()
        .task {
            await socialStore.bootstrap(currentUser: authViewModel.currentUser)
        }
        .sheet(item: $selectedProfile) { profile in
            FriendProfileSheet(profile: profile)
                .presentationDetents([.medium, .large])
        }
        .overlay(alignment: .top) {
            if let toast = socialStore.toast {
                SocialToastView(message: toast.message)
                    .padding(.top, 8)
                    .transition(.move(edge: .top).combined(with: .opacity))
                    .task(id: toast.id) {
                        try? await Task.sleep(for: .seconds(2))
                        socialStore.dismissToast()
                    }
            }
        }
    }

    private var addFriendSection: some View {
        VStack(alignment: .leading, spacing: 14) {
            VStack(alignment: .leading, spacing: 4) {
                Text("Add Friends")
                    .font(.system(size: 18, weight: .bold))
                    .foregroundStyle(.white)
                Text("Search by username or unique ID and send requests instantly.")
                    .font(.system(size: 13, weight: .medium))
                    .foregroundStyle(PadexaTheme.textSecondary)
            }

            InputField(icon: "magnifyingglass", placeholder: "Search username or ID", kind: .text, text: $socialStore.searchQuery)

            if !socialStore.searchResults.isEmpty {
                LazyVStack(spacing: 10) {
                    ForEach(socialStore.searchResults) { profile in
                        SearchResultRow(
                            profile: profile,
                            isPending: socialStore.outgoingRequests.contains(where: { $0.friendID == profile.id })
                        ) {
                            Task {
                                await socialStore.sendFriendRequest(to: profile, currentUser: authViewModel.currentUser)
                            }
                        }
                    }
                }
            }
        }
        .padding(18)
        .padexaCardChrome(cornerRadius: 22, shadowRadius: 16, shadowY: 8)
    }

    private func incomingInviteBanner(_ invite: MatchInvite) -> some View {
        VStack(alignment: .leading, spacing: 14) {
            Text("Match Invitation")
                .font(.system(size: 17, weight: .bold))
                .foregroundStyle(.white)

            Text("\(invite.senderName) invited you to a match")
                .font(.system(size: 14, weight: .medium))
                .foregroundStyle(PadexaTheme.textSecondary)

            HStack(spacing: 10) {
                PrimaryButton(title: "Accept") {
                    Task {
                        await socialStore.acceptIncomingInvite(invite, currentUser: authViewModel.currentUser)
                    }
                }
                OutlineActionButton(title: "Reject", icon: "xmark") {
                    Task {
                        await socialStore.rejectIncomingInvite(invite)
                    }
                }
            }
        }
        .padding(18)
        .padexaCardChrome(cornerRadius: 22, shadowRadius: 16, shadowY: 8)
    }

    private func friendsSection(title: String, subtitle: String, friends: [FriendProfile]) -> some View {
        VStack(alignment: .leading, spacing: 14) {
            VStack(alignment: .leading, spacing: 3) {
                Text(title)
                    .font(.system(size: 18, weight: .bold))
                    .foregroundStyle(.white)
                Text(subtitle)
                    .font(.system(size: 12, weight: .medium))
                    .foregroundStyle(PadexaTheme.textSecondary)
            }

            if friends.isEmpty {
                Text("No friends in this section yet.")
                    .font(.system(size: 13, weight: .medium))
                    .foregroundStyle(PadexaTheme.textMuted)
            } else {
                LazyVStack(spacing: 10) {
                    ForEach(friends) { friend in
                        FriendRow(
                            profile: friend,
                            canInvite: friend.availability == .online
                        ) {
                            selectedProfile = friend
                        } onInvite: {
                            Task {
                                _ = await socialStore.sendInvite(
                                    to: friend,
                                    matchID: UUID().uuidString,
                                    sender: authViewModel.currentUser
                                )
                            }
                        }
                    }
                }
            }
        }
        .padding(18)
        .padexaCardChrome(cornerRadius: 22, shadowRadius: 16, shadowY: 8)
    }

    private func requestSection<Content: View>(title: String, @ViewBuilder content: () -> Content) -> some View {
        VStack(alignment: .leading, spacing: 14) {
            Text(title)
                .font(.system(size: 18, weight: .bold))
                .foregroundStyle(.white)
            content()
        }
        .padding(18)
        .padexaCardChrome(cornerRadius: 22, shadowRadius: 16, shadowY: 8)
    }

    private var activityFeedSection: some View {
        VStack(alignment: .leading, spacing: 14) {
            Text("Activity Feed")
                .font(.system(size: 18, weight: .bold))
                .foregroundStyle(.white)

            ForEach(socialStore.activityFeed.prefix(4)) { activity in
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
                .background(Color.white.opacity(0.04))
                .clipShape(RoundedRectangle(cornerRadius: 16, style: .continuous))
            }
        }
        .padding(18)
        .padexaCardChrome(cornerRadius: 22, shadowRadius: 16, shadowY: 8)
    }

    private var chatSection: some View {
        VStack(alignment: .leading, spacing: 14) {
            Text("Friend Chat")
                .font(.system(size: 18, weight: .bold))
                .foregroundStyle(.white)

            if socialStore.directThreads.isEmpty {
                Text("No chat threads yet.")
                    .font(.system(size: 13, weight: .medium))
                    .foregroundStyle(PadexaTheme.textMuted)
            } else {
                Picker("Chat", selection: $selectedThreadID) {
                    ForEach(socialStore.directThreads) { thread in
                        Text(thread.title).tag(Optional(thread.id))
                    }
                }
                .pickerStyle(.menu)
                .tint(.white)

                if let thread = socialStore.directThreads.first(where: { $0.id == selectedThreadID }) ?? socialStore.directThreads.first {
                    VStack(spacing: 10) {
                        ForEach(thread.messages.suffix(3)) { message in
                            HStack {
                                VStack(alignment: .leading, spacing: 3) {
                                    Text(message.senderName)
                                        .font(.system(size: 11, weight: .bold))
                                        .foregroundStyle(PadexaTheme.primaryGreen)
                                    Text(message.text)
                                        .font(.system(size: 13, weight: .medium))
                                        .foregroundStyle(.white)
                                }
                                Spacer()
                            }
                            .padding(12)
                            .background(Color.white.opacity(0.04))
                            .clipShape(RoundedRectangle(cornerRadius: 14, style: .continuous))
                        }

                        HStack(spacing: 10) {
                            InputField(icon: "message.fill", placeholder: "Message", kind: .text, text: $draftMessage)
                            Button {
                                socialStore.sendMessage(draftMessage, in: thread.id, from: authViewModel.currentUser)
                                draftMessage = ""
                            } label: {
                                Image(systemName: "arrow.up.circle.fill")
                                    .font(.system(size: 28))
                                    .foregroundStyle(PadexaTheme.primaryGreen)
                            }
                            .disabled(draftMessage.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty)
                        }
                    }
                }
            }
        }
        .padding(18)
        .padexaCardChrome(cornerRadius: 22, shadowRadius: 16, shadowY: 8)
    }
}

private struct FriendRow: View {
    let profile: FriendProfile
    let canInvite: Bool
    let onTap: () -> Void
    let onInvite: () -> Void

    var body: some View {
        Button(action: onTap) {
            HStack(spacing: 12) {
                ZStack(alignment: .bottomTrailing) {
                    Circle()
                        .fill(Color.white.opacity(0.08))
                        .frame(width: 46, height: 46)
                        .overlay {
                            Text(profile.initials)
                                .font(.system(size: 14, weight: .bold))
                                .foregroundStyle(.white)
                        }

                    StatusDot(status: profile.availability)
                }

                VStack(alignment: .leading, spacing: 4) {
                    Text(profile.displayName)
                        .font(.system(size: 15, weight: .semibold))
                        .foregroundStyle(.white)
                    Text(statusLine)
                        .font(.system(size: 12, weight: .medium))
                        .foregroundStyle(PadexaTheme.textSecondary)
                }

                Spacer()

                if canInvite {
                    Button(action: onInvite) {
                        Text("Invite")
                            .font(.system(size: 12, weight: .bold))
                            .foregroundStyle(.black)
                            .padding(.horizontal, 12)
                            .padding(.vertical, 8)
                            .background(PadexaTheme.primaryGreen)
                            .clipShape(Capsule())
                    }
                    .buttonStyle(.plain)
                }
            }
            .padding(14)
            .background(Color.white.opacity(0.04))
            .clipShape(RoundedRectangle(cornerRadius: 18, style: .continuous))
        }
        .buttonStyle(.plain)
    }

    private var statusLine: String {
        switch profile.availability {
        case .online: return "Available"
        case .offline: return "Offline"
        case .inMatch: return "In Match"
        case .doNotDisturb: return "Do Not Disturb"
        }
    }
}

private struct SearchResultRow: View {
    let profile: FriendProfile
    let isPending: Bool
    let onAdd: () -> Void

    var body: some View {
        HStack(spacing: 12) {
            Circle()
                .fill(Color.white.opacity(0.08))
                .frame(width: 40, height: 40)
                .overlay {
                    Text(profile.initials)
                        .font(.system(size: 13, weight: .bold))
                        .foregroundStyle(.white)
                }

            VStack(alignment: .leading, spacing: 3) {
                Text(profile.displayName)
                    .font(.system(size: 14, weight: .semibold))
                    .foregroundStyle(.white)
                Text("@\(profile.username)")
                    .font(.system(size: 12, weight: .medium))
                    .foregroundStyle(PadexaTheme.textSecondary)
            }

            Spacer()

            Button(action: onAdd) {
                Text(isPending ? "Pending" : "Add")
                    .font(.system(size: 12, weight: .bold))
                    .foregroundStyle(isPending ? .white : .black)
                    .padding(.horizontal, 12)
                    .padding(.vertical, 8)
                    .background(isPending ? Color.white.opacity(0.08) : PadexaTheme.primaryGreen)
                    .clipShape(Capsule())
            }
            .disabled(isPending)
        }
        .padding(12)
        .background(Color.white.opacity(0.04))
        .clipShape(RoundedRectangle(cornerRadius: 16, style: .continuous))
    }
}

private struct IncomingRequestCard: View {
    let profile: FriendProfile
    let onAccept: () -> Void
    let onReject: () -> Void

    var body: some View {
        HStack(spacing: 12) {
            Circle()
                .fill(Color.white.opacity(0.08))
                .frame(width: 44, height: 44)
                .overlay {
                    Text(profile.initials)
                        .font(.system(size: 14, weight: .bold))
                        .foregroundStyle(.white)
                }

            VStack(alignment: .leading, spacing: 4) {
                Text(profile.displayName)
                    .font(.system(size: 15, weight: .semibold))
                    .foregroundStyle(.white)
                Text("Wants to connect")
                    .font(.system(size: 12, weight: .medium))
                    .foregroundStyle(PadexaTheme.textSecondary)
            }

            Spacer()

            HStack(spacing: 8) {
                Button("Accept", action: onAccept)
                    .font(.system(size: 12, weight: .bold))
                    .foregroundStyle(.black)
                    .padding(.horizontal, 12)
                    .padding(.vertical, 8)
                    .background(PadexaTheme.primaryGreen)
                    .clipShape(Capsule())

                Button("Reject", action: onReject)
                    .font(.system(size: 12, weight: .bold))
                    .foregroundStyle(.white)
                    .padding(.horizontal, 12)
                    .padding(.vertical, 8)
                    .background(Color.white.opacity(0.08))
                    .clipShape(Capsule())
            }
        }
        .padding(14)
        .background(Color.white.opacity(0.04))
        .clipShape(RoundedRectangle(cornerRadius: 18, style: .continuous))
    }
}

private struct PendingFriendRow: View {
    let profile: FriendProfile

    var body: some View {
        HStack(spacing: 12) {
            Circle()
                .fill(Color.white.opacity(0.08))
                .frame(width: 40, height: 40)
                .overlay {
                    Text(profile.initials)
                        .font(.system(size: 13, weight: .bold))
                        .foregroundStyle(.white)
                }
            VStack(alignment: .leading, spacing: 3) {
                Text(profile.displayName)
                    .font(.system(size: 14, weight: .semibold))
                    .foregroundStyle(.white)
                Text("Pending")
                    .font(.system(size: 12, weight: .medium))
                    .foregroundStyle(PadexaTheme.textSecondary)
            }
            Spacer()
        }
        .padding(12)
        .background(Color.white.opacity(0.04))
        .clipShape(RoundedRectangle(cornerRadius: 16, style: .continuous))
    }
}

private struct FriendProfileSheet: View {
    let profile: FriendProfile

    var body: some View {
        NavigationStack {
            ZStack {
                PadexaTheme.background.ignoresSafeArea()

                VStack(spacing: 18) {
                    Circle()
                        .fill(Color.white.opacity(0.08))
                        .frame(width: 88, height: 88)
                        .overlay {
                            Text(profile.initials)
                                .font(.system(size: 28, weight: .bold))
                                .foregroundStyle(.white)
                        }

                    VStack(spacing: 6) {
                        Text(profile.displayName)
                            .font(.system(size: 24, weight: .bold))
                            .foregroundStyle(.white)
                        Text("@\(profile.username)")
                            .font(.system(size: 14, weight: .medium))
                            .foregroundStyle(PadexaTheme.textSecondary)
                    }

                    VStack(spacing: 10) {
                        detailRow("Status", value: statusText)
                        detailRow("Rating", value: profile.rating.map(String.init) ?? "—")
                        detailRow("Availability", value: statusText)
                    }
                }
                .padding(PadexaTheme.horizontalPadding)
            }
            .navigationTitle("Friend Profile")
            .navigationBarTitleDisplayMode(.inline)
            .padexaNavigationChrome()
        }
    }

    private var statusText: String {
        switch profile.availability {
        case .online: return "Online"
        case .offline: return "Offline"
        case .inMatch: return "In Match"
        case .doNotDisturb: return "Do Not Disturb"
        }
    }

    private func detailRow(_ title: String, value: String) -> some View {
        HStack {
            Text(title)
                .foregroundStyle(PadexaTheme.textSecondary)
            Spacer()
            Text(value)
                .foregroundStyle(.white)
        }
        .font(.system(size: 14, weight: .semibold))
        .padding(14)
        .background(Color.white.opacity(0.04))
        .clipShape(RoundedRectangle(cornerRadius: 16, style: .continuous))
    }
}

#Preview {
    NavigationStack {
        FriendsView()
            .environmentObject(AuthViewModel())
            .environmentObject(SocialStore())
    }
}
