//
//  MatchHistoryView.swift
//  Padexa
//

import SwiftUI

struct MatchHistoryView: View {
    @EnvironmentObject private var matchStore: MatchStore

    private static let dateFormatter: DateFormatter = {
        let f = DateFormatter()
        f.dateStyle = .medium
        return f
    }()

    var body: some View {
        ZStack {
            PadexaTheme.background.ignoresSafeArea()

            if matchStore.getMatches().isEmpty {
                ContentUnavailableView(
                    "No matches yet",
                    systemImage: "sportscourt",
                    description: Text("Start a match from Home to see it here.")
                )
                .foregroundStyle(PadexaTheme.textSecondary)
            } else {
                ScrollView {
                    LazyVStack(spacing: 12) {
                        ForEach(matchStore.getMatches()) { match in
                            VStack(alignment: .leading, spacing: 10) {
                                MatchCard(
                                    outcome: MatchCard.Outcome.from(teamAWon: match.teamAWon),
                                    teamLine: match.teamLine,
                                    score: match.gamesScore,
                                    date: Self.dateFormatter.string(from: match.date)
                                )

                                if let caption = match.autoCaption ?? match.highlightText {
                                    Text(caption)
                                        .font(.system(size: 13, weight: .medium))
                                        .foregroundStyle(PadexaTheme.textSecondary)
                                        .padding(.horizontal, 14)
                                        .padding(.bottom, 8)
                                }

                                if let mvpName = match.mvpName {
                                    Text("MVP • \(mvpName)")
                                        .font(.system(size: 11, weight: .bold))
                                        .foregroundStyle(.black)
                                        .padding(.horizontal, 12)
                                        .padding(.vertical, 8)
                                        .background(PadexaTheme.primaryGreen)
                                        .clipShape(Capsule())
                                        .padding(.horizontal, 14)
                                        .padding(.bottom, 12)
                                }
                            }
                            .background(Color.white.opacity(0.03))
                            .clipShape(RoundedRectangle(cornerRadius: 20, style: .continuous))
                        }
                    }
                    .padding(.horizontal, PadexaTheme.horizontalPadding)
                    .padding(.vertical, 16)
                }
            }
        }
        .navigationTitle("Match History")
        .padexaNavigationChrome()
    }
}

#Preview {
    NavigationStack {
        MatchHistoryView()
    }
    .environmentObject(MatchStore())
}
