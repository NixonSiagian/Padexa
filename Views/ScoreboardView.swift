//
//  ScoreboardView.swift
//  Padexa
//

import Photos
import SwiftUI
import UIKit

private enum ShareTemplate: String, CaseIterable, Identifiable {
    case classic = "Classic"
    case competitive = "Competitive"
    case minimal = "Minimal"
    case story = "Story Mode"

    var id: String { rawValue }

    var isStory: Bool {
        self == .story
    }
}

private enum MatchMoment: String {
    case dominantWin = "Dominant win"
    case comeback = "Big comeback"
    case closeGame = "Close match"
}

struct ScoreboardView: View {
    @StateObject private var viewModel = MatchViewModel()

    @EnvironmentObject private var authViewModel: AuthViewModel
    @EnvironmentObject private var matchStore: MatchStore
    @EnvironmentObject private var clubStore: ClubStore
    @EnvironmentObject private var profileViewModel: ProfileViewModel
    @EnvironmentObject private var socialStore: SocialStore
    @EnvironmentObject private var notificationStore: NotificationStore
    @Environment(\.dismiss) private var dismiss

    private let players: [Player]

    @State private var teamAName: String
    @State private var teamBName: String
    @State private var matchTitle: String
    @State private var selectedClubID: String?
    @State private var selectedTemplate: ShareTemplate = .classic
    @State private var selectedMVPName: String = ""

    @State private var renderedImage: UIImage?
    @State private var showShareSheet = false
    @State private var statusMessage: String?
    @State private var isResultPresented = false
    @State private var displayedGamesA = 0
    @State private var displayedGamesB = 0
    @State private var isSaving = false
    @State private var lobbySeed = UUID()

    init(players: [Player] = []) {
        self.players = players
        let names = Array(players.prefix(4)).map(\.name)
        if names.count == 4 {
            _teamAName = State(initialValue: "\(names[0]) + \(names[1])")
            _teamBName = State(initialValue: "\(names[2]) + \(names[3])")
            _selectedMVPName = State(initialValue: names[0])
        } else {
            _teamAName = State(initialValue: "Team A")
            _teamBName = State(initialValue: "Team B")
            _selectedMVPName = State(initialValue: "Team A")
        }
        _matchTitle = State(initialValue: "Padel Night")
    }

    var body: some View {
        ZStack {
            PadexaTheme.background
                .overlay(alignment: .topTrailing) {
                    Circle()
                        .fill(PadexaTheme.primaryGreen.opacity(0.14))
                        .frame(width: 280, height: 280)
                        .blur(radius: 48)
                        .offset(x: 84, y: -30)
                }
                .ignoresSafeArea()

            ScrollView(showsIndicators: false) {
                VStack(spacing: 22) {
                    headerFields
                    liveControlBoard
                    resultBoard
                    shareStudio
                    actionPanel
                }
                .padding(.horizontal, PadexaTheme.horizontalPadding)
                .padding(.vertical, 18)
            }
        }
        .navigationTitle("Scoreboard")
        .padexaNavigationChrome()
        .onAppear {
            viewModel.resetMatch()
            selectedClubID = selectedClubID ?? clubStore.clubs.first?.id
        }
        .sheet(isPresented: $showShareSheet) {
            if let renderedImage {
                ShareSheet(activityItems: [renderedImage])
            }
        }
        .alert("Scoreboard", isPresented: Binding(get: {
            statusMessage != nil
        }, set: { newValue in
            if !newValue {
                statusMessage = nil
            }
        })) {
            Button("OK", role: .cancel) {}
        } message: {
            Text(statusMessage ?? "")
        }
    }

    private var headerFields: some View {
        VStack(spacing: 14) {
            InputField(icon: "sparkles", placeholder: "Match title", kind: .text, text: $matchTitle)

            HStack(spacing: 12) {
                teamField("Team A", text: $teamAName)
                teamField("Team B", text: $teamBName)
            }

            Picker("Club", selection: $selectedClubID) {
                Text("No Club").tag(String?.none)
                ForEach(clubStore.clubs) { club in
                    Text(club.name).tag(Optional(club.id))
                }
            }
            .pickerStyle(.menu)
            .tint(.white)
            .padding(14)
            .frame(maxWidth: .infinity, alignment: .leading)
            .background(Color.white.opacity(0.05))
            .clipShape(RoundedRectangle(cornerRadius: 18, style: .continuous))
        }
        .padding(18)
        .padexaCardChrome(cornerRadius: 24, shadowRadius: 18, shadowY: 10)
    }

