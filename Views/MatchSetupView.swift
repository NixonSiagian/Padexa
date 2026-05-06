//
//  MatchSetupView.swift
//  Padexa
//

import SwiftUI
import UIKit

enum GameMode: String, CaseIterable, Identifiable {
    case classic = "Classic"
    case americano = "Americano"

    var id: String { rawValue }

    var icon: String {
        switch self {
        case .classic:
            return "figure.tennis"
        case .americano:
            return "shuffle.circle.fill"
        }
    }

    var subtitle: String {
        switch self {
        case .classic:
            return "Traditional match play with flexible teams and a live scoreboard."
        case .americano:
            return "Rotating pairings for four players with cumulative scoring."
        }
    }
}

private enum MatchScoreType: String, CaseIterable, Identifiable {
    case set = "Set"
    case timeBased = "Time-based"

    var id: String { rawValue }
}

private struct MatchSettings: Equatable {
    var duration = 60
    var scoreType: MatchScoreType = .set
    var selectedCourt: String = "Center Court"
}

private struct TeamAssignment: Equatable {
    var teamA: [Player]
    var teamB: [Player]

    var isBalanced: Bool {
        abs(teamA.count - teamB.count) <= 1
    }
}

private struct MatchLobbyState {
    var selectedMode: GameMode = .classic
    var selectedPlayerIDs: Set<UUID> = []
    var guestPlayers: [Player] = []
    var invitedPlayers: [Player] = []
    var generatedTeams: TeamAssignment?
    var settings = MatchSettings()
}

struct MatchSetupView: View {
    @EnvironmentObject private var authViewModel: AuthViewModel
    @EnvironmentObject private var playerStore: PlayerStore
    @EnvironmentObject private var clubStore: ClubStore
    @EnvironmentObject private var socialStore: SocialStore

    @State private var lobby = MatchLobbyState()
    @State private var guestName = ""
    @State private var isGuestInputExpanded = false
    @State private var isSettingsExpanded = true
    @State private var showInviteSheet = false
    @State private var shouldStartMatch = false
    @State private var isStartingMatch = false

