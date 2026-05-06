//
//  AmericanoView.swift
//  Padexa
//

import SwiftUI

struct AmericanoView: View {
    @Environment(\.dismiss) private var dismiss
    @EnvironmentObject private var matchStore: MatchStore
    @StateObject private var viewModel: AmericanoViewModel

    init(players: [Player]) {
        _viewModel = StateObject(wrappedValue: AmericanoViewModel(players: players))
    }

    var body: some View {
        ZStack {
            PadexaTheme.background.ignoresSafeArea()

            ScrollView {
                VStack(spacing: 16) {
                    if let round = viewModel.currentRound {
                        currentRoundCard(round: round)
                        controls
                    } else {
                        leaderboardCard
                    }
                }
                .padding(.horizontal, PadexaTheme.horizontalPadding)
                .padding(.vertical, 20)
            }
        }
        .navigationTitle("Americano")
        .padexaNavigationChrome()
    }

    private func currentRoundCard(round: [Player]) -> some View {
        VStack(alignment: .leading, spacing: 12) {
            Text("Round \(viewModel.currentRoundIndex + 1) / \(viewModel.rounds.count)")
                .font(.headline)
                .foregroundStyle(PadexaTheme.textPrimary)

            Text("\(round[0].name) + \(round[1].name)")
                .font(.title3.weight(.semibold))
                .foregroundStyle(PadexaTheme.primaryGreen)
            Text("vs")
                .foregroundStyle(PadexaTheme.textMuted)
            Text("\(round[2].name) + \(round[3].name)")
                .font(.title3.weight(.semibold))
                .foregroundStyle(PadexaTheme.primaryGreen)

            Divider()
                .background(Color.white.opacity(0.15))

            scoreRows
        }
        .padding(16)
        .frame(maxWidth: .infinity, alignment: .leading)
        .padexaCardChrome()
    }

    private var scoreRows: some View {
        VStack(spacing: 8) {
            ForEach(viewModel.players) { player in
                HStack {
                    Text(player.name)
                        .foregroundStyle(PadexaTheme.textPrimary)
                    Spacer()
                    Text("\(viewModel.scores[player.id, default: 0])")
                        .font(.headline.monospacedDigit())
                        .foregroundStyle(PadexaTheme.primaryGreen)
                }
            }
        }
    }

    private var controls: some View {
        VStack(spacing: 10) {
            Button {
                viewModel.awardTeamAPoint()
            } label: {
                Text("Point Team A")
                    .frame(maxWidth: .infinity)
                    .padding(.vertical, 14)
            }
            .buttonStyle(.borderedProminent)
            .tint(PadexaTheme.primaryGreen)

            Button {
                viewModel.awardTeamBPoint()
            } label: {
                Text("Point Team B")
                    .frame(maxWidth: .infinity)
                    .padding(.vertical, 14)
            }
            .buttonStyle(.borderedProminent)
            .tint(PadexaTheme.primaryGreen.opacity(0.85))

            Button {
                viewModel.nextRound()
                if viewModel.isFinished {
                    saveAsRecordedMatch()
                }
            } label: {
                Text("Next Round")
                    .frame(maxWidth: .infinity)
                    .padding(.vertical, 14)
            }
            .buttonStyle(.bordered)
            .tint(PadexaTheme.textSecondary)
        }
    }

    private var leaderboardCard: some View {
        VStack(alignment: .leading, spacing: 12) {
            Text("Leaderboard")
                .font(.title3.weight(.bold))
                .foregroundStyle(PadexaTheme.textPrimary)

            ForEach(Array(viewModel.getLeaderboard().enumerated()), id: \.element.player.id) { index, entry in
                HStack {
                    Text("#\(index + 1)")
                        .foregroundStyle(PadexaTheme.textMuted)
                    Text(entry.player.name)
                        .foregroundStyle(PadexaTheme.textPrimary)
                    Spacer()
                    Text("\(entry.score)")
                        .font(.headline.monospacedDigit())
                        .foregroundStyle(PadexaTheme.primaryGreen)
                }
            }

            Button {
                dismiss()
            } label: {
                Text("Done")
                    .frame(maxWidth: .infinity)
                    .padding(.vertical, 14)
            }
            .buttonStyle(.borderedProminent)
            .tint(PadexaTheme.primaryGreen)
            .padding(.top, 6)
        }
        .padding(16)
        .frame(maxWidth: .infinity, alignment: .leading)
        .padexaCardChrome()
    }

    private func saveAsRecordedMatch() {
        let ranking = viewModel.getLeaderboard()
        guard ranking.count == 4 else { return }
        let scoreString = ranking.map { "\($0.player.name): \($0.score)" }.joined(separator: ", ")
        let match = RecordedMatch(
            id: UUID(),
            date: Date(),
            title: "Americano Session",
            clubName: nil,
            teamAName: "Americano",
            teamBName: "Rotation",
            gamesScore: scoreString,
            teamAWon: true
        )
        matchStore.addMatch(match)
    }
}

#Preview {
    NavigationStack {
        AmericanoView(players: [
            Player(id: UUID(), name: "A", isGuest: false),
            Player(id: UUID(), name: "B", isGuest: false),
            Player(id: UUID(), name: "C", isGuest: true),
            Player(id: UUID(), name: "D", isGuest: true),
        ])
    }
    .environmentObject(MatchStore())
}