    private var liveControlBoard: some View {
        VStack(alignment: .leading, spacing: 16) {
            Text("Live Match")
                .font(.system(size: 18, weight: .bold))
                .foregroundStyle(.white)

            HStack(spacing: 12) {
                liveScoreColumn(
                    title: shortTeamName(teamAName),
                    games: viewModel.gamesA,
                    points: viewModel.pointDisplay.teamA,
                    isWinner: viewModel.gamesA >= viewModel.gamesB
                )
                Text("VS")
                    .font(.system(size: 16, weight: .black))
                    .foregroundStyle(PadexaTheme.textMuted)
                liveScoreColumn(
                    title: shortTeamName(teamBName),
                    games: viewModel.gamesB,
                    points: viewModel.pointDisplay.teamB,
                    isWinner: viewModel.gamesB > viewModel.gamesA
                )
            }

            HStack(spacing: 12) {
                pointButton(title: "Point \(shortTeamName(teamAName))", side: .a)
                pointButton(title: "Point \(shortTeamName(teamBName))", side: .b)
            }
        }
        .padding(18)
        .padexaCardChrome(cornerRadius: 24, shadowRadius: 18, shadowY: 10)
    }

    private var resultBoard: some View {
        VStack(alignment: .leading, spacing: 16) {
            HStack {
                VStack(alignment: .leading, spacing: 4) {
                    Text("Post-Match Scoreboard")
                        .font(.system(size: 18, weight: .bold))
                        .foregroundStyle(.white)
                    Text("\(matchMoment.rawValue) • \(matchMetadata)")
                        .font(.system(size: 13, weight: .medium))
                        .foregroundStyle(PadexaTheme.textSecondary)
                }
                Spacer()
                if isResultPresented {
                    Text(autoCaption)
                        .font(.system(size: 12, weight: .bold))
                        .foregroundStyle(.black)
                        .padding(.horizontal, 12)
                        .padding(.vertical, 8)
                        .background(PadexaTheme.primaryGreen)
                        .clipShape(Capsule())
                }
            }

            HStack(spacing: 12) {
                resultTeamCard(
                    title: shortTeamName(teamAName),
                    players: Array(players.prefix(2)),
                    score: displayedGamesA,
                    isWinner: winningSide == .a
                )
                resultTeamCard(
                    title: shortTeamName(teamBName),
                    players: Array(players.dropFirst(2).prefix(2)),
                    score: displayedGamesB,
                    isWinner: winningSide == .b
                )
            }

            VStack(alignment: .leading, spacing: 12) {
                Text("MVP")
                    .font(.system(size: 14, weight: .semibold))
                    .foregroundStyle(.white)

                Picker("MVP", selection: $selectedMVPName) {
                    ForEach(players.map(\.name), id: \.self) { name in
                        Text(name).tag(name)
                    }
                }
                .pickerStyle(.segmented)

                HStack(spacing: 10) {
                    MiniStatPill(title: "Points", value: "\(viewModel.gamesA + viewModel.gamesB)")
                    MiniStatPill(title: "Streak", value: "\(profileViewModel.profile?.winStreak ?? 0)🔥")
                    MiniStatPill(title: "Mode", value: "Classic")
                }
            }

            HighlightSummaryCard(
                title: displayMatchTitle,
                highlightText: matchMoment.rawValue,
                mvpName: selectedMVPName.isEmpty ? "Pending" : selectedMVPName,
                score: "\(displayedGamesA)-\(displayedGamesB)",
                timeline: fakeTimeline
            )
        }
        .padding(18)
        .padexaCardChrome(cornerRadius: 26, shadowRadius: 22, shadowY: 12)
    }