    var body: some View {
        ZStack {
            PadexaTheme.background
                .overlay(alignment: .topTrailing) {
                    Circle()
                        .fill(PadexaTheme.primaryGreen.opacity(0.14))
                        .frame(width: 280, height: 280)
                        .blur(radius: 42)
                        .offset(x: 84, y: -40)
                }
                .ignoresSafeArea()

            ScrollView(showsIndicators: false) {
                VStack(alignment: .leading, spacing: 22) {
                    StepIndicatorView(activeStep: activeStep, completedSteps: completedSteps)
                    ModeSelectorView(selectedMode: $lobby.selectedMode)
                    PlayerListView(
                        players: availablePlayers,
                        selectedIDs: $lobby.selectedPlayerIDs,
                        guestPlayers: lobby.guestPlayers,
                        invitedPlayers: lobby.invitedPlayers,
                        maxPlayers: lobby.selectedMode == .americano ? 4 : 4
                    ) { player in
                        togglePlayer(player.id)
                    }
                    helperContent
                    GuestInputView(
                        isExpanded: $isGuestInputExpanded,
                        guestName: $guestName,
                        onAddGuest: addGuestPlayer
                    )
                    inviteSection
                    MatchSettingsView(
                        isExpanded: $isSettingsExpanded,
                        settings: $lobby.settings,
                        availableCourts: availableCourts
                    )
                    TeamSectionView(
                        generatedTeams: lobby.generatedTeams,
                        selectedPlayers: selectedPlayers,
                        onGenerateRandom: { autoBalanceTeams(skillBased: false) },
                        onGenerateSkillBased: { autoBalanceTeams(skillBased: true) }
                    )
                    CourtPreviewView(generatedTeams: lobby.generatedTeams, mode: lobby.selectedMode)
                    validationSection
                    startSection
                }
                .padding(.horizontal, PadexaTheme.horizontalPadding)
                .padding(.top, 18)
                .padding(.bottom, 34)
            }
        }
        .navigationTitle("Create Match")
        .padexaNavigationChrome()
        .sheet(isPresented: $showInviteSheet) {
            InviteFriendsSheet(
                onlineFriends: socialStore.onlineFriends,
                invitedProfiles: invitedProfileIDs,
                quickInviteFriends: socialStore.quickInviteFriends,
                suggestedFriends: socialStore.suggestedFriends,
                onInvite: { friend in
                    await sendInvite(to: friend)
                }
            )
            .presentationDetents([.fraction(0.76)])
            .presentationDragIndicator(.visible)
        }
        .navigationDestination(isPresented: $shouldStartMatch) {
            destinationView()
        }
        .task {
            await socialStore.bootstrap(currentUser: authViewModel.currentUser)
            syncAcceptedInvites()
        }
        .onChange(of: socialStore.matchInvites) { _, _ in
            withAnimation(.spring(response: 0.4, dampingFraction: 0.82)) {
                syncAcceptedInvites()
            }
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

    private var availablePlayers: [Player] {
        playerStore.players
    }

    private var selectedStoredPlayers: [Player] {
        playerStore.players.filter { lobby.selectedPlayerIDs.contains($0.id) }
    }

    private var selectedPlayers: [Player] {
        Array((selectedStoredPlayers + lobby.invitedPlayers + lobby.guestPlayers).prefix(4))
    }

    private var invitedProfileIDs: Set<String> {
        Set(
            socialStore.matchInvites.compactMap {
                guard $0.status == .pending || $0.status == .accepted else { return nil }
                return $0.receiverID
            }
        )
    }

    private var availableCourts: [String] {
        let clubNames = clubStore.clubs.map(\.name)
        return clubNames.isEmpty ? ["Center Court", "Court 2", "Court 3"] : clubNames
    }

    private var activeStep: Int {
        if isReadyToStart {
            return 3
        }
        if !selectedPlayers.isEmpty {
            return 2
        }
        return 1
    }

    private var completedSteps: Set<Int> {
        var completed: Set<Int> = [1]
        if !selectedPlayers.isEmpty {
            completed.insert(2)
        }
        if isReadyToStart {
            completed.insert(3)
        }
        return completed
    }

    private var minimumPlayersRequired: Int {
        lobby.selectedMode == .americano ? 4 : 2
    }

    private var canGenerateTeams: Bool {
        selectedPlayers.count >= 2
    }

    private var isReadyToStart: Bool {
        guard selectedPlayers.count >= minimumPlayersRequired else { return false }
        if lobby.selectedMode == .americano {
            return selectedPlayers.count == 4
        }
        return true
    }

    private var helperContent: some View {
        VStack(alignment: .leading, spacing: 10) {
            if availablePlayers.isEmpty && lobby.guestPlayers.isEmpty && lobby.invitedPlayers.isEmpty {
                HelperEmptyStateView(
                    icon: "person.2.slash",
                    title: "No players in the lobby yet",
                    message: "Pick saved players, invite friends, or drop in a guest to start building the match."
                )
            } else if selectedPlayers.count < minimumPlayersRequired {
                HelperHintRow(
                    icon: "sparkles",
                    message: "Minimum \(minimumPlayersRequired) players required"
                )
            } else if lobby.generatedTeams == nil && selectedPlayers.count >= 2 {
                HelperHintRow(
                    icon: "wand.and.stars",
                    message: "Auto-balance teams to light up the court preview."
                )
            }
        }
    }

    private var inviteSection: some View {
        VStack(alignment: .leading, spacing: 14) {
            HStack {
                VStack(alignment: .leading, spacing: 4) {
                    Text("Invite Friends")
                        .font(.system(size: 18, weight: .bold))
                        .foregroundStyle(.white)
                    Text("Online friends are prioritized and can join this lobby in real time.")
                        .font(.system(size: 13, weight: .medium))
                        .foregroundStyle(PadexaTheme.textSecondary)
                }
                Spacer()
                OutlineActionButton(title: "Invite", icon: "paperplane.fill") {
                    showInviteSheet = true
                }
            }

            if socialStore.matchInvites.isEmpty {
                Text("No invites sent yet.")
                    .font(.system(size: 13, weight: .medium))
                    .foregroundStyle(PadexaTheme.textMuted)
            } else {
                LazyVStack(spacing: 10) {
                    ForEach(socialStore.matchInvites.prefix(4)) { invite in
                        InviteStatusRow(
                            invite: invite,
                            onCancel: {
                                Task { await socialStore.cancelInvite(invite) }
                            }
                        )
                    }
                }
            }
        }
        .padding(18)
        .padexaCardChrome(cornerRadius: 22, shadowRadius: 18, shadowY: 10)
    }

    private var validationSection: some View {
        VStack(alignment: .leading, spacing: 10) {
            if selectedPlayers.count < minimumPlayersRequired {
                ValidationHintView(
                    icon: "exclamationmark.triangle.fill",
                    title: "Need more players",
                    message: "Minimum \(minimumPlayersRequired) players required to start \(lobby.selectedMode.rawValue.lowercased())."
                )
            } else if let teams = lobby.generatedTeams, !teams.isBalanced {
                ValidationHintView(
                    icon: "arrow.triangle.branch",
                    title: "Teams can be balanced",
                    message: "Try the smart generator to even out player counts or ratings."
                )
            } else if lobby.generatedTeams == nil && selectedPlayers.count >= 2 {
                ValidationHintView(
                    icon: "checkmark.seal.fill",
                    title: "Lobby ready",
                    message: "Generate teams for a cleaner court setup, or start immediately in classic mode."
                )
            }
        }
    }

    private var startSection: some View {
        VStack(alignment: .leading, spacing: 14) {
            HStack {
                VStack(alignment: .leading, spacing: 4) {
                    Text("Start Match")
                        .font(.system(size: 18, weight: .bold))
                        .foregroundStyle(.white)
                    Text("Selected \(selectedPlayers.count) / 4 players")
                        .font(.system(size: 13, weight: .medium))
                        .foregroundStyle(PadexaTheme.textSecondary)
                }
                Spacer()
                if let teams = lobby.generatedTeams {
                    Text(teams.isBalanced ? "Balanced" : "Custom")
                        .font(.system(size: 11, weight: .bold))
                        .foregroundStyle(teams.isBalanced ? .black : .white)
                        .padding(.horizontal, 10)
                        .padding(.vertical, 6)
                        .background(teams.isBalanced ? PadexaTheme.primaryGreen : Color.white.opacity(0.08))
                        .clipShape(Capsule())
                }
            }

            PrimaryButtonView(
                title: isStartingMatch ? "Preparing Lobby..." : "Start Match",
                subtitle: startButtonSubtitle,
                isEnabled: isReadyToStart && !isStartingMatch
            ) {
                startMatch()
            }
        }
        .padding(18)
        .padexaCardChrome(cornerRadius: 24, shadowRadius: 20, shadowY: 10)
    }

    private var startButtonSubtitle: String {
        if selectedPlayers.count < minimumPlayersRequired {
            return "Minimum \(minimumPlayersRequired) players required"
        }
        if lobby.generatedTeams == nil {
            return "Teams can still be auto-generated"
        }
        return "Launch into a live match lobby"
    }

    private func togglePlayer(_ id: UUID) {
        let feedback = UIImpactFeedbackGenerator(style: .light)
        feedback.impactOccurred()

        withAnimation(.spring(response: 0.34, dampingFraction: 0.72)) {
            if lobby.selectedPlayerIDs.contains(id) {
                lobby.selectedPlayerIDs.remove(id)
            } else if selectedPlayers.count < 4 {
                lobby.selectedPlayerIDs.insert(id)
            }
            normalizeTeamsAfterSelection()
        }
    }

    private func addGuestPlayer() {
        let trimmed = guestName.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !trimmed.isEmpty, selectedPlayers.count < 4 else { return }

        let feedback = UIImpactFeedbackGenerator(style: .light)
        feedback.impactOccurred()

        withAnimation(.spring(response: 0.38, dampingFraction: 0.78)) {
            lobby.guestPlayers.append(
                Player(
                    id: UUID(),
                    name: trimmed,
                    isGuest: true,
                    username: nil,
                    avatarURL: nil,
                    rating: nil
                )
            )
            guestName = ""
            isGuestInputExpanded = false
            normalizeTeamsAfterSelection()
        }
    }

    private func autoBalanceTeams(skillBased: Bool) {
        guard canGenerateTeams else { return }
        let ordered: [Player]
        if skillBased {
            ordered = selectedPlayers.sorted { ($0.rating ?? 75) > ($1.rating ?? 75) }
        } else {
            ordered = selectedPlayers.shuffled()
        }

        var teamA: [Player] = []
        var teamB: [Player] = []

        for (index, player) in ordered.enumerated() {
            if skillBased {
                if index.isMultiple(of: 2) {
                    teamA.append(player)
                } else {
                    teamB.append(player)
                }
            } else if teamA.count <= teamB.count {
                teamA.append(player)
            } else {
                teamB.append(player)
            }
        }

        let feedback = UINotificationFeedbackGenerator()
        feedback.notificationOccurred(.success)

        withAnimation(.spring(response: 0.5, dampingFraction: 0.8)) {
            lobby.generatedTeams = TeamAssignment(teamA: teamA, teamB: teamB)
        }
    }

    private func normalizeTeamsAfterSelection() {
        guard let teams = lobby.generatedTeams else { return }
        let currentIDs = Set(selectedPlayers.map(\.id))
        let teamA = teams.teamA.filter { currentIDs.contains($0.id) }
        let teamB = teams.teamB.filter { currentIDs.contains($0.id) }
        lobby.generatedTeams = teamA.isEmpty && teamB.isEmpty ? nil : TeamAssignment(teamA: teamA, teamB: teamB)
    }

    private func sendInvite(to friend: FriendProfile) async {
        let lobbyID = UUID().uuidString
        _ = await socialStore.sendInvite(to: friend, matchID: lobbyID, sender: authViewModel.currentUser)
    }

    private func syncAcceptedInvites() {
        let acceptedProfiles = socialStore.matchInvites
            .filter { $0.status == .accepted }
            .compactMap { socialStore.profile(for: $0.receiverID) }

        let existingUsernames = Set((lobby.invitedPlayers + lobby.guestPlayers + selectedStoredPlayers).compactMap(\.username))
        let newPlayers = acceptedProfiles.compactMap { profile -> Player? in
            guard !existingUsernames.contains(profile.username), selectedPlayers.count < 4 else { return nil }
            return Player(
                id: UUID(),
                name: profile.displayName,
                isGuest: false,
                username: profile.username,
                avatarURL: profile.avatarURL,
                rating: profile.rating
            )
        }

        if !newPlayers.isEmpty {
            lobby.invitedPlayers.append(contentsOf: newPlayers)
            normalizeTeamsAfterSelection()
        }
    }

    private func startMatch() {
        guard isReadyToStart else { return }

        let feedback = UIImpactFeedbackGenerator(style: .medium)
        feedback.impactOccurred()

        withAnimation(.spring(response: 0.35, dampingFraction: 0.76)) {
            isStartingMatch = true
        }

        if let currentUser = authViewModel.currentUser {
            socialStore.updateOwnStatus(.inMatch, currentUser: currentUser)
        }

        Task {
            try? await Task.sleep(for: .milliseconds(520))
            await MainActor.run {
                isStartingMatch = false
                shouldStartMatch = true
            }
        }
    }

    @ViewBuilder
    private func destinationView() -> some View {
        switch lobby.selectedMode {
        case .classic:
            ScoreboardView(players: selectedPlayers)
        case .americano:
            AmericanoView(players: Array(selectedPlayers.prefix(4)))
        }
    }
}

private struct StepIndicatorView: View {
    let activeStep: Int
    let completedSteps: Set<Int>

    var body: some View {
        HStack(spacing: 12) {
            ForEach(1...3, id: \.self) { step in
                VStack(alignment: .leading, spacing: 8) {
                    HStack(spacing: 10) {
                        Circle()
                            .fill(fillColor(for: step))
                            .frame(width: 28, height: 28)
                            .overlay {
                                if completedSteps.contains(step) && step != activeStep {
                                    Image(systemName: "checkmark")
                                        .font(.system(size: 11, weight: .bold))
                                        .foregroundStyle(.black)
                                } else {
                                    Text("\(step)")
                                        .font(.system(size: 12, weight: .bold))
                                        .foregroundStyle(step == activeStep ? .black : .white)
                                }
                            }
                            .shadow(color: fillColor(for: step).opacity(step == activeStep ? 0.32 : 0), radius: 12, x: 0, y: 6)

                        if step < 3 {
                            Rectangle()
                                .fill(completedSteps.contains(step + 1) ? PadexaTheme.primaryGreen.opacity(0.7) : Color.white.opacity(0.1))
                                .frame(height: 2)
                        }
                    }
                    Text(title(for: step))
                        .font(.system(size: 12, weight: .semibold))
                        .foregroundStyle(step == activeStep ? .white : PadexaTheme.textSecondary)
                }
                .frame(maxWidth: .infinity, alignment: .leading)
            }
        }
        .padding(18)
        .background(Color.white.opacity(0.05))
        .overlay(
            RoundedRectangle(cornerRadius: 20, style: .continuous)
                .stroke(Color.white.opacity(0.08), lineWidth: 1)
        )
        .clipShape(RoundedRectangle(cornerRadius: 20, style: .continuous))
        .animation(.spring(response: 0.34, dampingFraction: 0.8), value: activeStep)
    }

    private func title(for step: Int) -> String {
        switch step {
        case 1: return "Mode"
        case 2: return "Players"
        default: return "Start"
        }
    }

    private func fillColor(for step: Int) -> Color {
        if step == activeStep || completedSteps.contains(step) {
            return PadexaTheme.primaryGreen
        }
        return Color.white.opacity(0.08)
    }
}

private struct ModeSelectorView: View {
    @Binding var selectedMode: GameMode
    @Namespace private var modeNamespace

    var body: some View {
        VStack(alignment: .leading, spacing: 14) {
            Text("Choose Game Mode")
                .font(.system(size: 18, weight: .bold))
                .foregroundStyle(.white)

            HStack(spacing: 10) {
                ForEach(GameMode.allCases) { mode in
                    Button {
                        withAnimation(.spring(response: 0.36, dampingFraction: 0.78)) {
                            selectedMode = mode
                        }
                    } label: {
                        VStack(alignment: .leading, spacing: 6) {
                            HStack(spacing: 8) {
                                Image(systemName: mode.icon)
                                Text(mode.rawValue)
                            }
                            .font(.system(size: 15, weight: .bold))
                            .foregroundStyle(selectedMode == mode ? .black : .white)
                            .frame(maxWidth: .infinity, alignment: .leading)

                            if selectedMode == mode {
                                Text(mode.subtitle)
                                    .font(.system(size: 12, weight: .medium))
                                    .foregroundStyle(.black.opacity(0.82))
                                    .transition(.opacity.combined(with: .move(edge: .bottom)))
                            }
                        }
                        .padding(16)
                        .frame(maxWidth: .infinity, minHeight: 92, alignment: .topLeading)
                        .background {
                            if selectedMode == mode {
                                RoundedRectangle(cornerRadius: 20, style: .continuous)
                                    .fill(
                                        LinearGradient(
                                            colors: [PadexaTheme.primaryGreen, PadexaTheme.primaryGreen.opacity(0.82)],
                                            startPoint: .topLeading,
                                            endPoint: .bottomTrailing
                                        )
                                    )
                                    .matchedGeometryEffect(id: "mode", in: modeNamespace)
                            } else {
                                RoundedRectangle(cornerRadius: 20, style: .continuous)
                                    .fill(Color.white.opacity(0.04))
                            }
                        }
                        .overlay(
                            RoundedRectangle(cornerRadius: 20, style: .continuous)
                                .stroke(selectedMode == mode ? Color.white.opacity(0.08) : Color.white.opacity(0.06), lineWidth: 1)
                        )
                    }
                    .buttonStyle(ScaleTapButtonStyle())
                }
            }
        }
        .padding(18)
        .padexaCardChrome(cornerRadius: 24, shadowRadius: 18, shadowY: 8)
    }
}

private struct PlayerListView: View {
    let players: [Player]
    @Binding var selectedIDs: Set<UUID>
    let guestPlayers: [Player]
    let invitedPlayers: [Player]
    let maxPlayers: Int
    let onToggle: (Player) -> Void

    private let columns = [
        GridItem(.flexible(), spacing: 12),
        GridItem(.flexible(), spacing: 12),
    ]

    private var selectedCount: Int {
        min(selectedIDs.count + guestPlayers.count + invitedPlayers.count, maxPlayers)
    }

    var body: some View {
        VStack(alignment: .leading, spacing: 16) {
            HStack {
                VStack(alignment: .leading, spacing: 4) {
                    Text("Players")
                        .font(.system(size: 18, weight: .bold))
                        .foregroundStyle(.white)
                    Text("Selected \(selectedCount) / \(maxPlayers) players")
                        .font(.system(size: 13, weight: .medium))
                        .foregroundStyle(PadexaTheme.textSecondary)
                }
                Spacer()
                if !invitedPlayers.isEmpty {
                    Text("\(invitedPlayers.count) joined")
                        .font(.system(size: 11, weight: .bold))
                        .foregroundStyle(.black)
                        .padding(.horizontal, 10)
                        .padding(.vertical, 6)
                        .background(PadexaTheme.primaryGreen)
                        .clipShape(Capsule())
                }
            }

            LazyVGrid(columns: columns, spacing: 12) {
                ForEach(players) { player in
                    PlayerCardView(
                        player: player,
                        isSelected: selectedIDs.contains(player.id)
                    ) {
                        onToggle(player)
                    }
                }

                ForEach(invitedPlayers) { player in
                    PlayerCardView(player: player, isSelected: true, isRemoteFriend: true) { }
                }

                ForEach(guestPlayers) { player in
                    PlayerCardView(player: player, isSelected: true, isGuest: true) { }
                }
            }
        }
        .padding(18)
        .padexaCardChrome(cornerRadius: 22, shadowRadius: 18, shadowY: 10)
    }
}

private struct PlayerCardView: View {
    let player: Player
    let isSelected: Bool
    var isGuest = false
    var isRemoteFriend = false
    let action: () -> Void

    @State private var pressed = false

    var body: some View {
        Button {
            action()
        } label: {
            VStack(alignment: .leading, spacing: 14) {
                HStack(alignment: .top) {
                    ZStack {
                        Circle()
                            .fill(isSelected ? PadexaTheme.primaryGreen.opacity(0.24) : Color.white.opacity(0.08))
                            .frame(width: 44, height: 44)
                        Text(initials)
                            .font(.system(size: 15, weight: .bold))
                            .foregroundStyle(.white)
                    }

                    Spacer()

                    Image(systemName: isSelected ? "checkmark.circle.fill" : "circle")
                        .font(.system(size: 18, weight: .semibold))
                        .foregroundStyle(isSelected ? PadexaTheme.primaryGreen : PadexaTheme.textMuted)
                }

                VStack(alignment: .leading, spacing: 4) {
                    Text(player.name)
                        .font(.system(size: 15, weight: .bold))
                        .foregroundStyle(.white)
                        .lineLimit(1)

                    if let username = player.username {
                        Text("@\(username)")
                            .font(.system(size: 12, weight: .medium))
                            .foregroundStyle(PadexaTheme.textMuted)
                    } else if isGuest {
                        Text("Guest player")
                            .font(.system(size: 12, weight: .medium))
                            .foregroundStyle(PadexaTheme.textMuted)
                    } else if isRemoteFriend {
                        Text("Joined from invite")
                            .font(.system(size: 12, weight: .medium))
                            .foregroundStyle(PadexaTheme.textMuted)
                    }
                }

                if isGuest || isRemoteFriend {
                    Text(isGuest ? "GUEST" : "FRIEND")
                        .font(.system(size: 10, weight: .black))
                        .tracking(0.8)
                        .foregroundStyle(isGuest ? .white : .black)
                        .padding(.horizontal, 8)
                        .padding(.vertical, 5)
                        .background(isGuest ? Color.white.opacity(0.08) : PadexaTheme.primaryGreen.opacity(0.92))
                        .clipShape(Capsule())
                }
            }
            .padding(16)
            .frame(maxWidth: .infinity, minHeight: 156, alignment: .topLeading)
            .background(
                RoundedRectangle(cornerRadius: 20, style: .continuous)
                    .fill(Color.white.opacity(isGuest ? 0.035 : 0.05))
                    .overlay(.ultraThinMaterial.opacity(0.08))
            )
            .overlay(
                RoundedRectangle(cornerRadius: 20, style: .continuous)
                    .stroke(
                        isSelected ? PadexaTheme.primaryGreen.opacity(0.92) : Color.white.opacity(0.08),
                        lineWidth: isSelected ? 1.4 : 1
                    )
            )
            .shadow(color: isSelected ? PadexaTheme.primaryGreen.opacity(0.22) : .clear, radius: 16, x: 0, y: 10)
            .scaleEffect(pressed ? 0.97 : 1)
        }
        .buttonStyle(.plain)
        .simultaneousGesture(
            DragGesture(minimumDistance: 0)
                .onChanged { _ in
                    withAnimation(.easeOut(duration: 0.12)) { pressed = true }
                }
                .onEnded { _ in
                    withAnimation(.spring(response: 0.28, dampingFraction: 0.7)) { pressed = false }
                }
        )
    }

    private var initials: String {
        let pieces = player.name.split(separator: " ").prefix(2)
        let joined = pieces.compactMap { $0.first }.map(String.init).joined()
        return joined.isEmpty ? String(player.name.prefix(1)).uppercased() : joined.uppercased()
    }
}

private struct GuestInputView: View {
    @Binding var isExpanded: Bool
    @Binding var guestName: String
    let onAddGuest: () -> Void

    var body: some View {
        VStack(alignment: .leading, spacing: 14) {
            HStack {
                VStack(alignment: .leading, spacing: 4) {
                    Text("Guest Players")
                        .font(.system(size: 18, weight: .bold))
                        .foregroundStyle(.white)
                    Text("Drop a guest straight into the lobby without leaving the screen.")
                        .font(.system(size: 13, weight: .medium))
                        .foregroundStyle(PadexaTheme.textSecondary)
                }
                Spacer()
                Button {
                    withAnimation(.spring(response: 0.36, dampingFraction: 0.8)) {
                        isExpanded.toggle()
                    }
                } label: {
                    Image(systemName: isExpanded ? "xmark" : "plus")
                        .font(.system(size: 14, weight: .bold))
                        .foregroundStyle(.black)
                        .frame(width: 40, height: 40)
                        .background(PadexaTheme.primaryGreen)
                        .clipShape(Circle())
                }
                .buttonStyle(ScaleTapButtonStyle())
            }

            if isExpanded {
                HStack(spacing: 10) {
                    InputField(icon: "person.fill.badge.plus", placeholder: "Guest name", kind: .text, text: $guestName)
                    Button {
                        onAddGuest()
                    } label: {
                        Image(systemName: "arrow.up")
                            .font(.system(size: 16, weight: .bold))
                            .foregroundStyle(.black)
                            .frame(width: 54, height: 54)
                            .background(PadexaTheme.primaryGreen)
                            .clipShape(RoundedRectangle(cornerRadius: 18, style: .continuous))
                    }
                    .disabled(guestName.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty)
                    .opacity(guestName.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty ? 0.6 : 1)
                }
                .transition(.move(edge: .top).combined(with: .opacity))
            }
        }
        .padding(18)
        .padexaCardChrome(cornerRadius: 22, shadowRadius: 16, shadowY: 8)
    }
}

private struct MatchSettingsView: View {
    @Binding var isExpanded: Bool
    @Binding var settings: MatchSettings
    let availableCourts: [String]

    var body: some View {
        VStack(alignment: .leading, spacing: 16) {
            Button {
                withAnimation(.spring(response: 0.34, dampingFraction: 0.8)) {
                    isExpanded.toggle()
                }
            } label: {
                HStack {
                    VStack(alignment: .leading, spacing: 4) {
                        Text("Match Settings")
                            .font(.system(size: 18, weight: .bold))
                            .foregroundStyle(.white)
                        Text("Duration, score rules, and court setup.")
                            .font(.system(size: 13, weight: .medium))
                            .foregroundStyle(PadexaTheme.textSecondary)
                    }
                    Spacer()
                    Image(systemName: isExpanded ? "chevron.up" : "chevron.down")
                        .foregroundStyle(.white)
                }
            }
            .buttonStyle(.plain)

            if isExpanded {
                VStack(alignment: .leading, spacing: 16) {
                    VStack(alignment: .leading, spacing: 10) {
                        Text("Duration")
                            .font(.system(size: 14, weight: .semibold))
                            .foregroundStyle(.white)
                        HStack(spacing: 10) {
                            ForEach([30, 60, 90], id: \.self) { minutes in
                                SelectionChip(
                                    title: "\(minutes) min",
                                    isSelected: settings.duration == minutes
                                ) {
                                    settings.duration = minutes
                                }
                            }
                        }
                    }

                    VStack(alignment: .leading, spacing: 10) {
                        Text("Score Type")
                            .font(.system(size: 14, weight: .semibold))
                            .foregroundStyle(.white)
                        HStack(spacing: 10) {
                            ForEach(MatchScoreType.allCases) { scoreType in
                                SelectionChip(
                                    title: scoreType.rawValue,
                                    isSelected: settings.scoreType == scoreType
                                ) {
                                    settings.scoreType = scoreType
                                }
                            }
                        }
                    }

                    VStack(alignment: .leading, spacing: 10) {
                        Text("Court")
                            .font(.system(size: 14, weight: .semibold))
                            .foregroundStyle(.white)
                        ScrollView(.horizontal, showsIndicators: false) {
                            HStack(spacing: 10) {
                                ForEach(availableCourts, id: \.self) { court in
                                    SelectionChip(
                                        title: court,
                                        isSelected: settings.selectedCourt == court
                                    ) {
                                        settings.selectedCourt = court
                                    }
                                }
                            }
                        }
                    }
                }
                .transition(.opacity.combined(with: .move(edge: .top)))
            }
        }
        .padding(18)
        .padexaCardChrome(cornerRadius: 22, shadowRadius: 16, shadowY: 8)
    }
}

struct SelectionChip: View {
    let title: String
    let isSelected: Bool
    let action: () -> Void

    var body: some View {
        Button(action: action) {
            Text(title)
                .font(.system(size: 13, weight: .semibold))
                .foregroundStyle(isSelected ? .black : .white)
                .padding(.horizontal, 14)
                .padding(.vertical, 10)
                .background(isSelected ? PadexaTheme.primaryGreen : Color.white.opacity(0.06))
                .overlay(
                    Capsule()
                        .stroke(isSelected ? PadexaTheme.primaryGreen : Color.white.opacity(0.08), lineWidth: 1)
                )
                .clipShape(Capsule())
        }
        .buttonStyle(ScaleTapButtonStyle())
    }
}

private struct TeamSectionView: View {
    let generatedTeams: TeamAssignment?
    let selectedPlayers: [Player]
    let onGenerateRandom: () -> Void
    let onGenerateSkillBased: () -> Void

    var body: some View {
        VStack(alignment: .leading, spacing: 16) {
            HStack {
                VStack(alignment: .leading, spacing: 4) {
                    Text("Smart Team Generator")
                        .font(.system(size: 18, weight: .bold))
                        .foregroundStyle(.white)
                    Text("Build fair teams instantly, then preview them on court.")
                        .font(.system(size: 13, weight: .medium))
                        .foregroundStyle(PadexaTheme.textSecondary)
                }
                Spacer()
                if let generatedTeams {
                    Text(generatedTeams.isBalanced ? "Balanced" : "Custom")
                        .font(.system(size: 11, weight: .bold))
                        .foregroundStyle(generatedTeams.isBalanced ? .black : .white)
                        .padding(.horizontal, 10)
                        .padding(.vertical, 6)
                        .background(generatedTeams.isBalanced ? PadexaTheme.primaryGreen : Color.white.opacity(0.08))
                        .clipShape(Capsule())
                }
            }

            HStack(spacing: 10) {
                OutlineActionButton(title: "Random", icon: "shuffle", action: onGenerateRandom)
                OutlineActionButton(title: "Skill-based", icon: "chart.bar.fill", action: onGenerateSkillBased)
            }
            .disabled(selectedPlayers.count < 2)
            .opacity(selectedPlayers.count < 2 ? 0.6 : 1)

            if let generatedTeams {
                HStack(spacing: 12) {
                    TeamView(title: "Team A", players: generatedTeams.teamA)
                    TeamView(title: "Team B", players: generatedTeams.teamB)
                }
                .transition(.opacity.combined(with: .scale))
            } else {
                Text("Pick at least two players to generate teams.")
                    .font(.system(size: 13, weight: .medium))
                    .foregroundStyle(PadexaTheme.textMuted)
            }
        }
        .padding(18)
        .padexaCardChrome(cornerRadius: 22, shadowRadius: 16, shadowY: 8)
    }
}

private struct TeamView: View {
    let title: String
    let players: [Player]

    var body: some View {
        VStack(alignment: .leading, spacing: 12) {
            Text(title)
                .font(.system(size: 15, weight: .bold))
                .foregroundStyle(.white)

            if players.isEmpty {
                Text("Waiting")
                    .font(.system(size: 13, weight: .medium))
                    .foregroundStyle(PadexaTheme.textMuted)
            } else {
                ForEach(players) { player in
                    HStack(spacing: 10) {
                        Circle()
                            .fill(PadexaTheme.primaryGreen.opacity(0.18))
                            .frame(width: 32, height: 32)
                            .overlay {
                                Text(String(player.name.prefix(1)).uppercased())
                                    .font(.system(size: 12, weight: .bold))
                                    .foregroundStyle(.white)
                            }
                        VStack(alignment: .leading, spacing: 2) {
                            Text(player.name)
                                .font(.system(size: 13, weight: .semibold))
                                .foregroundStyle(.white)
                            if let rating = player.rating {
                                Text("Rating \(rating)")
                                    .font(.system(size: 11, weight: .medium))
                                    .foregroundStyle(PadexaTheme.textMuted)
                            }
                        }
                    }
                }
            }
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .padding(14)
        .background(Color.white.opacity(0.04))
        .overlay(
            RoundedRectangle(cornerRadius: 18, style: .continuous)
                .stroke(Color.white.opacity(0.06), lineWidth: 1)
        )
        .clipShape(RoundedRectangle(cornerRadius: 18, style: .continuous))
    }
}

private struct CourtPreviewView: View {
    let generatedTeams: TeamAssignment?
    let mode: GameMode

    var body: some View {
        VStack(alignment: .leading, spacing: 14) {
            Text("Court Preview")
                .font(.system(size: 18, weight: .bold))
                .foregroundStyle(.white)

            ZStack {
                RoundedRectangle(cornerRadius: 26, style: .continuous)
                    .fill(
                        LinearGradient(
                            colors: [Color.white.opacity(0.05), Color.white.opacity(0.02)],
                            startPoint: .topLeading,
                            endPoint: .bottomTrailing
                        )
                    )

                VStack(spacing: 0) {
                    Rectangle()
                        .strokeBorder(Color.white.opacity(0.1), lineWidth: 1)
                        .overlay(
                            Rectangle()
                                .fill(PadexaTheme.primaryGreen.opacity(0.3))
                                .frame(height: 2)
                        )
                }

                courtMarkers
            }
            .frame(height: 220)
            .overlay(
                RoundedRectangle(cornerRadius: 26, style: .continuous)
                    .stroke(Color.white.opacity(0.08), lineWidth: 1)
            )
        }
        .padding(18)
        .padexaCardChrome(cornerRadius: 24, shadowRadius: 18, shadowY: 10)
    }

    @ViewBuilder
    private var courtMarkers: some View {
        GeometryReader { proxy in
            let width = proxy.size.width
            let height = proxy.size.height
            let positions = [
                CGPoint(x: width * 0.28, y: height * 0.28),
                CGPoint(x: width * 0.72, y: height * 0.28),
                CGPoint(x: width * 0.28, y: height * 0.72),
                CGPoint(x: width * 0.72, y: height * 0.72),
            ]

            let players = (generatedTeams?.teamA ?? []) + (generatedTeams?.teamB ?? [])
            ForEach(Array(players.prefix(4).enumerated()), id: \.element.id) { index, player in
                VStack(spacing: 6) {
                    Circle()
                        .fill(PadexaTheme.primaryGreen)
                        .frame(width: 18, height: 18)
                        .shadow(color: PadexaTheme.primaryGreen.opacity(0.32), radius: 12, x: 0, y: 6)
                    Text(player.name)
                        .font(.system(size: 11, weight: .bold))
                        .foregroundStyle(.white)
                }
                .position(positions[index])
                .animation(.spring(response: 0.42, dampingFraction: 0.78), value: players.map(\.id))
            }

            if players.isEmpty {
                VStack(spacing: 8) {
                    Image(systemName: mode == .americano ? "shuffle.circle" : "sportscourt")
                        .font(.system(size: 28, weight: .semibold))
                        .foregroundStyle(PadexaTheme.primaryGreen.opacity(0.9))
                    Text("Generate teams to map player positions.")
                        .font(.system(size: 13, weight: .medium))
                        .foregroundStyle(PadexaTheme.textSecondary)
                }
                .frame(maxWidth: .infinity, maxHeight: .infinity)
            }
        }
    }
}

private struct ValidationHintView: View {
    let icon: String
    let title: String
    let message: String

    var body: some View {
        HStack(alignment: .top, spacing: 12) {
            Image(systemName: icon)
                .foregroundStyle(PadexaTheme.primaryGreen)
            VStack(alignment: .leading, spacing: 4) {
                Text(title)
                    .font(.system(size: 14, weight: .semibold))
                    .foregroundStyle(.white)
                Text(message)
                    .font(.system(size: 13, weight: .medium))
                    .foregroundStyle(PadexaTheme.textSecondary)
            }
        }
        .padding(16)
        .background(Color.white.opacity(0.04))
        .overlay(
            RoundedRectangle(cornerRadius: 18, style: .continuous)
                .stroke(Color.white.opacity(0.06), lineWidth: 1)
        )
        .clipShape(RoundedRectangle(cornerRadius: 18, style: .continuous))
    }
}

private struct HelperEmptyStateView: View {
    let icon: String
    let title: String
    let message: String

    var body: some View {
        VStack(spacing: 10) {
            Image(systemName: icon)
                .font(.system(size: 28, weight: .semibold))
                .foregroundStyle(PadexaTheme.primaryGreen)
            Text(title)
                .font(.system(size: 15, weight: .bold))
                .foregroundStyle(.white)
            Text(message)
                .font(.system(size: 13, weight: .medium))
                .foregroundStyle(PadexaTheme.textSecondary)
                .multilineTextAlignment(.center)
        }
        .frame(maxWidth: .infinity)
        .padding(18)
        .background(Color.white.opacity(0.04))
        .overlay(
            RoundedRectangle(cornerRadius: 20, style: .continuous)
                .stroke(Color.white.opacity(0.06), lineWidth: 1)
        )
        .clipShape(RoundedRectangle(cornerRadius: 20, style: .continuous))
    }
}

private struct HelperHintRow: View {
    let icon: String
    let message: String

    var body: some View {
        HStack(spacing: 10) {
            Image(systemName: icon)
                .foregroundStyle(PadexaTheme.primaryGreen)
            Text(message)
                .font(.system(size: 13, weight: .medium))
                .foregroundStyle(PadexaTheme.textSecondary)
        }
        .padding(.horizontal, 4)
    }
}

struct OutlineActionButton: View {
    let title: String
    let icon: String
    let action: () -> Void

    var body: some View {
        Button(action: action) {
            HStack(spacing: 8) {
                Image(systemName: icon)
                Text(title)
            }
            .font(.system(size: 14, weight: .semibold))
            .foregroundStyle(.white)
            .frame(maxWidth: .infinity)
            .padding(.vertical, 14)
            .background(Color.white.opacity(0.04))
            .overlay(
                RoundedRectangle(cornerRadius: 18, style: .continuous)
                    .stroke(Color.white.opacity(0.08), lineWidth: 1)
            )
            .clipShape(RoundedRectangle(cornerRadius: 18, style: .continuous))
        }
        .buttonStyle(ScaleTapButtonStyle())
    }
}

private struct InviteStatusRow: View {
    let invite: MatchInvite
    let onCancel: () -> Void

    var body: some View {
        HStack(spacing: 12) {
            Circle()
                .fill(statusColor.opacity(0.2))
                .frame(width: 38, height: 38)
                .overlay {
                    Image(systemName: statusIcon)
                        .foregroundStyle(statusColor)
                }

            VStack(alignment: .leading, spacing: 4) {
                Text(invite.receiverName)
                    .font(.system(size: 14, weight: .semibold))
                    .foregroundStyle(.white)
                Text(statusText)
                    .font(.system(size: 12, weight: .medium))
                    .foregroundStyle(PadexaTheme.textSecondary)
            }
            Spacer()
            if invite.status == .pending {
                Button("Cancel", action: onCancel)
                    .font(.system(size: 12, weight: .semibold))
                    .foregroundStyle(PadexaTheme.textMuted)
            }
        }
        .padding(14)
        .background(Color.white.opacity(0.04))
        .clipShape(RoundedRectangle(cornerRadius: 18, style: .continuous))
    }

    private var statusText: String {
        switch invite.status {
        case .pending: return "Pending response"
        case .accepted: return "Accepted and added to lobby"
        case .rejected: return "Rejected"
        case .expired: return "Expired"
        case .cancelled: return "Cancelled"
        }
    }

    private var statusColor: Color {
        switch invite.status {
        case .accepted: return PadexaTheme.primaryGreen
        case .pending: return Color.white
        case .rejected, .expired, .cancelled: return PadexaTheme.textMuted
        }
    }

    private var statusIcon: String {
        switch invite.status {
        case .accepted: return "checkmark"
        case .pending: return "clock"
        case .rejected: return "xmark"
        case .expired: return "timer"
        case .cancelled: return "minus"
        }
    }
}

private struct InviteFriendsSheet: View {
    let onlineFriends: [FriendProfile]
    let invitedProfiles: Set<String>
    let quickInviteFriends: [FriendProfile]
    let suggestedFriends: [FriendSuggestion]
    let onInvite: (FriendProfile) async -> Void

    var body: some View {
        NavigationStack {
            ZStack {
                PadexaTheme.background.ignoresSafeArea()

                ScrollView(showsIndicators: false) {
                    VStack(alignment: .leading, spacing: 18) {
                        if !quickInviteFriends.isEmpty {
                            inviteSection(title: "Quick Invite", subtitle: "Last teammates") {
                                ForEach(quickInviteFriends) { friend in
                                    InviteFriendRow(friend: friend, isInvited: invitedProfiles.contains(friend.id)) {
                                        await onInvite(friend)
                                    }
                                }
                            }
                        }

                        if !suggestedFriends.isEmpty {
                            inviteSection(title: "Suggested", subtitle: "Frequently active") {
                                ForEach(suggestedFriends) { suggestion in
                                    InviteFriendRow(friend: suggestion.profile, isInvited: invitedProfiles.contains(suggestion.profile.id), detail: suggestion.reason) {
                                        await onInvite(suggestion.profile)
                                    }
                                }
                            }
                        }

                        inviteSection(title: "Online Friends", subtitle: "Available now") {
                            ForEach(onlineFriends) { friend in
                                InviteFriendRow(friend: friend, isInvited: invitedProfiles.contains(friend.id)) {
                                    await onInvite(friend)
                                }
                            }
                        }
                    }
                    .padding(PadexaTheme.horizontalPadding)
                }
            }
            .navigationTitle("Invite Friends")
            .navigationBarTitleDisplayMode(.inline)
            .padexaNavigationChrome()
        }
    }

    private func inviteSection<Content: View>(title: String, subtitle: String, @ViewBuilder content: () -> Content) -> some View {
        VStack(alignment: .leading, spacing: 12) {
            VStack(alignment: .leading, spacing: 2) {
                Text(title)
                    .font(.system(size: 16, weight: .bold))
                    .foregroundStyle(.white)
                Text(subtitle)
                    .font(.system(size: 12, weight: .medium))
                    .foregroundStyle(PadexaTheme.textSecondary)
            }
            content()
        }
        .padding(16)
        .padexaCardChrome(cornerRadius: 20, shadowRadius: 14, shadowY: 8)
    }
}

private struct InviteFriendRow: View {
    let friend: FriendProfile
    let isInvited: Bool
    var detail: String?
    let action: () async -> Void

    var body: some View {
        HStack(spacing: 12) {
            ZStack(alignment: .bottomTrailing) {
                Circle()
                    .fill(Color.white.opacity(0.08))
                    .frame(width: 44, height: 44)
                    .overlay {
                        Text(friend.initials)
                            .font(.system(size: 14, weight: .bold))
                            .foregroundStyle(.white)
                    }

                StatusDot(status: friend.availability)
            }

            VStack(alignment: .leading, spacing: 3) {
                Text(friend.displayName)
                    .font(.system(size: 14, weight: .semibold))
                    .foregroundStyle(.white)
                Text(detail ?? availabilityText)
                    .font(.system(size: 12, weight: .medium))
                    .foregroundStyle(PadexaTheme.textSecondary)
            }

            Spacer()

            Button {
                Task { await action() }
            } label: {
                Text(isInvited ? "Invited" : "Invite")
                    .font(.system(size: 12, weight: .bold))
                    .foregroundStyle(isInvited ? .white : .black)
                    .padding(.horizontal, 12)
                    .padding(.vertical, 8)
                    .background(isInvited ? Color.white.opacity(0.08) : PadexaTheme.primaryGreen)
                    .clipShape(Capsule())
            }
            .disabled(isInvited)
        }
    }

    private var availabilityText: String {
        switch friend.availability {
        case .online: return "Available"
        case .inMatch: return "In Match"
        case .doNotDisturb: return "Do Not Disturb"
        case .offline: return "Offline"
        }
    }
}

struct StatusDot: View {
    let status: FriendAvailability

    var body: some View {
        Circle()
            .fill(color)
            .frame(width: 12, height: 12)
            .overlay(
                Circle()
                    .stroke(PadexaTheme.background, lineWidth: 2)
            )
            .shadow(color: color.opacity(status == .online ? 0.55 : 0.22), radius: status == .online ? 8 : 0)
    }

    private var color: Color {
        switch status {
        case .online:
            return PadexaTheme.primaryGreen
        case .offline:
            return Color.gray.opacity(0.8)
        case .inMatch:
            return Color.yellow.opacity(0.9)
        case .doNotDisturb:
            return Color.orange.opacity(0.92)
        }
    }
}

struct SocialToastView: View {
    let message: String

    var body: some View {
        Text(message)
            .font(.system(size: 13, weight: .semibold))
            .foregroundStyle(.white)
            .padding(.horizontal, 16)
            .padding(.vertical, 12)
            .background(Color.black.opacity(0.75))
            .overlay(
                Capsule()
                    .stroke(Color.white.opacity(0.08), lineWidth: 1)
            )
            .clipShape(Capsule())
            .shadow(color: .black.opacity(0.24), radius: 14, x: 0, y: 8)
    }
}

struct PrimaryButtonView: View {
    let title: String
    let subtitle: String
    let isEnabled: Bool
    let action: () -> Void

    var body: some View {
        Button(action: action) {
            VStack(spacing: 4) {
                Text(title)
                    .font(.system(size: 17, weight: .bold))
                Text(subtitle)
                    .font(.system(size: 12, weight: .medium))
                    .opacity(0.84)
            }
            .foregroundStyle(.black.opacity(isEnabled ? 1 : 0.7))
            .frame(maxWidth: .infinity)
            .padding(.vertical, 18)
            .background(
                LinearGradient(
                    colors: isEnabled
                    ? [PadexaTheme.primaryGreen, PadexaTheme.primaryGreen.opacity(0.82)]
                    : [PadexaTheme.primaryGreen.opacity(0.36), PadexaTheme.primaryGreen.opacity(0.22)],
                    startPoint: .topLeading,
                    endPoint: .bottomTrailing
                )
            )
            .overlay(
                RoundedRectangle(cornerRadius: 22, style: .continuous)
                    .stroke(Color.white.opacity(isEnabled ? 0.08 : 0.03), lineWidth: 1)
            )
            .clipShape(RoundedRectangle(cornerRadius: 22, style: .continuous))
            .shadow(color: PadexaTheme.primaryGreen.opacity(isEnabled ? 0.28 : 0.1), radius: isEnabled ? 18 : 4, x: 0, y: 10)
            .blur(radius: isEnabled ? 0 : 0.2)
        }
        .buttonStyle(ScaleTapButtonStyle())
        .disabled(!isEnabled)
        .opacity(isEnabled ? 1 : 0.66)
    }
}

#Preview {
    NavigationStack {
        MatchSetupView()
            .environmentObject(AuthViewModel())
            .environmentObject(PlayerStore())
            .environmentObject(ClubStore())
            .environmentObject(SocialStore())
    }
}