    private var shareStudio: some View {
        VStack(alignment: .leading, spacing: 16) {
            HStack {
                VStack(alignment: .leading, spacing: 4) {
                    Text("Share Studio")
                        .font(.system(size: 18, weight: .bold))
                        .foregroundStyle(.white)
                    Text("Generate export-ready cards for stories, reels, and posts.")
                        .font(.system(size: 13, weight: .medium))
                        .foregroundStyle(PadexaTheme.textSecondary)
                }
                Spacer()
            }

            ScrollView(.horizontal, showsIndicators: false) {
                HStack(spacing: 10) {
                    ForEach(ShareTemplate.allCases) { template in
                        SelectionChip(title: template.rawValue, isSelected: selectedTemplate == template) {
                            selectedTemplate = template
                        }
                    }
                }
            }

            ShareTemplatePreview(
                template: selectedTemplate,
                title: displayMatchTitle,
                teamAName: shortTeamName(teamAName),
                teamBName: shortTeamName(teamBName),
                score: "\(displayedGamesA)-\(displayedGamesB)",
                dateText: metadataDateText,
                caption: autoCaption,
                mvpName: selectedMVPName
            )
            .frame(height: selectedTemplate.isStory ? 300 : 240)
            .clipShape(RoundedRectangle(cornerRadius: 26, style: .continuous))
            .shadow(color: .black.opacity(0.28), radius: 18, x: 0, y: 10)

            HStack(spacing: 12) {
                OutlineActionButton(title: "Instagram Story", icon: "camera.fill") {
                    shareToInstagramStory()
                }
                OutlineActionButton(title: "Gallery", icon: "arrow.down.to.line") {
                    saveShareImageToPhotos()
                }
                OutlineActionButton(title: "Share", icon: "square.and.arrow.up") {
                    shareExportImage()
                }
            }
        }
        .padding(18)
        .padexaCardChrome(cornerRadius: 24, shadowRadius: 18, shadowY: 10)
    }

    private var actionPanel: some View {
        VStack(spacing: 12) {
            PrimaryButtonView(
                title: isSaving ? "Saving Match..." : "Finish Match",
                subtitle: "Update ranking, XP, feed, and notifications",
                isEnabled: !isSaving
            ) {
                Task { await finishMatch() }
            }

            HStack(spacing: 12) {
                OutlineActionButton(title: "Reset", icon: "arrow.counterclockwise") {
                    resetMatch()
                }
                OutlineActionButton(title: "Rematch", icon: "arrow.triangle.2.circlepath") {
                    rematch()
                }
            }
        }
        .padding(18)
        .padexaCardChrome(cornerRadius: 24, shadowRadius: 18, shadowY: 10)
    }

    private var selectedClubName: String? {
        guard let selectedClubID else { return nil }
        return clubStore.clubs.first(where: { $0.id == selectedClubID })?.name
    }

    private var displayMatchTitle: String {
        let trimmed = matchTitle.trimmingCharacters(in: .whitespacesAndNewlines)
        return trimmed.isEmpty ? "Padexa Match" : trimmed
    }

    private var winningSide: MatchViewModel.Side? {
        if viewModel.gamesA > viewModel.gamesB { return .a }
        if viewModel.gamesB > viewModel.gamesA { return .b }
        return nil
    }

    private var autoCaption: String {
        let margin = abs(viewModel.gamesA - viewModel.gamesB)
        if margin >= 4 { return "Unstoppable streak 💪" }
        if margin <= 1 { return "Close game 😮‍💨" }
        return "Won \(displayedGamesA)-\(displayedGamesB) 🔥"
    }

    private var matchMoment: MatchMoment {
        let margin = abs(viewModel.gamesA - viewModel.gamesB)
        if margin >= 4 { return .dominantWin }
        if margin <= 1 { return .closeGame }
        return .comeback
    }

    private var fakeTimeline: [String] {
        [
            "1-0 Fast start",
            "3-3 Momentum swing",
            "\(max(viewModel.gamesA, viewModel.gamesB))-\(min(viewModel.gamesA, viewModel.gamesB)) Match point"
        ]
    }

    private var metadataDateText: String {
        Self.dateFormatter.string(from: .now)
    }

    private var matchMetadata: String {
        "Classic • \(metadataDateText)"
    }

    private func shortTeamName(_ name: String) -> String {
        let trimmed = name.trimmingCharacters(in: .whitespacesAndNewlines)
        return trimmed.isEmpty ? "Team" : trimmed
    }

    private func teamField(_ title: String, text: Binding<String>) -> some View {
        VStack(alignment: .leading, spacing: 8) {
            Text(title)
                .font(.system(size: 12, weight: .semibold))
                .foregroundStyle(PadexaTheme.textMuted)
            TextField("Name", text: text)
                .textFieldStyle(.plain)
                .padding(14)
                .background(Color.white.opacity(0.05))
                .clipShape(RoundedRectangle(cornerRadius: 18, style: .continuous))
                .foregroundStyle(.white)
        }
        .frame(maxWidth: .infinity)
    }

    private func liveScoreColumn(title: String, games: Int, points: String, isWinner: Bool) -> some View {
        VStack(spacing: 8) {
            Text(title)
                .font(.system(size: 13, weight: .semibold))
                .foregroundStyle(PadexaTheme.textSecondary)
                .multilineTextAlignment(.center)
            Text("\(games)")
                .font(.system(size: 52, weight: .heavy, design: .rounded))
                .foregroundStyle(.white)
                .contentTransition(.numericText())
            Text(points)
                .font(.system(size: 18, weight: .heavy, design: .rounded))
                .foregroundStyle(PadexaTheme.primaryGreen)
        }
        .frame(maxWidth: .infinity)
        .padding(.vertical, 20)
        .background(Color.white.opacity(isWinner ? 0.08 : 0.04))
        .overlay(
            RoundedRectangle(cornerRadius: 22, style: .continuous)
                .stroke(isWinner ? PadexaTheme.primaryGreen.opacity(0.7) : Color.white.opacity(0.08), lineWidth: 1)
        )
        .clipShape(RoundedRectangle(cornerRadius: 22, style: .continuous))
    }

    private func resultTeamCard(title: String, players: [Player], score: Int, isWinner: Bool) -> some View {
        VStack(alignment: .leading, spacing: 14) {
            HStack {
                Text(title)
                    .font(.system(size: 15, weight: .bold))
                    .foregroundStyle(.white)
                Spacer()
                if isWinner {
                    Text("Winner")
                        .font(.system(size: 11, weight: .black))
                        .foregroundStyle(.black)
                        .padding(.horizontal, 10)
                        .padding(.vertical, 6)
                        .background(PadexaTheme.primaryGreen)
                        .clipShape(Capsule())
                }
            }

            HStack(spacing: 8) {
                ForEach(players.prefix(2)) { player in
                    PlayerAvatarChip(name: player.name)
                }
            }

            Text("\(score)")
                .font(.system(size: 72, weight: .heavy, design: .rounded))
                .foregroundStyle(.white)
                .scaleEffect(isWinner ? 1.05 : 1)
                .shadow(color: isWinner ? PadexaTheme.primaryGreen.opacity(0.3) : .clear, radius: 14, x: 0, y: 8)
                .contentTransition(.numericText())
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .padding(18)
        .background(Color.white.opacity(isWinner ? 0.08 : 0.04))
        .overlay(
            RoundedRectangle(cornerRadius: 22, style: .continuous)
                .stroke(isWinner ? PadexaTheme.primaryGreen.opacity(0.72) : Color.white.opacity(0.08), lineWidth: 1.2)
        )
        .clipShape(RoundedRectangle(cornerRadius: 22, style: .continuous))
    }

    private func pointButton(title: String, side: MatchViewModel.Side) -> some View {
        Button {
            let feedback = UIImpactFeedbackGenerator(style: .light)
            feedback.impactOccurred()
            viewModel.awardPoint(to: side)
            if !isResultPresented {
                withAnimation(.spring(response: 0.52, dampingFraction: 0.82)) {
                    isResultPresented = true
                }
                animateScoreReveal()
            } else {
                displayedGamesA = viewModel.gamesA
                displayedGamesB = viewModel.gamesB
            }
        } label: {
            Text(title)
                .font(.system(size: 15, weight: .bold))
                .foregroundStyle(PadexaTheme.textPrimary)
                .frame(maxWidth: .infinity)
                .padding(.vertical, 16)
                .background(PadexaTheme.surface)
                .clipShape(RoundedRectangle(cornerRadius: 18, style: .continuous))
                .overlay(
                    RoundedRectangle(cornerRadius: 18, style: .continuous)
                        .stroke(PadexaTheme.primaryGreen.opacity(0.45), lineWidth: 1)
                )
        }
        .buttonStyle(ScaleTapButtonStyle())
    }

    private func animateScoreReveal() {
        displayedGamesA = 0
        displayedGamesB = 0
        Task {
            for index in 0...max(viewModel.gamesA, viewModel.gamesB) {
                try? await Task.sleep(for: .milliseconds(120))
                await MainActor.run {
                    if index <= viewModel.gamesA { displayedGamesA = index }
                    if index <= viewModel.gamesB { displayedGamesB = index }
                    if selectedMVPName.isEmpty, let suggested = suggestedMVP {
                        selectedMVPName = suggested
                    }
                }
            }
        }
    }

    private var suggestedMVP: String? {
        if let winningSide {
            switch winningSide {
            case .a:
                return players.first?.name
            case .b:
                return players.dropFirst(2).first?.name
            }
        }
        return players.first?.name
    }

    @MainActor
    private func renderShareImage() -> UIImage? {
        let content = ShareTemplatePreview(
            template: selectedTemplate,
            title: displayMatchTitle,
            teamAName: shortTeamName(teamAName),
            teamBName: shortTeamName(teamBName),
            score: "\(displayedGamesA)-\(displayedGamesB)",
            dateText: metadataDateText,
            caption: autoCaption,
            mvpName: selectedMVPName
        )
        .frame(
            width: selectedTemplate.isStory ? 1080 : 1080,
            height: selectedTemplate.isStory ? 1920 : 1080
        )

        let renderer = ImageRenderer(content: content)
        renderer.scale = 1
        return renderer.uiImage
    }

    private func shareExportImage() {
        guard let image = renderShareImage() else {
            statusMessage = "Could not generate the share image."
            return
        }
        renderedImage = image
        showShareSheet = true
    }

    private func shareToInstagramStory() {
        guard let image = renderShareImage() else {
            statusMessage = "Could not generate the story export."
            return
        }

        guard let instagramURL = URL(string: "instagram-stories://share"),
              UIApplication.shared.canOpenURL(instagramURL) else {
            renderedImage = image
            showShareSheet = true
            statusMessage = "Instagram is not installed. Opened the system share sheet instead."
            return
        }

        UIPasteboard.general.setItems(
            [["com.instagram.sharedSticker.backgroundImage": image.pngData() as Any]],
            options: [.expirationDate: Date().addingTimeInterval(300)]
        )
        UIApplication.shared.open(instagramURL)
    }

    private func saveShareImageToPhotos() {
        guard let image = renderShareImage() else {
            statusMessage = "Could not generate the export image."
            return
        }

        PHPhotoLibrary.requestAuthorization(for: .addOnly) { status in
            guard status == .authorized || status == .limited else {
                Task { @MainActor in
                    statusMessage = "Photo access was denied."
                }
                return
            }

            UIImageWriteToSavedPhotosAlbum(image, nil, nil, nil)
            Task { @MainActor in
                statusMessage = "Saved to Photos."
            }
        }
    }

    private func finishMatch() async {
        guard !isSaving else { return }
        isSaving = true

        let mvp = selectedMVPName.isEmpty ? suggestedMVP : selectedMVPName
        let record = viewModel.makeRecordedMatch(
            teamAName: shortTeamName(teamAName),
            teamBName: shortTeamName(teamBName),
            matchTitle: displayMatchTitle,
            clubName: selectedClubName,
            mode: "Classic",
            playerNames: players.map(\.name),
            mvpName: mvp,
            autoCaption: autoCaption,
            highlightText: matchMoment.rawValue,
            timelineMoments: fakeTimeline
        )

        await matchStore.addMatch(record, userID: authViewModel.currentUser?.id)

        if let currentUser = authViewModel.currentUser {
            let didWin = winningSide == .a && shortTeamName(teamAName).localizedCaseInsensitiveContains(currentUser.name)
                || winningSide == .b && shortTeamName(teamBName).localizedCaseInsensitiveContains(currentUser.name)
            profileViewModel.applyMatchProgress(didWin: didWin, mvpName: mvp)
            socialStore.addActivity(
                userID: currentUser.id,
                userName: currentUser.name,
                type: didWin ? .matchWon : .matchCreated,
                summary: "\(currentUser.name) finished \(displayedGamesA)-\(displayedGamesB)",
                metadata: autoCaption
            )
        }

        notificationStore.addNotification(
            title: "Match Result Ready",
            message: "\(displayMatchTitle) is ready to share.",
            isRead: false
        )

        isSaving = false
        statusMessage = "Match saved, ranking updated, and share card ready."
    }

    private func resetMatch() {
        viewModel.resetMatch()
        displayedGamesA = 0
        displayedGamesB = 0
        isResultPresented = false
    }

    private func rematch() {
        let feedback = UIImpactFeedbackGenerator(style: .medium)
        feedback.impactOccurred()
        resetMatch()
        lobbySeed = UUID()
        statusMessage = "Rematch lobby refreshed."
    }

    private static let dateFormatter: DateFormatter = {
        let formatter = DateFormatter()
        formatter.dateStyle = .medium
        formatter.timeStyle = .short
        return formatter
    }()
}

private struct PlayerAvatarChip: View {
    let name: String

    var body: some View {
        HStack(spacing: 8) {
            Circle()
                .fill(PadexaTheme.primaryGreen.opacity(0.18))
                .frame(width: 28, height: 28)
                .overlay {
                    Text(String(name.prefix(1)).uppercased())
                        .font(.system(size: 11, weight: .bold))
                        .foregroundStyle(.white)
                }
            Text(name)
                .font(.system(size: 12, weight: .semibold))
                .foregroundStyle(.white)
        }
        .padding(.horizontal, 10)
        .padding(.vertical, 8)
        .background(Color.white.opacity(0.05))
        .clipShape(Capsule())
    }
}

private struct MiniStatPill: View {
    let title: String
    let value: String

    var body: some View {
        VStack(alignment: .leading, spacing: 4) {
            Text(title)
                .font(.system(size: 11, weight: .medium))
                .foregroundStyle(PadexaTheme.textMuted)
            Text(value)
                .font(.system(size: 14, weight: .bold))
                .foregroundStyle(.white)
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .padding(12)
        .background(Color.white.opacity(0.04))
        .clipShape(RoundedRectangle(cornerRadius: 16, style: .continuous))
    }
}

private struct HighlightSummaryCard: View {
    let title: String
    let highlightText: String
    let mvpName: String
    let score: String
    let timeline: [String]

    var body: some View {
        VStack(alignment: .leading, spacing: 14) {
            Text("Match Highlight")
                .font(.system(size: 16, weight: .bold))
                .foregroundStyle(.white)

            VStack(alignment: .leading, spacing: 8) {
                Text(title)
                    .font(.system(size: 22, weight: .heavy, design: .rounded))
                    .foregroundStyle(.white)
                Text(highlightText)
                    .font(.system(size: 14, weight: .semibold))
                    .foregroundStyle(PadexaTheme.primaryGreen)
                Text("MVP: \(mvpName)")
                    .font(.system(size: 13, weight: .medium))
                    .foregroundStyle(PadexaTheme.textSecondary)
            }

            HStack {
                Text(score)
                    .font(.system(size: 44, weight: .heavy, design: .rounded))
                    .foregroundStyle(.white)
                Spacer()
            }

            VStack(alignment: .leading, spacing: 8) {
                ForEach(timeline, id: \.self) { item in
                    HStack(spacing: 10) {
                        Circle()
                            .fill(PadexaTheme.primaryGreen)
                            .frame(width: 8, height: 8)
                        Text(item)
                            .font(.system(size: 13, weight: .medium))
                            .foregroundStyle(PadexaTheme.textSecondary)
                    }
                }
            }
        }
        .padding(16)
        .background(Color.white.opacity(0.04))
        .overlay(
            RoundedRectangle(cornerRadius: 22, style: .continuous)
                .stroke(Color.white.opacity(0.06), lineWidth: 1)
        )
        .clipShape(RoundedRectangle(cornerRadius: 22, style: .continuous))
    }
}

private struct ShareTemplatePreview: View {
    let template: ShareTemplate
    let title: String
    let teamAName: String
    let teamBName: String
    let score: String
    let dateText: String
    let caption: String
    let mvpName: String

    var body: some View {
        ZStack {
            background
            VStack(spacing: 0) {
                VStack(spacing: 8) {
                    Text(title)
                        .font(template.isStory ? .system(size: 34, weight: .heavy, design: .rounded) : .system(size: 26, weight: .heavy, design: .rounded))
                        .foregroundStyle(.white)
                        .multilineTextAlignment(.center)
                    Text(caption)
                        .font(.system(size: 13, weight: .bold))
                        .foregroundStyle(accent)
                }
                .padding(.top, template.isStory ? 70 : 34)

                Spacer()

                Text(score)
                    .font(template.isStory ? .system(size: 124, weight: .heavy, design: .rounded) : .system(size: 88, weight: .heavy, design: .rounded))
                    .foregroundStyle(.white)

                Text("\(teamAName) vs \(teamBName)")
                    .font(.system(size: template.isStory ? 24 : 18, weight: .bold, design: .rounded))
                    .foregroundStyle(accent)
                    .multilineTextAlignment(.center)
                    .padding(.horizontal, 34)

                Spacer()

                VStack(spacing: 8) {
                    Text("MVP • \(mvpName)")
                    Text(dateText)
                }
                .font(.system(size: template.isStory ? 18 : 13, weight: .bold))
                .foregroundStyle(Color.white.opacity(0.78))
                .padding(.bottom, template.isStory ? 68 : 28)
            }
            .padding(.horizontal, 20)
        }
    }

    private var accent: Color {
        switch template {
        case .classic, .story:
            return PadexaTheme.primaryGreen
        case .competitive:
            return Color.white
        case .minimal:
            return Color.white.opacity(0.84)
        }
    }

    private var background: some View {
        switch template {
        case .classic:
            return AnyView(
                LinearGradient(colors: [Color(hex: "102033"), Color.black, Color(hex: "0C171F")], startPoint: .topLeading, endPoint: .bottomTrailing)
                    .overlay(alignment: .topTrailing) {
                        Circle()
                            .fill(PadexaTheme.primaryGreen.opacity(0.18))
                            .frame(width: 240, height: 240)
                            .blur(radius: 40)
                            .offset(x: 50, y: -30)
                    }
            )
        case .competitive:
            return AnyView(
                LinearGradient(colors: [Color.black, Color(hex: "0B111A"), Color(hex: "18222E")], startPoint: .top, endPoint: .bottom)
                    .overlay {
                        RoundedRectangle(cornerRadius: 0)
                            .stroke(PadexaTheme.primaryGreen.opacity(0.5), lineWidth: 2)
                            .padding(18)
                    }
            )
        case .minimal:
            return AnyView(
                LinearGradient(colors: [Color(hex: "111827"), Color(hex: "020617")], startPoint: .topLeading, endPoint: .bottomTrailing)
            )
        case .story:
            return AnyView(
                LinearGradient(colors: [Color(hex: "07130D"), Color.black, Color(hex: "12281D")], startPoint: .topLeading, endPoint: .bottomTrailing)
                    .overlay(alignment: .bottomLeading) {
                        Circle()
                            .fill(PadexaTheme.primaryGreen.opacity(0.24))
                            .frame(width: 300, height: 300)
                            .blur(radius: 60)
                            .offset(x: -70, y: 70)
                    }
            )
        }
    }
}

private struct ShareSheet: UIViewControllerRepresentable {
    let activityItems: [Any]

    func makeUIViewController(context: Context) -> UIActivityViewController {
        UIActivityViewController(activityItems: activityItems, applicationActivities: nil)
    }

    func updateUIViewController(_ uiViewController: UIActivityViewController, context: Context) {}
}

#Preview {
    NavigationStack {
        ScoreboardView(players: [
            Player(id: UUID(), name: "Nixon", isGuest: false, username: "nixon", avatarURL: nil, rating: 1040),
            Player(id: UUID(), name: "Lena", isGuest: false, username: "lena", avatarURL: nil, rating: 980),
            Player(id: UUID(), name: "Marco", isGuest: false, username: "marco", avatarURL: nil, rating: 1180),
            Player(id: UUID(), name: "Zoe", isGuest: false, username: "zoe", avatarURL: nil, rating: 860)
        ])
    }
    .environmentObject(AuthViewModel())
    .environmentObject(MatchStore())
    .environmentObject(ClubStore())
    .environmentObject(ProfileViewModel())
    .environmentObject(SocialStore())
    .environmentObject(NotificationStore())
}
